#!/usr/bin/env bash
# test-install-first-commit.sh — RCA-003 의 막는 장치
# 불변식: 키트를 막 설치한 저장소는 어떤 설치 옵션에서도 설치된 파일 때문에 커밋이 막히지 않는다.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
source "$SCRIPT_DIR/lib/hook-input.sh"

CLEAN=()
trap 'for d in "${CLEAN[@]:-}"; do [ -n "$d" ] && [ -d "$d" ] && rm -rf "$d"; done' EXIT

PASS=0; FAIL=0
ok()   { echo "  ✅ PASS: $*"; PASS=$((PASS + 1)); }
fail() { echo "  ❌ FAIL: $*"; FAIL=$((FAIL + 1)); }

for opt in "" "--no-gitignore"; do
  name="install ${opt:-(기본)}"
  echo "▶ $name"
  D="$(mktemp -d)"; CLEAN+=("$D")
  # 실제 순서 그대로: 저장소를 만들고 → 설치하고(git pre-commit 도 들어감) → 전부 커밋
  git -C "$D" init -q; git -C "$D" config user.email t@example.com; git -C "$D" config user.name t
  git -C "$D" checkout -q -b setup
  bash "$ROOT/install.sh" --yes ${opt:+"$opt"} "$D" >/dev/null 2>&1 || fail "$name 설치 실패"
  git -C "$D" add -A
  n="$(git -C "$D" diff --cached --name-only | wc -l | tr -d ' ')"
  hook="$(git -C "$D" diff --cached --name-only | grep -c '^\.harness-kit/hooks/check-secrets\.sh$')"
  [ "$n" -gt 10 ] && ok "설치된 파일 ${n}개를 스테이징" || fail "스테이징된 파일이 ${n}개뿐"
  if [ -n "$opt" ]; then
    [ "$hook" -eq 1 ] && ok "hook 파일도 추적됨 (이 옵션의 조건)" || fail "hook 파일이 스테이징되지 않음 — 재현 조건이 아님"
  fi

  # Claude Code 가 커밋할 때: settings.json 에 등록된 hook 을 모두 실행
  run_registered "$D" Bash command 'git commit -m "chore: install harness-kit"'
  [ "$HK_BLOCKED" = 0 ] && [ -z "$HK_BROKEN" ] && ok "Claude hook 이 막지 않음" || fail "Claude hook 이 막음: ${HK_BROKEN}$(printf '%s' "$HK_SEEN" | head -5)"

  # 터미널에서 직접: git pre-commit
  out="$(git -C "$D" commit -m "chore: install harness-kit" 2>&1)"; rc=$?
  [ "$rc" -eq 0 ] && ok "git commit 성공" || fail "git commit 이 막힘 (exit $rc): $(printf '%s' "$out" | head -c 300)"
done

echo ""
echo "  결과: PASS=$PASS  FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
