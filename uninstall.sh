#!/usr/bin/env bash
# harness-kit uninstaller
#
# Usage:
#   ./uninstall.sh                    # 현재 디렉토리에서 제거
#   ./uninstall.sh /path/to/project   # 지정 디렉토리에서 제거
#   ./uninstall.sh --purge-state      # .claude/state/ 도 삭제 (기본은 보존)
#   ./uninstall.sh --yes              # 확인 프롬프트 생략
#
# 제거 대상:
#   - .harness-kit/                  (전체)
#   - .claude/commands/              (키트가 깐 슬래시만, 가능하면 사용자 것 보존)
#   - .claude/settings.json 의 키트 hook 만 (명령으로 식별 — lib/settings.sh, spec-31-03)
#   - CLAUDE.md 의 HARNESS-KIT 블록
#   - .gitignore 의 .harness-kit/·.harness-backup-*/ 줄 (지운 것의 줄만)
#
# 보존 (사용자 소유 — ADR-010):
#   - backlog/, specs/               (사용자 작업 산출물)
#   - .claude/settings.json 의 사용자 hook·permissions·그 밖의 키
#   - .claude/harness.json, .claude/harness.local.json (설정)
#   - .claude/state/                 (--purge-state 때만 삭제. --keep-state 는 하위 호환용, 효과 없음)
#   - .gitignore 의 남는 파일을 지키는 줄 (.claude/state/·.claude/harness.local.json·.claude/settings.local.json·.env.telegram·.env.discord)

set -euo pipefail

if [ -t 1 ]; then
  C_RED=$'\033[31m'; C_GRN=$'\033[32m'; C_YLW=$'\033[33m'; C_CYN=$'\033[36m'; C_RST=$'\033[0m'
else
  C_RED=""; C_GRN=""; C_YLW=""; C_CYN=""; C_RST=""
fi
log()  { echo "${C_CYN}[uninstall]${C_RST} $*"; }
ok()   { echo "${C_GRN}✓${C_RST} $*"; }
warn() { echo "${C_YLW}⚠${C_RST} $*" >&2; }
err()  { echo "${C_RED}✗${C_RST} $*" >&2; }

TARGET=""
PURGE_STATE=0
ASSUME_YES=0
for arg in "$@"; do
  case "$arg" in
    --purge-state) PURGE_STATE=1 ;;
    --keep-state)  ;;  # 하위 호환 — 이제 기본이 보존
    --yes|-y)     ASSUME_YES=1 ;;
    -h|--help)
      sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)            TARGET="$arg" ;;
  esac
done
[ -z "$TARGET" ] && TARGET="$(pwd)"
TARGET="$(cd "$TARGET" 2>/dev/null && pwd)" || { err "대상 디렉토리 없음"; exit 1; }

# 키트 위치 (이 스크립트가 있는 디렉토리) — settings.json 키트 항목 식별에 fragment·은퇴 목록이 필요
KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=sources/bin/lib/settings.sh
. "$KIT_DIR/sources/bin/lib/settings.sh"
# shellcheck source=sources/bin/lib/config.sh
. "$KIT_DIR/sources/bin/lib/config.sh"
# shellcheck source=sources/bin/lib/extend-notify.sh
. "$KIT_DIR/sources/bin/lib/extend-notify.sh"

log "대상: $TARGET"
log "백로그/스펙은 보존됩니다."

if [ $ASSUME_YES -eq 0 ]; then
  read -r -p "정말 제거할까요? [y/N] " ans
  case "$ans" in y|Y|yes|YES) ;; *) log "취소됨"; exit 0 ;; esac
fi

# 백업 (안전망)
TS="$(date +%Y%m%d-%H%M%S)"
BACKUP="$TARGET/.harness-uninstall-backup-$TS"
mkdir -p "$BACKUP"
for p in .harness-kit .claude CLAUDE.md telegram.sh discord.sh .env.telegram.example .env.discord.example; do
  [ -e "$TARGET/$p" ] && cp -rf "$TARGET/$p" "$BACKUP/" 2>/dev/null || true
