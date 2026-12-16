#!/usr/bin/env bash
# test-rca-flow.sh — spec-32-01: 반복 버그 흐름 (기록 → 알아채기 → 올리기 → 닫기)
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
source "$SCRIPT_DIR/lib/fixture.sh"
source "$SCRIPT_DIR/lib/hook-input.sh"

CLEAN=()
trap 'for d in "${CLEAN[@]:-}"; do [ -n "$d" ] && [ -d "$d" ] && rm -rf "$d"; done' EXIT

PASS=0; FAIL=0
ok()   { echo "  ✅ PASS: $*"; PASS=$((PASS + 1)); }
fail() { echo "  ❌ FAIL: $*"; FAIL=$((FAIL + 1)); }
has()    { if printf '%s' "$2" | grep -qF -- "$3"; then ok "$1"; else fail "$1 — '$3' 없음: $(printf '%s' "$2" | head -c 160)"; fi; }
has_no() { if printf '%s' "$2" | grep -qF -- "$3"; then fail "$1 — '$3' 이 있음"; else ok "$1"; fi; }

# rca <프로젝트> <번호> <status> <date> [본문]
rca() {
  mkdir -p "$1/docs/rca"
  printf -- '---\nid: RCA-%s\ntype: failure-pattern\ndate: %s\nseverity: medium\nstatus: %s\n---\n\n# RCA-%s: 제목\n\n%s\n' \
    "$2" "$4" "$3" "$2" "${5:-본문}" > "$1/docs/rca/RCA-$2-sample.md"
}
status_of() { (cd "$1" && HARNESS_DRIFT_FETCH=0 bash .harness-kit/bin/sdd status --no-drift 2>&1); }

echo "▶ 관리: sdd status 의 미해결 RCA"
P="$(make_fixture)"; CLEAN+=("$P")

has_no "2-1 docs/rca 없음 → 침묵" "$(status_of "$P")" "미해결 RCA"

rca "$P" 001 active 2026-05-15
rca "$P" 002 resolved 2026-06-01
rca "$P" 003 "active      # active | resolved" 2026-07-02
out="$(status_of "$P")"
has "1-1 active 2건만 셈" "$out" "미해결 RCA 2건"
has "1-2 ID 와 시작일" "$out" "RCA-001 (2026-05-15~)"
has "1-3 템플릿 주석이 남은 status 도 읽음" "$out" "RCA-003 (2026-07-02~)"
has_no "1-4 resolved 는 빠짐" "$out" "RCA-002"
has_no "1-5 --brief 에는 나오지 않음" "$(cd "$P" && bash .harness-kit/bin/sdd status --brief 2>&1)" "미해결 RCA"

rca "$P" 001 resolved 2026-05-15 "status: active"
rca "$P" 003 resolved 2026-07-02
has_no "2-2 모두 resolved, 본문에만 status: active → 침묵" "$(status_of "$P")" "미해결 RCA"

printf 'status: active\n' > "$P/docs/rca/RCA-004-no-frontmatter.md"
has_no "3-1 frontmatter 없는 문서는 세지 않음" "$(status_of "$P")" "미해결 RCA"

echo ""
echo "  결과: PASS=$PASS  FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
