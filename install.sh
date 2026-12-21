#!/usr/bin/env bash
# harness-kit installer
#
# 대상 환경 (Target Platform):
#   - macOS (1차 타깃, Sonoma+ / Apple Silicon & Intel)
#   - Linux (best-effort, 미검증)
#   - Windows: WSL2 안에서만, 그 외 미지원
# AI 호스트:
#   - Claude Code 전용 (.claude/ 구조 + slash commands + hooks 의존)
#
# Usage:
#   ./install.sh                       # 현재 디렉토리에 설치
#   ./install.sh /path/to/project      # 지정 디렉토리에 설치
#   ./install.sh --dry-run             # 실제 변경 없이 계획만 출력
#   ./install.sh --force               # 확인 프롬프트 없이 진행
#   ./install.sh --no-hooks            # hooks 설치 생략
#   ./install.sh --yes                 # 모든 프롬프트 생략
#   ./install.sh --gitignore           # .harness-kit/을 .gitignore에 추가 (기본값)
#   ./install.sh --no-gitignore        # .harness-kit/을 .gitignore에 추가하지 않고 un-ignore 처리
#   ./install.sh --export-format=cursor   # .cursorrules 생성 (Cursor IDE용)
#   ./install.sh --export-format=copilot  # .github/copilot-instructions.md 생성
#
# 필수 의존성 (macOS 기준 — brew install ...):
#   bash 3.2+, jq, git

set -euo pipefail

# ============================================================
# 0. 색상 / 로그
# ============================================================
if [ -t 1 ]; then
  C_RED=$'\033[31m'; C_GRN=$'\033[32m'; C_YLW=$'\033[33m'
  C_BLU=$'\033[34m'; C_CYN=$'\033[36m'; C_DIM=$'\033[2m'; C_RST=$'\033[0m'
else
  C_RED=""; C_GRN=""; C_YLW=""; C_BLU=""; C_CYN=""; C_DIM=""; C_RST=""
fi

log()  { echo "${C_CYN}[harness-kit]${C_RST} $*"; }
ok()   { echo "${C_GRN}✓${C_RST} $*"; }
warn() { echo "${C_YLW}⚠${C_RST} $*" >&2; }
err()  { echo "${C_RED}✗${C_RST} $*" >&2; }
die()  { err "$*"; exit 1; }

# ============================================================
# 1. 인자 파싱
# ============================================================
TARGET=""
DRY_RUN=0
FORCE=0
NO_HOOKS=0
ASSUME_YES=0
HK_PREFIX=""
HK_GITIGNORE=-1   # -1=미결정, 1=추가, 0=un-ignore
EXPORT_FORMAT=""  # cursor | copilot | none (기본: 없음 = none)
_PREV_ARG=""

for arg in "$@"; do
  if [ "$_PREV_ARG" = "--prefix" ]; then
    HK_PREFIX="$arg"
    _PREV_ARG=""
    continue
  fi
  _PREV_ARG=""
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    --force)   FORCE=1 ;;
    --no-hooks) NO_HOOKS=1 ;;
    --yes|-y)  ASSUME_YES=1 ;;
    --prefix=*) HK_PREFIX="${arg#--prefix=}" ;;
    --prefix)   _PREV_ARG="--prefix" ;;
    --gitignore)    HK_GITIGNORE=1 ;;
    --no-gitignore) HK_GITIGNORE=0 ;;
    --export-format=*) EXPORT_FORMAT="${arg#--export-format=}" ;;
    -h|--help)
      sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    -*)
      die "알 수 없는 옵션: $arg"
      ;;
    *)
      [ -z "$TARGET" ] || die "대상 디렉토리는 하나만 지정 가능"
      TARGET="$arg"
      ;;
  esac
done

[ -z "$TARGET" ] && TARGET="$(pwd)"
TARGET="$(cd "$TARGET" 2>/dev/null && pwd)" || die "대상 디렉토리가 존재하지 않음"

# ============================================================
# 2. 키트 위치 (이 스크립트가 있는 디렉토리)
# ============================================================
KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
[ -d "$KIT_DIR/sources" ] || die "키트 sources/ 디렉토리를 찾을 수 없음 (KIT_DIR=$KIT_DIR)"

KIT_VERSION="$(jq -r '.version' "$KIT_DIR/version.json" 2>/dev/null || echo "unknown")"

# 사용자 설정 파일 함수 (spec-31-02, ADR-010) — source 만으로 부작용 없음
# shellcheck source=sources/bin/lib/config.sh
. "$KIT_DIR/sources/bin/lib/config.sh"
# shellcheck source=sources/bin/lib/settings.sh
. "$KIT_DIR/sources/bin/lib/settings.sh"
# 확장 블록 문구 (hk_ext_fragment_sync, spec-31-04) — 함수 정의뿐
# shellcheck source=sources/bin/lib/extend.sh
. "$KIT_DIR/sources/bin/lib/extend.sh"
# 알림 채널 opt-in (spec-x-notify-opt-in) — 함수 정의뿐
# shellcheck source=sources/bin/lib/extend-notify.sh
. "$KIT_DIR/sources/bin/lib/extend-notify.sh"
HK_CFG_PROJECT="$TARGET/$HK_CFG_PROJECT_REL"

