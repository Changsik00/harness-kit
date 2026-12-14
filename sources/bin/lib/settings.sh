#!/usr/bin/env bash
# lib/settings.sh — .claude/settings.json 의 키트 항목 식별·머지·제거 (spec-31-03, ADR-010)
#
# settings.json 은 키트 항목과 사용자 항목이 섞인 파일이다. 키트 항목을 이벤트 이름이 아니라
# 명령으로 식별해 그 항목만 교체·제거하고, 사용자 항목은 어느 이벤트·matcher 그룹에 있든 둔다.
#
# 키트 hook = 다음 중 하나
#   (a) 명령에 키트 hook 디렉토리 경로: .harness-kit/hooks/ 또는 옛 scripts/harness/hooks/
#       (앞에 "$CLAUDE_PROJECT_DIR"/·절대경로·"bash " 가 붙어도 인식)
#   (b) 현재 fragment 의 명령과 정확히 같음
#   (c) 은퇴 목록(settings.retired.json .hookCommands)의 명령과 정확히 같음
# 키트 권한 정리 = 은퇴 목록(.permissions)에 있는 규칙을 사용자 파일에서 지움 (키트가 넣었다 뺀 것)
#
# 쓰기는 임시 파일에 만든 뒤 기존 파일에 내용만 덮어쓴다 — 파일 모드·소유자 유지.
# source 만으로 부작용 없음. jq 필요. bash 3.2.

# jq 공통 정의. 입력 변수: $kitf[0] = fragment, $retf[0] = 은퇴 목록
_HK_SETTINGS_JQ_DEFS='
def kit_cmds: [($kitf[0].hooks // {})[][]?.hooks[]?.command // empty];
def ret_cmds: ($retf[0].hookCommands // []);
def is_kit_cmd($kc; $rc):
  . as $c
  | ($c | test("(^|[^A-Za-z0-9_.-])(\\.harness-kit|scripts/harness)/hooks/"))
    or any($kc[]; . == $c)
    or any($rc[]; . == $c);
def strip_hooks:
  kit_cmds as $kc | ret_cmds as $rc
  | if (.hooks | type) == "object" then
      .hooks |= with_entries(
        .value |= (
          if type == "array" then
            [ .[]
              | if (type == "object") and ((.hooks | type) == "array") then
                  .hooks |= map(select(((.command // "") | is_kit_cmd($kc; $rc)) | not))
                else . end
              | select((type != "object") or ((.hooks | type) != "array") or ((.hooks | length) > 0))
            ]
          else . end)
        | select((.value | type) != "array" or (.value | length) > 0))
    else . end
  | if (.hooks | type) == "object" and (.hooks | length) == 0 then del(.hooks) else . end;
def strip_retired_perms:
  ($retf[0].permissions // {}) as $rp
  | if (.permissions | type) == "object" then
      .permissions |= reduce ("allow", "ask", "deny") as $k (.;
        if (.[$k] | type) == "array" then
          .[$k] |= map(. as $p | select(any(($rp[$k] // [])[]; . == $p) | not))
        else . end)
    else . end;
'

# 은퇴 목록 파일이 없으면 빈 목록으로
_hk_settings_retired_or_empty() {  # <retired> → 경로 출력
  if [ -f "$1" ]; then echo "$1"; else echo "/dev/null"; fi
}

# jq 필터를 적용해 settings 를 갱신 (내용만 덮어씀)
_hk_settings_apply() {  # <settings> <fragment> <retired> <filter>
  local settings="$1" fragment="$2" retired filter="$4" tmp
  retired="$(_hk_settings_retired_or_empty "$3")"
  tmp="$(mktemp "${TMPDIR:-/tmp}/hk-settings.XXXXXX")" || return 1
  if [ "$retired" = "/dev/null" ]; then
    jq --slurpfile kitf "$fragment" --argjson retf '[{}]' "$_HK_SETTINGS_JQ_DEFS $filter" "$settings" > "$tmp" 2>/dev/null \
      || { rm -f "$tmp"; return 1; }
  else
    jq --slurpfile kitf "$fragment" --slurpfile retf "$retired" "$_HK_SETTINGS_JQ_DEFS $filter" "$settings" > "$tmp" 2>/dev/null \
      || { rm -f "$tmp"; return 1; }
  fi
  cat "$tmp" > "$settings" || { rm -f "$tmp"; return 1; }
  rm -f "$tmp"
}

# 사용자 settings 에 남아 있는 은퇴 권한 목록 ("<allow|ask|deny> <규칙>" 한 줄씩)
# hk_settings_retired_in <settings> <retired>
hk_settings_retired_in() {
  [ -f "$1" ] && [ -f "$2" ] || return 0
  jq -r --slurpfile retf "$2" '
    ($retf[0].permissions // {}) as $rp
    | (.permissions // {}) as $up
    | ("allow", "ask", "deny") as $k
    | ($up[$k] // [])[] as $p
    | select(any(($rp[$k] // [])[]; . == $p))
    | "\($k) \($p)"' "$1" 2>/dev/null
}

# install 머지: 키트 hook·은퇴 권한 제거 → 키트 그룹을 각 이벤트 앞에, 권한은 합집합.
# 이벤트 순서: fragment 이벤트(fragment 순) 다음 사용자 전용 이벤트(기존 순). 그 밖의 키는 그대로.
# hk_settings_merge <settings> <fragment> <retired>
hk_settings_merge() {
  _hk_settings_apply "$1" "$2" "$3" '
    strip_hooks | strip_retired_perms
    | $kitf[0] as $kit
    | .permissions = (
        (.permissions // {})
        | .allow = (((.allow // []) + ($kit.permissions.allow // [])) | unique)
        | (if $kit.permissions.deny then .deny = (((.deny // []) + $kit.permissions.deny) | unique) else . end)
        | (if $kit.permissions.ask  then .ask  = (((.ask  // []) + $kit.permissions.ask)  | unique) else . end)
      )
    | (.hooks // {}) as $uh | ($kit.hooks // {}) as $kh
    | .hooks = (
        ($kh | with_entries(.value = (.value + (($uh[.key] // []) | if type == "array" then . else [] end))))
        + ($uh | with_entries(select(.key as $k | ($kh | has($k)) | not)))
      )
    | if (.hooks | length) == 0 then del(.hooks) else . end
  '
}

# uninstall: 키트 hook 만 제거 (권한은 손대지 않음 — 사용자 권한과 구분 불가)
# hk_settings_strip <settings> <fragment> <retired>
hk_settings_strip() {
  _hk_settings_apply "$1" "$2" "$3" 'strip_hooks'
}
