#!/usr/bin/env bash
set -uo pipefail

# test-stop-rules.sh
# spec-24-03: 정지규칙 엔진
#   ② check-irreversible.sh — 비가역/파괴 명령 감지 (PreToolUse Bash, 경고 모드)
#   ③ post-commit-verify.sh — 반복 실패 카운터 (Task 2 에서 추가)

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
HOOK="$ROOT/sources/hooks/check-irreversible.sh"

# ③ 테스트용 fixture (post-commit-verify 를 설치된 환경에서 검증)
source "$SCRIPT_DIR/lib/fixture.sh"
source "$SCRIPT_DIR/lib/hook-input.sh"
FIXTURES_TO_CLEAN=()
trap 'for d in "${FIXTURES_TO_CLEAN[@]:-}"; do [ -n "$d" ] && [ -d "$d" ] && rm -rf "$d"; done' EXIT

PASS=0; FAIL=0
ok()   { echo "  ✅ PASS: $*"; PASS=$(( PASS + 1 )); }
fail() { echo "  ❌ FAIL: $*"; FAIL=$(( FAIL + 1 )); }

# fixture state/precheck 헬퍼
_set_mode()    { local t; t=$(mktemp); jq --arg v "$2" '.mode=$v' "$1/.claude/state/current.json" > "$t" && mv "$t" "$1/.claude/state/current.json"; }
_set_count()   { local t; t=$(mktemp); jq --argjson v "$2" '.autoFailCount=$v' "$1/.claude/state/current.json" > "$t" && mv "$t" "$1/.claude/state/current.json"; }
_get_count()   { jq -r '.autoFailCount // 0' "$1/.claude/state/current.json"; }
# precheck 는 프로젝트 설정 .claude/harness.json (spec-31-02)
_set_precheck(){ local t f="$1/.claude/harness.json"; t=$(mktemp); [ -f "$f" ] || echo '{}' > "$f"; jq --arg c "$2" '.precheck=[$c]' "$f" > "$t" && mv "$t" "$f"; }
_commit_count(){ git -C "$1" log --oneline | wc -l | tr -d ' '; }
_fresh_commit(){ echo "x$RANDOM" > "$1/f.txt"; git -C "$1" add f.txt; git -C "$1" commit -q -m "feat: change"; }
_run_verify()  { ( cd "$1" && bash "$1/.harness-kit/hooks/post-commit-verify.sh" 2>&1 ); }

echo "═══════════════════════════════════════════════════════"
echo " test-stop-rules (spec-24-03)"
echo "═══════════════════════════════════════════════════════"

# run_hook <mode> <command> → _out(stderr), _rc
# mode: warn | block
_out=""; _rc=0
run_hook() {
  local mode="$1" cmd="$2"
  # 패턴 감지 테스트는 모드를 명시 고정(env override) — repo state.mode 의존 제거.
  if [ "$mode" = "block" ]; then
    _out="$(hook_json command "$cmd" | HARNESS_HOOK_MODE_STOP_RULES=block bash "$HOOK" 2>&1 1>/dev/null)"; _rc=$?
  else
    _out="$(hook_json command "$cmd" | HARNESS_HOOK_MODE_STOP_RULES=warn bash "$HOOK" 2>&1 1>/dev/null)"; _rc=$?
  fi
}

# run_hook_default <state.mode> <command> → env override 없이 *기본* 모드 동작 검증.
# 모드 차등: auto → block(fail-safe), 그 외 → warn. (spec-25-04 후속 mode-diff)
run_hook_default() {
  local sm="$1" cmd="$2" d
  d=$(mktemp -d); FIXTURES_TO_CLEAN+=("$d")
  mkdir -p "$d/.claude/state"; printf '{"mode":"%s"}\n' "$sm" > "$d/.claude/state/current.json"
  _out="$( cd "$d" && hook_json command "$cmd" | bash "$HOOK" 2>&1 1>/dev/null )"; _rc=$?
}

