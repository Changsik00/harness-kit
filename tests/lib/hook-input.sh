#!/usr/bin/env bash
# tests/lib/hook-input.sh — Claude Code 와 같은 방식으로 hook 을 부르는 헬퍼 (spec-x-hook-input-delivery)
#
# Claude Code 는 도구 입력을 환경변수가 아니라 stdin JSON 으로 준다. 테스트가 다른 길로 입력을 넣으면
# 실제로는 동작하지 않는 hook 이 통과한다(RCA-002). hook 을 부르는 테스트는 이 헬퍼를 쓴다.
#
# source 만으로 부작용 없음. jq 필요. bash 3.2.

# hook 파일을 직접 부를 때 쓰는 입력: hook_json <command|file_path> <값> | bash <hook>
hook_json() {
  jq -nc --arg k "$1" --arg v "$2" --arg cwd "$PWD" \
    '{hook_event_name: "PreToolUse", cwd: $cwd, tool_input: {($k): $v}}'
}

# 설치된 settings.json 에 등록된 PreToolUse 명령을 Claude Code 처럼 실행한다.
#   run_registered <프로젝트> <도구 이름> <command|file_path> <값> [실행 폴더]
# 결과:
#   HK_BLOCKED  1 = 하나라도 exit 2 (도구 호출이 막힘)
#   HK_SEEN     모델에 보이는 글자 (막힌 hook 의 stderr + additionalContext)
#   HK_BROKEN   실행되지 못한 명령 (exit 0·2 가 아닌 것)
#   HK_COUNT    실행한 명령 수
run_registered() {
  local proj="$1" tool="$2" key="$3" val="$4" cwd="${5:-$1}"
  local cmds cmd payload out rc errf
  HK_BLOCKED=0; HK_SEEN=""; HK_BROKEN=""; HK_COUNT=0
  payload="$(cd "$cwd" && hook_json "$key" "$val" | jq -c --arg t "$tool" '.tool_name = $t')"
  errf="$(mktemp)"
  cmds="$(jq -r --arg t "$tool" '
    .hooks.PreToolUse[]? | select((.matcher // "") as $m | $m == "" or $m == "*" or ($t | test("^(" + $m + ")$")))
    | .hooks[]?.command' "$proj/.claude/settings.json")"
  while IFS= read -r cmd; do
    [ -n "$cmd" ] || continue
    HK_COUNT=$((HK_COUNT + 1))
    rc=0
    out="$(cd "$cwd" && printf '%s' "$payload" \
      | env -u HARNESS_HOOK_MODE -u HARNESS_GIT_HOOK_MODE CLAUDE_PROJECT_DIR="$proj" sh -c "$cmd" 2>"$errf")" || rc=$?
    case "$rc" in
      0) HK_SEEN="$HK_SEEN$(printf '%s' "$out" | jq -r '.hookSpecificOutput.additionalContext // empty' 2>/dev/null)" ;;
      2) HK_BLOCKED=1; HK_SEEN="$HK_SEEN$(cat "$errf")" ;;
      *) HK_BROKEN="$HK_BROKEN [$rc] $cmd" ;;
    esac
  done <<EOC
$cmds
EOC
  rm -f "$errf"
}