# ============================================================
# 3. 사전 점검
# ============================================================
log "harness-kit v${KIT_VERSION}"
log "키트 위치: $KIT_DIR"
log "대상 위치: $TARGET"

if ! command -v jq >/dev/null 2>&1; then
  die "jq 가 필요합니다. macOS: brew install jq / Linux: apt install jq"
fi

# OS 안내 (1차 타깃 = macOS)
case "$(uname -s)" in
  Darwin) ;;  # 1차 타깃, 메시지 없음
  Linux)  warn "Linux 환경: best-effort 지원 (1차 타깃은 macOS). 동작 이상 발견 시 보고 부탁." ;;
  *)      warn "비표준 OS ($(uname -s)): 동작이 보장되지 않습니다." ;;
esac

if [ ! -d "$TARGET/.git" ]; then
  warn "$TARGET 는 git 리포지토리가 아닙니다. 계속 진행하지만 권장하지 않습니다."
fi

# ============================================================
# 3.5 Preflight 스캔
# ============================================================
_pf_warn=0

if [ -f "$TARGET/.harness-kit/installed.json" ]; then
  warn "이미 설치됨 — 제자리 갱신합니다 (버전별 정리·점검까지 하려면 update.sh)"
  _pf_warn=$((_pf_warn + 1))
fi

if [ -f "$TARGET/agent/constitution.md" ] || [ -f "$TARGET/scripts/harness/bin/sdd" ]; then
  warn "v0.3 레이아웃 감지 — update.sh 로 마이그레이션을 권장합니다"
  _pf_warn=$((_pf_warn + 1))
fi

if [ -f "$TARGET/.claude/settings.json" ] && command -v jq >/dev/null 2>&1 && jq -e '.hooks' "$TARGET/.claude/settings.json" >/dev/null 2>&1; then
  log "ℹ 기존 hooks 설정 있음 (키트 항목만 교체, 사용자 hook 보존)"
fi

if [ "$_pf_warn" -gt 0 ] && [ "$ASSUME_YES" -eq 0 ] && [ "$FORCE" -eq 0 ] && [ "$DRY_RUN" -eq 0 ]; then
  printf "경고가 있습니다. 계속 진행할까요? [y/N] "
  read -r _pf_ans < /dev/tty 2>/dev/null || _pf_ans=""
  case "$_pf_ans" in y|Y) ;; *) log "취소됨"; exit 0 ;; esac
fi

# ============================================================
# 4. 설치 계획 출력
# ============================================================
cat <<EOF

${C_BLU}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${C_RST}
${C_BLU}설치 계획${C_RST}
${C_BLU}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${C_RST}

생성/복사할 디렉토리:
  - .harness-kit/agent/                 (governance + templates)
  - .harness-kit/bin/                   (sdd 메타 명령)
  - .harness-kit/hooks/                 (hook 스크립트)
  - .claude/commands/                   (slash commands)
  - .claude/state/                      (런타임 state, gitignore)
  - backlog/                            (phase 정의 = todo list)
  - specs/                              (실제 spec 작업 = work log)

기존 설치가 있으면 (제자리 갱신):
  - .harness-kit/agent·bin·hooks·extras/ (비우고 다시 복사 — 키트 소유, 직접 고치거나 둔 파일은 사라짐)
  - .claude/commands/                   (키트에서 빠진 커맨드 삭제 — installed.json 명단 기준)

생성할 파일:
  - .harness-kit/installed.json         (설치 메타 — 키트 소유)
  - .harness-kit/extras/                (켤 때만 쓰는 부가 기능 원본)
  - telegram.sh / discord.sh 등         (알림 채널 — 'sdd extend telegram|discord' 로 켠 것만)

머지/추가할 파일:
  - .claude/settings.json               (머지 — 키트 hook·권한만 교체, 사용자 항목 보존)
  - CLAUDE.md                           (HARNESS-KIT 블록 추가·교체)
  - .git/hooks/pre-commit               (harness-kit 블록 추가·교체)
  - .gitignore                          (!.harness-kit/ + .env.telegram/.env.discord + .claude/harness.local.json·settings.local.json)

사용자 소유 (있으면 쓰지 않음):
  - .claude/harness.json                (프로젝트 설정, git 추적 — 기본값과 다른 값이 있을 때만 생성)
  - .claude/harness.local.json          (개인·기기 설정, gitignore — sdd config 가 생성)
  - .claude/state/current.json          (작업 상태, gitignore — 없을 때만 생성)

모드: $([ $DRY_RUN -eq 1 ] && echo 'DRY RUN (실제 변경 없음)' || echo '실제 설치')
Hooks: $([ $NO_HOOKS -eq 1 ] && echo '설치 안 함' || echo '설치')

EOF

if [ $ASSUME_YES -eq 0 ] && [ $DRY_RUN -eq 0 ]; then
  read -r -p "진행할까요? [y/N] " ans
  case "$ans" in
    y|Y|yes|YES) ;;
    *) log "취소됨"; exit 0 ;;
  esac
