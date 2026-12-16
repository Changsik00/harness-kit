#!/usr/bin/env bash
# PreToolUse hook (matcher: Bash)
# 목적: main 브랜치에서 git commit / git push 를 차단 (constitution §10.1)
#
# 기본 block. HARNESS_HOOK_MODE_BRANCH=warn|off 로 조정.
# 사람이 터미널에서 하는 커밋은 보지 않는다 (Claude Code 의 명령만).

# 자기 자신 위치에서 lib 찾기
HOOK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=_lib.sh
source "$HOOK_DIR/_lib.sh"
hook_resolve_mode "BRANCH" "block"

cmd="$(hook_tool_input command)"
[ -z "$cmd" ] && exit 0
hook_has_git "commit|push" "$cmd" || exit 0

# 그 폴더에서 작업하면 안 되는 브랜치면 이름을 출력하고 0.
# 키트가 없는 저장소와 커밋이 하나도 없는 저장소(첫 커밋)는 대상이 아니다.
_protected_branch() {
  local top b
  top="$(git -C "$1" rev-parse --show-toplevel 2>/dev/null)" || return 1
  [ -d "$top/.harness-kit" ] || return 1
  git -C "$1" rev-parse -q --verify HEAD >/dev/null 2>&1 || return 1
  b="$(git -C "$1" branch --show-current 2>/dev/null)"
  case "$b" in main|master) printf '%s' "$b"; return 0 ;; esac
  return 1
}

# push 구간이 main 을 올리면 0. 대상이 명시됐고 main·master·HEAD 가 아니면(태그, 다른 브랜치) 1.
_push_hits_main() (
  set -f
  # shellcheck disable=SC2086
  set -- $1
  shift 2
  skip=0; pos=0; tags=0
  for tok; do
    [ "$skip" = 1 ] && { skip=0; continue; }
    tok="${tok//[\"\']/}"
    case "$tok" in
      "|"|"#"*|"&") break ;;
      --tags) tags=1 ;;
      -o|--push-option|--repo|--receive-pack|--exec|">"|">>"|"2>"|"<") skip=1 ;;
      -*|*">"*|*"<"*) ;;
      *)
        pos=$((pos + 1))
        [ "$pos" -eq 1 ] && continue          # 원격 이름
        tok="${tok##*:}"; tok="${tok#+}"; tok="${tok#refs/heads/}"
        case "$tok" in main|master|HEAD|@) return 0 ;; esac ;;
    esac
  done
  [ "$pos" -gt 1 ] && return 1
  [ "$tags" = 1 ] && return 1
  return 0
)

# 구간을 앞에서부터 따라가며 cd 로 옮긴 폴더를 추적한다. 변수 등으로 위치를 알 수 없으면 검사하지 않는다.
dir="$PWD"
while IFS= read -r seg; do
  seg="${seg#"${seg%%[!([:space:]]*}"}"       # 앞 공백과 여는 괄호 제거
  if [[ "$seg" =~ ^cd([[:space:]]+(.*))?$ ]]; then
    to="${BASH_REMATCH[2]}"
    case "$to" in
      \"*) to="${to#\"}"; to="${to%%\"*}" ;;
      \'*) to="${to#\'}"; to="${to%%\'*}" ;;
      *)   to="${to%%[[:space:])]*}" ;;
    esac
    case "$to" in
      ""|-*|"~"*|*'$'*|*'`'*|*'*'*) dir="" ;;
      /*) dir="$to" ;;
      *)  [ -n "$dir" ] && dir="$dir/$to" ;;
    esac
    continue
  fi
  [ -n "$dir" ] || continue
  [[ "$seg" =~ ^git[[:space:]]+(commit|push)([^A-Za-z0-9_-]|$) ]] || continue
  if [ "${BASH_REMATCH[1]}" = "push" ]; then _push_hits_main "$seg" || continue; fi
  branch="$(_protected_branch "$dir")" || continue
  hook_violation \
    "main 브랜치 직접 작업 금지 (constitution §10.1)" \
    "현재 브랜치: $branch" \
    "명령:        $seg" \
    "해결: 작업 브랜치를 만든 뒤 다시 시도" \
    "       git checkout -b spec-{phaseN}-{seq}-{slug}" \
    "이 프로젝트에서 main 커밋을 허용하려면: .claude/settings.json 의 env 에 HARNESS_HOOK_MODE_BRANCH=warn"
done < <(hook_segments "$cmd")

exit 0
