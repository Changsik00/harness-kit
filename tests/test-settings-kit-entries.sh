#!/usr/bin/env bash
set -uo pipefail

# test-settings-kit-entries.sh
# spec-31-03: settings.json 키트 항목 식별 — hook 은 명령으로, 뺀 권한은 은퇴 목록으로
#
#   키트 hook = 명령에 .harness-kit/hooks/ (옛 scripts/harness/hooks/) 가 들어 있거나,
#               현재 fragment 명령 또는 은퇴 목록 hook 명령과 정확히 같음
#   install: 키트 항목만 교체, 사용자 항목은 어느 이벤트·그룹에 있든 보존, 은퇴 권한 제거
#   uninstall: 키트 hook 만 제거
#
# 케이스 (spec 검증 계획 1~9):
#   1) 새 설치: hooks = fragment, permissions = fragment
#   2) 사용자 항목 보존 (Pattern B 포함) + 키트 명령은 정확히 fragment 만큼
#   3) 고친 키트 명령 ($CLAUDE_PROJECT_DIR 형태) → 교체
#   4) 옛 경로 키트 명령 → 제거 (키트가 안 쓰는 이벤트에 있어도)
#   5) 은퇴 권한 제거 + 사용자 권한 보존 + 지운 권한 출력
#   6) install 2회 → settings.json 바이트 동일
#   7) 파일 모드 보존
#   8) uninstall → 키트 hook 만 제거
#   9) git 이력 대조 — 과거 fragment 의 hook 명령 전부 식별, 과거에만 있던 권한 ⊆ 은퇴 목록

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
INSTALL="$ROOT/install.sh"
UNINSTALL="$ROOT/uninstall.sh"
FRAG="$ROOT/sources/claude-fragments/settings.json.fragment"
RETIRED="$ROOT/sources/claude-fragments/settings.retired.json"
LIB="$ROOT/sources/bin/lib/settings.sh"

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

make_fixture() {
  local d
  d="$(mktemp -d)"
  git -C "$d" init -q
  git -C "$d" checkout -q -b main 2>/dev/null || true
  git -C "$d" config user.email "test@local"
  git -C "$d" config user.name "test"
  TMPS="$TMPS $d"
  echo "$d"
}

install_in() { bash "$INSTALL" --yes "$1" >/dev/null 2>&1; }

# settings 를 jq 로 고침 (내용만 덮어써 모드 유지)
jq_edit() {  # jq_edit <file> <filter>
  local t
  t="$(mktemp)"
  jq "$2" "$1" > "$t" && cat "$t" > "$1"
  rm -f "$t"
}

# 이벤트 안에서 명령이 몇 번 나오는지
cmd_count() {  # cmd_count <file> <event> <command>
  jq --arg e "$2" --arg c "$3" '[(.hooks // {})[$e][]?.hooks[]? | select(.command == $c)] | length' "$1"
}

# 어느 이벤트든 명령이 몇 번 나오는지
cmd_count_any() {  # cmd_count_any <file> <command>
  jq --arg c "$2" '[(.hooks // {})[][]?.hooks[]? | select(.command == $c)] | length' "$1"
}

has_once_in() {  # has_once_in <file> <event> <command>
  [ "$(cmd_count "$1" "$2" "$3")" = "1" ]
}

absent_any() {  # absent_any <file> <command>
  [ "$(cmd_count_any "$1" "$2")" = "0" ]
}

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