fi

# ============================================================
# 4b. 기존 설정 이전 (spec-31-02, ADR-010) — 어떤 파일도 쓰기 전에
#     installed.json·.harness-kit/harness.config.json 의 사용자 설정 → .claude/harness*.json
#     대상에 이미 있는 키는 덮지 않음, 기본값은 옮기지 않음, 여러 번 실행해도 같음
# ============================================================
if [ $DRY_RUN -eq 1 ]; then
  echo "${C_DIM}[dry-run]${C_RST} 기존 설정 이전 (installed.json·harness.config.json → ${HK_CFG_PROJECT_REL}·${HK_CFG_LOCAL_REL}, 있을 때만)"
else
  hk_cfg_migrate "$TARGET" || die "설정 이전 실패 — ${HK_CFG_PROJECT_REL}·${HK_CFG_LOCAL_REL} 와 .harness-kit/installed.json 을 확인하세요"
fi

# ============================================================
# 5. prefix UX — backlog/specs 경로 설정
#    프로젝트 설정(.claude/harness.json)이 있으면 그 값을 따른다 (사용자 소유 — 인자로 바꾸지 않음)
# ============================================================
_HK_CFG_EXISTS=0
if [ -f "$HK_CFG_PROJECT" ]; then
  _HK_CFG_EXISTS=1
  _cfg_bd="$(hk_cfg_get "$HK_CFG_PROJECT" backlogDir)"
  _cfg_sd="$(hk_cfg_get "$HK_CFG_PROJECT" specsDir)"
  _cfg_gi="$(hk_cfg_get "$HK_CFG_PROJECT" gitignore)"
  if [ -n "$HK_PREFIX" ] && { [ "${HK_PREFIX}backlog" != "$_cfg_bd" ] || [ "${HK_PREFIX}specs" != "$_cfg_sd" ]; }; then
    warn "--prefix ${HK_PREFIX} 무시 — 기존 $HK_CFG_PROJECT_REL 의 경로(${_cfg_bd}, ${_cfg_sd})를 따릅니다. 바꾸려면 그 파일을 고치세요"
  fi
  if [ $HK_GITIGNORE -ne -1 ]; then
    _arg_gi="true"; [ $HK_GITIGNORE -eq 0 ] && _arg_gi="false"
    if [ "$_arg_gi" != "$_cfg_gi" ]; then
      warn "gitignore 인자 무시 — 기존 $HK_CFG_PROJECT_REL 의 gitignore=${_cfg_gi} 를 따릅니다. 바꾸려면 그 파일을 고치세요"
    fi
  fi
  BACKLOG_DIR="$_cfg_bd"
  SPECS_DIR="$_cfg_sd"
  if [ "$_cfg_gi" = "false" ]; then HK_GITIGNORE=0; else HK_GITIGNORE=1; fi
  log "프로젝트 설정 사용: $HK_CFG_PROJECT_REL (backlog=${BACKLOG_DIR}, specs=${SPECS_DIR}, gitignore=${_cfg_gi})"
fi

if [ $_HK_CFG_EXISTS -eq 0 ] && [ $ASSUME_YES -eq 0 ] && [ -z "$HK_PREFIX" ] && [ $DRY_RUN -eq 0 ]; then
  echo ""
  printf "  backlog/, specs/ 기본 경로를 사용합니다.\n"
  printf "  변경하려면 prefix 입력 (예: hk-) [Enter = 기본값]: "
  read -r HK_PREFIX < /dev/tty 2>/dev/null || HK_PREFIX=""
fi

if [ $_HK_CFG_EXISTS -eq 0 ]; then
  if [ -n "$HK_PREFIX" ]; then
    BACKLOG_DIR="${HK_PREFIX}backlog"
    SPECS_DIR="${HK_PREFIX}specs"
  else
    BACKLOG_DIR="backlog"
    SPECS_DIR="specs"
  fi
fi

# ============================================================
# 5b. gitignore 옵션 설정
# ============================================================
if [ $HK_GITIGNORE -eq -1 ]; then
  if [ $ASSUME_YES -eq 1 ] || [ $DRY_RUN -eq 1 ]; then
    HK_GITIGNORE=1  # 기본값 Y
  else
    echo ""
    printf "  .harness-kit/ 를 .gitignore 에 추가할까요?\n"
    printf "  (권장: 하네스 설정을 git 에서 숨깁니다) [Y/n] "
    read -r _gi_ans < /dev/tty 2>/dev/null || _gi_ans=""
    case "$_gi_ans" in
      n|N|no|NO) HK_GITIGNORE=0 ;;
      *)         HK_GITIGNORE=1 ;;
    esac
  fi
fi

# ============================================================
# 6. 헬퍼: do (DRY_RUN 분기)
# ============================================================
do_run() {
  if [ $DRY_RUN -eq 1 ]; then
    echo "${C_DIM}[dry-run]${C_RST} $*"
  else
    eval "$@"
  fi
}

