#!/usr/bin/env bash
set -uo pipefail

# test-update-inplace.sh
# spec-31-04: update = install 재실행 — 키트 소유 파일은 제자리 교체, 사용자 영역은 그대로
#
#   update 에 uninstall·백업·복원 단계가 없다. install 이 다시 실행되며
#   키트 디렉토리를 비우고 다시 복사, 키트에서 뺀 커맨드를 지우고, 마커 블록을 교체하고,
#   설정에서 파생되는 serena 블록을 다시 만든다.
#
# 케이스 (spec 검증 계획 1~10, phase 성공 기준 4 의 ①~⑥ + 성공 기준 5):
#   1) 키트 hook 변경 전달 (①)
#   2) 사용자 hook 보존 (②)
#   3) 이미 옮겨진 설정 두 파일 보존 (③)
#   4) 0.22.0 형태 설치 → update → 설정 이전 (성공 기준 5)
#   5) 키트에서 뺀 커맨드·키트 디렉토리 낡은 파일 제거 (④) — update 와 install 재실행
#   6) serena 블록 재생성 (⑤)
#   7) update 2회 연속 → 두 번째는 변경 0 (⑥)
#   8) 파일 권한 보존 (settings.json·CLAUDE.md·pre-commit)
#   9) git pre-commit 블록 교체 (블록 밖 사용자 줄 보존)
#  10) 복원 단계 없음 — 백업 디렉토리 0개, state 바이트 동일
#  11) install --dry-run — 기존 설치에서 변경 0, 종료 0 (UTF-8 로캘에서 변수 뒤 멀티바이트 문자 회귀)

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
INSTALL="$ROOT/install.sh"
UPDATE="$ROOT/update.sh"
FRAG="$ROOT/sources/claude-fragments/settings.json.fragment"
CFRAG_SRC="$ROOT/sources/claude-fragments/CLAUDE.fragment.md"
EXTEND_LIB="$ROOT/sources/bin/lib/extend.sh"
KIT_PRECOMMIT_LINE='bash "$(git rev-parse --show-toplevel)/.harness-kit/hooks/pre-commit.sh"'

FAIL=0
TOTAL=0
pass() { TOTAL=$((TOTAL + 1)); echo "  ✅ $1"; }
fail() { TOTAL=$((TOTAL + 1)); echo "  ❌ $1"; FAIL=$((FAIL + 1)); }
assert() {  # assert "<설명>" <명령...>
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then pass "$desc"; else fail "$desc"; fi
}

TMPS=""
cleanup() { [ -n "$TMPS" ] && rm -rf $TMPS; }
trap cleanup EXIT

# git 저장소 + 사용자 CLAUDE.md 가 있는 프로젝트에 설치 (git 이 먼저라 pre-commit 블록도 설치됨)
new_install() {
  local d
  d="$(mktemp -d)"
  TMPS="$TMPS $d"
  git -C "$d" init -q
  git -C "$d" checkout -q -b main 2>/dev/null || true
  git -C "$d" config user.email "test@local"
  git -C "$d" config user.name "test"
  printf '# 사용자 프로젝트\n\n사용자 내용.\n' > "$d/CLAUDE.md"
  bash "$INSTALL" --yes "$@" "$d" >/dev/null 2>&1
  echo "$d"
}

install_in() { bash "$INSTALL" --yes "$1" >/dev/null 2>&1; }
update_in()  { bash "$UPDATE" --yes "$1" >/dev/null 2>&1; }

# JSON 파일을 jq 로 고침 (내용만 덮어써 권한 유지)
jq_edit() {  # jq_edit <file> <filter>
  local t
  t="$(mktemp)"
  jq "$2" "$1" > "$t" && cat "$t" > "$1"
  rm -f "$t"
}

jq_true() {  # jq_true <file> <filter>
  [ -f "$1" ] && [ "$(jq -r "$2" "$1" 2>/dev/null)" = "true" ]
}

json_eq() {  # json_eq <file> <json-string> — 키 순서 무관
  [ -f "$1" ] || return 1
  [ "$(jq -S -c . "$1" 2>/dev/null)" = "$(echo "$2" | jq -S -c .)" ]
}

cks() { { cksum < "$1"; } 2>/dev/null || echo none; }
same_cksum() { [ -f "$1" ] && [ "$(cksum < "$1")" = "$2" ]; }

mode_of() { ls -ld "$1" | cut -c1-10; }
is_exec() { [ -x "$1" ]; }

