#!/usr/bin/env bash
# test-hook-before-run.sh — RCA-006 의 막는 장치
# 불변식: 커밋 내용이나 기록을 보는 검사는 명령을 어떻게 이어 써도 커밋되는 순간의 상태로 판정한다.
#
# Claude Code 의 PreToolUse hook 은 명령이 실행되기 **전**에 돈다. `git add … && git commit` 이 한 명령이면
# 그때는 스테이징이 비어 있다. 그래서 여기서는 hook 을 먼저 돌리고 이어서 명령을 실제로 실행한다.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
source "$SCRIPT_DIR/lib/hook-input.sh"
for _v in $(env | cut -d= -f1 | grep '^HARNESS_'); do unset "$_v"; done

CLEAN=()
trap 'for d in "${CLEAN[@]:-}"; do [ -n "$d" ] && [ -d "$d" ] && rm -rf "$d"; done' EXIT

PASS=0; FAIL=0
ok()   { echo "  ✅ PASS: $*"; PASS=$((PASS + 1)); }
fail() { echo "  ❌ FAIL: $*"; FAIL=$((FAIL + 1)); }
is()   { if [ "$2" = "$3" ]; then ok "$1"; else fail "$1 — 기대 $2, 실제 $3"; fi; }
state() { local f="$1/.claude/state/current.json" t; t="$(mktemp)"; jq "$2" "$f" > "$t" && cat "$t" > "$f"; rm -f "$t"; }
# 저장소를 먼저 만들고 설치해야 git pre-commit 이 들어간다 (lib/fixture.sh 는 순서가 반대)
repo() {
  local d; d="$(mktemp -d)"
  git -C "$d" init -q; git -C "$d" config user.email t@example.com; git -C "$d" config user.name t
  git -C "$d" commit -q --allow-empty -m init; git -C "$d" checkout -q -b "$1"
  bash "$ROOT/install.sh" --yes "$d" >/dev/null 2>&1
  state "$d" '.lastTestPass = (now | todate)'
  echo "$d"
}
big()  { seq 1 "${2:-900}" > "$F/$1"; }

# Claude 가 명령 하나를 실행하는 순서 그대로: 등록된 hook → (막히지 않으면) 명령 → SAW 는 Claude 에게 보이는 글 전부
claude_runs() {
  run_registered "$F" Bash command "$1"
  SAW="$HK_SEEN"; RC=2
  [ "$HK_BLOCKED" = 0 ] || return 0
  SAW="$SAW
$(cd "$F" && bash -c "$1" 2>&1)"; RC=$?
}
sizes() { printf '%s\n' "$SAW" | grep -c '커밋 변경량이'; }

F="$(repo feature-x)"; CLEAN+=("$F")
[ -f "$F/.git/hooks/pre-commit" ] && ok "0. 전제: git pre-commit 이 설치됨" || fail "0. git pre-commit 이 없음"

echo "▶ 1. 큰 커밋은 명령을 어떻게 이어 써도 한 번 경고"
big a.txt; claude_runs 'git add a.txt && git commit -q -m "test: a"'
is "1-1 git add && git commit" 1 "$(sizes)"
printf '%s' "$SAW" | grep -q '900줄' && ok "1-2 실제 줄 수" || fail "1-2 줄 수: $(printf '%s' "$SAW" | grep 변경량)"
is "1-3 경고만 하고 커밋은 됨" "test: a" "$(git -C "$F" log -1 --format=%s)"
big b.txt; git -C "$F" add b.txt; claude_runs 'git commit -q -m "test: b"'
is "1-4 미리 스테이징한 커밋" 1 "$(sizes)"
seq 2000 2900 > "$F/a.txt"; claude_runs 'git commit -q -am "test: c"'
is "1-5 git commit -am" 1 "$(sizes)"
echo x > "$F/small.txt"; claude_runs 'git add small.txt && git commit -q -m "test: d"'
is "1-6 작은 커밋은 조용함" 0 "$(sizes)"
big e.txt; claude_runs 'git add e.txt && git status --short'
is "1-7 커밋이 아니면 조용함" 0 "$(sizes)"
git -C "$F" commit -q -m "test: e" >/dev/null 2>&1

echo "▶ 2. 설정"
big f.txt; claude_runs 'git add f.txt && HARNESS_DIFF_MAX_LINES=1000 git commit -q -m "test: f"'
is "2-1 임계치 조정" 0 "$(sizes)"
big g.txt; claude_runs 'git add g.txt && HARNESS_HOOK_MODE_DIFF_SIZE=off git commit -q -m "test: g"'
is "2-2 off" 0 "$(sizes)"
big h.txt; claude_runs 'git add h.txt && HARNESS_HOOK_MODE_DIFF_SIZE=block git commit -q -m "test: h"'
is "2-3 block 이면 알리고" 1 "$(sizes)"
is "2-4 커밋되지 않음" "test: g" "$(git -C "$F" log -1 --format=%s)"
git -C "$F" commit -q -m "test: h" >/dev/null 2>&1

