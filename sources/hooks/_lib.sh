#!/usr/bin/env bash
# harness-kit hook 공통 라이브러리
# 각 hook 스크립트가 source 합니다.
#
# 환경변수:
#   HARNESS_HOOK_MODE            글로벌 모드: warn (기본) / block / off
#   HARNESS_HOOK_MODE_{NAME}    per-hook 모드 (우선순위 높음)
#                               NAME = BRANCH, PLAN_ACCEPT, TEST_PASSED,
#                                      COMMIT_MSG, SCOPE, TASK_CHECKBOX,
#                                      DIFF_SIZE, SECRETS
#
#   모드 값:
#     warn  : 위반 발견 시 메시지를 모델에 보이게 출력하고 exit 0 (통과)
#     block : 위반 발견 시 stderr 메시지 출력하고 exit 2 (차단)
#     off   : hook 자체를 사실상 비활성 (exit 0 즉시)
#
# 호출 방식 두 가지:
#   Claude Code (PreToolUse)  입력은 stdin JSON, 프로젝트 위치는 $CLAUDE_PROJECT_DIR
#   git hook                  HARNESS_GIT_HOOK_MODE=1. 입력 없음 — stdin 을 읽지 않는다

set -uo pipefail

# 현재 스크립트의 디렉토리를 반환 (bash 3.2+)
_script_dir() {
  cd "$(dirname "${BASH_SOURCE[0]}")" && pwd
}

# Per-hook 모드 해석: HARNESS_HOOK_MODE_{NAME} → HARNESS_HOOK_MODE → default
# 사용법: source _lib.sh 직후, hook_resolve_mode "HOOK_NAME" "default_mode" 호출
hook_resolve_mode() {
  local hook_name="$1"     # e.g. BRANCH, PLAN_ACCEPT, TEST_PASSED
  local default_mode="$2"  # e.g. block, warn
  local per_hook_var="HARNESS_HOOK_MODE_${hook_name}"
  local per_hook_val
  eval "per_hook_val=\${$per_hook_var:-}"

  if [ -n "$per_hook_val" ]; then
    HARNESS_HOOK_MODE="$per_hook_val"
  elif [ -z "${HARNESS_HOOK_MODE:-}" ]; then
    HARNESS_HOOK_MODE="$default_mode"
  fi
  export HARNESS_HOOK_MODE
  [ "$HARNESS_HOOK_MODE" != "off" ] || exit 0   # hook 하나만 끈 경우
}

# off 모드 → 즉시 통과 (hook_resolve_mode 호출 전에도 글로벌로 off 가능)
if [ "${HARNESS_HOOK_MODE:-}" = "off" ]; then
  exit 0
fi

# 색상 (stderr 가 TTY 인 경우만)
if [ -t 2 ]; then
  HC_RED=$'\033[31m'; HC_YLW=$'\033[33m'; HC_DIM=$'\033[2m'; HC_RST=$'\033[0m'
else
  HC_RED=""; HC_YLW=""; HC_DIM=""; HC_RST=""
fi

# 프로젝트 루트. Claude Code 는 세션의 현재 폴더에서 hook 을 실행하므로 pwd 는 하위 폴더일 수 있다.
if [ "${HARNESS_GIT_HOOK_MODE:-0}" != "1" ] && [ -n "${CLAUDE_PROJECT_DIR:-}" ]; then
  HARNESS_ROOT="$CLAUDE_PROJECT_DIR"
else
  HARNESS_ROOT="$(pwd)"
fi
HARNESS_STATE_FILE="$HARNESS_ROOT/.claude/state/current.json"

# 위반 신호: warn 모드면 0 (통과), block 모드면 2 (차단)
# exit 0 의 stderr 는 모델에 보이지 않는다. warn 은 같은 내용을 additionalContext 로도 보낸다
# (exit 2 의 stderr 는 모델에 보인다). git hook 은 stderr 가 그대로 git 출력에 나온다.
# 모델에 보이는 글은 대화를 차지하므로 항목마다 300자에서 자른다 (실행한 명령이 통째로 들어오는 경우).
hook_violation() {
  local title="$1"; shift
  local mode="${HARNESS_HOOK_MODE:-warn}" line text
  local -a lines
  lines=()
  for line in "$@"; do
    [ "${#line}" -gt 300 ] && line="${line:0:300}… (생략)"
    lines+=("$line")
  done

  case "$mode" in
    block)
      echo "${HC_RED}❌ [hook:block] $title${HC_RST}" >&2
      ;;
    warn|*)
      echo "${HC_YLW}⚠ [hook:warn] $title${HC_RST}" >&2
      ;;
  esac

  for line in ${lines[@]+"${lines[@]}"}; do
    echo "${HC_DIM}   $line${HC_RST}" >&2
  done
  echo "${HC_DIM}   (mode=$mode — 전환: HARNESS_HOOK_MODE=block 또는 HARNESS_HOOK_MODE_{HOOK}=block)${HC_RST}" >&2

  if [ "$mode" = "block" ]; then
    exit 2
  fi
  if [ "${HARNESS_GIT_HOOK_MODE:-0}" != "1" ]; then
    text="[hook:warn] $title"
    for line in ${lines[@]+"${lines[@]}"}; do text="$text"$'\n'"  $line"; done
    jq -nc --arg t "$text" \
      '{hookSpecificOutput: {hookEventName: "PreToolUse", additionalContext: $t}}' 2>/dev/null || true
  fi
  exit 0
}

# state 파일에서 키 읽기 (없으면 빈 문자열)
hook_state() {
  local key="$1"
  if [ -f "$HARNESS_STATE_FILE" ] && command -v jq >/dev/null 2>&1; then
    jq -r ".${key} // empty" "$HARNESS_STATE_FILE" 2>/dev/null || echo ""
  fi
}

# 명령을 &&, ||, ;, 줄바꿈에서 나눠 한 줄씩 출력. 따옴표 안의 구분자도 나눈다(휴리스틱).
# 줄 끝이 \ 면 다음 줄과 이어진 한 명령이다.
# 파이프(|)는 나누지 않는다 — grep 패턴의 \| 를 명령으로 잘못 본다.
hook_segments() {
  printf '%s\n' "$1" | awk '{
    cont = sub(/\\$/, " ")
    gsub(/&&|\|\||;/, "\n")
    printf "%s%s", $0, (cont ? "" : "\n")
  }'
}

# 명령 안에 `git <하위명령>` 실행이 있으면 0. 예: hook_has_git "commit|push" "$cmd"
# 구간 맨 앞의 git 만 본다. `HARNESS_HOOK_MODE=off git commit`(문서화된 우회)과 `git -C`(의도적 미감지)는 통과.
hook_has_git() {
  hook_segments "$2" | grep -qE "^[[:space:]]*git[[:space:]]+($1)([^A-Za-z0-9_-]|\$)"
}

# Claude Code 가 stdin JSON 으로 준 도구 입력에서 키 하나를 읽는다. 없으면 빈 문자열.
# 입력 방식은 이것 하나뿐이다 — 테스트용 다른 길을 두면 실제로는 동작하지 않아도 통과한다 (RCA-002).
# stdin 은 한 번만 읽을 수 있으므로 hook 하나에서 한 번만 부른다.
hook_tool_input() {
  local key="$1"   # e.g. command, file_path
  [ "${HARNESS_GIT_HOOK_MODE:-0}" = "1" ] && return 0
  [ -t 0 ] && return 0
  jq -r --arg k "$key" '.tool_input[$k] // empty' 2>/dev/null || true
}
