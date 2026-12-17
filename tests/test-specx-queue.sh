#!/usr/bin/env bash
# test-specx-queue.sh — sdd specx new·done 과 대기 목록(queue.md)
# 1. 새로 설치한 프로젝트의 첫 작업이 spec-x 여도 처음부터 끝까지 된다.
# 2. done 은 그 spec-x 만 대기 목록에서 뺀다. 이름이 겹치거나 설명에 적힌 다른 것은 그대로다.
#
# tests/lib/fixture.sh 는 queue.md 를 미리 넣어 주므로 쓰지 않는다 — 그래서 1 이 가려져 있었다.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

PASS=0; FAIL=0
ok()   { echo "  ✅ PASS: $*"; PASS=$((PASS + 1)); }
fail() { echo "  ❌ FAIL: $*"; FAIL=$((FAIL + 1)); }
is()   { [ "$2" = "$3" ] && ok "$1" || fail "$1
    기대: $2
    실제: $3"; }

F="$(mktemp -d)"
trap 'rm -rf "$F"' EXIT
git -C "$F" init -q
git -C "$F" config user.email t@l
git -C "$F" config user.name t
bash "$ROOT/install.sh" --yes "$F" >/dev/null 2>&1

Q="$F/backlog/queue.md"
run() { OUT="$( cd "$F" && HARNESS_DRIFT_FETCH=0 bash .harness-kit/bin/sdd "$@" 2>&1 )"; }
part() { sed -n "/sdd:$1:start/,/sdd:$1:end/p" "$Q" 2>/dev/null | grep -- '^- ' ; }
active() { jq -r '.spec // "없음"' "$F/.claude/state/current.json"; }

echo "▶ 1. 새로 설치한 프로젝트의 첫 spec-x"
[ ! -e "$Q" ] && ok "1-1 전제: 설치 직후에는 queue.md 가 없음" || fail "1-1 전제가 깨짐 — 설치가 queue.md 를 만든다. 이 테스트를 다시 볼 것"
run specx new first
is "1-2 대기 목록에 오름" "- [ ] spec-x-first — first" "$(part specx)"
is "1-3 활성 spec" "spec-x-first" "$(active)"
run specx done first; rc=$?
is "1-4 done 이 성공" "0" "$rc"
is "1-5 완료로 옮김" "- [x] spec-x-first (완료)" "$(part done)"
is "1-6 대기 목록에서 빠짐" "" "$(part specx)"
is "1-7 활성 spec 이 풀림" "없음" "$(active)"

echo "▶ 2. 진행 중인 spec-x 가 있는데 queue.md 가 없음 (이전 버전에서 시작한 작업)"
run specx new second
rm -f "$Q"
run specx done second; rc=$?
is "2-1 done 이 성공" "0" "$rc"
is "2-2 완료로 기록" "- [x] spec-x-second (완료)" "$(part done)"
is "2-3 활성 spec 이 풀림" "없음" "$(active)"

echo "▶ 3. 이름이 겹치는 spec-x"
cp "$F/.harness-kit/agent/templates/queue.md" "$Q"   # 1·2 가 실패해도 따로 판정한다
put() { awk -v t="$1" '$0 == "<!-- sdd:specx:end -->" { print t } { print }' "$Q" > "$Q.new" && mv "$Q.new" "$Q"; }
put '- [ ] spec-x-auth — auth'
put '- [ ] spec-x-auth-token — auth-token'
put '- [ ] spec-x-oauth — oauth'
put '- [ ] spec-x-login — spec-x-auth 다음에 할 일, auth 정리'
run specx done auth
is "3-1 그것만 빠짐" '- [ ] spec-x-auth-token — auth-token
- [ ] spec-x-oauth — oauth
- [ ] spec-x-login — spec-x-auth 다음에 할 일, auth 정리' "$(part specx)"
run specx done spec-x-oauth
is "3-2 spec-x- 를 붙여 불러도 같음" '- [ ] spec-x-auth-token — auth-token
- [ ] spec-x-login — spec-x-auth 다음에 할 일, auth 정리' "$(part specx)"
put '- [ ] **spec-x-bold** — 손으로 꾸민 줄'
run specx done bold
is "3-3 손으로 꾸민 줄도 찾음" '- [ ] spec-x-auth-token — auth-token
- [ ] spec-x-login — spec-x-auth 다음에 할 일, auth 정리' "$(part specx)"
is "3-4 다른 구간은 그대로" "1" "$(grep -c '^## 🧊 Icebox' "$Q")"

echo ""
echo "  결과: PASS=$PASS  FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