echo "▶ 3. 나눌 수 없는 커밋은 경고하지 않음"
git -C "$F" checkout -q -b side; big side.txt 2000; echo side > "$F/small.txt"
git -C "$F" add -A; git -C "$F" commit -q -m "test: side" >/dev/null 2>&1
git -C "$F" checkout -q feature-x; echo main > "$F/small.txt"; git -C "$F" commit -q -am "test: main" >/dev/null 2>&1
git -C "$F" merge -q side >/dev/null 2>&1; echo both > "$F/small.txt"
[ -f "$F/.git/MERGE_HEAD" ] && ok "3-0 전제: 충돌을 해결하는 병합" || fail "3-0 병합 충돌을 만들지 못함"
claude_runs 'git add small.txt && git commit -q --no-edit'
is "3-1 병합 커밋" 0 "$(sizes)"

echo "▶ 4. 테스트 기록도 커밋되는 순간의 것으로"
stale() { state "$F" '.lastTestPass = "2020-01-01T00:00:00Z"'; }
recs()  { run_registered "$F" Bash command "$1"; printf '%s\n' "$HK_SEEN" | grep -c '테스트 통과 기록'; }
C='git commit -q -m "fix(app): a" -m "원인: 설명"'; S='bash .harness-kit/bin/sdd'
stale
is "4-1 기록하고 이어서 커밋"          0 "$(recs "$S test passed && $C")"
is "4-2 테스트를 돌리고 이어서 커밋"   0 "$(recs "$S run-test bash tests/a.sh && git add -A && $C")"
is "4-3 출력을 줄여도"                 0 "$(recs "$S run-test bash tests/a.sh 2>&1 | tail -3 && $C")"
is "4-4 줄바꿈으로 이어도 기록은 됨"   0 "$(recs "$S test passed
$C")"
is "4-5 기록 없이 커밋"                1 "$(recs "git add -A && $C")"
is "4-6 커밋 뒤에 기록"                1 "$(recs "$C && $S test passed")"
is "4-7 테스트가 실패해도 커밋하는 명령" 1 "$(recs "$S run-test bash tests/a.sh; $C")"
state "$F" '.lastTestPass = null'
is "4-8 기록이 아예 없을 때도"         0 "$(recs "$S test passed && $C")"

echo "▶ 7. 시크릿 검사: 지운 시크릿 때문에 다시 막지 않고, 남은 시크릿은 어느 길로도 막는다"
state "$F" '.lastTestPass = (now | todate)'
K=pass; K="${K}word"; V="hunter2-Zq9"   # 지어낸 값. 이 파일이 걸리지 않게 나눠 적는다
head_is() { git -C "$F" log -1 --format=%s; }
claude_runs 'git commit -q --allow-empty -m "test: base"'
echo "$K=$V" > "$F/s.conf"; claude_runs 'git add s.conf && git commit -q -m "test: leak"'
is "7-1 시크릿은 한 명령으로 커밋해도 막음" "test: base" "$(head_is)"
echo "$K=\$FROM_ENV" > "$F/s.conf"; claude_runs 'git add s.conf && git commit -q -m "test: fixed"'
is "7-2 고친 뒤 같은 방식으로 커밋하면 됨" "test: fixed" "$(head_is)"
echo "$K=$V" > "$F/s.conf"; git -C "$F" add s.conf; echo x > "$F/o.txt"
claude_runs 'git commit -q -m "test: leak"';                                is "7-3 스테이징된 시크릿" "test: fixed" "$(head_is)"
claude_runs 'git add o.txt && git commit -q --no-verify -m "test: leak"';    is "7-4 --no-verify 로 건너뛰면 Claude hook 이 막음" "test: fixed" "$(head_is)"
claude_runs 'git add o.txt && git commit -qnm "test: leak"';                 is "7-5 -n 으로 건너뛰어도" "test: fixed" "$(head_is)"
mv "$F/.git/hooks/pre-commit" "$F/.git/hooks/off"
claude_runs 'git add o.txt && git commit -q -m "test: leak"';                is "7-6 git pre-commit 이 없으면 Claude hook 이 막음" "test: fixed" "$(head_is)"
mv "$F/.git/hooks/off" "$F/.git/hooks/pre-commit"
claude_runs 'git rm -q --cached -f s.conf && git add o.txt && git commit -q -m "test: unstaged" | tail -n 3'
is "7-7 시크릿을 스테이징에서 빼고 이어서 커밋" "test: unstaged" "$(head_is)"

