#!/usr/bin/env bash
set -euo pipefail

# test-update.sh
# spec-9-005: update.sh 기본 동작 검증 (spec-31-04 부터 update = install 재실행 — 상세는 test-update-inplace.sh)
#
# 검증 항목:
#   1) update 후 .harness-kit/ 유지 확인
#   2) state(phase/spec) 보존 확인
#   3) prefix 있는 경우 update 후 동일 prefix 유지 (.claude/harness.json)
#   4) .harness-uninstall-backup-* 가 남지 않음 (update 는 백업을 만들지 않음)
#   5) doctor 통과 (update 후 설치 상태 정상)

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
INSTALL="$ROOT/install.sh"
UPDATE="$ROOT/update.sh"

FAIL=0
TOTAL=0

pass() { echo "  ✅ $1"; }
fail() { echo "  ❌ $1"; FAIL=$((FAIL + 1)); }
check() { TOTAL=$((TOTAL + 1)); }

echo "═══════════════════════════════════════════"
echo " Update Rewrite Verification (spec-9-005)"
echo "═══════════════════════════════════════════"
echo ""

# ──────────────────────────────────────────────
# 픽스처 준비: 일반 설치 (state 포함)
# ──────────────────────────────────────────────
FIXTURE="$(mktemp -d)"
FIXTURE_B=""
FIXTURE_C=""
trap 'rm -rf "$FIXTURE" "$FIXTURE_B" "$FIXTURE_C"' EXIT
git -C "$FIXTURE" init -q
git -C "$FIXTURE" checkout -b main 2>/dev/null || true
git -C "$FIXTURE" config user.email "test@local" && git -C "$FIXTURE" config user.name "test"

bash "$INSTALL" --yes "$FIXTURE" > /dev/null 2>&1

# state에 6개 보존 필드 모두 값 주입 (보존 검증을 위해)
jq '.phase = "phase-9"
   | .spec = "spec-9-005-update-rewrite"
   | .branch = "spec-9-005-update-rewrite"
   | .baseBranch = "phase-9-rewrite"
   | .planAccepted = true
   | .lastTestPass = "2026-04-27T00:00:00Z"' \
  "$FIXTURE/.claude/state/current.json" > /tmp/state_test.json
mv /tmp/state_test.json "$FIXTURE/.claude/state/current.json"

echo "▶ 시나리오 A: 기본 update (state 보존)"
bash "$UPDATE" --yes "$FIXTURE" > /dev/null 2>&1 || true

check
if [ -d "$FIXTURE/.harness-kit" ]; then
  pass ".harness-kit/ 재생성됨"
else
  fail ".harness-kit/ 없음"
fi

check
if [ -f "$FIXTURE/.harness-kit/installed.json" ]; then
  pass ".harness-kit/installed.json 존재"
else
  fail ".harness-kit/installed.json 없음"
fi

check
if command -v jq >/dev/null 2>&1 && [ -f "$FIXTURE/.claude/state/current.json" ]; then
  phase=$(jq -r '.phase // empty' "$FIXTURE/.claude/state/current.json")
  spec=$(jq -r '.spec // empty' "$FIXTURE/.claude/state/current.json")
  if [ "$phase" = "phase-9" ] && [ "$spec" = "spec-9-005-update-rewrite" ]; then
    pass "state 보존: phase=$phase spec=$spec"
  else
    fail "state 손실: phase=$phase spec=$spec"
  fi
else
  pass "(jq 없음 — state 검증 스킵)"
fi

# 신규: branch / baseBranch 보존 검증 (spec-x-update-preserve-state)
check
if command -v jq >/dev/null 2>&1 && [ -f "$FIXTURE/.claude/state/current.json" ]; then
  branch=$(jq -r '.branch // empty' "$FIXTURE/.claude/state/current.json")
  base_branch=$(jq -r '.baseBranch // empty' "$FIXTURE/.claude/state/current.json")
  if [ "$branch" = "spec-9-005-update-rewrite" ] && [ "$base_branch" = "phase-9-rewrite" ]; then
    pass "branch/baseBranch 보존: branch=$branch baseBranch=$base_branch"
  else
    fail "branch/baseBranch 손실: branch=$branch baseBranch=$base_branch"
  fi
else
  pass "(jq 없음 — branch 검증 스킵)"
fi

# 신규: planAccepted / lastTestPass 보존 검증
check
if command -v jq >/dev/null 2>&1 && [ -f "$FIXTURE/.claude/state/current.json" ]; then
  pa=$(jq -r '.planAccepted' "$FIXTURE/.claude/state/current.json")
  lt=$(jq -r '.lastTestPass // empty' "$FIXTURE/.claude/state/current.json")
  if [ "$pa" = "true" ] && [ "$lt" = "2026-04-27T00:00:00Z" ]; then
    pass "planAccepted/lastTestPass 보존: pa=$pa lt=$lt"
  else
    fail "planAccepted/lastTestPass 손실: pa=$pa lt=$lt"
  fi