# 경고 발동 + 미차단(exit 0)
assert_warn() {
  local label="$1"
  if [ "$_rc" -eq 0 ] && echo "$_out" | grep -q "hook:warn"; then
    ok "$label → 경고 + exit 0"
  else
    fail "$label → 경고/exit0 기대 (rc=$_rc, warn=$(echo "$_out" | grep -c hook:warn))"
  fi
}

# 무경고 + 통과
assert_quiet() {
  local label="$1"
  if [ "$_rc" -eq 0 ] && ! echo "$_out" | grep -q "hook:"; then
    ok "$label → 무경고 + exit 0"
  else
    fail "$label → 무경고 기대인데 발동 (rc=$_rc)"
  fi
}

# ─────────────────────────────────────────────────────────
echo ""
echo "▶ ② 비가역 행동 감지 훅"

# T1: 훅 존재
if [ -f "$HOOK" ]; then ok "T1: check-irreversible.sh 존재"; else fail "T1: check-irreversible.sh 없음 ($HOOK)"; fi

# T2~T6: 비가역 명령 → 경고
run_hook warn "git push --force origin main"; assert_warn "T2: git push --force"
run_hook warn "git push -f"; assert_warn "T3: git push -f"
run_hook warn "git push origin +main"; assert_warn "T3b: git push +refspec (force)"
run_hook warn "git push origin main"; assert_quiet "T3c: git push 정상 (무경고)"
run_hook warn "rm -rf /"; assert_warn "T4: rm -rf /"
run_hook warn "git clean -fdx"; assert_warn "T5: git clean -fdx"
run_hook warn "npm publish"; assert_warn "T6: npm publish"

# T7~T9: 정상/경계 명령 → 무경고 (false-positive 없음)
run_hook warn "git status"; assert_quiet "T7: git status"
run_hook warn "git commit -m 'feat: x'"; assert_quiet "T8: git commit"
# context-dependent(복구에서 정당할 수 있음) → 이제 감지(spec-25-04 2층 모델). 플립 전이라 warn.
run_hook warn "git reset --hard HEAD~1"; assert_warn "T9: git reset --hard (context-dependent 감지)"
run_hook warn "git rebase --onto main featA featB"; assert_warn "T9b: git rebase --onto (context-dependent 감지)"
# 경계: 정상 reset(--soft)·rebase 는 무경고 (false-positive 없음)
run_hook warn "git reset --soft HEAD~1"; assert_quiet "T9c: git reset --soft (무경고)"
run_hook warn "git rebase main"; assert_quiet "T9d: git rebase main (무경고)"

# ── W1: narrow 경계 박제 — 의도적 미감지 변형 (phase-26 FF1) ──
# 감지 regex 가 narrow(false-positive 최소화)라 아래 변형은 *의도적으로* 미감지다.
# 후속 변경이 경계를 소리 없이 옮기면 본 테스트가 깨져 의식적 결정을 강제한다(경계 가시화).
# 경계를 넓히려면 본 테스트를 함께 갱신해야 한다 — 그것이 박제의 목적.
run_hook warn "git -C /tmp/x reset --hard HEAD~1"; assert_quiet "W1-a: git -C <path> reset --hard (reset 앞 -C 로 'git reset' 인접 미스 — 미감지)"
run_hook warn "git rebase -i HEAD~3"; assert_quiet "W1-b: git rebase -i (대화형 rebase — --onto 만 감지하므로 미감지)"
run_hook warn "rm -rf ./build"; assert_quiet "W1-c: rm -rf ./상대경로 (root/home/glob 타깃 아니라 미감지)"

