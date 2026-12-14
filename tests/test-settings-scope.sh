#!/usr/bin/env bash
set -uo pipefail

# test-settings-scope.sh
# spec-31-02: 설정 범위 분리와 사용자 소유
#
#   프로젝트 설정 .claude/harness.json       (git 추적)  backlogDir·specsDir·gitignore·precheck·models
#   개인·기기 설정 .claude/harness.local.json (gitignore) uxMode·directorMode·extensions
#   .harness-kit/installed.json = 설치 메타만, .harness-kit/harness.config.json 없음
#   state 는 사용자 소유 (install 은 없을 때만, kitVersion·installedAt 없음)
#
# 케이스 (spec 검증 계획 1~9):
#   1) 새 설치 --yes: 메타만·설정 파일 없음·state 사본 없음·.gitignore 줄
#   2) 새 설치 --prefix hk- --no-gitignore: project 파일 = 기본값 아닌 값만
#   3) sdd config 쓰기 위치 + 기본값 복귀 시 키·파일 삭제
#   4) precheck list --raw
#   5) 0.22.0 형태 설치 → install 재실행 → 이전
#   6) 이전 멱등 + 기본값은 옮기지 않음
#   7) 대상 파일에 이미 있는 키는 덮지 않음
#   8) install 인자 ≠ 기존 project 파일 → 경고, 파일 값 유지
#   9) state 파일 없이 sdd 가 state 에 쓰기

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
INSTALL="$ROOT/install.sh"

FAIL=0
TOTAL=0
pass() { TOTAL=$((TOTAL + 1)); echo "  ✅ $1"; }
fail() { TOTAL=$((TOTAL + 1)); echo "  ❌ $1"; FAIL=$((FAIL + 1)); }
assert() {  # assert "<설명>" <명령...>
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then pass "$desc"; else fail "$desc"; fi
}

FIXTURES=""
cleanup() { [ -n "$FIXTURES" ] && rm -rf $FIXTURES; }
trap cleanup EXIT

make_fixture() {
  local d
  d="$(mktemp -d)"
  git -C "$d" init -q
  git -C "$d" checkout -q -b main 2>/dev/null || true
  git -C "$d" config user.email "test@local"
  git -C "$d" config user.name "test"
  FIXTURES="$FIXTURES $d"
  echo "$d"
}

sdd_in() {  # sdd_in <fixture> <args...>
  local d="$1"; shift
  (cd "$d" && bash .harness-kit/bin/sdd "$@")
}

# jq 조건이 참인지
jq_true() {  # jq_true <file> <filter>
  [ -f "$1" ] && [ "$(jq -r "$2" "$1" 2>/dev/null)" = "true" ]
}

# 두 JSON 이 키 순서 무관하게 같은지
json_eq() {  # json_eq <file> <json-string>
  [ -f "$1" ] || return 1
  [ "$(jq -S -c . "$1" 2>/dev/null)" = "$(echo "$2" | jq -S -c .)" ]
}

# 파일 체크섬 (없으면 none)
cks() { { cksum < "$1"; } 2>/dev/null || echo none; }
# 파일이 있고 체크섬이 같은지
same_cksum() {  # same_cksum <file> <before>
  [ -f "$1" ] && [ "$(cksum < "$1")" = "$2" ]
}

META_KEYS='["installedAt","installedCommands","kitOrigin","kitVersion"]'

# ─────────────────────────────────────────────────────────
echo "▶ 1) 새 설치 --yes"
F1="$(make_fixture)"
bash "$INSTALL" --yes "$F1" >/dev/null 2>&1
assert "1-1 installed.json 키 = 메타 4개"           jq_true "$F1/.harness-kit/installed.json" "keys == $META_KEYS"
assert "1-2 .claude/harness.json 없음 (기본값뿐)"   test ! -e "$F1/.claude/harness.json"
assert "1-3 .claude/harness.local.json 없음"        test ! -e "$F1/.claude/harness.local.json"
assert "1-4 .harness-kit/harness.config.json 없음"  test ! -e "$F1/.harness-kit/harness.config.json"
assert "1-5 state 에 kitVersion 없음"               jq_true "$F1/.claude/state/current.json" '(has("kitVersion") | not)'
assert "1-6 state 에 installedAt 없음"              jq_true "$F1/.claude/state/current.json" '(has("installedAt") | not)'
assert "1-7 .gitignore 에 .claude/harness.local.json" grep -qxF '.claude/harness.local.json' "$F1/.gitignore"

# ─────────────────────────────────────────────────────────
echo "▶ 2) 새 설치 --prefix hk- --no-gitignore"
F2="$(make_fixture)"
bash "$INSTALL" --yes --prefix hk- --no-gitignore "$F2" >/dev/null 2>&1
assert "2-1 project 파일 = backlogDir·specsDir·gitignore false 만" \
  json_eq "$F2/.claude/harness.json" '{"backlogDir":"hk-backlog","specsDir":"hk-specs","gitignore":false}'
