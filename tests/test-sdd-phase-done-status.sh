#!/usr/bin/env bash
# test-sdd-phase-done-status.sh
# 불변식: `sdd phase done` 뒤에는 phase 파일의 상태 칸과 queue.md 가 같은 사실(완료, 현지 날짜)을 말한다.
# 명령이 상태 칸을 쓰지 않아 archive 된 phase 32개 중 20개가 Planning·In Progress 로 남았다.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
D="$(mktemp -d)"
trap '[ -n "${D:-}" ] && [ -d "$D" ] && rm -rf "$D"' EXIT

PASS=0; FAIL=0
ok()   { echo "  ✅ PASS: $*"; PASS=$((PASS + 1)); }
fail() { echo "  ❌ FAIL: $*"; FAIL=$((FAIL + 1)); }
is()   { if [ "$2" = "$3" ]; then ok "$1"; else fail "$1 — 기대 [$2], 실제 [$3]"; fi; }

git -C "$D" init -q; git -C "$D" config user.email t@example.com; git -C "$D" config user.name t
git -C "$D" commit -q --allow-empty -m init; git -C "$D" checkout -q -b work
bash "$ROOT/install.sh" --yes "$D" >/dev/null 2>&1
sdd() { (cd "$D" && bash .harness-kit/bin/sdd "$@" 2>&1); }
row() { grep -m1 '^| \*\*상태\*\*' "$1" | sed 's/^| \*\*상태\*\* | *//; s/ *|$//'; }
B="$D/backlog"

echo "▶ 1. 템플릿으로 만든 phase"
sdd phase new first >/dev/null; P="$B/phase-01.md"; [ -f "$P" ] || P="$(ls "$B"/phase-*.md | head -1)"
id="$(basename "$P" .md)"
is "1-0 전제: 템플릿의 상태 칸" "Planning / In Progress / Done" "$(row "$P")"
cp "$P" "$D/before.md"
out="$(sdd phase done)"
today="$(date +%Y-%m-%d)"
is "1-1 상태 칸" "Done ($today)" "$(row "$P")"
is "1-2 바뀐 줄은 하나" 1 "$(diff "$D/before.md" "$P" | grep -c '^>')"
grep -q "\*\*$id\*\*.*completed $today" "$B/queue.md" && ok "1-3 queue.md 도 같은 날짜" || fail "1-3 queue.md: $(grep "\*\*$id\*\*" "$B/queue.md")"
case "$out" in *"상태"*) ok "1-4 바꾼 것을 알림" ;; *) fail "1-4 출력: $out" ;; esac

echo "▶ 2. 여러 모양의 상태 칸"
mk() { printf '# %s: 제목\n\n| 항목 | 값 |\n|---|---|\n| **Phase ID** | `%s` |\n%s\n\n## 본문\n\n| **상태** | 본문의 표 |\n' "$1" "$1" "$2" > "$B/$1.md"; }
mk phase-41 '| **상태** | In Progress (1/4 spec Merged) |'; sdd phase done phase-41 >/dev/null
is "2-1 설명이 붙은 진행 중" "Done ($today)" "$(row "$B/phase-41.md")"
is "2-2 본문의 같은 낱말은 그대로" 1 "$(grep -c '본문의 표' "$B/phase-41.md")"
mk phase-42 '| **상태** | Done (2026-01-02 main 머지 #9) |'; sdd phase done phase-42 >/dev/null
is "2-3 사람이 적은 완료 날짜는 남김" "Done (2026-01-02 main 머지 #9)" "$(row "$B/phase-42.md")"
mk phase-43 '| **상태** | Planning |'; sdd phase done 43 >/dev/null
is "2-4 번호만 줘도" "Done ($today)" "$(row "$B/phase-43.md")"
printf '# phase-44: 표 없음\n\n본문\n' > "$B/phase-44.md"; cp "$B/phase-44.md" "$D/44"; out="$(sdd phase done phase-44)"; rc=$?
is "2-5 상태 칸이 없어도 완료됨" 0 "$rc"
cmp -s "$D/44" "$B/phase-44.md" && ok "2-6 파일은 그대로" || fail "2-6 파일이 바뀜"
case "$out" in *"상태 칸"*) ok "2-7 쓰지 못한 것을 알림" ;; *) fail "2-7 출력: $out" ;; esac
sdd phase done phase-45 >/dev/null; is "2-8 phase 파일이 없어도 완료됨" 0 "$?"
mkdir -p "$D/archive/backlog"; mk phase-46 '| **상태** | Planning |'; mv "$B/phase-46.md" "$D/archive/backlog/"
sdd phase done phase-46 >/dev/null
is "2-9 먼저 archive 된 파일" "Done ($today)" "$(row "$D/archive/backlog/phase-46.md")"

echo "▶ 3. 날짜는 현지 날짜"
# 시차가 26시간인 두 곳의 날짜는 늘 다르다. UTC 로 적으면 적어도 한쪽이 틀린다
for z in EAST-14 WEST+12; do
  n=$([ "$z" = EAST-14 ] && echo 51 || echo 52); mk "phase-$n" '| **상태** | Planning |'
  want="$(TZ=$z date +%Y-%m-%d)"; (cd "$D" && TZ=$z bash .harness-kit/bin/sdd phase done "phase-$n" >/dev/null 2>&1)
  is "3-$n $z 상태 칸" "Done ($want)" "$(row "$B/phase-$n.md")"
  is "3-$n $z queue.md" 1 "$(grep -c "phase-$n\*\*.*completed $want" "$B/queue.md")"
done

echo "▶ 4. 이 저장소의 끝난 phase"
bad="$(grep -lE '^\| \*\*상태\*\* \| (Planning|In Progress)' "$ROOT"/archive/backlog/phase-*.md 2>/dev/null | xargs -n1 basename 2>/dev/null | tr '\n' ' ')"
is "4-1 archive 에 진행 중으로 남은 phase" "" "$bad"

echo ""
echo "  결과: PASS=$PASS  FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
