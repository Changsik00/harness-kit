#!/usr/bin/env bash
# config.sh — 사용자 설정 파일 읽기/쓰기 (spec-31-02, ADR-010)
#
#   프로젝트 설정  .claude/harness.json        (git 추적)  backlogDir·specsDir·gitignore·precheck·models
#   개인·기기 설정 .claude/harness.local.json  (gitignore) uxMode·directorMode·extensions
#
# 두 파일은 사용자 소유다 — 키트(install)는 덮어쓰지 않는다.
# 파일엔 기본값과 다른 값만 둔다. 기본값은 hk_cfg_default 한 곳에.
#
# source 만으로는 부작용이 없다. common.sh 에 의존하지 않으므로 install.sh 도 source 한다.
# 필요 도구: jq

HK_CFG_PROJECT_REL=".claude/harness.json"
HK_CFG_LOCAL_REL=".claude/harness.local.json"

# 키의 기본값 (JSON). 모르는 키는 null.
hk_cfg_default() {
  case "$1" in
    uxMode)       echo '"interactive"' ;;
    directorMode) echo 'false' ;;
    precheck)     echo '[]' ;;
    gitignore)    echo 'true' ;;
    backlogDir)   echo '"backlog"' ;;
    specsDir)     echo '"specs"' ;;
    models)       echo '{"director":"opus","worker":"sonnet","scout":"haiku"}' ;;
    extensions)   echo '{}' ;;
    *)            echo 'null' ;;
  esac
}

# 키가 속한 파일 (프로젝트 루트 기준 상대 경로)
hk_cfg_rel() {
  case "$1" in
    uxMode|directorMode|extensions) echo "$HK_CFG_LOCAL_REL" ;;
    *)                              echo "$HK_CFG_PROJECT_REL" ;;
  esac
}

# 값 읽기 (compact JSON). 파일·키가 없거나 읽기 실패면 기본값.
# hk_cfg_json <file> <key>
hk_cfg_json() {
  local file="$1" key="$2" v=""
  if [ -f "$file" ]; then
    v=$(jq -c --arg k "$key" 'if type == "object" and has($k) then .[$k] else empty end' "$file" 2>/dev/null) || v=""
  fi
  [ -n "$v" ] || v="$(hk_cfg_default "$key")"
  echo "$v"
}

# 값 읽기 (문자열은 따옴표 없이, 그 외는 JSON 그대로).
# hk_cfg_get <file> <key>
hk_cfg_get() {
  hk_cfg_json "$1" "$2" | jq -r 'if type == "string" then . else tojson end'
}

# 파일 안에 키가 있는지
# hk_cfg_has <file> <key>
hk_cfg_has() {
  [ -f "$1" ] && jq -e --arg k "$2" 'type == "object" and has($k)' "$1" >/dev/null 2>&1
}

# 파일에 JSON 필터 적용 (임시 파일 + mv). 결과가 {} 면 파일 삭제.
# _hk_cfg_apply <file> <jq-filter> [jq 인자...]
_hk_cfg_apply() {
  local file="$1" filter="$2"; shift 2
  local src="{}" tmp out
  [ -f "$file" ] && src="$file"
  tmp="$(mktemp "${TMPDIR:-/tmp}/hk-cfg.XXXXXX")" || return 1
  if [ "$src" = "{}" ]; then
    out=$(echo '{}' | jq "$@" "$filter" 2>/dev/null) || { rm -f "$tmp"; return 1; }
  else
    out=$(jq "$@" "$filter" "$src" 2>/dev/null) || { rm -f "$tmp"; return 1; }
  fi
  if [ "$(echo "$out" | jq -c . 2>/dev/null)" = "{}" ]; then
    rm -f "$tmp" "$file"
    return 0
  fi
  mkdir -p "$(dirname "$file")" || { rm -f "$tmp"; return 1; }
  # mktemp 는 600 으로 만든다 — 일반 설정 파일 권한으로 (프로젝트 파일은 git 추적 대상)
  echo "$out" > "$tmp" && chmod 644 "$tmp" && mv "$tmp" "$file"
}