assert "2-2 .harness-kit/harness.config.json 없음"  test ! -e "$F2/.harness-kit/harness.config.json"
assert "2-3 .gitignore 에 .claude/harness.local.json (추적 모드도)" grep -qxF '.claude/harness.local.json' "$F2/.gitignore"

# ─────────────────────────────────────────────────────────
echo "▶ 3) sdd config 쓰기 위치"
F3="$(make_fixture)"
bash "$INSTALL" --yes "$F3" >/dev/null 2>&1
INST_BEFORE="$(cksum < "$F3/.harness-kit/installed.json")"
sdd_in "$F3" config ux-mode text >/dev/null 2>&1
sdd_in "$F3" config director-mode on >/dev/null 2>&1
sdd_in "$F3" config precheck add "echo ok" >/dev/null 2>&1
assert "3-1 uxMode → local 파일"        jq_true "$F3/.claude/harness.local.json" '.uxMode == "text"'
assert "3-2 directorMode → local 파일"  jq_true "$F3/.claude/harness.local.json" '.directorMode == true'
assert "3-3 precheck → project 파일"    jq_true "$F3/.claude/harness.json" '.precheck == ["echo ok"]'
assert "3-4 installed.json 불변"        same_cksum "$F3/.harness-kit/installed.json" "$INST_BEFORE"
assert "3-5 sdd config ux-mode 조회"    sh -c "cd '$F3' && bash .harness-kit/bin/sdd config ux-mode | grep -q 'uxMode: text'"
sdd_in "$F3" config ux-mode interactive >/dev/null 2>&1
assert "3-6 기본값 복귀 → uxMode 키 삭제" jq_true "$F3/.claude/harness.local.json" '(has("uxMode") | not)'
sdd_in "$F3" config director-mode off >/dev/null 2>&1
assert "3-7 모든 키가 기본값 → local 파일 삭제" test ! -e "$F3/.claude/harness.local.json"
sdd_in "$F3" config precheck remove 1 >/dev/null 2>&1
assert "3-8 precheck 비움 → project 파일 삭제" test ! -e "$F3/.claude/harness.json"

# ─────────────────────────────────────────────────────────
echo "▶ 4) precheck list --raw"
F4="$(make_fixture)"
bash "$INSTALL" --yes "$F4" >/dev/null 2>&1
assert "4-1 비었으면 빈 출력" test -z "$(sdd_in "$F4" config precheck list --raw 2>/dev/null)"
sdd_in "$F4" config precheck add "echo a" >/dev/null 2>&1
sdd_in "$F4" config precheck add "npm run lint -- --max-warnings 0" >/dev/null 2>&1
RAW="$(sdd_in "$F4" config precheck list --raw 2>/dev/null)"
EXPECTED="$(printf 'echo a\nnpm run lint -- --max-warnings 0')"
assert "4-2 한 줄에 명령 하나" test "$RAW" = "$EXPECTED"

# ─────────────────────────────────────────────────────────
echo "▶ 5) 0.22.0 형태 설치 → install 재실행"
F5="$(make_fixture)"
bash "$INSTALL" --yes --prefix hk- "$F5" >/dev/null 2>&1
rm -f "$F5/.claude/harness.json" "$F5/.claude/harness.local.json"
jq '. + {uxMode:"text", directorMode:true, precheck:["npm run lint","npm test"],
        extensions:{serena:{scope:"local", installedAt:"2026-06-14T10:22:42Z"}}}' \
  "$F5/.harness-kit/installed.json" > "$F5/inst.tmp" && mv "$F5/inst.tmp" "$F5/.harness-kit/installed.json"
echo '{"backlogDir":"hk-backlog","specsDir":"hk-specs","gitignore":true,"models":{"director":"sonnet","worker":"sonnet","scout":"haiku"}}' \
  > "$F5/.harness-kit/harness.config.json"
jq '. + {kitVersion:"0.22.0", installedAt:"2026-10-21T00:00:00Z", phase:"phase-1"}' \
  "$F5/.claude/state/current.json" > "$F5/st.tmp" && mv "$F5/st.tmp" "$F5/.claude/state/current.json"
bash "$INSTALL" --yes "$F5" >/dev/null 2>&1
assert "5-1 project 파일 = prefix·precheck·models (gitignore true 는 기본값이라 없음)" \
  json_eq "$F5/.claude/harness.json" '{"backlogDir":"hk-backlog","specsDir":"hk-specs","precheck":["npm run lint","npm test"],"models":{"director":"sonnet","worker":"sonnet","scout":"haiku"}}'
assert "5-2 local 파일 = uxMode·directorMode·extensions" \
  json_eq "$F5/.claude/harness.local.json" '{"uxMode":"text","directorMode":true,"extensions":{"serena":{"scope":"local","installedAt":"2026-06-14T10:22:42Z"}}}'