done
log "안전 백업: $BACKUP"

# 0. 알림 채널 — 루트 런처·env 템플릿(키트가 만든 그대로일 때만)과 로컬 설정의 알림 hook.
#    설치된 원본과 비교하므로 .harness-kit/ 를 지우기 전에 한다.
#    토큰 파일(.env.telegram / .env.discord)과 켠 기록은 사용자 것이라 건드리지 않는다.
for ch in $HK_NOTIFY_CHANNELS; do
  hk_notify_remove_files "$TARGET" "$ch" "$KIT_DIR/sources/extras/notify"
done
if command -v jq >/dev/null; then
  hk_notify_settings_sync "$TARGET" \
    || warn ".claude/settings.local.json 처리 실패 — JSON 형식 확인 필요, 알림 hook 이 남아 있을 수 있음"
fi

# 1. .harness-kit/ 제거 (거버넌스 + bin + hooks 전체)
if [ -d "$TARGET/.harness-kit" ]; then
  rm -rf "$TARGET/.harness-kit"
  ok ".harness-kit/ 제거"
fi

# 1-b. v0.3 old-layout 잔재 정리 (있을 경우)
if [ -d "$TARGET/agent" ] && [ -f "$TARGET/agent/constitution.md" ]; then
  warn "v0.3 잔재 감지: agent/ 제거"
  rm -rf "$TARGET/agent"
fi
if [ -d "$TARGET/scripts/harness" ]; then
  warn "v0.3 잔재 감지: scripts/harness/ 제거"
  rm -rf "$TARGET/scripts/harness"
  rmdir "$TARGET/scripts" 2>/dev/null || true
fi

# 3. .claude/settings.json 에서 키트 hook 만 제거 (사용자 hook·권한은 보존)
SETTINGS="$TARGET/.claude/settings.json"
if [ -f "$SETTINGS" ] && command -v jq >/dev/null; then
  if hk_settings_strip "$SETTINGS" \
       "$KIT_DIR/sources/claude-fragments/settings.json.fragment" \
       "$KIT_DIR/sources/claude-fragments/settings.retired.json"; then
    ok ".claude/settings.json 에서 키트 hook 제거 (사용자 hook·권한은 보존)"
  else
    warn ".claude/settings.json 처리 실패 — JSON 형식 확인 필요, 파일은 그대로 둠: $SETTINGS"
  fi
fi

# 3b. .git/hooks/pre-commit 에서 harness 블록 제거
GIT_HOOK="$TARGET/.git/hooks/pre-commit"
if [ -f "$GIT_HOOK" ] && grep -q "# harness-kit:start" "$GIT_HOOK" 2>/dev/null; then
  tmp="$(mktemp)"
  awk '/# harness-kit:start/{skip=1} skip{if(/# harness-kit:end/){skip=0; next} next} {print}' \
    "$GIT_HOOK" > "$tmp"
  if [ -s "$tmp" ]; then
    mv "$tmp" "$GIT_HOOK"
  else
    rm -f "$GIT_HOOK" "$tmp"
  fi
  ok ".git/hooks/pre-commit 에서 harness 블록 제거"
fi

# 4. .claude/commands/ — 키트가 설치한 슬래시 커맨드 제거
# install.sh 가 installed.json.installedCommands 에 명단을 기록 (spec-15-03).
# .harness-kit/ 는 이미 제거되었으므로 백업 디렉토리에서 installed.json 을 읽는다.
_INSTALLED_BACKUP="$BACKUP/.harness-kit/installed.json"
if command -v jq >/dev/null 2>&1 \
   && [ -f "$_INSTALLED_BACKUP" ] \
   && jq -e '.installedCommands' "$_INSTALLED_BACKUP" >/dev/null 2>&1; then
  # 기록된 명단 사용 (정확)
  while IFS= read -r c; do
    [ -n "$c" ] && rm -f "$TARGET/.claude/commands/${c}.md" 2>/dev/null
  done < <(jq -r '.installedCommands[]' "$_INSTALLED_BACKUP")