do_mkdir() { do_run "mkdir -p '$1'"; }
do_cp()    { do_run "cp -f '$1' '$2'"; }
do_cp_r()  { do_run "cp -rf '$1' '$2'"; }

# ============================================================
# 7. 낡은 키트 파일 제거 (spec-31-04, ADR-010) — 이전 설치가 있을 때만
#    키트 소유 디렉토리(agent·bin·hooks)는 비우고 다시 복사한다 → 키트에서 뺀 파일이 남지 않는다.
#    커맨드는 이전 installed.json 명단 기준 — 명단 밖 사용자 커맨드는 보존.
#    설정 이전(4b) 뒤·복사(8~) 전: 이전 명단은 절 17 이 installed.json 을 덮기 전에만 읽을 수 있다.
# ============================================================
_PREV_INSTALLED="$TARGET/.harness-kit/installed.json"
# 알림이 기본 설치이던 옛 설치본인지 — bin/ 을 비우면 알 수 없으므로 먼저 본다 (절 12b)
_NOTIFY_LEGACY=0
if hk_notify_is_legacy "$TARGET"; then _NOTIFY_LEGACY=1; fi
if [ -f "$_PREV_INSTALLED" ]; then
  log "낡은 키트 파일 제거 (이전 설치 있음)"
  # 새 키트의 커맨드 이름 (한 줄에 하나)
  _new_cmds=""
  for f in "$KIT_DIR/sources/commands"/*.md; do
    [ -e "$f" ] || continue
    _new_cmds="${_new_cmds}$(basename "$f" .md)
"
  done
  # 이전 명단 — 없으면(spec-15-03 이전 설치) 지금 있는 hk-*.md 전부가 후보
  if jq -e '.installedCommands | type == "array"' "$_PREV_INSTALLED" >/dev/null 2>&1; then
    _old_cmds="$(jq -r '.installedCommands[]' "$_PREV_INSTALLED" 2>/dev/null || true)"
  else
    _old_cmds="$(cd "$TARGET/.claude/commands" 2>/dev/null && ls hk-*.md 2>/dev/null | sed 's/\.md$//' || true)"
  fi
  while IFS= read -r _c; do
    [ -n "$_c" ] || continue
    if printf '%s' "$_new_cmds" | grep -qxF "$_c"; then continue; fi
    [ -f "$TARGET/.claude/commands/$_c.md" ] || continue
    do_run "rm -f '$TARGET/.claude/commands/$_c.md'"
    if [ $DRY_RUN -eq 0 ]; then ok "키트에서 빠진 커맨드 삭제: $_c"; fi
  done <<EOF
$_old_cmds
EOF
  _kit_dirs="agent bin"
  if [ $NO_HOOKS -eq 0 ]; then _kit_dirs="$_kit_dirs hooks"; fi  # --no-hooks 면 다시 복사하지 않으므로 둔다
  for _d in $_kit_dirs; do
    if [ -d "$TARGET/.harness-kit/$_d" ]; then do_run "rm -rf '$TARGET/.harness-kit/$_d'"; fi
  done
  # 쓰이지 않는 옛 디렉토리 — 비었을 때만
  if [ -d "$TARGET/.harness-kit/lib" ]; then do_run "rmdir '$TARGET/.harness-kit/lib' 2>/dev/null || true"; fi
fi

# ============================================================
# 8. 디렉토리 생성
# ============================================================
log "디렉토리 생성"
do_mkdir "$TARGET/.harness-kit/agent/templates"
do_mkdir "$TARGET/.harness-kit/bin/lib"
do_mkdir "$TARGET/.harness-kit/hooks"
do_mkdir "$TARGET/.claude/commands"
do_mkdir "$TARGET/.claude/state"
do_mkdir "$TARGET/$BACKLOG_DIR"
do_mkdir "$TARGET/$SPECS_DIR"

# ============================================================
# 9. 거버넌스 + 템플릿 복사
# ============================================================
log "거버넌스 복사"
# spec-15-05: 디렉토리 glob (commands/hooks 와 동일 패턴) — Schema Drift 방지
for f in "$KIT_DIR/sources/governance"/*.md; do
  [ -e "$f" ] || continue
  do_cp "$f" "$TARGET/.harness-kit/agent/$(basename "$f")"
done

log "템플릿 복사"
# spec-15-05: 디렉토리 glob — sources/templates/ 에 새 .md 추가 시 자동 install
for f in "$KIT_DIR/sources/templates"/*.md; do
  [ -e "$f" ] || continue
  do_cp "$f" "$TARGET/.harness-kit/agent/templates/$(basename "$f")"
done

# ============================================================
# 10. 슬래시 커맨드 복사
# ============================================================
if [ -d "$KIT_DIR/sources/commands" ]; then
  cmd_count=$(find "$KIT_DIR/sources/commands" -maxdepth 1 -name '*.md' 2>/dev/null | wc -l | tr -d ' ')
  if [ "$cmd_count" -gt 0 ]; then
    log "슬래시 커맨드 복사 ($cmd_count 개)"
    for f in "$KIT_DIR/sources/commands"/*.md; do
      [ -e "$f" ] || continue
      do_cp "$f" "$TARGET/.claude/commands/$(basename "$f")"
    done
  else
    warn "슬래시 커맨드 source 가 비어있음 (Phase 3 미완)"
  fi
fi

# ============================================================
# 11. Hook 복사
# ============================================================
if [ $NO_HOOKS -eq 0 ] && [ -d "$KIT_DIR/sources/hooks" ]; then
  hook_count=$(find "$KIT_DIR/sources/hooks" -maxdepth 1 -name '*.sh' 2>/dev/null | wc -l | tr -d ' ')
  if [ "$hook_count" -gt 0 ]; then
    log "Hook 스크립트 복사 ($hook_count 개)"
    for f in "$KIT_DIR/sources/hooks"/*.sh; do
      [ -e "$f" ] || continue
      _hf="$TARGET/.harness-kit/hooks/$(basename "$f")"
      do_cp "$f" "$_hf"
      do_run "chmod +x '$_hf'"
    done
  else
    warn "Hook source 가 비어있음 (Phase 3 미완)"
  fi
fi

# ============================================================
# 11b. git pre-commit hook 설치
# ============================================================
if [ $NO_HOOKS -eq 0 ] && [ -d "$TARGET/.git" ] && [ -f "$TARGET/.harness-kit/hooks/pre-commit.sh" ]; then
  log "git pre-commit hook 설치"
  GIT_HOOK="$TARGET/.git/hooks/pre-commit"
  MARKER_START="# harness-kit:start"
  MARKER_END="# harness-kit:end"
  BLOCK="${MARKER_START}
bash \"\$(git rev-parse --show-toplevel)/.harness-kit/hooks/pre-commit.sh\"
${MARKER_END}"

  if [ $DRY_RUN -eq 1 ]; then
    echo "${C_DIM}[dry-run]${C_RST} .git/hooks/pre-commit 에 harness 블록 설치"
  else
    if [ -f "$GIT_HOOK" ]; then
      if grep -q "$MARKER_START" "$GIT_HOOK" 2>/dev/null; then
        # 블록 안을 현재 내용으로 교체 (spec-31-04) — 블록 밖 사용자 줄 보존, 중복 블록은 하나로.
        # 내용만 덮어써 권한 유지.
        _tmp_gh="$(mktemp)"
        HK_BLOCK="$BLOCK" awk '
          /^# harness-kit:start/ { if (!done) print ENVIRON["HK_BLOCK"]; done=1; skip=1; next }
          skip && /^# harness-kit:end/ { skip=0; next }
          skip { next }
          { print }
        ' "$GIT_HOOK" > "$_tmp_gh"
        cat "$_tmp_gh" > "$GIT_HOOK"
        rm -f "$_tmp_gh"
        ok ".git/hooks/pre-commit harness 블록 갱신"
      else
        printf '\n%s\n' "$BLOCK" >> "$GIT_HOOK"
        ok ".git/hooks/pre-commit 에 harness 블록 추가"
      fi
      chmod +x "$GIT_HOOK"
    else
      printf '#!/usr/bin/env bash\n%s\n' "$BLOCK" > "$GIT_HOOK"
      chmod +x "$GIT_HOOK"
      ok ".git/hooks/pre-commit 생성"
    fi
  fi
fi

# ============================================================
# 12. bin 복사
# ============================================================
if [ -d "$KIT_DIR/sources/bin" ]; then
  log "bin/ 복사"
  do_cp_r "$KIT_DIR/sources/bin/." "$TARGET/.harness-kit/bin/"
  if [ $DRY_RUN -eq 0 ]; then
    for bf in "$TARGET/.harness-kit/bin/sdd" "$TARGET/.harness-kit/bin/bb-pr"; do
      if [ -f "$bf" ]; then
        chmod +x "$bf" 2>/dev/null || true
      fi
    done
  fi
fi

# ============================================================
# 12b. 알림 채널 (opt-in, spec-x-notify-opt-in — lib/extend-notify.sh)
#      원본만 extras/ 에 두고, 켠 기록(.claude/harness.local.json)이 있는 채널만 연결한다.
#      설치된 옛 원본과 비교해야 하므로 extras/ 교체는 루트 파일을 맞춘 뒤에 한다.
#      토큰 파일(.env.telegram / .env.discord)은 절대 만들거나 고치지 않는다 (시크릿 안전 불변식).
# ============================================================
log "알림 채널 (켠 것만)"
_NOTIFY_SRC="$KIT_DIR/sources/extras/notify"
if [ $DRY_RUN -eq 1 ]; then
  echo "${C_DIM}[dry-run]${C_RST} .harness-kit/extras/ 복사, 켠 채널만 루트 런처·hook 연결"
else
  if [ $_NOTIFY_LEGACY -eq 1 ]; then
    hk_notify_migrate "$TARGET" "$_NOTIFY_SRC" || die "알림 채널 설정 이전 실패 — $HK_CFG_LOCAL_REL 을 확인하세요"
  fi
  _notify_hooks=1; [ $NO_HOOKS -eq 1 ] && _notify_hooks=0
  hk_notify_apply "$TARGET" "$_NOTIFY_SRC" "$_notify_hooks" \
    || warn "알림 채널 연결 실패 — .claude/settings.local.json 의 JSON 형식을 확인하세요"
  rm -rf "$TARGET/.harness-kit/extras"
  mkdir -p "$TARGET/.harness-kit/extras"
  cp -Rf "$KIT_DIR/sources/extras/." "$TARGET/.harness-kit/extras/"
  chmod +x "$TARGET/.harness-kit/extras/notify"/*.sh 2>/dev/null || true
fi

# ============================================================
# 13. .claude/settings.json 머지
# ============================================================
log ".claude/settings.json 머지"
SETTINGS="$TARGET/.claude/settings.json"
FRAGMENT="$KIT_DIR/sources/claude-fragments/settings.json.fragment"
RETIRED="$KIT_DIR/sources/claude-fragments/settings.retired.json"

if [ $DRY_RUN -eq 1 ]; then
  echo "${C_DIM}[dry-run]${C_RST} merge $FRAGMENT into $SETTINGS (키트 항목만 교체)"
else
  if [ -f "$SETTINGS" ]; then
    # 머지 (spec-31-03, lib/settings.sh):
    #   - hooks       : 키트 hook 을 명령으로 식별해 그것만 교체 — 사용자 hook 은 어느 이벤트·그룹에 있든 보존
    #   - permissions : 은퇴 목록(키트가 넣었다 뺀 규칙) 제거 후 fragment 와 합집합
    #   - 그 외 키 (env, model, ...) : 보존
    # 사용자 hook 스크립트는 .harness-kit/hooks/ 밖에 둔다 (그 디렉토리 경로는 키트 항목으로 식별).
    _retired_found="$(hk_settings_retired_in "$SETTINGS" "$RETIRED")"
    hk_settings_merge "$SETTINGS" "$FRAGMENT" "$RETIRED" \
      || die "settings.json 머지 실패 — JSON 형식을 확인하세요: $SETTINGS"
    if [ -n "$_retired_found" ]; then
      warn "키트가 더 쓰지 않는 권한을 지웠습니다 (필요하면 직접 다시 추가):"
      printf '%s\n' "$_retired_found" | sed 's/^/    /' >&2
    fi
  else
    cp "$FRAGMENT" "$SETTINGS"
  fi
  ok "settings.json 머지 완료"
fi

# ============================================================
# 15. CLAUDE.md 에 @import 3줄 삽입 (멱등) + CLAUDE.fragment.md 복사
# ============================================================
log "CLAUDE.md 갱신"
CLAUDE_MD="$TARGET/CLAUDE.md"
CLAUDE_FRAGMENT_SRC="$KIT_DIR/sources/claude-fragments/CLAUDE.fragment.md"
CLAUDE_FRAGMENT_DEST="$TARGET/.harness-kit/CLAUDE.fragment.md"

# @import 3줄 블록
IMPORT_BLOCK="$(printf '<!-- HARNESS-KIT:BEGIN -->\n@.harness-kit/CLAUDE.fragment.md\n<!-- HARNESS-KIT:END -->')"

if [ $DRY_RUN -eq 1 ]; then
  echo "${C_DIM}[dry-run]${C_RST} copy CLAUDE.fragment.md + insert @import into $CLAUDE_MD"
else
  # fragment 파일 복사 — 키트 원본 + 설정에서 파생되는 블록(개인·기기 설정에 기록된 확장, spec-31-04)
  cp "$CLAUDE_FRAGMENT_SRC" "$CLAUDE_FRAGMENT_DEST"
  hk_ext_fragment_sync "$CLAUDE_FRAGMENT_DEST" "$TARGET/$HK_CFG_LOCAL_REL"

  if [ -f "$CLAUDE_MD" ]; then
    if grep -qE '^<!-- HARNESS-KIT:BEGIN' "$CLAUDE_MD"; then
      # 기존 블록(구 방식 또는 @import 방식) → @import 3줄로 교체
      tmp="$(mktemp)"
      awk '
        /^<!-- HARNESS-KIT:BEGIN/ { skip=1; print; next }
        skip && /^<!-- HARNESS-KIT:END/ {
          print "@.harness-kit/CLAUDE.fragment.md"
          print; skip=0; next
        }
        skip { next }
        { print }
      ' "$CLAUDE_MD" > "$tmp"
      # 내용만 덮어써 권한 유지 (mktemp 파일을 mv 하면 600 이 됨 — spec-31-04)
      cat "$tmp" > "$CLAUDE_MD"
      rm -f "$tmp"
    else
      # 기존 블록 없음 → 끝에 append
      printf "\n%s\n" "$IMPORT_BLOCK" >> "$CLAUDE_MD"
    fi
  else
    # CLAUDE.md 없음 → 새로 생성
    printf "%s\n" "$IMPORT_BLOCK" > "$CLAUDE_MD"
  fi
  ok "CLAUDE.md 갱신 완료 (@import 방식)"
fi

# ============================================================
# 16. .gitignore 업데이트 (라인별 멱등)
# ============================================================
log ".gitignore 갱신"
GI="$TARGET/.gitignore"
if [ $DRY_RUN -eq 1 ]; then
  echo "${C_DIM}[dry-run]${C_RST} .gitignore 에 harness-kit 항목 추가 (라인별 멱등)"
else
  touch "$GI"

  # 헬퍼: 정확 매치 grep 후 부재 시에만 append
  _gi_ensure() {
    local pattern="$1" line="$2"
    if ! grep -qE "$pattern" "$GI" 2>/dev/null; then
      echo "$line" >> "$GI"
    fi
  }

  # gitignore 옵션 토글 — .harness-kit/ ↔ !.harness-kit/
  # NOTE: 'sed && rm' 형태는 bash compound command 라 sed 실패 시 set -e 비트리거.
  # 명시적 || die 로 sed 실패를 즉시 표면화.
  if [ $HK_GITIGNORE -eq 1 ]; then
    sed -i.tmp 's|^!\.harness-kit/$|.harness-kit/|' "$GI" || die "sed 실패: $GI"
    rm -f "${GI}.tmp"
    _hk_pat='^\.harness-kit/$';   _hk_line='.harness-kit/'
  else
    sed -i.tmp 's|^\.harness-kit/$|!.harness-kit/|' "$GI" || die "sed 실패: $GI"
    rm -f "${GI}.tmp"
    _hk_pat='^!\.harness-kit/$';  _hk_line='!.harness-kit/'
  fi

  # self-host guard: .harness-kit/ 하위에 git-tracked 파일이 있으면 ignore 라인 추가 건너뜀
  # (harness-kit 자기 자신에 install 할 때 .harness-kit/ 가 git 추적 대상인 경우)
  _hk_self_host=0
  if [ "$HK_GITIGNORE" -eq 1 ] && git -C "$TARGET" ls-files ".harness-kit/" 2>/dev/null | grep -q .; then
    warn ".harness-kit/ 가 git 추적 중 (self-host 모드) — .gitignore 에 .harness-kit/ 추가 건너뜀"
    _hk_self_host=1
  fi

  # 헤더 — 부재 시 빈 줄 + 헤더 (단, self-host 면 헤더만 추가되는 cosmetic 잡음 방지를 위해 건너뜀)
  if [ "$_hk_self_host" -eq 0 ] && ! grep -qE '^# harness-kit$' "$GI" 2>/dev/null; then
    [ -s "$GI" ] && echo "" >> "$GI"
    echo "# harness-kit" >> "$GI"
  fi

  # 4 라인 각각 라인별 ensure
  [ "$_hk_self_host" -eq 0 ] && _gi_ensure "$_hk_pat" "$_hk_line"
  _gi_ensure '^\.harness-backup-\*/$'  '.harness-backup-*/'
  _gi_ensure '^\.claude/state/$'       '.claude/state/'
  # 개인·기기 설정 — 모드 무관 항상 (Claude Code 는 settings.local.json 을 자기가 만들 때만 gitignore 한다)
  _gi_ensure '^\.claude/harness\.local\.json$' '.claude/harness.local.json'
  _gi_ensure '^\.claude/settings\.local\.json$' '.claude/settings.local.json'
  # 알림 채널 토큰 파일 — 실수 커밋 방지 (uninstall.sh §7 이 함께 제거)
  _gi_ensure '^\.env\.telegram$'       '.env.telegram'
  _gi_ensure '^\.env\.discord$'        '.env.discord'

  ok ".gitignore 갱신"
