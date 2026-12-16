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
FH="$(printf "git add -- a.py && git commit -F - <<'EOF'\nfix(app): a\n\n원인: 이유\nEOF\ngit log -1")"
has_no "4-8b -F - heredoc 에 원인"      "$(seen "$FH")" "$NOTE"
has "4-8c -F - heredoc 에 원인 없음"    "$(seen "$(printf '%s' "$FH" | sed 's/원인: 이유/-m 설명/')")" "$NOTE"
has "4-8d --file=- heredoc"             "$(seen "$(printf '%s' "$FH" | sed 's/원인: 이유/설명/; s/-F -/--file=-/')")" "$NOTE"
out="$(cd "$P" && hook_json command 'git commit -m "fix(app): a"' | HARNESS_HOOK_MODE_COMMIT_MSG=block bash .harness-kit/hooks/check-commit-msg.sh 2>/dev/null)"; rc=$?
[ "$rc" = 0 ] && ok "4-9 커밋 메시지 검사가 block 이어도 이 안내는 막지 않음" || fail "4-9 exit $rc"
has "4-10 그때도 안내는 보임" "$out" "$NOTE"
for c in 'git commit -m "feat(app): a"' 'git commit -m "docs(app): fix: 오타"' 'git commit -F msg.txt' \
         'git commit -m "$MSG"' 'git commit -m "fix(app): a" -m "$BODY"' 'git commit --amend --no-edit' 'git log --grep="fix: a"'; do
  has_no "5 침묵: $c" "$(seen "$c")" "$NOTE"
done