echo "▶ 5. 옛 등록이 남아 있어도 두 번 나오지 않는다"
O="$(repo feature-y)"; CLEAN+=("$O"); t="$(mktemp)"
jq '.hooks.PreToolUse += [{"matcher":"Bash","hooks":[
      {"type":"command","command":"\"$CLAUDE_PROJECT_DIR\"/.harness-kit/hooks/check-diff-size.sh"},
      {"type":"command","command":"echo MY_OWN_HOOK"}]}]' "$O/.claude/settings.json" > "$t" && cat "$t" > "$O/.claude/settings.json"; rm -f "$t"
F_SAVE="$F"; F="$O"
big a.txt; git -C "$F" add a.txt; claude_runs 'git commit -q -m "test: a"'
is "5-1 update 전에 시작한 세션" 1 "$(sizes)"
F="$F_SAVE"
bash "$ROOT/update.sh" --yes "$O" >/dev/null 2>&1
cmds="$(jq -r '.hooks[][].hooks[].command' "$O/.claude/settings.json")"
is "5-2 update 하면 옛 등록이 사라짐" 0 "$(printf '%s\n' "$cmds" | grep -c 'check-diff-size')"
is "5-3 사용자 hook 은 남음" 1 "$(printf '%s\n' "$cmds" | grep -c 'MY_OWN_HOOK')"

echo "▶ 6. 새 hook 이 같은 실수를 하지 않게 하는 정적 검사"
# 스테이징을 읽는 hook 은 git pre-commit 에서 돌아야 한다. 명령 실행 전에 도는 쪽(PreToolUse Bash)에도 등록하려면
# 이어 쓴 명령을 어떻게 판정하는지 정하고 테스트한 뒤 아래 목록에 넣는다.
#   check-commit-msg: 메시지가 필요해 pre-commit 에서 돌 수 없다. 명령에 적힌 파일을 함께 본다 (test-rca-flow 11-23~28)
#   check-secrets:    명령이 스테이징을 바꾸면 pre-commit 에 맡긴다 (위 7)
early_ok=" check-commit-msg.sh check-secrets.sh "
early="$(jq -r '.hooks.PreToolUse[] | select(.matcher | test("Bash")) | .hooks[].command' "$ROOT/sources/claude-fragments/settings.json.fragment")"
unsure=""
bad=""; n=0
for f in "$ROOT"/sources/hooks/check-*.sh; do
  b="$(basename "$f")"
  grep -vE '^[[:space:]]*#' "$f" | grep -qE -- '--cached|--staged' || continue
  n=$((n + 1))
  case "$early" in *"$b"*) case "$early_ok" in *" $b "*) ;; *) unsure="$unsure $b" ;; esac ;; esac
  [ "$b" = check-commit-msg.sh ] && continue
  grep -vE '^[[:space:]]*#' "$ROOT/sources/hooks/pre-commit.sh" | grep -q "$b" || bad="$bad $b"
done
[ "$n" -ge 5 ] && ok "6-0 전제: 스테이징을 읽는 hook ${n}개를 찾음" || fail "6-0 ${n}개만 찾음 — 검사가 헛돎"
is "6-1 스테이징을 읽는데 pre-commit 에 없는 hook" "" "$bad"
is "6-1b 명령 실행 전에 스테이징을 읽는데 판정 방법을 정하지 않은 hook" "" "$unsure"

# hook 하나만 끄는 설정이 모든 hook 에서 들어야 한다 (sdd hooks 가 안내하는 방법)
loud=""; n=0
git -C "$F" checkout -q -B main; big off.txt; git -C "$F" add off.txt; state "$F" '.lastTestPass = null'
for f in "$ROOT"/sources/hooks/check-*.sh; do
  name="$(sed -n 's/^hook_resolve_mode "\([A-Z_]*\)".*/\1/p' "$f" | head -1)"; [ -n "$name" ] || continue
  n=$((n + 1))
  for git_mode in 0 1; do
    out="$(cd "$F" && hook_json command 'git commit -m "update stuff"' | env "HARNESS_HOOK_MODE_$name=off" HARNESS_GIT_HOOK_MODE=$git_mode bash "$f" 2>&1)" \
      && [ -z "$out" ] || loud="$loud $name"
  done
done
[ "$n" -ge 8 ] && ok "6-2 전제: 모드를 가진 hook ${n}개" || fail "6-2 ${n}개만 찾음"
is "6-3 껐는데 말하거나 막는 hook" "" "$loud"

echo ""
echo "  결과: PASS=$PASS  FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
