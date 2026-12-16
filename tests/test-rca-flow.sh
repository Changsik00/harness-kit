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

echo "▶ 기록: fix 커밋의 원인 안내 (등록된 hook 을 실제 입력으로)"
git -C "$P" checkout -q -B feature-x
NOTE="fix 커밋에 원인이 없음"
seen() { run_registered "$P" Bash command "$1"; printf '%s' "$HK_SEEN"; }   # 모델에 보이는 글자
blocked() { run_registered "$P" Bash command "$1"; echo "$HK_BLOCKED"; }
has "4-1 원인 없는 fix → 안내"          "$(seen 'git commit -m "fix(app): a"')" "$NOTE"
has "4-2 scope 없는 fix"                "$(seen 'git add . && git commit -m "fix: a"')" "$NOTE"
has "4-3 본문은 있지만 원인 없음"        "$(seen 'git commit -m "fix(app): a" -m "설명"')" "$NOTE"
[ "$(blocked 'git commit -m "fix(app): a"')" = 0 ] && ok "4-4 막지 않음" || fail "4-4 막음"
has_no "4-5 여러 -m 에 원인"            "$(seen 'git commit -m "fix(app): a" -m "원인: 이유"')" "$NOTE"
has_no "4-6 한 -m 안의 여러 줄"         "$(seen "$(printf 'git commit -m "fix(app): a\n\n원인: 이유"')")" "$NOTE"
H="$(printf 'git commit -m "$(cat <<%sEOF%s\nfix(app): a\n\n%s\nEOF\n)"' "'" "'" '원인: 이유')"
has_no "4-7 heredoc 에 원인"            "$(seen "$H")" "$NOTE"
has "4-8 heredoc 에 원인 없음"          "$(seen "$(printf '%s' "$H" | sed 's/원인: 이유/설명/')")" "$NOTE"
out="$(cd "$P" && hook_json command 'git commit -m "fix(app): a"' | HARNESS_HOOK_MODE_COMMIT_MSG=block bash .harness-kit/hooks/check-commit-msg.sh 2>/dev/null)"; rc=$?
[ "$rc" = 0 ] && ok "4-9 커밋 메시지 검사가 block 이어도 이 안내는 막지 않음" || fail "4-9 exit $rc"
has "4-10 그때도 안내는 보임" "$out" "$NOTE"
for c in 'git commit -m "feat(app): a"' 'git commit -m "docs(app): fix: 오타"' 'git commit -F msg.txt' \
         'git commit -m "$MSG"' 'git commit -m "fix(app): a" -m "$BODY"' 'git commit --amend --no-edit' 'git log --grep="fix: a"'; do
  has_no "5 침묵: $c" "$(seen "$c")" "$NOTE"
done

echo "▶ 규약과 템플릿"
S10="$(awk '/^## 10\. /{p=1} /^## 11\. /{p=0} p' "$ROOT/sources/governance/agent.md")"
has "6-1 기록: fix 커밋의 원인 줄"        "$S10" '`원인:'
has "6-2 알아채기: 고치기 전에 과거 검색"  "$S10" "git log --grep='원인:'"
has "6-3 올리는 기준 ① 두 번째"           "$S10" "2nd time"
has "6-4 올리는 기준 ② 사용자 요청"       "$S10" "User asks"
has "6-5 올리는 기준 ③ 손실"              "$S10" "lost"
has "6-6 닫기: 막는 장치가 들어간 뒤"      "$S10" "only after a guard is in the repo"
order="$(printf '%s' "$S10" | tr '\n' ' ' | grep -oE 'structure.*test or hook.*default.*rule text' || true)"
[ -n "$order" ] && ok "6-7 장치 순서: 구조 → 테스트·hook → 기본값 → 규약" || fail "6-7 장치 순서 없음"
has "6-8 진단 커맨드 안내"                "$S10" "/hk-rca"
has_no "6-9 옛 문장 없음"                 "$S10" "no dedicated slash command"
words="$(cat "$ROOT/sources/governance/constitution.md" "$ROOT/sources/governance/agent.md" | wc -w | tr -d ' ')"
[ "$words" -le 7894 ] && ok "6-10 거버넌스 단어 수 $words (7,894 이하)" || fail "6-10 거버넌스 단어 수 $words > 7894"

TPL="$(cat "$ROOT/sources/templates/rca.md")"
has "7-1 템플릿: 발생 이력"               "$TPL" "**발생 이력**"
has "7-2 템플릿: 막는 장치"               "$TPL" "**막는 장치**"
has "7-3 템플릿: 장치의 경로"             "$TPL" "경로"
cp "$ROOT/sources/templates/rca.md" "$P/docs/rca/RCA-005-from-template.md"
has "7-4 템플릿 그대로 만든 문서가 미해결로 보임" "$(status_of "$P")" "RCA-005"
rm -f "$P/docs/rca/RCA-005-from-template.md"

echo ""
echo "  결과: PASS=$PASS  FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
