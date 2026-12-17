#!/usr/bin/env bash
# bin/sdd 공통 라이브러리
# bash 3.2+ 호환 (macOS 1차 타깃 — 4+ 전용 기능 미사용)

# 색상
if [ -t 1 ]; then
  C_RED=$'\033[31m'; C_GRN=$'\033[32m'; C_YLW=$'\033[33m'
  C_BLU=$'\033[34m'; C_CYN=$'\033[36m'; C_MAG=$'\033[35m'
  C_DIM=$'\033[2m'; C_BLD=$'\033[1m'; C_RST=$'\033[0m'
else
  C_RED=""; C_GRN=""; C_YLW=""; C_BLU=""; C_CYN=""; C_MAG=""; C_DIM=""; C_BLD=""; C_RST=""
fi

log()  { echo "${C_CYN}[sdd]${C_RST} $*"; }
ok()   { echo "${C_GRN}✓${C_RST} $*"; }
warn() { echo "${C_YLW}⚠${C_RST} $*" >&2; }
err()  { echo "${C_RED}✗${C_RST} $*" >&2; }
die()  { err "$*"; exit 1; }

# 프로젝트 루트 찾기 (CWD 부터 위로 올라가며 .harness-kit/ 디렉토리가 있는 위치를 루트로 결정)
# 파일시스템 앵커링 방식 — 설정 파일의 절대경로(옛 rootDir)에 의존하지 않음.
# 표지: 설치 메타(installed.json) 또는 state. 사용자 설정 파일(.claude/harness*.json)은
# 키트 없이 clone 에도 있으므로 표지로 쓰지 않는다.
sdd_find_root() {
  local d="${1:-$PWD}"
  local depth=0
  while [ "$d" != "/" ] && [ $depth -lt 10 ]; do
    if [ -f "$d/.harness-kit/installed.json" ] || \
       [ -f "$d/.claude/state/current.json" ]; then
      echo "$d"
      return 0
    fi
    d="$(dirname "$d")"
    depth=$((depth + 1))
  done
  return 1
}

SDD_ROOT="$(sdd_find_root)" || die "프로젝트 루트를 찾지 못했습니다 (.harness-kit/installed.json 또는 .claude/state/current.json 필요)"
SDD_STATE="$SDD_ROOT/.claude/state/current.json"
SDD_BACKLOG="$SDD_ROOT/backlog"
SDD_SPECS="$SDD_ROOT/specs"
SDD_AGENT="$SDD_ROOT/.harness-kit/agent"
SDD_TEMPLATES="$SDD_ROOT/.harness-kit/agent/templates"

# 사용자 설정 파일 (spec-31-02, ADR-010) — 둘 다 사용자 소유, 읽기/쓰기는 lib/config.sh
#   프로젝트 설정  .claude/harness.json        (git 추적)  backlogDir·specsDir·gitignore·precheck·models
#   개인·기기 설정 .claude/harness.local.json  (gitignore) uxMode·directorMode·extensions
SDD_CFG_PROJECT="$SDD_ROOT/.claude/harness.json"
SDD_CFG_LOCAL="$SDD_ROOT/.claude/harness.local.json"

# prefix — 프로젝트 설정에 있으면 backlog/specs 경로 override
if [ -f "$SDD_CFG_PROJECT" ]; then
  if command -v jq >/dev/null 2>&1; then
    _bd=$(jq -r '.backlogDir // "backlog"' "$SDD_CFG_PROJECT" 2>/dev/null)
    _sd=$(jq -r '.specsDir   // "specs"'  "$SDD_CFG_PROJECT" 2>/dev/null)
  else
    # jq 없음 — 들여쓰기된 JSON 도 읽도록 공백 허용
    _bd=$(grep -o '"backlogDir"[[:space:]]*:[[:space:]]*"[^"]*"' "$SDD_CFG_PROJECT" 2>/dev/null | sed 's/.*"\([^"]*\)"$/\1/')
    _sd=$(grep -o '"specsDir"[[:space:]]*:[[:space:]]*"[^"]*"'   "$SDD_CFG_PROJECT" 2>/dev/null | sed 's/.*"\([^"]*\)"$/\1/')
  fi
  SDD_BACKLOG="$SDD_ROOT/${_bd:-backlog}"
  SDD_SPECS="$SDD_ROOT/${_sd:-specs}"
fi

# slug 검증
sdd_slug_ok() {
  local s="$1"
  echo "$s" | grep -qE '^[a-z][a-z0-9-]{1,40}$'
}

# ─────────────────────────────────────────────────────────
# Marker section helpers
# 마커 형식: <!-- sdd:<name>:start --> ... <!-- sdd:<name>:end -->
# ─────────────────────────────────────────────────────────

