#!/usr/bin/env bash
# git pre-commit hook (pre-commit.sh 에서 호출)
# 목적: 한 커밋의 변경 줄 수가 임계치를 초과하면 경고 (One Task = One Commit 원칙)
#
# 환경변수:
#   HARNESS_DIFF_MAX_LINES  임계치 (기본: 500)
#
# Claude Code 의 PreToolUse 로는 걸지 않는다: 명령이 실행되기 전에 돌아 `git add … && git commit` 에서는
# 스테이징이 비어 있다 (RCA-006).

HOOK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$HOOK_DIR/_lib.sh"
hook_resolve_mode "DIFF_SIZE" "warn"

[ "${HARNESS_GIT_HOOK_MODE:-0}" = "1" ] || exit 0

# 병합 커밋은 나눌 수 없다
git -C "$HARNESS_ROOT" rev-parse -q --verify MERGE_HEAD >/dev/null 2>&1 && exit 0

max_lines="${HARNESS_DIFF_MAX_LINES:-500}"

# staged 변경의 총 줄 수 (추가 + 삭제)
diff_lines="$(git -C "$HARNESS_ROOT" diff --cached --numstat 2>/dev/null | awk '{ add += $1; del += $2 } END { print add + del }')"
[ -z "$diff_lines" ] && exit 0
[ "$diff_lines" = "0" ] && exit 0

if [ "$diff_lines" -gt "$max_lines" ]; then
  hook_violation \
    "커밋 변경량이 ${diff_lines}줄로 임계치(${max_lines}줄) 초과" \
    "One Task = One Commit 원칙에 따라 커밋을 분리하세요" \
    "임계치 조정: HARNESS_DIFF_MAX_LINES=1000"
fi

exit 0