cmd_count() {  # cmd_count <file> <event> <command>
  jq --arg e "$2" --arg c "$3" '[(.hooks // {})[$e][]?.hooks[]? | select(.command == $c)] | length' "$1"
}
cmd_count_any() {  # cmd_count_any <file> <command>
  jq --arg c "$2" '[(.hooks // {})[][]?.hooks[]? | select(.command == $c)] | length' "$1"
}
has_once_in() { [ "$(cmd_count "$1" "$2" "$3")" = "1" ]; }
absent_any()  { [ "$(cmd_count_any "$1" "$2")" = "0" ]; }

# fragment 의 (이벤트, 명령) 마다 settings 에서 같은 횟수인지
kit_exact() {  # kit_exact <settings>
  local s="$1" e c want got
  for e in $(jq -r '.hooks | keys[]' "$FRAG"); do
    while IFS= read -r c; do
      [ -z "$c" ] && continue
      want=$(cmd_count "$FRAG" "$e" "$c")
      got=$(cmd_count "$s" "$e" "$c")
      [ "$want" = "$got" ] || return 1
    done <<EOF
$(jq -r --arg e "$e" '.hooks[$e][].hooks[].command' "$FRAG" | sort -u)
EOF
  done
}

add_user_hooks() {  # add_user_hooks <settings>
  jq_edit "$1" '
    (.hooks.PreToolUse[] | select(.matcher == "Bash") | .hooks) += [{"type":"command","command":"echo USER_BASH_HOOK"}]
    | .hooks.PreToolUse += [{"matcher":"Read","hooks":[{"type":"command","command":"echo USER_READ_HOOK"}]}]
    | .hooks.Stop += [{"hooks":[{"type":"command","command":"echo USER_STOP_HOOK"}]}]
  '
}
user_hooks_kept() {  # user_hooks_kept <settings>
  has_once_in "$1" PreToolUse "echo USER_BASH_HOOK" \
    && has_once_in "$1" PreToolUse "echo USER_READ_HOOK" \
    && has_once_in "$1" Stop "echo USER_STOP_HOOK"
}

# serena 를 켠 상태 — 개인·기기 설정에 기록 + 설치본 fragment 에 블록 (sdd extend 와 같은 함수로)
enable_serena() {  # enable_serena <dir>
  printf '{\n  "extensions": {\n    "serena": {\n      "scope": "local",\n      "installedAt": "2026-06-14T10:22:42Z"\n    }\n  }\n}\n' \
    > "$1/.claude/harness.local.json"
  SDD_ROOT="$1" bash -c '. "$1"; _extend_fragment_inject' _ "$EXTEND_LIB"
}
serena_blocks() { grep -c 'hk-extend:serena BEGIN' "$1" 2>/dev/null || true; }
# serena 블록(과 바로 앞 빈 줄)을 뺀 fragment
strip_serena() {  # strip_serena <fragment>
  awk '
    { buf[NR] = $0 }
    /hk-extend:serena BEGIN/ { s = NR }
    /hk-extend:serena END/   { e = NR }
    END {
      if (s == 0) { for (i = 1; i <= NR; i++) print buf[i]; exit }
      lo = s; if (s > 1 && buf[s-1] == "") lo = s - 1
      for (i = 1; i <= NR; i++) if (i < lo || i > e) print buf[i]
    }
  ' "$1"
}
fragment_is_kit() {  # fragment_is_kit <dir> — serena 블록을 뺀 나머지가 키트 원본과 같은지
  [ "$(strip_serena "$1/.harness-kit/CLAUDE.fragment.md")" = "$(cat "$CFRAG_SRC")" ]
}

# .git 을 뺀 모든 파일·디렉토리의 권한·cksum·경로
snapshot() {  # snapshot <dir>
  (cd "$1" && find . -path ./.git -prune -o -print | LC_ALL=C sort | while IFS= read -r f; do
    if [ -d "$f" ]; then
      printf 'dir %s\n' "$f"
    else
      printf '%s %s %s\n' "$(ls -ld "$f" | cut -c1-10)" "$(cksum < "$f" | awk '{print $1"-"$2}')" "$f"
    fi
  done)
}