# 마커 함수의 공통 부분: awk 프로그램으로 파일을 고쳐 쓴다. 실패하면 원래 파일을 두고 임시 파일을 지운다.
# 글은 환경변수(HK_*)로 넘긴다. awk -v 는 역슬래시를 해석하고, macOS awk 는 줄바꿈이 있으면 실패한다 (RCA-007).
_marker_rewrite() {
  local file="$1" prog="$2"
  if awk "$prog" "$file" > "$file.tmp"; then
    mv "$file.tmp" "$file"
  else
    rm -f "$file.tmp"
    return 1
  fi
}

# 마커 사이에 한 줄 append (end 마커 직전).
# - 동일 라인이 영역 내부에 이미 있으면 영역 단위로 append 생략 (멱등).
# - 같은 이름의 마커 쌍이 여러 개 있어도 각 영역마다 독립적으로 멱등 보장.
# - 마커가 부재한 파일에서는 stderr warn + rc=1 (silent no-op 회피).
sdd_marker_append() {
  local file="$1" name="$2" line="$3"
  [ -f "$file" ] || die "파일 없음: $file"
  local start="<!-- sdd:${name}:start -->"
  local end="<!-- sdd:${name}:end -->"

  # 마커 부재 사전 체크 — silent no-op 회피
  if ! grep -qF "$start" "$file" 2>/dev/null || ! grep -qF "$end" "$file" 2>/dev/null; then
    echo "warn: 마커 영역 부재 (sdd:${name}) — append 생략: $file" >&2
    return 1
  fi

  HK_S="$start" HK_E="$end" HK_LINE="$line" _marker_rewrite "$file" '
    BEGIN { s = ENVIRON["HK_S"]; e = ENVIRON["HK_E"]; ln = ENVIRON["HK_LINE"]; in_section = 0; found = 0 }
    $0 == s && !in_section { in_section = 1; found = 0; print; next }
    $0 == e && in_section {
      if (!found) print ln
      in_section = 0
      found = 0
      print; next
    }
    in_section && $0 == ln { found = 1 }
    { print }
  '
}

# 마커 사이를 지정 콘텐츠로 교체 (멀티라인 가능)
sdd_marker_replace() {
  local file="$1" name="$2" content="$3"
  [ -f "$file" ] || die "파일 없음: $file"
  local start="<!-- sdd:${name}:start -->"
  local end="<!-- sdd:${name}:end -->"
  HK_S="$start" HK_E="$end" HK_TEXT="$content" _marker_rewrite "$file" '
    BEGIN { s = ENVIRON["HK_S"]; e = ENVIRON["HK_E"]; c = ENVIRON["HK_TEXT"]; in_section = 0 }
    $0 == s { print; print c; in_section = 1; next }
    $0 == e { in_section = 0; print; next }
    !in_section { print }
  '
}

# 마커 사이의 한 줄을 다른 한 줄로 교체 (정확 매치)
# 매치 못 찾으면 아무 변경 없음
sdd_marker_update_row() {
  local file="$1" name="$2" needle="$3" newline="$4"
  [ -f "$file" ] || die "파일 없음: $file"
  local start="<!-- sdd:${name}:start -->"
  local end="<!-- sdd:${name}:end -->"
  HK_S="$start" HK_E="$end" HK_NEEDLE="$needle" HK_LINE="$newline" _marker_rewrite "$file" '
    BEGIN { s = ENVIRON["HK_S"]; e = ENVIRON["HK_E"]; needle = ENVIRON["HK_NEEDLE"]; newline = ENVIRON["HK_LINE"]; in_section = 0 }
    $0 == s { in_section = 1; print; next }
    $0 == e { in_section = 0; print; next }
    in_section && index($0, needle) > 0 { print newline; next }
    { print }
  '
}

# 마커 영역 내부에서 needle 검색 — exit 0 (찾음) / 1 (못찾음)
sdd_marker_grep() {
  local file="$1" name="$2" needle="$3"
  [ -f "$file" ] || return 1
  local start="<!-- sdd:${name}:start -->"
  local end="<!-- sdd:${name}:end -->"
  HK_S="$start" HK_E="$end" HK_NEEDLE="$needle" awk '
    BEGIN { s = ENVIRON["HK_S"]; e = ENVIRON["HK_E"]; n = ENVIRON["HK_NEEDLE"]; in_section = 0; found = 0 }
    $0 == s { in_section = 1; next }
    $0 == e { in_section = 0; next }
    in_section && index($0, n) > 0 { found = 1 }
    END { exit (found ? 0 : 1) }
  ' "$file"
}
