#!/usr/bin/env bash
# test-sdd-ship-causes.sh — `sdd ship` 이 fix 커밋의 `원인:` 을 walkthrough.md 에 옮긴다 (agent.md §10, ADR-011)
# squash 메시지에 커밋 본문을 넣지 않는 머지 설정에서도 과거 검색이 되게 하기 위함이다.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/lib/fixture.sh"

CLEAN=()
trap 'for d in "${CLEAN[@]:-}"; do [ -n "$d" ] && [ -d "$d" ] && rm -rf "$d"; done' EXIT

PASS=0; FAIL=0
ok()   { echo "  ✅ PASS: $*"; PASS=$((PASS + 1)); }
fail() { echo "  ❌ FAIL: $*"; FAIL=$((FAIL + 1)); }
eq()   { if [ "$2" = "$3" ]; then ok "$1"; else fail "$1 — 기대 [$3], 실제 [$2]"; fi; }
has()  { if grep -qF -- "$2" "$W"; then ok "$1"; else fail "$1 — '$2' 없음: $(tail -8 "$W" | head -c 400)"; fi; }
no()   { if grep -qF -- "$2" "$W"; then fail "$1 — '$2' 이 있음"; else ok "$1"; fi; }

# put <프로젝트> <파일> <메시지>
put() { mkdir -p "$1/$(dirname "$2")"; echo "$RANDOM" >> "$1/$2"; git -C "$1" add -- "$2"; printf '%s\n' "$3" | git -C "$1" commit -q --no-verify -F -; }
sdd() { (cd "$1" && shift && HARNESS_DRIFT_FETCH=0 bash .harness-kit/bin/sdd "$@" 2>&1); }
# start <spec-id> <기준 브랜치> → spec 브랜치에서 ship 직전 상태
start() {
  git -C "$P" checkout -q -b "$1" "$2"
  mkdir -p "$P/specs/$1"; W="$P/specs/$1/walkthrough.md"
  printf '# Walkthrough\n\n## 발견 사항\n\n- 사람이 쓴 글\n' > "$W"; echo "# feat: 제목" > "$P/specs/$1/pr_description.md"
  jq --arg s "$1" --arg b "$2" '.spec=$s | .planAccepted=true | .baseBranch=(if $b=="main" then null else $b end)' \
    "$P/.claude/state/current.json" > "$P/.s" && mv "$P/.s" "$P/.claude/state/current.json"
}

P="$(make_fixture)"; CLEAN+=("$P")
git -C "$P" checkout -q -B main; git -C "$P" add -A; git -C "$P" commit -q --no-verify -m "chore: base"
put "$P" old.sh $'fix(app): before\n\n원인: main 에 이미 있던 원인'

echo "▶ ship 이 원인을 옮김"
start spec-x-a main
put "$P" a.sh $'feat(spec-x-a): add\n\n원인이 아닌 설명'
put "$P" a.sh $'fix(spec-x-a): one line\n\nsed 설명.\n\n원인: \\x27 을 글자로 "읽었다" | $HOME & 끝'
put "$P" "src/한글 폴더/b.sh" $'fix(spec-x-a): wrapped\n\n원인: 첫 줄이 길어서\n다음 줄로 이어진다\nSigned-off-by: t <t@example.com>'
put "$P" c.sh $'fix: no scope\n\n원인: 첫째\n원인: 둘째'
sdd "$P" ship >/dev/null
has "1-1 한 줄 원인 + 제목 + 파일"       '- 원인: \x27 을 글자로 "읽었다" | $HOME & 끝 — fix(spec-x-a): one line (`a.sh`)'
has "1-2 줄바꿈된 원인은 한 줄로, 한글 경로" '- 원인: 첫 줄이 길어서 다음 줄로 이어진다 — fix(spec-x-a): wrapped (`src/한글 폴더/b.sh`)'
has "1-3 한 커밋의 원인 둘, scope 없는 제목"  '- 원인: 둘째 — fix: no scope (`c.sh`)'
no  "1-4 기준 브랜치에 있던 원인은 빠짐"     "main 에 이미 있던 원인"
no  "1-5 원인이 아닌 글은 빠짐"              "원인이 아닌 설명"
eq  "1-6 커밋 순서대로 4건" "$(grep '^- 원인:' "$W" | sed 's/^- 원인: \([^ ]*\).*/\1/' | tr '\n' ' ')" '\x27 첫 첫째 둘째 '
has "1-7 사람이 쓴 글은 그대로" "- 사람이 쓴 글"
eq  "1-8 ship 커밋에 들어감" "$(git -C "$P" status --porcelain -- specs)" ""

