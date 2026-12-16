#!/usr/bin/env bash
# test-shell-var-nonascii.sh — RCA-004 의 막는 장치
# 불변식: 셸 스크립트에서 한글 같은 비ASCII 글자 바로 앞의 변수는 중괄호로 감싼다 (${n}줄).
# macOS 기본 bash 3.2 는 UTF-8 로캘에서 그 글자를 변수 이름의 일부로 읽어 unbound variable 로 죽는다.
# 실행되지 않는 분기도 잡도록 실행하지 않고 글자로 훑는다.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

PASS=0; FAIL=0
ok()   { echo "  ✅ PASS: $*"; PASS=$((PASS + 1)); }
fail() { echo "  ❌ FAIL: $*"; FAIL=$((FAIL + 1)); }

# 역슬래시로 막지 않은 $이름 바로 뒤에 ASCII 가 아닌 바이트
BAD='(^|[^\\])\$[A-Za-z_][A-Za-z0-9_]*[^[:print:][:space:]]'
scan() { LC_ALL=C grep -anE "$BAD" "$@"; }

echo "▶ 검사식"
D='$'   # 이 파일 자신이 걸리지 않게 나눠 적는다
printf 'echo "%sn줄"\n' "$D" | scan >/dev/null && ok "변수 뒤 한글을 잡음" || fail "변수 뒤 한글을 놓침"
printf 'echo "a%sHK_REL·b"\n' "$D" | scan >/dev/null && ok "변수 뒤 가운뎃점을 잡음" || fail "가운뎃점을 놓침"
for good in '${n}줄' '$n 줄' '$1줄' '\$n줄' '$n/줄' '줄$n'; do
  printf '%s\n' "$good" | scan >/dev/null && fail "괜찮은 표기를 잡음: $good" || ok "괜찮은 표기는 지나감: $good"
done

echo "▶ 저장소의 셸 스크립트"
n=0; bad=""
while IFS= read -r f; do
  [ -f "$ROOT/$f" ] || continue
  case "$f" in
    *.sh) ;;
    *) head -1 "$ROOT/$f" 2>/dev/null | LC_ALL=C grep -qaE '^#!.*(bash|/sh)' || continue ;;
  esac
  n=$((n + 1))
  hit="$(scan "$ROOT/$f")" && bad="$bad
$f:$hit"
done <<FILES
$(git -C "$ROOT" ls-files -co --exclude-standard | grep -vE '^archive/')
FILES
[ "$n" -gt 100 ] && ok "스크립트 ${n}개를 훑음" || fail "훑은 스크립트가 ${n}개뿐 — 목록이 잘못됨"
[ -z "$bad" ] && ok "중괄호 빠진 곳 없음" || fail "중괄호로 감쌀 것 (RCA-004):$bad"

echo ""
echo "  결과: PASS=$PASS  FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