echo "▶ 알아채기: fix 커밋 때 그 파일의 과거를 보여 줌"
N="$(make_fixture)"; CLEAN+=("$N"); git -C "$N" checkout -q -B work; git -C "$N" add -A; git -C "$N" commit -q --no-verify -m "chore: base"
put() { mkdir -p "$1/$(dirname "$2")"; echo "$RANDOM" >> "$1/$2"; git -C "$1" add -- "$2"; printf '%s\n' "$3" | git -C "$1" commit -q --no-verify -F -; }
past() { run_registered "$N" Bash command "$1"; printf '%s' "$HK_SEEN"; }   # 막힘 여부는 HK_BLOCKED
OLD="전에 고친 버그"
OKMSG='git commit -m "fix(app): now" -m "원인: 이번 원인"'
put "$N" new.sh "feat(app): new"; echo x >> "$N/new.sh"; git -C "$N" add new.sh
has_no "11-1 고친 적 없는 파일 → 침묵" "$(past "$OKMSG")" "$OLD"
put "$N" a.sh $'fix(app): first\n\n원인: 커밋에 적힌\n  첫 원인\n\nCo-Authored-By: t <t@example.com>'
put "$N" b.sh $'fix(app): other\n\n원인: 딴 파일의 원인'
echo x >> "$N/a.sh"; git -C "$N" add a.sh
out="$(past "$OKMSG")"
has "11-2 커밋의 원인을 보여 줌 (줄바꿈은 이어서)" "$out" "커밋에 적힌 첫 원인 — fix(app): first"
has "11-3 같은 원인이면 할 일"                    "$out" "docs/rca/"
has_no "11-4 딴 파일의 원인은 빠짐"               "$out" "딴 파일의 원인"
has_no "11-5 원인을 적었으면 원인 안내는 없음"     "$out" "$NOTE"
out="$(past 'git commit -m "fix(app): now"')"
has "11-6 원인도 없으면 함께 안내"                "$out" "$NOTE"
has "11-7 그때 과거도 보임"                       "$out" "커밋에 적힌 첫 원인"
has_no "11-8 fix 가 아니면 침묵"                  "$(past 'git commit -m "feat(app): now"')" "$OLD"
has_no "11-9 --amend 는 되풀이하지 않음"          "$(past 'git commit --amend -m "fix(app): now" -m "원인: x"')" "$OLD"
git -C "$N" reset -q
has "11-10 git add 를 이어 쓴 커밋"               "$(past 'git add a.sh && git commit -m "fix(app): now" -m "원인: x"')" "커밋에 적힌 첫 원인"
has_no "11-11 스테이징한 것이 없고 add 도 없으면 침묵" "$(past "$OKMSG")" "$OLD"
# 고치기·add·커밋을 한 명령으로: hook 은 실행 전에 돌아 아직 바뀐 파일이 없다 → 명령에 적힌 이름으로 찾는다
put "$N" lib/f.sh $'fix(app): f\n\n원인: 에프의 원인'
put "$N" g.sh $'fix(app): g\n\n원인: 지의 원인'
has "11-23 고치기와 커밋을 한 명령으로" "$(past $'sed -i \'\' \'s/a/b/\' lib/f.sh && python3 -c "print(1)" && git add lib/f.sh && git commit -m "fix(app): now\n\n원인: x"')" "에프의 원인"
has "11-24 여러 줄·따옴표·절대 경로"    "$(past "cd $N"$'\n'"sed -i '' s/a/b/ \"$N/lib/f.sh\""$'\ngit add -A\ngit commit -m "fix(app): now" -m "원인: x"')" "에프의 원인"
has "11-25 ./ 로 시작하는 경로와 commit -am" "$(past $'sed -i s/a/b/ ./lib/f.sh; git commit -am "fix(app): now" -m "원인: x"')" "에프의 원인"
has_no "11-26 메시지에만 나온 파일은 빠짐" "$(past 'git add lib/f.sh && git commit -m "fix(app): g.sh 처럼" -m "원인: x"')" "지의 원인"
has_no "11-27 add 없이 이름만 나온 파일은 빠짐" "$(past 'cat g.sh; git commit -m "fix(app): now" -m "원인: x"')" "지의 원인"
has "11-28 저장소 밖 경로가 섞여도 찾음" "$(past 'cat ../none /etc/hosts; sed -i s/a/b/ lib/f.sh && git add . && git commit -m "fix(app): now" -m "원인: x"')" "에프의 원인"
git -C "$N" add a.sh
# PR 제목만 남긴 squash: 원인은 walkthrough 에만 있다. 커밋에도 남아 있으면 한 번만 보인다
mkdir -p "$N/archive/specs/spec-1-01-x"
printf '%s\n' '# W' '- 원인: 문서에 남은 원인 — fix(app): w (`a.sh`, `c.sh`)' '- 원인: 커밋에 적힌 첫 원인 — fix(app): first (`a.sh`)' '- 원인: lib 쪽 원인 — fix(app): z (`lib/a.sh`)' > "$N/archive/specs/spec-1-01-x/walkthrough.md"
out="$(past "$OKMSG")"
has "11-12 walkthrough 의 원인"                   "$out" "문서에 남은 원인 — fix(app): w (archive/specs/spec-1-01-x/walkthrough.md)"
eq1="$(printf '%s' "$out" | grep -c '커밋에 적힌 첫 원인')"; [ "$eq1" = 1 ] && ok "11-13 두 곳에 있으면 한 번만" || fail "11-13 $eq1 번 나옴"
has_no "11-14 이름만 같은 다른 경로는 빠짐"       "$out" "lib 쪽 원인"
has_no "11-15 파일 목록은 빼고 보여 줌"           "$out" "c.sh"
put "$N" d.sh $'Phase Ship: phase-9 (#9)\n\n* fix(x): p\n\n원인: 하나\n\n* fix(x): q\n\n원인: 둘'
put "$N" d.sh $'fix(app): title only (#3)'
for i in 1 2 3 4 5; do put "$N" d.sh "fix(app): old $i"; done
echo x >> "$N/d.sh"; git -C "$N" reset -q; git -C "$N" add d.sh; out="$(past "$OKMSG")"
has "11-16 여러 원인이 합쳐진 커밋은 건수와 해시" "$out" "원인 2건"
has "11-17 원인이 없던 때의 fix 는 제목으로"      "$out" "fix(app): old 5"
cnt="$(printf '%s\n' "$out" | grep -cE '^ +- ')"; [ "$cnt" -le 5 ] && [ "$cnt" -ge 1 ] && ok "11-18 많아도 5줄까지 (${cnt}줄)" || fail "11-18 ${cnt}줄"
has "11-19 원인이 적힌 것을 먼저"                 "$(printf '%s\n' "$out" | grep -E '^ +- ' | head -1)" "원인 2건"
past "$OKMSG" >/dev/null; run_registered "$N" Bash command "$OKMSG"; [ "$HK_BLOCKED" = 0 ] && [ -z "$HK_BROKEN" ] && ok "11-20 막지 않음" || fail "11-20 막힘=$HK_BLOCKED 고장=$HK_BROKEN"
out="$(cd "$N" && hook_json command "$OKMSG" | HARNESS_HOOK_MODE_COMMIT_MSG=block bash .harness-kit/hooks/check-commit-msg.sh 2>/dev/null)"; rc=$?
[ "$rc" = 0 ] && ok "11-21 검사가 block 이어도 막지 않음" || fail "11-21 exit $rc"
has "11-22 항상 읽히는 요약에도 있음" "$(cat "$ROOT/sources/claude-fragments/CLAUDE.fragment.md")" "원인:"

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

echo "▶ /hk-rca 커맨드"
C="$ROOT/sources/commands/hk-rca.md"
CMD="$(cat "$C" 2>/dev/null)"
steps="$(printf '%s\n' "$CMD" | sed -nE 's/^## [0-9]+\. ([^ —]+).*/\1/p' | tr '\n' ' ')"
[ "$steps" = "대상 과거 재현 위치 가설 멈춤 실패하는 수정 실제 기록 " ] && ok "8-1 단계 순서" || fail "8-1 단계 순서: $steps"
has "8-2 멈춤 전에는 production 코드를 고치지 않음" "$CMD" "멈춤 전에는 production 코드를 고치지 않는다"
for w in "FF" "spec-x" "phase-FF" "진단만" "sdd decision add" "Icebox"; do has "8-3 멈춤의 갈래: $w" "$CMD" "$w"; done
has "8-4 대상이 여럿이면 고르게 함" "$CMD" "버그를 찾아다니지 않는다"
has "8-5 재현 못 하면 멈춤" "$CMD" "추정을 원인으로 적지 않는다"
has "8-6 비밀값 가리기" "$CMD" "<가림>"
has "8-7 출처" "$CMD" "deepklarity/harness-kit"
has "8-8 §10 을 되풀이하지 않고 가리킴" "$CMD" "agent.md"
lines="$(printf '%s\n' "$CMD" | wc -l | tr -d ' ')"
[ -n "$CMD" ] && [ "$lines" -le 150 ] && ok "8-9 ${lines}줄 (150 이하)" || fail "8-9 줄 수 $lines"
[ -n "$CMD" ] && ! printf '%s' "$CMD" | grep -qE '/Users/|nextmarket' && ok "8-10 특정 프로젝트 경로 없음" || fail "8-10 특정 프로젝트 경로"