# ── 이어 쓴 명령의 인자를 섞어 읽지 않는다 (2026-12-16) ──
# 이전에는 push·rm 과 위험 인자를 명령 전체에서 따로 찾아, 뒤 명령의 `+3`·`-f`·`/` 에 걸렸다.
run_hook warn "git push -u origin a; tail -n +3 b.md"; assert_quiet "S1: push 뒤 명령의 +3"
run_hook warn "git push -u origin a 2>&1 | tail -n +3"; assert_quiet "S2: push 를 받는 파이프의 +3"
run_hook warn "git push && tail -f log.txt"; assert_quiet "S3: push 뒤 명령의 -f"
run_hook warn "rm -rf ./build; ls /"; assert_quiet "S4: rm 뒤 명령의 /"
run_hook warn "$(printf 'rm -rf ./build\ncp a ~')"; assert_quiet "S5: rm 다음 줄의 ~"
# 여전히 잡아야 하는 것
run_hook warn "git add . && git push --force origin a"; assert_warn "S6: 이어 쓴 push --force"
run_hook warn "cd a; git push origin +main | cat"; assert_warn "S7: 이어 쓴 push +refspec"
run_hook warn "$(printf 'git push origin a \\\n  --force')"; assert_warn "S8: 줄 끝 \\ 로 나눈 --force"
run_hook warn "cd /tmp && rm -rf *"; assert_warn "S9: 이어 쓴 rm -rf *"
run_hook warn "$(printf 'rm -rf \\\n  /')"; assert_warn "S10: 줄 끝 \\ 로 나눈 rm -rf /"
run_hook warn "find / -name x | xargs rm -rf"; assert_warn "S11: 파이프로 받은 rm -rf"

# T10: block 모드 → exit 2
run_hook block "git push --force"
if [ "$_rc" -eq 2 ] && echo "$_out" | grep -q "hook:block"; then
  ok "T10: block 모드 → exit 2"
else
  fail "T10: block 모드 exit 2 기대 (rc=$_rc)"
fi

# T10b: block 모드 reset --hard → exit 2
run_hook block "git reset --hard HEAD~1"
if [ "$_rc" -eq 2 ] && echo "$_out" | grep -q "hook:block"; then
  ok "T10b: block 모드 reset --hard → exit 2"
else
  fail "T10b: block reset --hard exit 2 기대 (rc=$_rc)"
fi

# ── 모드 차등 기본값 (env override 없이) ─ auto=block(fail-safe) / attended=warn ──
# T20: auto 기본 → block(exit 2). unattended 라 정지가 fail-safe.
run_hook_default auto "git push --force origin main"
if [ "$_rc" -eq 2 ] && echo "$_out" | grep -q "hook:block"; then
  ok "T20: auto 기본 → block(exit 2) — 실제 정지"
else
  fail "T20: auto 기본 block 기대 (rc=$_rc out=$_out)"
fi
# T21: governed 기본 → warn(exit 0). 사람 옆 — 의도적 명령 차단 안 함.
run_hook_default governed "git push --force origin main"
if [ "$_rc" -eq 0 ] && echo "$_out" | grep -q "hook:warn"; then
  ok "T21: governed 기본 → warn(exit 0)"
else
  fail "T21: governed 기본 warn 기대 (rc=$_rc out=$_out)"
fi
# T22: turbo 기본 → warn(exit 0). attended.
run_hook_default turbo "git reset --hard HEAD~1"
if [ "$_rc" -eq 0 ] && echo "$_out" | grep -q "hook:warn"; then
  ok "T22: turbo 기본 → warn(exit 0)"
else
  fail "T22: turbo 기본 warn 기대 (rc=$_rc out=$_out)"
fi