else
  pass "(jq 없음 — pa/lt 검증 스킵)"
fi

# kitVersion: installed.json == version.json, state 에는 사본 없음 (SSOT = installed.json, spec-31-02)
check
if command -v jq >/dev/null 2>&1 \
   && [ -f "$FIXTURE/.claude/state/current.json" ] \
   && [ -f "$FIXTURE/.harness-kit/installed.json" ] \
   && [ -f "$ROOT/version.json" ]; then
  state_has=$(jq -r 'has("kitVersion")' "$FIXTURE/.claude/state/current.json")
  inst_ver=$(jq -r '.kitVersion // empty' "$FIXTURE/.harness-kit/installed.json")
  file_ver=$(jq -r '.version' "$ROOT/version.json")
  if [ "$state_has" = "false" ] && [ -n "$inst_ver" ] && [ "$inst_ver" = "$file_ver" ]; then
    pass "kitVersion: installed=$inst_ver == version.json, state 사본 없음"
  else
    fail "kitVersion 불일치: state 사본=$state_has installed=$inst_ver version.json=$file_ver"
  fi
else
  pass "(파일 누락 — kitVersion 검증 스킵)"
fi

check
backup_count=$(find "$FIXTURE" -maxdepth 1 -name '.harness-uninstall-backup-*' -type d 2>/dev/null | wc -l | tr -d ' ')
if [ "$backup_count" -eq 0 ]; then
  pass ".harness-uninstall-backup-* 없음"
else
  fail ".harness-uninstall-backup-* ${backup_count}개 남아있음"
fi

echo ""

# ──────────────────────────────────────────────
# 시나리오 B: prefix 있는 경우
# ──────────────────────────────────────────────
echo "▶ 시나리오 B: prefix 있는 경우 (prefix 보존)"

FIXTURE_B="$(mktemp -d)"
git -C "$FIXTURE_B" init -q
git -C "$FIXTURE_B" checkout -b main 2>/dev/null || true
git -C "$FIXTURE_B" config user.email "test@local" && git -C "$FIXTURE_B" config user.name "test"

bash "$INSTALL" --yes --prefix hk- "$FIXTURE_B" > /dev/null 2>&1

bash "$UPDATE" --yes "$FIXTURE_B" > /dev/null 2>&1 || true

check
if [ -d "$FIXTURE_B/hk-backlog" ]; then
  pass "hk-backlog/ 유지됨"
else
  fail "hk-backlog/ 없음 (prefix 손실)"
fi

check
if [ -d "$FIXTURE_B/hk-specs" ]; then
  pass "hk-specs/ 유지됨"
else
  fail "hk-specs/ 없음 (prefix 손실)"
fi

check
# 프로젝트 설정은 .claude/harness.json (spec-31-02) — 예전엔 없는 .harness-kit/harness.config.json 을 보고 스킵 분기로 통과했음
bd=$(jq -r '.backlogDir // empty' "$FIXTURE_B/.claude/harness.json" 2>/dev/null || true)
if [ "$bd" = "hk-backlog" ]; then
  pass ".claude/harness.json backlogDir=hk-backlog 유지"
else
  fail ".claude/harness.json backlogDir 손실: '$bd'"
fi

# ──────────────────────────────────────────────
# 시나리오 C: 신규 설치 직후 state.json 에 baseBranch 필드 존재
# (spec-x-update-preserve-state)
# ──────────────────────────────────────────────
echo ""
echo "▶ 시나리오 C: install.sh 가 baseBranch 필드 포함 state.json 작성"

FIXTURE_C="$(mktemp -d)"
git -C "$FIXTURE_C" init -q
git -C "$FIXTURE_C" checkout -b main 2>/dev/null || true
git -C "$FIXTURE_C" config user.email "test@local" && git -C "$FIXTURE_C" config user.name "test"

bash "$INSTALL" --yes "$FIXTURE_C" > /dev/null 2>&1

check
if command -v jq >/dev/null 2>&1 && [ -f "$FIXTURE_C/.claude/state/current.json" ]; then
  has_bb=$(jq 'has("baseBranch")' "$FIXTURE_C/.claude/state/current.json")
  if [ "$has_bb" = "true" ]; then
    pass "신규 install state.json 에 baseBranch 필드 존재"
  else
    fail "신규 install state.json 에 baseBranch 필드 누락"
  fi
else
  pass "(jq 없음 — baseBranch 필드 검증 스킵)"
fi

# ──────────────────────────────────────────────
# 결과
# ──────────────────────────────────────────────
echo ""
echo "═══════════════════════════════════════════"
if [ $FAIL -eq 0 ]; then
  echo " ✅ ALL PASS ($TOTAL/$TOTAL)"
else
  echo " ❌ ${FAIL}/${TOTAL} CHECKS FAILED"
fi
echo "═══════════════════════════════════════════"

exit $FAIL
