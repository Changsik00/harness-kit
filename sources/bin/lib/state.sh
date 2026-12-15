#!/usr/bin/env bash
# state.sh — .claude/state/current.json 읽기/쓰기 헬퍼
# common.sh 가 먼저 source 되어 있어야 함 (SDD_STATE 사용)

# 단일 키 읽기
state_get() {
  local key="$1"
  if [ -f "$SDD_STATE" ]; then
    jq -r ".${key} // empty" "$SDD_STATE" 2>/dev/null
  fi
}

# 기본 state (JSON) — install.sh 절 17 과 같은 모양. state 는 사용자 소유라
# 없어도 동작해야 한다: 읽기는 키 부재 = 기본값, 쓰기는 파일이 없으면 이 값으로 만든다 (spec-31-02).
state_default_json() {
  cat <<'JSON'
{
  "phase": null,
  "spec": null,
  "branch": null,
  "baseBranch": null,
  "mode": "governed",
  "planAccepted": false,
  "lastTestPass": null
}
JSON
}

# state 파일이 없으면 기본 state 로 생성
state_ensure() {
  [ -f "$SDD_STATE" ] && return 0
  mkdir -p "$(dirname "$SDD_STATE")" || die "state 디렉토리 생성 실패: $(dirname "$SDD_STATE")"
  state_default_json > "$SDD_STATE" || die "state 파일 생성 실패: $SDD_STATE"
}

# 단일 키 쓰기 (jq 로 in-place)
# 단순화: bool/null 만 raw 로, 그 외(문자열·숫자·타임스탬프 등)는 모두 --arg 로 안전 처리.
state_set() {
  local key="$1" val="$2"
  state_ensure
  local tmp
  tmp="$(mktemp)"
  case "$val" in
    true|false|null)
      jq ".${key} = ${val}" "$SDD_STATE" > "$tmp"
      ;;
    *)
      jq --arg v "$val" ".${key} = \$v" "$SDD_STATE" > "$tmp"
      ;;
  esac
  mv "$tmp" "$SDD_STATE"
}

# 활성 spec 존재 시 die. --force 처리는 호출자가 사전 수행 (가드 호출 자체를 skip).
# action: 호출 명령 이름 (예: "phase activate", "phase new", "spec new")
die_if_active_spec() {
  local action="$1"
  local active
  active="$(state_get spec)"
  if [ -n "$active" ] && [ "$active" != "null" ]; then
    err "활성 spec 존재: $active"
    err ""
    err "${action} 은 활성 spec 컨텍스트를 silent reset 합니다."
    err ""
    err "해결:"
    case "$active" in
      spec-x-*)
        err "  1) spec-x 완료:    sdd specx done ${active#spec-x-}"
        ;;
      *)
        err "  1) SDD-P spec 완료: sdd ship (또는 PR merge 대기)"
        ;;
    esac
    err "  2) 의도적 강제:    --force 플래그 추가"
    exit 1
  fi
}

# 전체 state 출력
state_dump() {
  if [ -f "$SDD_STATE" ]; then
    cat "$SDD_STATE"
  else
    echo '{}'
  fi
}

# 현재 phase 의 단일 파일 경로 (없으면 실패)
# phase 는 "phase-{N}" 형식, 파일은 backlog/phase-{N}.md
state_phase_file() {
  local p
  p="$(state_get phase)"
  [ -z "$p" ] || [ "$p" = "null" ] && return 1
  echo "$SDD_BACKLOG/${p}.md"
}

# 현재 spec 디렉토리 경로
# spec 은 "spec-{phaseN}-{seq}-{slug}" 형식, 디렉토리는 specs/spec-{phaseN}-{seq}-{slug}/
state_spec_dir() {
  local s
  s="$(state_get spec)"
  [ -z "$s" ] || [ "$s" = "null" ] && return 1
  echo "$SDD_SPECS/$s"
}

# queue.md 경로
state_queue_file() {
  echo "$SDD_BACKLOG/queue.md"
}