# ── W2: 모드 불명(state/jq 부재) → fail-safe block (phase-26 FF2) ──
# state 파일 부재로 mode 를 못 읽으면 — auto 세션일 수 있으므로 — 비가역 가드는
# block(멈추고 사람 대기)이 fail-safe. warn(통과)은 fail-dangerous. (CLAUDE.md #5)
# run_hook_nostate: .claude/state 가 없는 빈 디렉토리에서 실행(env override 없음).
run_hook_nostate() {
  local cmd="$1" d
  d=$(mktemp -d); FIXTURES_TO_CLEAN+=("$d")
  # state 파일 의도적 부재 → hook_state mode = "" (불명)
  _out="$( cd "$d" && hook_json command "$cmd" | bash "$HOOK" 2>&1 1>/dev/null )"; _rc=$?
}
# W2-a: 불명 + force push → block(exit 2)
run_hook_nostate "git push --force origin main"
if [ "$_rc" -eq 2 ] && echo "$_out" | grep -q "hook:block"; then
  ok "W2-a: 모드 불명 + force push → block(exit 2) — fail-safe"
else
  fail "W2-a: 모드 불명 block 기대 (rc=$_rc out=$_out)"
fi
# W2-b: 불명 + reset --hard → block(exit 2)
run_hook_nostate "git reset --hard HEAD~1"
if [ "$_rc" -eq 2 ] && echo "$_out" | grep -q "hook:block"; then
  ok "W2-b: 모드 불명 + reset --hard → block(exit 2) — fail-safe"
else
  fail "W2-b: 모드 불명 block 기대 (rc=$_rc out=$_out)"
fi

# ─────────────────────────────────────────────────────────
echo ""
echo "▶ ③ 반복 테스트 실패 카운터 (post-commit-verify, auto)"

# T11: auto + 실패(count 0→1) → revert + 카운터 증가, hard-stop 아님
FX11="$(make_fixture)"; FIXTURES_TO_CLEAN+=("$FX11")
_set_mode "$FX11" auto; _set_precheck "$FX11" "false"; _set_count "$FX11" 0
_fresh_commit "$FX11"
before11="$(_commit_count "$FX11")"
out11="$(_run_verify "$FX11")"
after11="$(_commit_count "$FX11")"; cnt11="$(_get_count "$FX11")"
if [ "$cnt11" = "1" ] && [ "$after11" -gt "$before11" ] && ! echo "$out11" | grep -q "hard-stop"; then
  ok "T11: 실패 1회 → count=1 + auto-revert (hard-stop 아님)"
else
  fail "T11: count=$cnt11 revert=${before11}-${after11} out=$out11"
fi

# T12: auto + 실패(count 2→3=MAX) → hard-stop, revert 안 함
FX12="$(make_fixture)"; FIXTURES_TO_CLEAN+=("$FX12")
_set_mode "$FX12" auto; _set_precheck "$FX12" "false"; _set_count "$FX12" 2
_fresh_commit "$FX12"
before12="$(_commit_count "$FX12")"
out12="$(_run_verify "$FX12")"
after12="$(_commit_count "$FX12")"; cnt12="$(_get_count "$FX12")"
if [ "$cnt12" = "3" ] && [ "$after12" -eq "$before12" ] && echo "$out12" | grep -q "hard-stop"; then
  ok "T12: 3회(MAX) 연속 실패 → hard-stop + revert 보류"
else
  fail "T12: count=$cnt12 revert=${before12}-${after12} out=$out12"
fi

# T13: auto + 통과 → 카운터 0 리셋
FX13="$(make_fixture)"; FIXTURES_TO_CLEAN+=("$FX13")
_set_mode "$FX13" auto; _set_precheck "$FX13" "true"; _set_count "$FX13" 2
_fresh_commit "$FX13"
out13="$(_run_verify "$FX13")"; cnt13="$(_get_count "$FX13")"
if [ "$cnt13" = "0" ] && echo "$out13" | grep -q "검증 통과"; then
  ok "T13: 통과 → 카운터 0 리셋"
else
  fail "T13: count=$cnt13 (기대 0) out=$out13"
fi

# ─────────────────────────────────────────────────────────
echo ""
echo "───────────────────────────────────────────────────────"
echo " PASS: $PASS  FAIL: $FAIL"
echo "───────────────────────────────────────────────────────"
[ "$FAIL" -eq 0 ]