# settings 에 키트 hook 이 하나도 없는지 (경로 규칙 + fragment 명령)
kit_none() {  # kit_none <settings>
  local s="$1" c
  while IFS= read -r c; do
    [ -z "$c" ] && continue
    case "$c" in *.harness-kit/hooks/*|*scripts/harness/hooks/*) return 1 ;; esac
    if jq -e --arg c "$c" '[.hooks[][].hooks[].command] | index($c) != null' "$FRAG" >/dev/null; then
      return 1
    fi
  done <<EOF
$(jq -r '(.hooks // {})[][]?.hooks[]?.command' "$s")
EOF
}

perm_has() {  # perm_has <file> <allow|ask|deny> <rule>
  jq -e --arg k "$2" --arg r "$3" '(.permissions[$k] // []) | index($r) != null' "$1" >/dev/null
}
perm_absent() { ! perm_has "$@"; }

mode_of() { stat -f %Lp "$1" 2>/dev/null || stat -c %a "$1"; }

# 사용자 항목 추가 (케이스 2·6·8 공용)
add_user_entries() {  # add_user_entries <settings>
  jq_edit "$1" '
    (.hooks.PreToolUse[] | select(.matcher == "Bash") | .hooks) += [{"type":"command","command":"echo USER_BASH_HOOK"}]
    | .hooks.PreToolUse += [{"matcher":"Read","hooks":[{"type":"command","command":"echo USER_READ_HOOK"}]}]
    | .hooks.Stop += [{"hooks":[{"type":"command","command":"echo USER_STOP_HOOK"}]}]
    | .hooks.PostToolUse = [{"matcher":"Edit","hooks":[{"type":"command","command":"echo USER_POST_HOOK"}]}]
    | .env = {"FOO":"bar"}
    | .model = "opus"
  '
}

user_entries_kept() {  # user_entries_kept <settings>
  has_once_in "$1" PreToolUse "echo USER_BASH_HOOK" \
    && has_once_in "$1" PreToolUse "echo USER_READ_HOOK" \
    && has_once_in "$1" Stop "echo USER_STOP_HOOK" \
    && has_once_in "$1" PostToolUse "echo USER_POST_HOOK" \
    && [ "$(jq -r '.env.FOO' "$1")" = "bar" ] \
    && [ "$(jq -r '.model' "$1")" = "opus" ]
}

echo "═══════════════════════════════════════════"
echo " test-settings-kit-entries (spec-31-03)"
echo "═══════════════════════════════════════════"

# ── 1) 새 설치 ─────────────────────────────────────────────
echo "▶ 1) 새 설치"
F1=$(make_fixture); install_in "$F1"
S1="$F1/.claude/settings.json"
assert "1-1 hooks = fragment" \
  sh -c "[ \"\$(jq -S -c '.hooks' '$S1')\" = \"\$(jq -S -c '.hooks' '$FRAG')\" ]"
assert "1-2 permissions = fragment (집합)" \
  sh -c "[ \"\$(jq -S -c '.permissions | map_values(sort)' '$S1')\" = \"\$(jq -S -c '.permissions | map_values(sort)' '$FRAG')\" ]"

# ── 2) 사용자 항목 보존 ────────────────────────────────────
echo "▶ 2) 사용자 항목 보존 (Pattern B 포함)"
F2=$(make_fixture); install_in "$F2"
S2="$F2/.claude/settings.json"
add_user_entries "$S2"
install_in "$F2"
assert "2-1 사용자 hook 4개(키트 Bash 그룹 안 포함)·env·model 보존" user_entries_kept "$S2"
assert "2-2 키트 명령은 fragment 와 같은 횟수"              kit_exact "$S2"

# ── 3) 고친 키트 명령 ──────────────────────────────────────
echo "▶ 3) 고친 키트 명령 → 교체"
F3=$(make_fixture); install_in "$F3"
S3="$F3/.claude/settings.json"
MOD_CMD='"$CLAUDE_PROJECT_DIR"/.harness-kit/hooks/post-commit-verify.sh --x'
t3="$(mktemp)"; TMPS="$TMPS $t3"
jq --arg m "$MOD_CMD" '(.hooks.Stop[].hooks[] | select(.command == ".harness-kit/hooks/post-commit-verify.sh") | .command) = $m' "$S3" > "$t3" && cat "$t3" > "$S3"
install_in "$F3"
assert "3-1 고친 명령 없음"                  absent_any "$S3" "$MOD_CMD"
assert "3-2 fragment 명령 Stop 에 1번"        has_once_in "$S3" Stop ".harness-kit/hooks/post-commit-verify.sh"

# ── 4) 옛 경로 ─────────────────────────────────────────────
echo "▶ 4) 옛 경로 키트 명령 → 제거"
F4=$(make_fixture); install_in "$F4"
S4="$F4/.claude/settings.json"
jq_edit "$S4" '
  .hooks.PreToolUse += [{"matcher":"Bash","hooks":[{"type":"command","command":"scripts/harness/hooks/check-branch.sh"}]}]
  | .hooks.SessionStart += [{"hooks":[{"type":"command","command":"scripts/harness/bin/sdd status --brief 2>/dev/null || true"}]}]
  | .hooks.UserPromptSubmit = [{"hooks":[{"type":"command","command":"scripts/harness/hooks/check-plan-accept.sh"},{"type":"command","command":"echo USER_PROMPT_HOOK"}]}]
'
install_in "$F4"
assert "4-1 scripts/harness/hooks/check-branch.sh 없음"        absent_any "$S4" "scripts/harness/hooks/check-branch.sh"
assert "4-2 옛 sdd status 명령 없음 (은퇴 목록)"                absent_any "$S4" "scripts/harness/bin/sdd status --brief 2>/dev/null || true"
assert "4-3 키트 안 쓰는 이벤트의 옛 키트 명령도 없음"          absent_any "$S4" "scripts/harness/hooks/check-plan-accept.sh"
assert "4-4 같은 그룹의 사용자 hook 은 남음"                    has_once_in "$S4" UserPromptSubmit "echo USER_PROMPT_HOOK"

# ── 5) 은퇴 권한 ───────────────────────────────────────────
echo "▶ 5) 은퇴 권한 제거"
F5=$(make_fixture); install_in "$F5"
S5="$F5/.claude/settings.json"
jq_edit "$S5" '
  .permissions.deny += ["Edit(~/**)", "Bash(git reset --hard:*)"]
  | .permissions.allow += ["Bash(zsh:*)", "Bash(make:*)"]
'
OUT5="$(bash "$INSTALL" --yes "$F5" 2>&1)"
assert "5-1 deny Edit(~/**) 없음"                 perm_absent "$S5" deny "Edit(~/**)"
assert "5-2 deny Bash(git reset --hard:*) 없음"   perm_absent "$S5" deny "Bash(git reset --hard:*)"
assert "5-3 allow Bash(zsh:*) 없음"               perm_absent "$S5" allow "Bash(zsh:*)"
assert "5-4 사용자 allow Bash(make:*) 남음"        perm_has "$S5" allow "Bash(make:*)"
assert "5-5 키트 deny Bash(sudo:*) 남음"           perm_has "$S5" deny "Bash(sudo:*)"
assert "5-6 install 출력에 지운 권한 표시"          sh -c "printf '%s' \"\$1\" | grep -qF 'Edit(~/**)'" _ "$OUT5"

# ── 6) 멱등 ────────────────────────────────────────────────
echo "▶ 6) install 2회 → 바이트 동일"
F6=$(make_fixture); install_in "$F6"
S6="$F6/.claude/settings.json"
add_user_entries "$S6"
install_in "$F6"
C6a="$(cksum < "$S6")"
install_in "$F6"
assert "6-1 두 번째 install 뒤 settings.json 불변" sh -c "[ \"\$(cksum < '$S6')\" = '$C6a' ]"

# ── 7) 파일 모드 ───────────────────────────────────────────
echo "▶ 7) 파일 모드 보존"
F7=$(make_fixture); install_in "$F7"
S7="$F7/.claude/settings.json"
chmod 644 "$S7"
add_user_entries "$S7"
install_in "$F7"
assert "7-1 install 뒤 644 유지" sh -c "[ \"\$(stat -f %Lp '$S7' 2>/dev/null || stat -c %a '$S7')\" = 644 ]"

# ── 8) uninstall ───────────────────────────────────────────
echo "▶ 8) uninstall → 키트 hook 만 제거"
F8=$(make_fixture); install_in "$F8"
S8="$F8/.claude/settings.json"
add_user_entries "$S8"
install_in "$F8"
P8="$(jq -S -c '.permissions' "$S8")"
bash "$UNINSTALL" --yes "$F8" >/dev/null 2>&1
assert "8-1 키트 hook 0개"                          kit_none "$S8"
assert "8-2 사용자 hook·env·model 남음"              user_entries_kept "$S8"
assert "8-3 permissions 불변"                       sh -c "[ \"\$(jq -S -c '.permissions' '$S8')\" = '$P8' ]"
F8b=$(make_fixture); install_in "$F8b"
bash "$UNINSTALL" --yes "$F8b" >/dev/null 2>&1
assert "8-4 사용자 hook 없으면 .hooks 키 없음"        jq -e 'has("hooks") | not' "$F8b/.claude/settings.json"

# ── 9) git 이력 대조 ───────────────────────────────────────
echo "▶ 9) 식별·은퇴 목록 대조 (현재 fragment + git 이력)"
FRAG_REL="sources/claude-fragments/settings.json.fragment"
W9="$(mktemp -d)"; TMPS="$TMPS $W9"
perm_lines() { jq -r '(.permissions // {}) | to_entries[] | .key as $k | .value[] | "\($k)\t\(.)"' "$1" 2>/dev/null; }
hook_cmds()  { jq -r '(.hooks // {}) | .. | objects | select(has("command")) | .command' "$1" 2>/dev/null; }

hook_cmds "$FRAG" > "$W9/cmds"
: > "$W9/perms"
HIST=""
if [ "$(git -C "$ROOT" rev-parse --is-shallow-repository 2>/dev/null)" = "false" ]; then
  HIST="$(git -C "$ROOT" log --format=%h -- "$FRAG_REL" 2>/dev/null)"
fi
for h in $HIST; do
  git -C "$ROOT" show "${h}:$FRAG_REL" > "$W9/f.json" 2>/dev/null || continue
  hook_cmds "$W9/f.json" >> "$W9/cmds"
  perm_lines "$W9/f.json" >> "$W9/perms"
done
[ -z "$HIST" ] && echo "  ⏭ git 이력 없음 — 현재 fragment 만 대조, 9-2 건너뜀"

# 9-1: 모든 hook 명령을 키트가 안 쓰는 이벤트 한 그룹에 넣고 strip → 0개
jq -R -s 'split("\n") | map(select(length > 0)) | unique
          | {hooks: {UserPromptSubmit: [{hooks: map({type: "command", command: .})}]}}' \
   "$W9/cmds" > "$W9/all.json"
N91="$(sort -u "$W9/cmds" | grep -c .)"
ok91=0
if [ -f "$LIB" ] \
   && ( . "$LIB" && hk_settings_strip "$W9/all.json" "$FRAG" "$RETIRED" ) >/dev/null 2>&1 \
   && [ "$(jq '[(.hooks // {})[][]?.hooks[]?] | length' "$W9/all.json" 2>/dev/null)" = "0" ]; then
  ok91=1
fi
[ "$ok91" -eq 1 ] && pass "9-1 fragment hook 명령 ${N91}종 전부 키트로 식별" \
                  || fail "9-1 fragment hook 명령 ${N91}종 전부 키트로 식별"

perm_lines "$FRAG" | sort -u > "$W9/perms.cur"
if [ -f "$RETIRED" ]; then perm_lines "$RETIRED" | sort -u > "$W9/perms.ret"; else : > "$W9/perms.ret"; fi

# 9-2: 과거에만 있던 권한 ⊆ 은퇴 목록
if [ -n "$HIST" ]; then
  sort -u "$W9/perms" | comm -13 "$W9/perms.cur" - > "$W9/perms.gone"
  missing="$(comm -23 "$W9/perms.gone" "$W9/perms.ret")"
  if [ -f "$RETIRED" ] && [ -z "$missing" ]; then
    pass "9-2 과거에만 있던 권한 $(grep -c . "$W9/perms.gone")개 ⊆ 은퇴 목록"
  else
    fail "9-2 은퇴 목록 누락 $(echo "$missing" | grep -c .)개: $(echo "$missing" | head -3 | tr '\t\n' ' ;')"
  fi
fi

# 9-3: 은퇴 목록과 현재 fragment 는 겹치지 않음
if [ -f "$RETIRED" ] && [ -z "$(comm -12 "$W9/perms.cur" "$W9/perms.ret")" ]; then
  pass "9-3 은퇴 권한 ∩ 현재 fragment = ∅"
else
  fail "9-3 은퇴 권한 ∩ 현재 fragment = ∅ (은퇴 목록 파일 필요)"
fi

echo ""
echo "결과: $((TOTAL - FAIL))/$TOTAL 통과"
[ "$FAIL" -eq 0 ]
