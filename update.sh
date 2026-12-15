#!/usr/bin/env bash
# harness-kit updater
#
# Usage:
#   ./update.sh                    # 현재 디렉토리 갱신
#   ./update.sh /path/to/project   # 지정 디렉토리 갱신
#   ./update.sh --yes              # 모든 프롬프트 자동 수락
#
# 동작 — update = install 재실행 (spec-31-04, ADR-010):
#   1. 설치 확인·버전 표시·preflight
#   2. v0.3 레이아웃 잔재 제거
#   3. 버전별 migration (cleanup.sh) — 키트 파일을 덮어쓰기 전에
#   4. install --yes — 제자리 갱신: 설정 이전 → 낡은 키트 파일 제거 → 복사·머지
#   5. doctor
#
# uninstall·백업·복원 단계가 없다. install 이 사용자 영역(설정 두 파일·state·사용자 hook·작성물)을
# 쓰지 않으므로 되살릴 것이 없다. 키트 소유 파일(.harness-kit/ 의 agent·bin·hooks 등)은 통째 교체된다.

set -euo pipefail

KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ -t 1 ]; then
  C_RED=$'\033[31m'; C_GRN=$'\033[32m'; C_YLW=$'\033[33m'
  C_CYN=$'\033[36m'; C_RST=$'\033[0m'
else
  C_RED=""; C_GRN=""; C_YLW=""; C_CYN=""; C_RST=""
fi
log()  { echo "${C_CYN}[update]${C_RST} $*"; }
ok()   { echo "${C_GRN}✓${C_RST} $*"; }
warn() { echo "${C_YLW}⚠${C_RST} $*" >&2; }
err()  { echo "${C_RED}✗${C_RST} $*" >&2; }
die()  { err "$*"; exit 1; }

# ── 인자 파싱 ────────────────────────────────────────────────
TARGET=""
ASSUME_YES=0

for arg in "$@"; do
  case "$arg" in
    --yes|-y)  ASSUME_YES=1 ;;
    -h|--help) sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*)        die "알 수 없는 옵션: $arg" ;;
    *)         [ -z "$TARGET" ] || die "대상 디렉토리는 하나만 지정 가능"; TARGET="$arg" ;;
  esac
done
[ -z "$TARGET" ] && TARGET="$(pwd)"
TARGET="$(cd "$TARGET" 2>/dev/null && pwd)" || die "대상 디렉토리가 존재하지 않음"

INSTALLED_JSON="$TARGET/.harness-kit/installed.json"
[ -f "$INSTALLED_JSON" ] || die "$TARGET 에 harness-kit 이 설치되어 있지 않습니다. (설치: $KIT_DIR/install.sh $TARGET)"

# ── 1. 버전 ──────────────────────────────────────────────────
# prefix·gitignore 는 넘기지 않는다 — install 이 옛 설정을 옮긴 뒤(절 4b) .claude/harness.json 을 직접 읽는다
PREV_VER=$(jq -r '.kitVersion // "unknown"' "$INSTALLED_JSON")
NEW_VER=$(jq -r '.version' "$KIT_DIR/version.json")

echo ""
log "버전: ${C_YLW}${PREV_VER}${C_RST} → ${C_GRN}${NEW_VER}${C_RST}"
echo ""

# ── preflight 스캔 ────────────────────────────────────────────
semver_lt() {
  local IFS=.
  local i
  # shellcheck disable=SC2206
  local a=($1) b=($2)
  for ((i=0; i<3; i++)); do
    local x=${a[i]:-0} y=${b[i]:-0}
    if ((x < y)); then return 0; fi
    if ((x > y)); then return 1; fi
  done
  return 1
}

_pf_warn=0

if semver_lt "$NEW_VER" "$PREV_VER"; then
  warn "다운그레이드: $PREV_VER → $NEW_VER"
  _pf_warn=$((_pf_warn + 1))
fi

if [ -f "$TARGET/agent/constitution.md" ] || [ -f "$TARGET/scripts/harness/bin/sdd" ]; then
  warn "v0.3 레이아웃 잔재 감지 — 제거 대상"
  _pf_warn=$((_pf_warn + 1))
fi

if [ $ASSUME_YES -eq 0 ]; then
  printf "진행할까요? [y/N] "
  read -r _ans < /dev/tty 2>/dev/null || read -r _ans 2>/dev/null || _ans=""
  case "$_ans" in y|Y) ;; *) log "취소됨"; exit 0 ;; esac
fi

# ── 2. v0.3 레이아웃 잔재 제거 (키트가 예전에 쓰던 위치) ─────
if [ -d "$TARGET/agent" ] && [ -f "$TARGET/agent/constitution.md" ]; then
  warn "v0.3 잔재 제거: agent/"
  rm -rf "$TARGET/agent"
fi
if [ -d "$TARGET/scripts/harness" ]; then
  warn "v0.3 잔재 제거: scripts/harness/"
  rm -rf "$TARGET/scripts/harness"
  rmdir "$TARGET/scripts" 2>/dev/null || true
fi

# ── 3. 버전별 migration — 키트 파일을 덮어쓰기 전에 ─────────
# 옛 파일이 남아 있을 때 돌아야 옛 위치의 데이터를 옮길 수 있다 (sources/migrations/ 계약).
if [ -f "$KIT_DIR/cleanup.sh" ]; then
  log "버전별 정리 실행 중..."
  "$KIT_DIR/cleanup.sh" --from "$PREV_VER" --to "$NEW_VER" --yes "$TARGET" || warn "cleanup 일부 실패 (계속 진행)"
fi

# ── 4. install (제자리 갱신) ─────────────────────────────────
log "키트 파일 갱신 중 (install 재실행)..."
"$KIT_DIR/install.sh" --yes "$TARGET"

# ── 5. doctor ────────────────────────────────────────────────
echo ""
log "doctor 점검"
"$KIT_DIR/doctor.sh" "$TARGET" || true

echo ""
echo "${C_GRN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${C_RST}"
echo "${C_GRN}업데이트 완료: ${PREV_VER} → ${NEW_VER}${C_RST}"
echo "${C_GRN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${C_RST}"
echo ""

# ── 6. 업데이트 산물 커밋 안내 ─────────────────────────────────
# update.sh 는 .harness-kit/*, .claude/* 를 덮어쓰지만 커밋하지 않는다.
# 미커밋 상태로 두면 이후 spec 브랜치를 만들 때 따라붙어 PR scope 를 오염시킨다.
# 자동 커밋은 dirty repo 위험이 있으므로 명시적 안내만 한다 (spec-x-harness-footguns).
if git -C "$TARGET" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  _hk_dirty="$(git -C "$TARGET" status --porcelain -- '.harness-kit' '.claude' 2>/dev/null)"
  if [ -n "$_hk_dirty" ]; then
    warn "업데이트 산물이 미커밋 상태입니다 (.harness-kit/, .claude/)."
    echo "${C_YLW}   다음 작업(특히 새 브랜치 생성) 전에 별도로 커밋하세요:${C_RST}"
    echo "${C_CYN}     git add .harness-kit .claude${C_RST}"
    echo "${C_CYN}     git commit -m \"chore: apply harness-kit update ${NEW_VER}\"${C_RST}"
    echo ""
  fi
fi