echo "▶ 과거 검색: 커맨드에 적힌 명령을 squash 된 이력에서 실행"
G="$(mktemp -d)"; CLEAN+=("$G")
git -C "$G" init -q -b main; git -C "$G" config user.email t@example.com; git -C "$G" config user.name t
put() { echo "$RANDOM$1" >> "$G/$1"; git -C "$G" add -A; printf '%s\n' "$2" | git -C "$G" commit -q --no-verify -F -; }
put a.sh $'fix(app): direct\n\n원인: 바로 적은 원인'
put a.sh $'Phase Ship: phase-99 (#9)\n\n* feat(spec-99-01): add thing (#8)\n\n* fix(spec-99-01): buried without cause\n\n* docs(spec-99-01): note'
put a.sh $'feat(app): big (#10)\n\n* fix(app): buried with cause\n\n원인: 합쳐진 원인'
put a.sh $'feat(app): prefix\n\n* refactor(app): fixture 정리'
put b.sh $'fix(app): other file\n\n원인: 다른 파일'
printf '%s\n' "$CMD" | awk '/^## 1\. /{s=1} /^## 2\. /{s=0} s && /^```bash/{b=1; next} /^```/{b=0} s && b' | sed 's/<파일>/a.sh/g; s/<증상 낱말>/없는낱말/g' > "$G/.git/search.sh"
found="$(cd "$G" && bash .git/search.sh 2>&1)"
has "10-1 바로 적은 원인"                        "$found" "원인: 바로 적은 원인"
has "10-2 제목이 fix 가 아닌 커밋 속의 fix 줄"    "$found" "* fix(spec-99-01): buried without cause"
has "10-3 합쳐진 커밋 속의 원인"                 "$found" "원인: 합쳐진 원인"
has "10-4 어느 커밋인지 해시가 보임"             "$found" "$(git -C "$G" log --format=%h --grep='Phase Ship')"
has_no "10-5 관계없는 커밋은 빠짐"               "$found" "prefix"
has_no "10-6 합쳐진 커밋의 다른 줄은 빠짐"       "$found" "note"
has_no "10-7 다른 파일의 커밋은 빠짐"            "$found" "다른 파일"
# 커밋 본문이 머지에서 사라져도 walkthrough 로 찾는다
mkdir -p "$G/specs/spec-x-now" "$G/archive/specs/spec-x-old"
echo '- 원인: 지금 spec 의 원인 — fix(app): x (`a.sh`)' > "$G/specs/spec-x-now/walkthrough.md"
printf '%s\n' '- 원인: 보관된 원인 — fix(app): y (`lib/a.sh`, `c.sh`)' '- 원인: 딴 파일의 원인 — fix(app): z (`b.sh`)' > "$G/archive/specs/spec-x-old/walkthrough.md"
found="$(cd "$G" && bash .git/search.sh 2>&1)"
has "10-9 walkthrough 의 원인"                   "$found" "지금 spec 의 원인"
has "10-10 archive 로 옮긴 뒤에도"               "$found" "archive/specs/spec-x-old/walkthrough.md"
has_no "10-11 다른 파일의 원인은 빠짐"           "$found" "딴 파일의 원인"
has "10-12 두 곳에 나온 같은 수정은 한 번으로"   "$CMD" "한 번으로"
has "10-13 규약: ship 이 walkthrough 에 옮김"    "$S10" "walkthrough"
has "10-8 규약도 squash 속을 보라고 함"          "$S10" "squashed"

echo "▶ 배포 (phase 시나리오 1)"
D="$P/.claude/commands/hk-rca.md"
[ -f "$D" ] && cmp -s "$C" "$D" && ok "9-1 install 이 커맨드를 넣음" || fail "9-1 커맨드 없음"
echo "직접 고침" >> "$D" 2>/dev/null; echo "내 커맨드" > "$P/.claude/commands/mine.md"
bash "$ROOT/update.sh" --yes "$P" >/dev/null 2>&1
cmp -s "$C" "$D" && ok "9-2 update 가 원본으로 교체" || fail "9-2 교체되지 않음"
[ -f "$P/.claude/commands/mine.md" ] && ok "9-3 사용자 커맨드는 남음" || fail "9-3 사용자 커맨드가 사라짐"

echo ""
echo "  결과: PASS=$PASS  FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