else
  # legacy fallback (구 install 또는 jq 미설치) — hk-* glob 일괄 제거
  rm -f "$TARGET/.claude/commands/hk-"*.md 2>/dev/null || true
fi
# 비어있으면 디렉토리 제거
rmdir "$TARGET/.claude/commands" 2>/dev/null || true

# 5. .claude/state/ — 사용자 소유(ADR-010)라 기본 보존, --purge-state 때만 제거
if [ $PURGE_STATE -eq 1 ]; then
  rm -rf "$TARGET/.claude/state"
  ok ".claude/state/ 제거 (--purge-state)"
fi

# 6. CLAUDE.md 의 HARNESS-KIT 블록 제거
if [ -f "$TARGET/CLAUDE.md" ] && grep -q "HARNESS-KIT:BEGIN" "$TARGET/CLAUDE.md"; then
  tmp="$(mktemp)"
  awk '
    /HARNESS-KIT:BEGIN/ { skip=1; next }
    /HARNESS-KIT:END/   { skip=0; next }
    !skip
  ' "$TARGET/CLAUDE.md" > "$tmp"
  # 끝의 빈 줄 정리
  sed -e :a -e '/^$/{$d;N;ba' -e '}' "$tmp" > "$TARGET/CLAUDE.md" 2>/dev/null || mv "$tmp" "$TARGET/CLAUDE.md"
  ok "CLAUDE.md 에서 HARNESS-KIT 블록 제거"
fi

# 7. .gitignore 정리 — uninstall 이 지운 것의 줄만 지운다
# '# harness-kit' 헤더 뒤로 이어지는 알려진 키트 줄 블록에서:
#   - 지운 것: .harness-kit/(·!.harness-kit/), .harness-backup-*/, (--purge-state 면) .claude/state/
#   - 남는 사용자 파일을 지키는 줄은 유지: .claude/state/, .claude/harness.local.json, .claude/settings.local.json, .env.telegram, .env.discord
#     (지우면 남은 개인 설정·토큰 파일이 git 에 올라갈 수 있음)
# 헤더는 남는 줄이 있을 때만 유지(출처 표시). 블록 밖의 같은 패턴은 건드리지 않는다.
if [ -f "$TARGET/.gitignore" ]; then
  tmp="$(mktemp)"
  awk -v purge="$PURGE_STATE" '
    /^# harness-kit$/ { inblk=1; hdr=1; next }
    inblk==1 && /^!?\.harness-kit\/$/       { next }
    inblk==1 && /^\.harness-backup-\*\/$/   { next }
    inblk==1 && /^\.claude\/state\/$/ && purge==1 { next }
    inblk==1 && (/^\.claude\/state\/$/ || /^\.claude\/harness\.local\.json$/ || /^\.claude\/settings\.local\.json$/ || /^\.env\.telegram$/ || /^\.env\.discord$/) {
      if (hdr) { print "# harness-kit"; hdr=0 }
      print; next
    }
    inblk==1 { inblk=0; hdr=0 }
    { print }
  ' "$TARGET/.gitignore" > "$tmp"
  # harness 블록은 보통 파일 끝에 append 되므로 leftover 빈 줄 정리
  sed -e :a -e '/^$/{$d;N;ba' -e '}' "$tmp" > "$TARGET/.gitignore" 2>/dev/null || mv "$tmp" "$TARGET/.gitignore"
  rm -f "$tmp"
  ok ".gitignore 정리"
fi

echo ""
log "${C_GRN}제거 완료${C_RST}"
log "되돌리려면: cp -rf $BACKUP/* $TARGET/"