assert "5-3 installed.json 키 = 메타 4개"          jq_true "$F5/.harness-kit/installed.json" "keys == $META_KEYS"
assert "5-4 옛 harness.config.json 삭제"           test ! -e "$F5/.harness-kit/harness.config.json"
assert "5-5 prefix 유지 — backlog/ 새로 안 생김"   test ! -e "$F5/backlog"
assert "5-6 state phase 유지"                      jq_true "$F5/.claude/state/current.json" '.phase == "phase-1"'
assert "5-7 state kitVersion·installedAt 삭제"     jq_true "$F5/.claude/state/current.json" '((has("kitVersion") or has("installedAt")) | not)'

# ─────────────────────────────────────────────────────────
echo "▶ 6) 이전 멱등 + 기본값은 옮기지 않음"
P_BEFORE="$(cks "$F5/.claude/harness.json")"
L_BEFORE="$(cks "$F5/.claude/harness.local.json")"
bash "$INSTALL" --yes "$F5" >/dev/null 2>&1
assert "6-1 두 번째 실행 — project 파일 동일" same_cksum "$F5/.claude/harness.json" "$P_BEFORE"
assert "6-2 두 번째 실행 — local 파일 동일"   same_cksum "$F5/.claude/harness.local.json" "$L_BEFORE"
F6="$(make_fixture)"
bash "$INSTALL" --yes "$F6" >/dev/null 2>&1
jq '. + {uxMode:"interactive", directorMode:false, precheck:[]}' \
  "$F6/.harness-kit/installed.json" > "$F6/inst.tmp" && mv "$F6/inst.tmp" "$F6/.harness-kit/installed.json"
echo '{"gitignore":true,"models":{"director":"opus","worker":"sonnet","scout":"haiku"}}' > "$F6/.harness-kit/harness.config.json"
bash "$INSTALL" --yes "$F6" >/dev/null 2>&1
assert "6-3 기본값뿐 → project 파일 안 생김" test ! -e "$F6/.claude/harness.json"
assert "6-4 기본값뿐 → local 파일 안 생김"   test ! -e "$F6/.claude/harness.local.json"
assert "6-5 installed.json 키 = 메타 4개"     jq_true "$F6/.harness-kit/installed.json" "keys == $META_KEYS"
assert "6-6 옛 harness.config.json 삭제"     test ! -e "$F6/.harness-kit/harness.config.json"

# ─────────────────────────────────────────────────────────
echo "▶ 7) 대상 파일에 이미 있는 키는 덮지 않음"
F7="$(make_fixture)"
bash "$INSTALL" --yes "$F7" >/dev/null 2>&1
echo '{"precheck":["a"]}' > "$F7/.claude/harness.json"
jq '. + {precheck:["b"]}' "$F7/.harness-kit/installed.json" > "$F7/inst.tmp" && mv "$F7/inst.tmp" "$F7/.harness-kit/installed.json"
bash "$INSTALL" --yes "$F7" >/dev/null 2>&1
assert "7-1 project precheck 유지 [\"a\"]"     jq_true "$F7/.claude/harness.json" '.precheck == ["a"]'
assert "7-2 installed.json 에서 precheck 제거" jq_true "$F7/.harness-kit/installed.json" '(has("precheck") | not)'

# ─────────────────────────────────────────────────────────
echo "▶ 8) install 인자 ≠ 기존 project 파일"
F8="$(make_fixture)"
bash "$INSTALL" --yes --prefix hk- "$F8" >/dev/null 2>&1
P8_BEFORE="$(cks "$F8/.claude/harness.json")"
OUT8="$(bash "$INSTALL" --yes --prefix xx- "$F8" 2>&1)"
assert "8-1 경고에 .claude/harness.json 언급" sh -c "printf '%s' \"\$1\" | grep -q '\\.claude/harness\\.json'" _ "$OUT8"
assert "8-2 project 파일 불변"                same_cksum "$F8/.claude/harness.json" "$P8_BEFORE"
assert "8-3 xx-backlog 안 생김"              test ! -e "$F8/xx-backlog"

# ─────────────────────────────────────────────────────────
echo "▶ 9) state 파일 없이 sdd 가 state 에 쓰기"
F9="$(make_fixture)"
bash "$INSTALL" --yes "$F9" >/dev/null 2>&1
rm -f "$F9/.claude/state/current.json"
assert "9-1 sdd test passed 성공"         sdd_in "$F9" test passed
assert "9-2 state 생성 + lastTestPass 기록" jq_true "$F9/.claude/state/current.json" '.lastTestPass != null'

# ─────────────────────────────────────────────────────────
echo ""
echo "결과: $((TOTAL - FAIL))/$TOTAL 통과"
[ "$FAIL" -eq 0 ] || exit 1
