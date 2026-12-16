#!/usr/bin/env bash
# PreToolUse hook (matcher: Bash)
# 목적: 비가역/파괴 행동(정지규칙 ②, ADR-009)을 실행 *전* 에 감지. auto 의 사전 안전판.
#   사후 검증으로도 못 되돌리는 행동(force push·history rewrite·광범위 삭제·외부 발행)을 대상으로 함.
#
# 모드 차등 기본값: auto(unattended) → block(exit 2, 실제 정지) / attended(governed·turbo) → warn.
# env override(HARNESS_HOOK_MODE_STOP_RULES=block|warn|off) 가 있으면 그게 우선.
# 감지는 narrow — false-positive 최소화. 경계(`--force-with-lease`·`reset --soft` 등 제외)는
# tests/test-stop-rules.sh 가 고정한다.
#
# 비가역 행동 2층 모델 (spec-25-04, phase-review W3):
#   • settings `deny` = never-justify(어떤 맥락도 정당화 불가): rm -rf /·sudo·curl|bash·
#     공유 히스토리 force push. 프롬프트 없는 영구 완전 차단.
#   • 본 hook ② = context-dependent(복구 등에서 정당할 수 있음): git reset --hard·
#     rebase --onto·clean -fd. "멈추고 사람 확인" 이 맞는 부류.
#   reset --hard·rebase --onto 는 settings deny 에서 제거됨 → 본 hook 이 단독 authority.
#   (deny 가 hook 보다 먼저 silent 선점하면 auto 에서 정지+notify 가 도달 못 하는 데드락 → 이관, W3 실해소.)
#   ▶ 왜 1주 단계론이 아니라 모드 차등인가: 본 hook 은 결정론적·테스트 고정이라 관찰로 더 알 게
#     적고, auto 에선 block 이 fail-safe(과정지=멈추고 사람 대기)·warn 이 fail-dangerous(미정지=
#     파괴 명령 그대로 실행)라 방향이 반대다. 그래서 auto 는 즉시 block, attended 는 warn 유지
#     (사람이 의도적으로 실행하는 reset --hard 등을 막지 않음). (CLAUDE.md #5 정제)
#   deny 에 남는 것 = never-justify (force push·rm -rf /·sudo·curl|bash). clean -f* 는 후속 검토.

HOOK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$HOOK_DIR/_lib.sh"
# 모드 차등 기본값(env override 가 우선):
#   • governed / turbo (attended 명시) → warn — 사람 옆이라 의도적 명령 차단 안 함.
#   • auto OR 불명(state/jq 부재로 빈 값) → block(fail-safe) — 모드 확인 불가 시
#     "멈추고 사람 대기"가 fail-safe. warn(통과)은 auto 세션에서 fail-dangerous. (CLAUDE.md #5, W2)
#     ▶ install.sh 가 초기 state 에 mode:governed 를 시드하므로(phase-26 C1), 정상 설치는
#       빈 값이 아니라 명시 governed → warn. 빈 값은 legacy(시드 이전)·손상·jq 부재 등 *rare*
#       경로 한정이며, 그 경우만 block. (CLI sdd status 는 빈 값을 표시상 governed 로 보여주나,
#       이건 *display* 기본값이고 본 hook 의 빈→block 은 *safety* 기본값 — 목적이 달라 의도적 차등.)
_sr_mode="$(hook_state mode)"
if [ "$_sr_mode" = "governed" ] || [ "$_sr_mode" = "turbo" ]; then
  _sr_default="warn"
else
  _sr_default="block"
fi
hook_resolve_mode "STOP_RULES" "$_sr_default"

cmd="$(hook_tool_input command)"
[ -z "$cmd" ] && exit 0

reason=""

# 위험 인자는 그 명령의 구간 안에서만 찾는다. 전체에서 찾으면 `git push …; tail -n +3 f` 를 force push 로 본다.
segs="$(hook_segments "$cmd")"

# ① force push (--force / -f / refspec '+' 강제) — --force-with-lease 는 narrow 하게 제외
push="$(printf '%s\n' "$segs" | grep -oE 'git[[:space:]][^|]*\bpush\b[^|]*' || true)"
if [ -n "$push" ]; then
  if echo "$push" | grep -qE '(\-\-force([[:space:]]|$)|[[:space:]]\-f([[:space:]]|$))'; then
    reason="force push (히스토리 비가역 덮어쓰기)"
  elif echo "$push" | grep -qE '[[:space:]]\+[A-Za-z0-9_./-]+(:[A-Za-z0-9_./-]+)?([[:space:]]|$)'; then
    reason="force push (refspec '+' 강제 갱신)"
  fi
fi

# ② git history rewrite
if [ -z "$reason" ] && echo "$cmd" | grep -qE 'git[[:space:]]+filter-(branch|repo)\b'; then
  reason="git history rewrite (filter-branch/repo)"
fi

# ③ 광범위 삭제: rm -rf 의 root/home/glob 타깃. 파이프 앞(`find / … | xargs rm -rf`)까지 같은 구간으로 본다.
if [ -z "$reason" ]; then
  rmrf="$(printf '%s\n' "$segs" | grep -E '\brm\b[[:space:]]+(-[A-Za-z]*r[A-Za-z]*f[A-Za-z]*|-[A-Za-z]*f[A-Za-z]*r[A-Za-z]*|-r[[:space:]]+-f|-f[[:space:]]+-r)' || true)"
  if [ -n "$rmrf" ] && echo "$rmrf" | grep -qE '[[:space:]](/|~|\*|/\*|~/?\*?)([[:space:]]|$)'; then
    reason="광범위 파일 삭제 (rm -rf 의 root/home/glob 타깃)"
  fi
fi

# ④ git clean -fd (untracked 파괴)
if [ -z "$reason" ] && echo "$cmd" | grep -qE 'git[[:space:]]+clean[[:space:]]+(-[A-Za-z]*f[A-Za-z]*d|-[A-Za-z]*d[A-Za-z]*f)'; then
  reason="git clean -fd (untracked 파일 파괴)"
fi

# ⑤ 외부 발행/배포 (비가역 외부 효과)
if [ -z "$reason" ] && echo "$cmd" | grep -qE '\b(npm|yarn|pnpm)[[:space:]]+publish\b|gh[[:space:]]+release[[:space:]]+create\b'; then
  reason="외부 발행/배포 (publish/release)"
fi

# ⑥ context-dependent 파괴 (복구에서 정당할 수 있음 — 멈추고 사람 확인). spec-25-04 2층 모델.
#    reset --soft/--mixed, 평범한 rebase 는 제외(narrow).
if [ -z "$reason" ] && echo "$cmd" | grep -qE 'git[[:space:]]+reset[[:space:]]+(.*[[:space:]])?--hard([[:space:]]|$)'; then
  reason="git reset --hard (작업트리/인덱스 비가역 되돌림)"
fi
if [ -z "$reason" ] && echo "$cmd" | grep -qE 'git[[:space:]]+rebase[[:space:]]+.*--onto([[:space:]]|$)'; then
  reason="git rebase --onto (히스토리 재배치)"
fi

[ -z "$reason" ] && exit 0

hook_violation \
  "비가역/파괴 행동 감지 (정지규칙 ②, ADR-009)" \
  "명령: $cmd" \
  "분류: $reason" \
  "auto(unattended) 라면 사람 확인이 필요한 hard-stop 대상입니다" \
  "오탐이면 그대로 진행 — 감지 경계 조정은 tests/test-stop-rules.sh"
