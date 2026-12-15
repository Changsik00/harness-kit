#!/usr/bin/env bash
# tests/test-uninstall-user-owned.sh
# phase-31 phase-FF: uninstall 은 키트 소유만 지우고 사용자 소유 파일과 그 보호 줄은 남긴다 (ADR-010).
#
# 케이스:
#   1) 기본 uninstall — state 보존 (바이트 동일)
#   2) .gitignore — 키트가 지운 것의 줄(.harness-kit/·.harness-backup-*/)만 제거,
#      남는 사용자 파일을 지키는 줄(.claude/state/·harness.local.json·.env.*)과 헤더는 유지
#   3) uninstall 뒤 state·개인 설정이 git 에 추적 안 된 파일로 보이지 않음
#   4) --purge-state — state 와 그 줄만 제거
#   5) --keep-state — 하위 호환 (종료 0, state 보존)
#   6) uninstall → install — 줄·헤더 중복 없음
#   7) 블록 밖 사용자 줄 보존, 남는 줄이 없으면 헤더도 제거 (옛 블록)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
INSTALL="$ROOT/install.sh"
UNINSTALL="$ROOT/uninstall.sh"

FAIL=0
TOTAL=0
pass() { TOTAL=$((TOTAL + 1)); echo "  ✅ $1"; }
fail() { TOTAL=$((TOTAL + 1)); echo "  ❌ $1"; FAIL=$((FAIL + 1)); }
assert() {  # assert "<설명>" <명령...>
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then pass "$desc"; else fail "$desc"; fi
}

TMPS=""
cleanup() { [ -n "$TMPS" ] && rm -rf $TMPS; }
trap cleanup EXIT

new_install() {
  local d
  d="$(mktemp -d)"
  TMPS="$TMPS $d"
  git -C "$d" init -q
  git -C "$d" config user.email "test@local"
  git -C "$d" config user.name "test"
  printf 'node_modules/\n' > "$d/.gitignore"
  bash "$INSTALL" --yes "$d" >/dev/null 2>&1
  # 사용자 소유 파일 — 개인 설정·state 내용
  printf '{"uxMode":"text"}\n' > "$d/.claude/harness.local.json"
  printf '{"phase":"phase-9","spec":null,"planAccepted":false}\n' > "$d/.claude/state/current.json"
  echo "$d"
}

gi_has()   { grep -qxF -- "$2" "$1/.gitignore"; }
gi_lacks() { ! grep -qxF -- "$2" "$1/.gitignore"; }
gi_count() { grep -cxF -- "$2" "$1/.gitignore" || true; }

echo "▶ 1~3) 기본 uninstall"
P="$(new_install)"
cp "$P/.claude/state/current.json" "$P.state.bak"
TMPS="$TMPS $P.state.bak"
bash "$UNINSTALL" --yes "$P" >/dev/null 2>&1
assert "1-1 state 보존" cmp "$P/.claude/state/current.json" "$P.state.bak"
assert "1-2 개인 설정 보존" test -f "$P/.claude/harness.local.json"
assert "2-1 .harness-kit/ 줄 제거 (두 형태)" eval 'gi_lacks "$P" .harness-kit/ && gi_lacks "$P" "!.harness-kit/"'
assert "2-2 .harness-backup-*/ 줄 제거" gi_lacks "$P" '.harness-backup-*/'
assert "2-3 .claude/state/ 줄 유지" gi_has "$P" '.claude/state/'
assert "2-4 .claude/harness.local.json 줄 유지" gi_has "$P" '.claude/harness.local.json'
assert "2-5 .env.telegram·.env.discord 줄 유지" eval 'gi_has "$P" .env.telegram && gi_has "$P" .env.discord'
assert "2-6 헤더 유지 (남는 줄의 출처)" gi_has "$P" '# harness-kit'
assert "2-7 블록 밖 사용자 줄 유지" gi_has "$P" 'node_modules/'
st="$(git -C "$P" status --porcelain --untracked-files=all -- .claude/state .claude/harness.local.json 2>/dev/null)"
assert "3-1 state·개인 설정이 추적 안 된 파일로 안 보임" test -z "$st"

echo "▶ 4) --purge-state"
P="$(new_install)"
bash "$UNINSTALL" --yes --purge-state "$P" >/dev/null 2>&1
assert "4-1 state 제거" test ! -e "$P/.claude/state"
assert "4-2 .claude/state/ 줄 제거" gi_lacks "$P" '.claude/state/'
assert "4-3 harness.local.json 줄은 유지" gi_has "$P" '.claude/harness.local.json'

echo "▶ 5) --keep-state (하위 호환)"
P="$(new_install)"
rc=0; bash "$UNINSTALL" --yes --keep-state "$P" >/dev/null 2>&1 || rc=$?
assert "5-1 종료 0" test "$rc" -eq 0
assert "5-2 state 보존" test -f "$P/.claude/state/current.json"

echo "▶ 6) uninstall → install"
P="$(new_install)"
bash "$UNINSTALL" --yes "$P" >/dev/null 2>&1
bash "$INSTALL" --yes "$P" >/dev/null 2>&1
dup=0
hk=$(( $(gi_count "$P" '.harness-kit/') + $(gi_count "$P" '!.harness-kit/') ))
[ "$hk" = "1" ] || { dup=1; echo "     .harness-kit 줄 개수 $hk"; }
for l in '# harness-kit' '.harness-backup-*/' '.claude/state/' '.claude/harness.local.json' '.env.telegram' '.env.discord'; do
  [ "$(gi_count "$P" "$l")" = "1" ] || { dup=1; echo "     줄 '$l' 개수 $(gi_count "$P" "$l")"; }
done
assert "6-1 키트 줄·헤더 각 1개" test "$dup" -eq 0
assert "6-2 state 그대로 (install 이 덮지 않음)" grep -q '"phase-9"' "$P/.claude/state/current.json"

echo "▶ 7) 남는 줄이 없는 옛 블록"
P="$(mktemp -d)"; TMPS="$TMPS $P"
printf 'dist/\n\n# harness-kit\n.harness-kit/\n.harness-backup-*/\n\n# 사용자\n.idea/\n' > "$P/.gitignore"
mkdir -p "$P/.harness-kit"
bash "$UNINSTALL" --yes "$P" >/dev/null 2>&1
assert "7-1 헤더 제거" gi_lacks "$P" '# harness-kit'
assert "7-2 키트 줄 제거" eval 'gi_lacks "$P" .harness-kit/ && gi_lacks "$P" ".harness-backup-*/"'
assert "7-3 블록 밖 줄 유지" eval 'gi_has "$P" dist/ && gi_has "$P" "# 사용자" && gi_has "$P" .idea/'

echo ""
if [ "$FAIL" -eq 0 ]; then
  echo "✅ ALL PASS ($TOTAL)"
  exit 0
fi
echo "❌ FAIL $FAIL / $TOTAL"
exit 1
