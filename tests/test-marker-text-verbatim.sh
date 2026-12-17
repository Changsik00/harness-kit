#!/usr/bin/env bash
# test-marker-text-verbatim.sh — RCA-007 의 막는 장치
# 불변식: 사람이 쓴 글은 적은 그대로 파일에 들어간다.
#
# `awk -v 이름=값` 은 값을 그대로 넘기지 않는다. 역슬래시를 해석하고, macOS awk 는 줄바꿈이 있으면 실패한다.
# 글은 환경변수로 넘기고 ENVIRON 으로 읽는다.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SDD="$ROOT/sources/bin/sdd"
cd "$ROOT" || exit 1   # common.sh 는 읽을 때 지금 폴더에서 프로젝트를 찾는다

T="$(mktemp -d)"
F=""
trap 'rm -rf "$T" ${F:+"$F"}' EXIT

# shellcheck source=/dev/null
source "$ROOT/sources/bin/lib/common.sh"
# shellcheck source=/dev/null
source "$SCRIPT_DIR/lib/fixture.sh"

# common.sh 에도 ok 가 있어 뒤에 정의한다
PASS=0; FAIL=0
ok()   { echo "  ✅ PASS: $*"; PASS=$((PASS + 1)); }
fail() { echo "  ❌ FAIL: $*"; FAIL=$((FAIL + 1)); }
is()   { [ "$2" = "$3" ] && ok "$1" || fail "$1
    기대: $2
    실제: $3"; }

S='<!-- sdd:t:start -->'; E='<!-- sdd:t:end -->'
fresh() { printf '%s\n' '앞' "$S" ${1:+"$1"} "$E" '뒤' > "$T/f.md"; }
inner() { sed -n '/sdd:t:start/,/sdd:t:end/p' "$T/f.md" | sed '1d;$d'; }

BS='경로 C:\temp\new, 정규식 \d+\t, 치환 & \1, "따옴표"'
ML='- [ ] 하나
- [ ] 둘 \n 그대로

- [ ] 셋'

echo "▶ 1. 마커 함수"
fresh '옛 내용'; sdd_marker_replace "$T/f.md" t "$BS" 2>/dev/null
is "1-1 replace: 역슬래시" "$BS" "$(inner)"
fresh '옛 내용'; sdd_marker_replace "$T/f.md" t "$ML" 2>/dev/null
is "1-2 replace: 여러 줄" "$ML" "$(inner)"
is "1-3 replace: 구간 밖은 그대로" "앞 뒤" "$(sed -n '1p;$p' "$T/f.md" | tr '\n' ' ' | sed 's/ $//')"
fresh; sdd_marker_append "$T/f.md" t "$BS"
is "1-4 append: 역슬래시" "$BS" "$(inner)"
sdd_marker_append "$T/f.md" t "$BS"
is "1-5 append: 같은 줄은 한 번만" "$BS" "$(inner)"
fresh "| $BS | 옛 |"; sdd_marker_update_row "$T/f.md" t "$BS" "| $BS | 새 |"
is "1-6 update_row: 역슬래시가 든 줄을 찾아 바꿈" "| $BS | 새 |" "$(inner)"
sdd_marker_grep "$T/f.md" t "$BS" && ok "1-7 grep: 역슬래시" || fail "1-7 grep: 역슬래시가 든 글을 찾지 못함"

echo "▶ 2. sdd config precheck → task.md 체크리스트"
F="$(make_fixture)"
with_in_flight_phase "$F" "phase-01" "spec-01-01-foo"
TASK="$F/specs/spec-01-01-foo/task.md"
printf '%s\n' '# Task' '<!-- sdd:precheck:start -->' '<!-- sdd:precheck:end -->' '- [ ] 끝' > "$TASK"
run() { ( cd "$F" && HARNESS_DRIFT_FETCH=0 bash "$SDD" config precheck "$@" ) >"$T/out" 2>&1; }
list() { sed -n '/precheck:start/,/precheck:end/p' "$TASK" | sed '1d;$d'; }
RX='grep -E "\d+\t" a.txt'
run add "$RX"
is "2-1 명령 1개, 역슬래시" "- [ ] \`$RX\` (precheck)" "$(list)"
run add "npm test"; rc=$?
is "2-2 명령 2개: 성공으로 끝남" "0" "$rc"
[ ! -e "$TASK.tmp" ] && ok "2-3 spec 폴더에 임시 파일이 없음 (sdd ship 이 폴더 전체를 커밋한다)" || fail "2-3 task.md.tmp 가 남음"
is "2-4 명령 2개: 모두 적힘" "- [ ] \`$RX\` (precheck)
- [ ] \`npm test\` (precheck)" "$(list)"
run remove 1
is "2-5 하나를 지우면 나머지만" '- [ ] `npm test` (precheck)' "$(list)"

echo "▶ 3. 바꾸다 실패하면"
fresh '옛 내용'; before="$(cat "$T/f.md")"
( awk() { echo '쓰다 만 내용'; return 2; }; sdd_marker_replace "$T/f.md" t "새 내용" ) 2>/dev/null; rc=$?
[ "$rc" -ne 0 ] && ok "3-1 실패를 알림" || fail "3-1 실패했는데 성공으로 끝남"
is "3-2 원래 파일은 그대로" "$before" "$(cat "$T/f.md")"
[ ! -e "$T/f.md.tmp" ] && ok "3-3 임시 파일을 지움" || fail "3-3 f.md.tmp 가 남음"

echo "▶ 4. 저장소의 셸 스크립트"
# 아래 변수는 사람이 쓴 글이 아니라 숫자·날짜·이름표라 -v 로 넘겨도 된다. 글을 담는 변수는 여기에 넣지 말고 ENVIRON 으로 바꾼다.
SAFE='PURGE_STATE|FP|num|spec_id|scope|slug|field|hn|ln'
scan() {
  grep -nE -- '-v[[:space:]]*[A-Za-z_][A-Za-z0-9_]*=' "$@" | grep -F awk | grep -vE '^[^:]*:?[0-9]+:[[:space:]]*#' \
    | sed -E "s/\"\\\$\{?($SAFE)\}?\"//g; s/\\\$\(date [^)]*\)//g" \
    | grep -E -- '-v[[:space:]]*[A-Za-z_][A-Za-z0-9_]*=("[^"]*)?[$]'
}
D='$'   # 이 파일 자신이 걸리지 않게 나눠 적는다
printf '  aw%s -v c="%scontent" x\n' k "$D" | scan /dev/stdin >/dev/null && ok "4-1 글을 -v 로 넘기면 잡음" || fail "4-1 놓침"
printf '  aw%s -v s="a" -v c="b: %s{title}" x\n' k "$D" | scan /dev/stdin >/dev/null && ok "4-2 글 사이에 끼운 변수도 잡음" || fail "4-2 놓침"
printf '  aw%s -v c=%scontent x\n' k "$D" | scan /dev/stdin >/dev/null && ok "4-3 따옴표가 없어도 잡음" || fail "4-3 놓침"
printf '  aw%s -v n="%snum" -v s="<!-- a -->" x\n' k "$D" | scan /dev/stdin >/dev/null && fail "4-4 숫자를 잡음" || ok "4-4 숫자와 고정된 글은 지나감"
n=0; bad=""
while IFS= read -r f; do
  [ -f "$ROOT/$f" ] || continue
  n=$((n + 1))
  hit="$(scan "$ROOT/$f")" && bad="$bad
$f: $hit"
done <<FILES
$(cd "$ROOT" && find sources/bin sources/hooks sources/migrations -type f; cd "$ROOT" && ls ./*.sh)
FILES
[ "$n" -gt 25 ] && ok "4-5 스크립트 ${n}개를 훑음" || fail "4-5 훑은 스크립트가 ${n}개뿐 — 목록이 잘못됨"
[ -z "$bad" ] && ok "4-6 글을 -v 로 넘기는 곳 없음" || fail "4-6 ENVIRON 으로 바꿀 것 (RCA-007):$bad"

echo ""
echo "  결과: PASS=$PASS  FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
