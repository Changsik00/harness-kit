#!/usr/bin/env bash
# test-hook-live-input.sh — hook 이 실제 Claude Code 방식으로 동작하는지 (spec-x-hook-input-delivery, RCA-002)
#
# 설치한 fixture 의 .claude/settings.json 에 등록된 명령을 그대로, stdin JSON 으로 실행한다.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
source "$SCRIPT_DIR/lib/fixture.sh"
source "$SCRIPT_DIR/lib/hook-input.sh"

# 바깥 환경의 hook 모드가 결과를 바꾸지 않게 한다
for _v in $(env | cut -d= -f1 | grep '^HARNESS_'); do unset "$_v"; done

CLEAN=()
cleanup() { local d; for d in "${CLEAN[@]:-}"; do [ -n "$d" ] && [ -d "$d" ] && rm -rf "$d"; done; }
trap cleanup EXIT

PASS=0; FAIL=0
ok()   { echo "  ✅ PASS: $*"; PASS=$((PASS + 1)); }
fail() { echo "  ❌ FAIL: $*"; FAIL=$((FAIL + 1)); }

state() { local f="$1/.claude/state/current.json" t; t="$(mktemp)"; jq "$2" "$f" > "$t" && cat "$t" > "$f"; rm -f "$t"; }

# 기대: block | warn:<보여야 할 글자> | silent
expect() {
  local label="$1" want="$2" got
  if [ -n "$HK_BROKEN" ]; then fail "$label — 실행 실패:$HK_BROKEN"; return; fi
  if [ "$HK_COUNT" -eq 0 ]; then fail "$label — 실행된 hook 0개"; return; fi
  if [ "$HK_BLOCKED" -eq 1 ]; then got="block"; elif [ -n "$HK_SEEN" ]; then got="warn"; else got="silent"; fi
  case "$want" in
    warn:*)
      if [ "$got" = "warn" ] && printf '%s' "$HK_SEEN" | grep -qF -- "${want#warn:}"; then ok "$label → 경고"
      else fail "$label — 기대 $want, 실제 $got: $(printf '%s' "$HK_SEEN" | head -2 | tr '\n' ' ')"; fi ;;
    *)
      if [ "$got" = "$want" ]; then ok "$label → $got"
      else fail "$label — 기대 $want, 실제 $got: $(printf '%s' "$HK_SEEN" | head -2 | tr '\n' ' ')"; fi ;;
  esac
}
bash_in() { run_registered "$1" Bash command "$2" "${3:-$1}"; }

echo "═══════════════════════════════════════════════════════"
echo " test-hook-live-input (spec-x-hook-input-delivery)"
echo "═══════════════════════════════════════════════════════"

F="$(make_fixture)"; CLEAN+=("$F")
git -C "$F" checkout -q -B feature-x
state "$F" '.lastTestPass = (now | todate)'

echo "▶ 1. 비가역 명령: 입력이 전달되고, 모드별로 막거나 알린다"
state "$F" '.mode = "auto"'
bash_in "$F" "git reset --hard HEAD~1";  expect "1-1 auto + reset --hard" block
bash_in "$F" "git status";               expect "1-2 auto + git status" silent
state "$F" '.mode = "governed"'
bash_in "$F" "git reset --hard HEAD~1";  expect "1-3 governed + reset --hard" "warn:비가역"

echo "▶ 9. Plan Accept 전 편집 안내가 모델에 보인다"
state "$F" '.spec = "spec-x-demo" | .planAccepted = false'
run_registered "$F" Edit file_path "$F/src/app.ts";   expect "9-1 절대경로 production 파일" "warn:Plan Accept"
run_registered "$F" Write file_path "$F/docs/a.md";   expect "9-2 문서" silent
run_registered "$F" Write file_path "/elsewhere/scratch.py"; expect "9-3 프로젝트 밖 파일" silent
state "$F" '.planAccepted = true'
mkdir -p "$F/specs/spec-x-demo"
printf '#### [MODIFY] `src/app.ts`\n' > "$F/specs/spec-x-demo/spec.md"
run_registered "$F" Edit file_path "$F/lib/other.ts"; expect "9-4 spec 범위 밖 파일" "warn:범위 밖"
run_registered "$F" Write file_path "/elsewhere/scratch.py"; expect "9-5 프로젝트 밖 파일 (scope)" silent
state "$F" '.spec = null | .planAccepted = false'

echo "▶ 10. 입력이 없거나 이상해도 멈추지 않는다"
H="$F/.harness-kit/hooks/check-branch.sh"
# 5초 안에 끝나야 한다 (stdin 을 기다리면 안 되는 경우)
within() { ( "$@" ) & local p=$! i=0; while kill -0 "$p" 2>/dev/null; do i=$((i + 1)); [ "$i" -gt 50 ] && { kill "$p" 2>/dev/null; return 99; }; sleep 0.1; done; wait "$p"; }
c_empty()  { cd "$F" && bash "$H" </dev/null >/dev/null 2>&1; }
c_broken() { cd "$F" && printf '{oops' | bash "$H" >/dev/null 2>&1; }
within c_empty  && ok "10-1 stdin 비어 있음 → exit 0" || fail "10-1 stdin 비어 있음 (rc=$?)"
within c_broken && ok "10-2 깨진 JSON → exit 0"       || fail "10-2 깨진 JSON (rc=$?)"
# git hook 모드는 stdin 을 읽지 않는다: 남긴 입력이 그대로 있어야 한다
left="$(cd "$F" && printf 'KEEP\n' | { HARNESS_GIT_HOOK_MODE=1 bash "$F/.harness-kit/hooks/check-secrets.sh" >/dev/null 2>&1; cat; })"
[ "$left" = "KEEP" ] && ok "10-3 git hook 모드는 stdin 을 건드리지 않음" || fail "10-3 git hook 모드가 stdin 을 읽음"
# git hook 모드의 경고는 JSON 이 아니라 사람이 읽는 글이어야 한다
echo 'echo 1' > "$F/impl.sh"; git -C "$F" add impl.sh
out="$(git -C "$F" commit -q -m "test: precommit output" 2>&1)"
printf '%s' "$out" | grep -q hookSpecificOutput && fail "10-4 git commit 출력에 JSON 이 섞임" || ok "10-4 git commit 출력에 JSON 없음"

echo ""
echo "  결과: PASS=$PASS  FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