# 값 쓰기. 기본값과 같으면 키를 지운다 (파일엔 기본값과 다른 값만).
# hk_cfg_set <file> <key> <json-value>
hk_cfg_set() {
  local file="$1" key="$2" val="$3" def
  def="$(hk_cfg_default "$key")"
  if [ "$(echo "$val" | jq -S -c . 2>/dev/null)" = "$(echo "$def" | jq -S -c .)" ]; then
    hk_cfg_del "$file" "$key"
    return $?
  fi
  _hk_cfg_apply "$file" '.[$k] = $v' --arg k "$key" --argjson v "$val"
}

# 키 삭제. 파일이 없거나 키가 없으면 아무것도 안 함.
# hk_cfg_del <file> <key>
hk_cfg_del() {
  local file="$1" key="$2"
  hk_cfg_has "$file" "$key" || return 0
  _hk_cfg_apply "$file" 'del(.[$k])' --arg k "$key"
}

# 원천 파일의 키를 대상 파일로 옮긴다 — 대상에 이미 있으면 덮지 않고, 기본값이면 버린다.
# 어느 쪽이든 원천에서는 지운다. (원천이 {} 가 되어도 파일은 지우지 않는다 — 호출자 몫)
# _hk_cfg_move <src> <key> <dst>
_hk_cfg_move() {
  local src="$1" key="$2" dst="$3" val tmp
  hk_cfg_has "$src" "$key" || return 0
  if ! hk_cfg_has "$dst" "$key"; then
    val=$(jq -c --arg k "$key" '.[$k]' "$src" 2>/dev/null) || return 1
    hk_cfg_set "$dst" "$key" "$val" || return 1
  fi
  tmp="$(mktemp "${TMPDIR:-/tmp}/hk-cfg.XXXXXX")" || return 1
  jq --arg k "$key" 'del(.[$k])' "$src" > "$tmp" 2>/dev/null && chmod 644 "$tmp" && mv "$tmp" "$src" || { rm -f "$tmp"; return 1; }
}

# 기존 설치의 설정을 범위별 두 파일로 옮긴다. 여러 번 실행해도 결과가 같다.
#   .harness-kit/installed.json      uxMode·directorMode·precheck·extensions → 키별 파일, 원천에서 삭제
#   .harness-kit/harness.config.json backlogDir·specsDir·gitignore·models   → 프로젝트 파일, 원천 파일 삭제
#   harness.config.json (루트, 옛 폴백 위치) models → 프로젝트 파일 (읽기만, 파일은 사용자 것이라 남김)
#   .claude/state/current.json       kitVersion·installedAt 사본 삭제 (SSOT 는 installed.json — 0.9.0)
# hk_cfg_migrate <root>
hk_cfg_migrate() {
  local root="$1" key
  local inst="$root/.harness-kit/installed.json"
  local legacy="$root/.harness-kit/harness.config.json"
  local rootcfg="$root/harness.config.json"

  if [ -f "$inst" ]; then
    for key in uxMode directorMode precheck extensions; do
      _hk_cfg_move "$inst" "$key" "$root/$(hk_cfg_rel "$key")" || return 1
    done
  fi

  if [ -f "$legacy" ]; then
    for key in backlogDir specsDir gitignore models; do
      _hk_cfg_move "$legacy" "$key" "$root/$(hk_cfg_rel "$key")" || return 1
    done
    rm -f "$legacy"
  fi

  if [ -f "$rootcfg" ] && hk_cfg_has "$rootcfg" models && ! hk_cfg_has "$root/$HK_CFG_PROJECT_REL" models; then
    hk_cfg_set "$root/$HK_CFG_PROJECT_REL" models "$(jq -c '.models' "$rootcfg")" || return 1
  fi

  # state 는 사용자 소유 — 낡는 설치 메타 사본만 지운다 (나머지 키는 그대로)
  local state="$root/.claude/state/current.json" tmp
  if hk_cfg_has "$state" kitVersion || hk_cfg_has "$state" installedAt; then
    tmp="$(mktemp "${TMPDIR:-/tmp}/hk-cfg.XXXXXX")" || return 1
    jq 'del(.kitVersion, .installedAt)' "$state" > "$tmp" 2>/dev/null && chmod 644 "$tmp" && mv "$tmp" "$state" \
      || { rm -f "$tmp"; return 1; }
  fi
  return 0
}