fi

# ============================================================
# 17. State 파일 초기화
# ============================================================
log "installed.json 작성"
INSTALLED_JSON="$TARGET/.harness-kit/installed.json"
if [ $DRY_RUN -eq 1 ]; then
  echo "${C_DIM}[dry-run]${C_RST} write $INSTALLED_JSON"
else
  # 설치된 슬래시 커맨드 명단 수집 (uninstall 이 정확히 같은 파일을 제거할 수 있도록)
  _cmd_json="[]"
  if [ -d "$KIT_DIR/sources/commands" ]; then
    _cmd_json="["
    _first=1
    for f in "$KIT_DIR/sources/commands"/*.md; do
      [ -e "$f" ] || continue
      _name=$(basename "$f" .md)
      [ $_first -eq 1 ] && _first=0 || _cmd_json="${_cmd_json},"
      _cmd_json="${_cmd_json}\"${_name}\""
    done
    _cmd_json="${_cmd_json}]"
  fi
  _kit_origin=$(git -C "$KIT_DIR" remote get-url origin 2>/dev/null || echo "https://github.com/Changsik00/harness-kit.git")
  # installedAt = 이 버전을 처음 설치한 시각 — 같은 버전 재실행이면 그대로 둬 결과가 같게 (spec-31-04)
  _installed_at="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  if [ -f "$INSTALLED_JSON" ]; then
    _prev_ver="$(jq -r '.kitVersion // empty' "$INSTALLED_JSON" 2>/dev/null || true)"
    _prev_at="$(jq -r '.installedAt // empty' "$INSTALLED_JSON" 2>/dev/null || true)"
    if [ "$_prev_ver" = "$KIT_VERSION" ] && [ -n "$_prev_at" ]; then _installed_at="$_prev_at"; fi
  fi
  cat > "$INSTALLED_JSON" <<EOF
{
  "kitVersion": "$KIT_VERSION",
  "kitOrigin": "$_kit_origin",
  "installedAt": "$_installed_at",
  "installedCommands": $_cmd_json
}
EOF
  ok "installed.json 작성 완료"
fi

log "프로젝트 설정 ($HK_CFG_PROJECT_REL)"
if [ $_HK_CFG_EXISTS -eq 1 ]; then
  ok "$HK_CFG_PROJECT_REL 있음 — 쓰지 않음 (사용자 소유)"
elif [ $DRY_RUN -eq 1 ]; then
  echo "${C_DIM}[dry-run]${C_RST} $HK_CFG_PROJECT_REL — 기본값과 다른 값(prefix·gitignore)이 있으면 생성"
else
  # hk_cfg_set 은 기본값을 쓰지 않는다 — 기본값뿐이면 파일이 생기지 않음
  _gi_bool="true"; [ $HK_GITIGNORE -eq 0 ] && _gi_bool="false"
  hk_cfg_set "$HK_CFG_PROJECT" backlogDir "\"$BACKLOG_DIR\"" \
    && hk_cfg_set "$HK_CFG_PROJECT" specsDir "\"$SPECS_DIR\"" \
    && hk_cfg_set "$HK_CFG_PROJECT" gitignore "$_gi_bool" \
    || die "$HK_CFG_PROJECT_REL 작성 실패"
  if [ -f "$HK_CFG_PROJECT" ]; then
    ok "$HK_CFG_PROJECT_REL 작성 (git 에 커밋하세요 — 팀·새 clone 이 같은 설정을 씀)"
  else
    ok "$HK_CFG_PROJECT_REL 생략 — 모두 기본값"
  fi
fi

# state 는 사용자 소유 (spec-31-02) — 없을 때만 만든다. 키트 버전은 installed.json 이 SSOT 라 넣지 않는다.
# 모양은 sources/bin/lib/state.sh state_default_json 과 같다.
log "state 파일 (.claude/state/current.json)"
STATE_FILE="$TARGET/.claude/state/current.json"
if [ -f "$STATE_FILE" ]; then
  ok "state 있음 — 쓰지 않음 (사용자 소유)"
elif [ $DRY_RUN -eq 1 ]; then
  echo "${C_DIM}[dry-run]${C_RST} write $STATE_FILE (없을 때만)"
else
  cat > "$STATE_FILE" <<EOF
{
  "phase": null,
  "spec": null,
  "branch": null,
  "baseBranch": null,
  "mode": "governed",
  "planAccepted": false,
  "lastTestPass": null
}
EOF
  ok "state 생성"
fi

# ============================================================
# 18. AI 인스트럭션 포맷 내보내기 (--export-format)
# ============================================================
_export_ai_instructions() {
  local fmt="$1"
  local src="$KIT_DIR/sources/claude-fragments/CLAUDE.fragment.md"

  [ -z "$fmt" ] || [ "$fmt" = "none" ] && return 0
  [ ! -f "$src" ] && { warn "CLAUDE.fragment.md 없음 — export 건너뜀"; return 0; }

  local dest
  case "$fmt" in
    cursor)
      dest="$TARGET/.cursorrules"
      ;;
    copilot)
      dest="$TARGET/.github/copilot-instructions.md"
      mkdir -p "$TARGET/.github"
      ;;
    *)
      warn "알 수 없는 export-format: $fmt (cursor|copilot 만 지원)"
      return 0
      ;;
  esac

  if [ -f "$dest" ]; then
    warn "이미 존재함 — 덮어쓰기: $dest"
  fi

  if [ $DRY_RUN -eq 0 ]; then
    cp "$src" "$dest"
    log "AI 인스트럭션 내보내기 완료: $dest"
  else
    log "[dry-run] AI 인스트럭션 내보내기: $dest"
  fi
}

_export_ai_instructions "$EXPORT_FORMAT"

# ============================================================
# 19. 결과 출력
# ============================================================
cat <<EOF

${C_GRN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${C_RST}
${C_GRN}설치 완료${C_RST}
${C_GRN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${C_RST}

대상: $TARGET
키트 버전: $KIT_VERSION

다음 단계:
  1) cd $TARGET
  2) ${C_CYN}bash .harness-kit/bin/sdd status${C_RST}    # 상태 확인
  3) Claude Code 새 세션에서 ${C_CYN}/hk-align${C_RST} 호출
  4) 첫 PHASE / SPEC 만들기

문제가 생기면:
  - ${C_CYN}$KIT_DIR/doctor.sh $TARGET${C_RST}  (점검)
  - 제거: ${C_CYN}$KIT_DIR/uninstall.sh $TARGET${C_RST}

EOF