echo "▶ ship 뒤에 더 고친 경우"
put "$P" d.sh $'fix(spec-x-a): after review\n\n원인: 리뷰에서 찾음'
printf '\n## 나중에 쓴 절\n' >> "$W"
jq '.spec=null' "$P/.claude/state/current.json" > "$P/.s" && mv "$P/.s" "$P/.claude/state/current.json"
out="$(sdd "$P" ship --causes)"; rc=$?
eq  "2-1 활성 spec 이 없어도 브랜치 이름으로 찾음" "$rc" 0
has "2-2 새 원인이 들어감" '- 원인: 리뷰에서 찾음 — fix(spec-x-a): after review (`d.sh`)'
eq  "2-3 중복 없이 5건" "$(grep -c '^- 원인:' "$W")" 5
eq  "2-4 구역은 하나" "$(grep -c 'sdd:causes:start' "$W")" 1
has "2-5 구역 뒤의 글도 남음" "## 나중에 쓴 절"
cp "$W" "$P/.before"; sdd "$P" ship --causes >/dev/null
cmp -s "$W" "$P/.before" && ok "2-6 다시 불러도 같음" || fail "2-6 다시 부르면 바뀜"
git -C "$P" checkout -q -- specs 2>/dev/null; git -C "$P" checkout -q main
sdd "$P" ship --causes >/dev/null && fail "2-7 대상 spec 이 없으면 실패해야 함" || ok "2-7 대상 spec 이 없으면 실패"

echo "▶ 기준 브랜치가 phase 인 경우"
git -C "$P" checkout -q -b phase-9-x main
put "$P" p.sh $'feat(spec-9-01): earlier spec (#1)\n\n* fix(spec-9-01): x\n\n원인: 앞 spec 의 원인'
start spec-9-02-b phase-9-x
put "$P" e.sh $'fix(spec-9-02): mine\n\n원인: 이 spec 의 원인'
sdd "$P" ship >/dev/null
eq "3-1 이 spec 것만" "$(grep '^- 원인:' "$W")" '- 원인: 이 spec 의 원인 — fix(spec-9-02): mine (`e.sh`)'

echo "▶ 로컬 main 이 원격보다 뒤처진 경우"
git -C "$P" checkout -q -b tmp main; put "$P" r.sh $'fix(app): merged elsewhere\n\n원인: 원격 main 에만 있는 원인'
git -C "$P" update-ref refs/remotes/origin/main tmp
start spec-x-c tmp; jq '.baseBranch=null' "$P/.claude/state/current.json" > "$P/.s" && mv "$P/.s" "$P/.claude/state/current.json"
put "$P" f.sh $'fix(spec-x-c): mine\n\n원인: 내 원인'
sdd "$P" ship >/dev/null
eq "4-1 원격 main 의 원인은 빠짐" "$(grep -c '^- 원인:' "$W")" 1

echo "▶ 원인이 없으면 건드리지 않음"
start spec-x-d tmp; jq '.baseBranch=null' "$P/.claude/state/current.json" > "$P/.s" && mv "$P/.s" "$P/.claude/state/current.json"
put "$P" g.sh $'feat(spec-x-d): add'
cp "$W" "$P/.before"; sdd "$P" ship >/dev/null
cmp -s "$W" "$P/.before" && ok "5-1 walkthrough 그대로" || fail "5-1 바뀜"

echo ""
echo "  결과: PASS=$PASS  FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