all_kit_commands() {  # all_kit_commands <dir>
  local f
  for f in "$ROOT/sources/commands"/*.md; do
    [ -f "$1/.claude/commands/$(basename "$f")" ] || return 1
  done
}

precommit_blocks() { grep -c '^# harness-kit:start$' "$1/.git/hooks/pre-commit" 2>/dev/null || true; }
precommit_block_body() {  # 블록 안 줄
  awk '/^# harness-kit:start$/{f=1; next} /^# harness-kit:end$/{f=0} f' "$1/.git/hooks/pre-commit"
}

# 키트에서 뺀 파일 흉내 — 이전 명단에 있던 커맨드 + 키트 디렉토리의 낡은 파일 + 사용자 커맨드
plant_stale() {  # plant_stale <dir>
  jq_edit "$1/.harness-kit/installed.json" '.installedCommands += ["hk-retired-x"]'
  echo "# retired" > "$1/.claude/commands/hk-retired-x.md"
  echo "# user"    > "$1/.claude/commands/my-cmd.md"
  echo "echo old"  > "$1/.harness-kit/hooks/old-hook.sh"
  echo "# old"     > "$1/.harness-kit/bin/lib/old.sh"
  echo "# old"     > "$1/.harness-kit/agent/old.md"
}
stale_gone() {  # stale_gone <dir>
  [ ! -e "$1/.claude/commands/hk-retired-x.md" ] \
    && [ ! -e "$1/.harness-kit/hooks/old-hook.sh" ] \
    && [ ! -e "$1/.harness-kit/bin/lib/old.sh" ] \
    && [ ! -e "$1/.harness-kit/agent/old.md" ]
}

echo "═══════════════════════════════════════════"
echo " test-update-inplace (spec-31-04)"
echo "═══════════════════════════════════════════"

# ─────────────────────────────────────────────────────────
echo "▶ 1) 키트 hook 변경 전달 (①)"
F1="$(new_install)"
S1="$F1/.claude/settings.json"
# 옛 키트 흉내: Stop 에 post-commit-verify 없음 + notify 명령이 다름
jq_edit "$S1" '
  .hooks.Stop[0].hooks |= map(select(.command | endswith("/.harness-kit/hooks/post-commit-verify.sh") | not))
  | .hooks.Stop[0].hooks[0].command = ".harness-kit/hooks/notify-on-input-wait.sh --old"
'
update_in "$F1"
assert "1-1 키트 hook = fragment (각 이벤트·명령 정확히 같은 횟수)" kit_exact "$S1"
assert "1-2 옛 Stop 명령 없음"                                  absent_any "$S1" ".harness-kit/hooks/notify-on-input-wait.sh --old"

# ─────────────────────────────────────────────────────────
echo "▶ 2) 사용자 hook 보존 (②)"
F2="$(new_install)"
S2="$F2/.claude/settings.json"
add_user_hooks "$S2"
update_in "$F2"
assert "2-1 사용자 hook 3개 각 1번 (Stop·PreToolUse 그룹·키트 Bash 그룹 안)" user_hooks_kept "$S2"
assert "2-2 키트 hook = fragment"                                          kit_exact "$S2"

# ─────────────────────────────────────────────────────────
echo "▶ 3) 이미 옮겨진 설정 두 파일 보존 (③)"
F3="$(new_install)"
printf '{\n  "precheck": [\n    "npm test"\n  ],\n  "models": {\n    "director": "sonnet"\n  }\n}\n' > "$F3/.claude/harness.json"
printf '{\n  "uxMode": "text"\n}\n' > "$F3/.claude/harness.local.json"
P3="$(cks "$F3/.claude/harness.json")"
L3="$(cks "$F3/.claude/harness.local.json")"
update_in "$F3"
assert "3-1 .claude/harness.json 바이트 동일"       same_cksum "$F3/.claude/harness.json" "$P3"
assert "3-2 .claude/harness.local.json 바이트 동일" same_cksum "$F3/.claude/harness.local.json" "$L3"

# ─────────────────────────────────────────────────────────
echo "▶ 4) 0.22.0 형태 설치 → update → 설정 이전 (성공 기준 5)"
F4="$(new_install --prefix hk-)"
rm -f "$F4/.claude/harness.json" "$F4/.claude/harness.local.json"
jq_edit "$F4/.harness-kit/installed.json" '. + {kitVersion:"0.22.0", uxMode:"text", directorMode:true,
  precheck:["npm run lint","npm test"], extensions:{serena:{scope:"local", installedAt:"2026-06-14T10:22:42Z"}}}'
echo '{"backlogDir":"hk-backlog","specsDir":"hk-specs","gitignore":true,"models":{"director":"sonnet","worker":"sonnet","scout":"haiku"}}' \
  > "$F4/.harness-kit/harness.config.json"
jq_edit "$F4/.claude/state/current.json" '. + {kitVersion:"0.22.0", installedAt:"2026-10-21T00:00:00Z", phase:"phase-1"}'
SDD_ROOT="$F4" bash -c '. "$1"; _extend_fragment_inject' _ "$EXTEND_LIB"
update_in "$F4"
assert "4-1 프로젝트 파일 = prefix·precheck·models" \
  json_eq "$F4/.claude/harness.json" '{"backlogDir":"hk-backlog","specsDir":"hk-specs","precheck":["npm run lint","npm test"],"models":{"director":"sonnet","worker":"sonnet","scout":"haiku"}}'
assert "4-2 로컬 파일 = uxMode·directorMode·extensions" \
  json_eq "$F4/.claude/harness.local.json" '{"uxMode":"text","directorMode":true,"extensions":{"serena":{"scope":"local","installedAt":"2026-06-14T10:22:42Z"}}}'
assert "4-3 installed.json = 메타 4키" \
  jq_true "$F4/.harness-kit/installed.json" 'keys == ["installedAt","installedCommands","kitOrigin","kitVersion"]'
assert "4-4 state phase 유지·kitVersion 없음" \
  jq_true "$F4/.claude/state/current.json" '.phase == "phase-1" and (has("kitVersion") | not)'
assert "4-5 prefix 유지 — backlog/ 새로 안 생김" test ! -e "$F4/backlog"
assert "4-6 serena 블록 1개"                      test "$(serena_blocks "$F4/.harness-kit/CLAUDE.fragment.md")" = "1"

# ─────────────────────────────────────────────────────────
echo "▶ 5) 키트에서 뺀 파일 제거 (④)"
F5="$(new_install)"
plant_stale "$F5"
update_in "$F5"
assert "5-1 update — 뺀 커맨드·키트 디렉토리 낡은 파일 없음" stale_gone "$F5"
assert "5-2 update — 사용자 커맨드 my-cmd.md 보존"           test -f "$F5/.claude/commands/my-cmd.md"
assert "5-3 update — 현재 키트 커맨드 모두 있음"             all_kit_commands "$F5"
F5B="$(new_install)"
plant_stale "$F5B"
install_in "$F5B"
assert "5-4 install 재실행 — 뺀 커맨드·낡은 파일 없음"       stale_gone "$F5B"
assert "5-5 install 재실행 — 사용자 커맨드 보존"             test -f "$F5B/.claude/commands/my-cmd.md"
assert "5-6 install 재실행 — installedCommands = 현재 키트"  \
  test "$(jq -r '.installedCommands | sort | join(",")' "$F5B/.harness-kit/installed.json")" \
     = "$(ls "$ROOT/sources/commands" | sed -n 's/\.md$//p' | LC_ALL=C sort | paste -sd, -)"
F5C="$(new_install)"
jq_edit "$F5C/.harness-kit/installed.json" 'del(.installedCommands)'
echo "# legacy" > "$F5C/.claude/commands/hk-legacy-old.md"
echo "# user"   > "$F5C/.claude/commands/my-cmd.md"
install_in "$F5C"
assert "5-7 명단 없는 옛 설치 — 키트에 없는 hk-*.md 제거" test ! -e "$F5C/.claude/commands/hk-legacy-old.md"
assert "5-8 명단 없는 옛 설치 — 사용자 커맨드 보존"       test -f "$F5C/.claude/commands/my-cmd.md"

# ─────────────────────────────────────────────────────────
echo "▶ 6) serena 블록 재생성 (⑤)"
F6="$(new_install)"
enable_serena "$F6"
update_in "$F6"
assert "6-1 serena 블록 1개"                 test "$(serena_blocks "$F6/.harness-kit/CLAUDE.fragment.md")" = "1"
assert "6-2 블록을 뺀 나머지 = 키트 원본"     fragment_is_kit "$F6"
F6B="$(new_install)"
update_in "$F6B"
assert "6-3 기록 없음 — fragment = 키트 원본" cmp -s "$F6B/.harness-kit/CLAUDE.fragment.md" "$CFRAG_SRC"

# ─────────────────────────────────────────────────────────
echo "▶ 7) update 2회 연속 → 두 번째는 변경 0 (⑥)"
F7="$(new_install)"
add_user_hooks "$F7/.claude/settings.json"
enable_serena "$F7"
update_in "$F7"
SNAP1="$(snapshot "$F7")"
update_in "$F7"
SNAP2="$(snapshot "$F7")"
if [ "$SNAP1" = "$SNAP2" ]; then
  pass "7-1 두 번째 update 뒤 경로·권한·내용 동일"
else
  fail "7-1 두 번째 update 뒤 달라진 항목:"
  diff <(echo "$SNAP1") <(echo "$SNAP2") | sed -n '1,10p' | sed 's/^/      /'
fi

# ─────────────────────────────────────────────────────────
echo "▶ 8) 파일 권한 보존"
F8="$(new_install)"
chmod 644 "$F8/.claude/settings.json" "$F8/CLAUDE.md"
M8S="$(mode_of "$F8/.claude/settings.json")"
M8C="$(mode_of "$F8/CLAUDE.md")"
update_in "$F8"
assert "8-1 settings.json 권한 유지 ($M8S)" test "$(mode_of "$F8/.claude/settings.json")" = "$M8S"
assert "8-2 CLAUDE.md 권한 유지 ($M8C)"     test "$(mode_of "$F8/CLAUDE.md")" = "$M8C"
assert "8-3 pre-commit 실행 권한"           is_exec "$F8/.git/hooks/pre-commit"
install_in "$F8"
assert "8-4 install 재실행 — CLAUDE.md 권한 유지" test "$(mode_of "$F8/CLAUDE.md")" = "$M8C"
assert "8-5 CLAUDE.md 사용자 내용 보존"           grep -q '사용자 내용.' "$F8/CLAUDE.md"

# ─────────────────────────────────────────────────────────
echo "▶ 9) git pre-commit 블록 교체"
for how in update install; do
  F9="$(new_install)"
  printf '#!/usr/bin/env bash\necho USER_PRE_COMMIT\n# harness-kit:start\nbash scripts/harness/hooks/pre-commit.sh\n# harness-kit:end\n' \
    > "$F9/.git/hooks/pre-commit"
  chmod 755 "$F9/.git/hooks/pre-commit"
  if [ "$how" = update ]; then update_in "$F9"; else install_in "$F9"; fi
  assert "9 ($how) 블록 1개"                 test "$(precommit_blocks "$F9")" = "1"
  assert "9 ($how) 블록 안 = 현재 키트 내용" test "$(precommit_block_body "$F9")" = "$KIT_PRECOMMIT_LINE"
  assert "9 ($how) 블록 밖 사용자 줄 보존"   grep -q '^echo USER_PRE_COMMIT$' "$F9/.git/hooks/pre-commit"
  assert "9 ($how) 실행 권한 유지"           is_exec "$F9/.git/hooks/pre-commit"
done

# ─────────────────────────────────────────────────────────
echo "▶ 10) 복원 단계 없음"
F10="$(new_install)"
jq_edit "$F10/.claude/state/current.json" '. + {phase:"phase-3", _custom:{a:1}}'
ST10="$(cks "$F10/.claude/state/current.json")"
update_in "$F10"
assert "10-1 백업 디렉토리 0개" \
  test "$(find "$F10" -maxdepth 1 -name '.harness-*backup-*' | wc -l | tr -d ' ')" = "0"
assert "10-2 state 바이트 동일" same_cksum "$F10/.claude/state/current.json" "$ST10"

# ─────────────────────────────────────────────────────────
echo "▶ 11) install --dry-run — 기존 설치에서 아무것도 바꾸지 않음 (UTF-8 로캘)"
F11="$(new_install)"
plant_stale "$F11"
SNAP11="$(snapshot "$F11")"
OUT11="$(LC_CTYPE=en_US.UTF-8 bash "$INSTALL" --dry-run "$F11" 2>&1)"; RC11=$?
assert "11-1 종료 코드 0"                test "$RC11" = "0"
assert "11-2 파일 변경 0"                test "$(snapshot "$F11")" = "$SNAP11"
assert "11-3 지울 키트 디렉토리를 출력"  grep -q "\[dry-run\] rm -rf .*\.harness-kit/agent" <<<"$OUT11"

echo ""
echo "═══════════════════════════════════════════"
if [ "$FAIL" -eq 0 ]; then
  echo " ✅ ALL PASS ($TOTAL/$TOTAL)"
else
  echo " ❌ ${FAIL}/${TOTAL} FAILED"
fi
echo "═══════════════════════════════════════════"
[ "$FAIL" -eq 0 ]
