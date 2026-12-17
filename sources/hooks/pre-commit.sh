#!/usr/bin/env bash
# harness-kit managed — git pre-commit hook
# 목적:
#   1. staged 파일 기반 lint 실행 (check-staged-lint.sh 위임)
#   2. 스테이징된 내용 검사: 시크릿(차단), 크기·범위·테스트 동반(경고)
#      Claude Code 의 PreToolUse 는 명령 실행 전에 돌므로 커밋될 내용을 보는 검사는 여기에 둔다 (RCA-006)
#   3. Plan Accept 전 whitelist 외 production 파일 staged 시 커밋 차단
#
# 이 파일은 install.sh 이 .git/hooks/pre-commit 에 설치합니다.
# 직접 편집하지 마세요 — update.sh 실행 시 재생성됩니다.

set -uo pipefail

HARNESS_ROOT="${HARNESS_ROOT:-$(git rev-parse --show-toplevel 2>/dev/null)}"
export HARNESS_ROOT
HARNESS_HOOKS="$HARNESS_ROOT/.harness-kit/hooks"

# staged-lint 실행 (경고 모드 — 실패해도 커밋은 진행)
if [ -f "$HARNESS_HOOKS/check-staged-lint.sh" ]; then
  bash "$HARNESS_HOOKS/check-staged-lint.sh" || true
fi

# secret 검사 (차단 모드 — 시크릿 발견 시 커밋 중단)
# HARNESS_GIT_HOOK_MODE=1: check-secrets.sh 에 직접 commit 경로임을 명시
if [ -f "$HARNESS_HOOKS/check-secrets.sh" ]; then
  HARNESS_GIT_HOOK_MODE=1 bash "$HARNESS_HOOKS/check-secrets.sh" || exit 1
fi

# 크기 검사 (경고 모드 — HARNESS_HOOK_MODE_DIFF_SIZE=block 이면 커밋 중단)
if [ -f "$HARNESS_HOOKS/check-diff-size.sh" ]; then
  HARNESS_GIT_HOOK_MODE=1 bash "$HARNESS_HOOKS/check-diff-size.sh" || exit 1
fi

# scope 검사 (경고 모드 — staged diff 가 spec 범위 밖이면 stderr 경고, 커밋은 진행).
# 도구 무관(MCP/Serena 편집 포착) blast-radius 노출. mode 무관. (spec-24-02)
if [ -f "$HARNESS_HOOKS/check-scope.sh" ]; then
  HARNESS_GIT_HOOK_MODE=1 bash "$HARNESS_HOOKS/check-scope.sh" || true
fi

# test-trust 검증 0단계 검사 (경고 모드 — 가짜 green 휴리스틱: 구현 변경에 테스트 동반했나 /
# 단언 없는 테스트인가). mode 무관. (spec-25-02, GitHub #212 검증 0단계)
if [ -f "$HARNESS_HOOKS/check-test-trust.sh" ]; then
  HARNESS_GIT_HOOK_MODE=1 bash "$HARNESS_HOOKS/check-test-trust.sh" || true
fi

# Plan Accept 검사
STATE_FILE="$HARNESS_ROOT/.claude/state/current.json"
[ -f "$STATE_FILE" ] || exit 0

# turbo/auto: Plan Accept 게이트 면제 (위 lint/secret 검사는 유지).
# check-plan-accept.sh(Edit/Write 매처)와 일관 — 편집은 통과시키면서 커밋만 막던 불일치 해소.
mode="$(jq -r '.mode // "governed"' "$STATE_FILE" 2>/dev/null || echo "governed")"
{ [ "$mode" = "turbo" ] || [ "$mode" = "auto" ]; } && exit 0

plan_accepted="$(jq -r '.planAccepted // false' "$STATE_FILE" 2>/dev/null || echo "false")"
[ "$plan_accepted" = "true" ] && exit 0

# 활성 SPEC 없음 (FF / 유지보수 / 휴지) → 통과
# spec 필드가 null 또는 누락이면 활성 SPEC 없는 상태로 간주
active_spec="$(jq -r '.spec // empty' "$STATE_FILE" 2>/dev/null || echo "")"
[ "$active_spec" = "null" ] && active_spec=""
[ -z "$active_spec" ] && exit 0

# Plan Accept 전 — staged 파일 중 whitelist 외 파일 있으면 차단
# whitelist 는 check-plan-accept.sh 와 공유 (_plan_accept_paths.sh). 파일이 없으면 모두 차단(fail-safe).
if [ -f "$HARNESS_HOOKS/_plan_accept_paths.sh" ]; then
  # shellcheck source=_plan_accept_paths.sh
  . "$HARNESS_HOOKS/_plan_accept_paths.sh"
else
  hk_plan_accept_safe_path() { return 1; }
fi
blocked=0
while IFS= read -r f; do
  [ -z "$f" ] && continue
  hk_plan_accept_safe_path "$f" && continue
  echo "⛔ [plan-accept] Plan Accept 전 production 코드 커밋 차단: $f" >&2
  blocked=1
done < <(git -C "$HARNESS_ROOT" diff --cached --name-only 2>/dev/null)

if [ "$blocked" -eq 1 ]; then
  echo "   → /hk-plan-accept 호출 후 재시도 (constitution §5.3)" >&2
  exit 1
fi

exit 0
