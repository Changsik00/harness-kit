#!/usr/bin/env bash
# test-sdd-ship-artifacts.sh — RCA-001 의 막는 장치
# 불변식: `sdd ship` 뒤에 그 spec 디렉토리의 산출물이 커밋되지 않은 채 남지 않는다.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/lib/fixture.sh"

CLEAN=()
trap 'for d in "${CLEAN[@]:-}"; do [ -n "$d" ] && [ -d "$d" ] && rm -rf "$d"; done' EXIT

PASS=0; FAIL=0
ok()   { echo "  ✅ PASS: $*"; PASS=$((PASS + 1)); }
fail() { echo "  ❌ FAIL: $*"; FAIL=$((FAIL + 1)); }
eq()   { if [ "$2" = "$3" ]; then ok "$1"; else fail "$1 — 기대 [$3], 실제 [$2]"; fi; }

# project <phase|null> <spec-id> → main 에 기준 커밋, spec 브랜치에서 ship 직전인 프로젝트
project() {
  local d; d="$(make_fixture)"
  git -C "$d" checkout -q -B main
  if [ "$1" != null ]; then
    printf '# %s\n\n<!-- sdd:specs:start -->\n| ID | 슬러그 | 우선순위 | 상태 | 디렉토리 |\n|---|---|:---:|---|---|\n| `spec-9-01` | a | P1 | Active | `specs/%s/` |\n<!-- sdd:specs:end -->\n' "$1" "$2" > "$d/backlog/$1.md"
  fi
  git -C "$d" add -A; git -C "$d" commit -q --no-verify -m "chore: base"
  git -C "$d" checkout -q -b "$2"
  mkdir -p "$d/specs/$2"
  echo "# Walkthrough" > "$d/specs/$2/walkthrough.md"
  echo "# feat: 제목" > "$d/specs/$2/pr_description.md"
  jq --arg p "$1" --arg s "$2" '.phase=(if $p=="null" then null else $p end) | .spec=$s | .planAccepted=true' \
    "$d/.claude/state/current.json" > "$d/.s" && mv "$d/.s" "$d/.claude/state/current.json"
  echo "$d"
}
sdd() { (cd "$1" && shift && HARNESS_DRIFT_FETCH=0 bash .harness-kit/bin/sdd "$@" 2>&1); }
left() { git -C "$1" status --porcelain -- "$2"; }

echo "▶ 산출물을 모두 커밋"
P="$(project phase-9 spec-9-01-a)"; CLEAN+=("$P"); S="specs/spec-9-01-a"
echo "# spec 초안" > "$P/$S/spec.md"; git -C "$P" add "$S/spec.md"; git -C "$P" commit -q --no-verify -m "docs(spec-9-01): add spec"
echo "고친 spec" >> "$P/$S/spec.md"; echo "- [x] 끝" > "$P/$S/task.md"; echo "비평" > "$P/$S/critique.md"
echo "딴 파일" > "$P/other.txt"
out="$(sdd "$P" ship)"; rc=$?
eq "1-1 ship 성공" "$rc" 0
eq "1-2 spec 디렉토리에 남은 것이 없음" "$(left "$P" "$S")" ""
files="$(git -C "$P" show --name-only --format= HEAD | sort | tr '\n' ' ')"
eq "1-3 한 커밋에 전부, 다른 파일은 빼고" "$files" "$S/critique.md $S/pr_description.md $S/spec.md $S/task.md $S/walkthrough.md "
eq "1-4 커밋 제목" "$(git -C "$P" log -1 --format=%s)" "docs(spec-9-01): ship walkthrough and pr description"

echo "▶ spec-x 의 커밋 scope"
X="$(project null spec-x-hook-input-delivery)"; CLEAN+=("$X")
echo "- [x] 끝" > "$X/specs/spec-x-hook-input-delivery/task.md"
sdd "$X" ship >/dev/null
eq "2-1 slug 를 자르지 않음" "$(git -C "$X" log -1 --format=%s)" "docs(spec-x-hook-input-delivery): ship walkthrough and pr description"
eq "2-2 남은 것이 없음" "$(left "$X" specs)" ""

echo "▶ 커밋이 막히면 끝난 것으로 치지 않음"
B="$(project phase-9 spec-9-01-a)"; CLEAN+=("$B")
printf '#!/bin/sh\necho "막힘" >&2\nexit 1\n' > "$B/.git/hooks/pre-commit"; chmod +x "$B/.git/hooks/pre-commit"
out="$(sdd "$B" ship)"; rc=$?
[ "$rc" -ne 0 ] && ok "3-1 실패로 끝남 (exit $rc)" || fail "3-1 exit 0"
eq "3-2 활성 spec 유지" "$(jq -r .spec "$B/.claude/state/current.json")" "spec-9-01-a"
grep -q 'Active' "$B/backlog/phase-9.md" && ok "3-3 phase 표는 Active 그대로" || fail "3-3 phase 표가 바뀜"
case "$out" in *"ship commit 완료"*) fail "3-4 완료라고 출력함" ;; *) ok "3-4 완료라고 하지 않음" ;; esac
rm -f "$B/.git/hooks/pre-commit"
sdd "$B" ship >/dev/null; eq "3-5 막힌 이유를 없애면 다시 ship 됨" "$(jq -r .spec "$B/.claude/state/current.json")$(left "$B" specs)" "null"

echo "▶ 이미 모두 커밋한 경우"
A="$(project phase-9 spec-9-01-a)"; CLEAN+=("$A")
git -C "$A" add -A; git -C "$A" commit -q --no-verify -m "docs(spec-9-01): ship by hand"
sdd "$A" ship >/dev/null; rc=$?
eq "4-1 성공하고 상태를 초기화" "$rc $(jq -r .spec "$A/.claude/state/current.json")" "0 null"

echo ""
echo "  결과: PASS=$PASS  FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
