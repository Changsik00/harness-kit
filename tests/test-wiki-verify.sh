#!/usr/bin/env bash
# tests/test-wiki-verify.sh
#
# spec-30-02: wiki 사실 검증 (`sdd doctor` W-5 / `sdd status` 진단)
#   1. 표가 hook 선언과 일치 → 침묵
#   2. hook 기본값을 바꾼 fixture (표는 그대로) → 불일치 보고
#   3. 코드에 hook 이 있는데 표에 없음 → 보고
#   4. 마커 아래에 표가 없음 → 보고
#   5. 알 수 없는 verify 키 → 보고
#   6. frontmatter sources:/covers: 경로가 존재하지 않음 → 보고
#   7. 페이지 크기 상한 초과 → 보고
#   9. 본 저장소 실측 → 불일치 0건 / status 진단 노출
#  10. /hk-wiki-lint 커맨드 계약 + schema Lint 절 역할 분담
#  11. 마커는 있는데 '기본' 열이 없음 → 검증 불가 보고 (침묵 금지)
#  12. sdd-subcommands — 표 ↔ 설치본 sdd main() dispatch (spec-30-03)
#  13. commands-list — 표 ↔ 설치본 .claude/commands/hk*.md (spec-30-03)
#  14. hooks-classification — 분류표 '차단' 행 ↔ 선언 block·모드별 hook (spec-30-03)
#   8. wiki 없음 / 마커·components 없음 → 침묵
#
# 임시 git repo 만 사용 (실제 repo 는 변경하지 않음). bash 3.2+ 호환.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SDD="$ROOT/sources/bin/sdd"

TMP_ROOT="$(mktemp -d)"
trap 'rm -rf "$TMP_ROOT"' EXIT

pass() { printf "  ✓ %s\n" "$1"; }
fail() { printf "  ✗ %s\n" "$1"; echo "    output: $2"; exit 1; }

# new_fixture <name> → installed 프로젝트 + hook 선언 3개 + 일치하는 wiki
new_fixture() {
  local d="$TMP_ROOT/$1"
  mkdir -p "$d/.harness-kit/hooks" "$d/docs/wiki/components" "$d/docs/decisions" "$d/backlog" "$d/specs"
  echo '{"kitVersion":"0.0.0"}' > "$d/.harness-kit/installed.json"
  echo '# Backlog Queue' > "$d/backlog/queue.md"
  printf 'hook_resolve_mode "BRANCH" "block"\n' > "$d/.harness-kit/hooks/check-branch.sh"
  printf 'hook_resolve_mode "DIFF_SIZE" "warn"\n' > "$d/.harness-kit/hooks/check-diff-size.sh"
  printf '_sr_default="block"\nhook_resolve_mode "STOP_RULES" "$_sr_default"\n' > "$d/.harness-kit/hooks/check-irreversible.sh"
  printf -- '---\nkind: catalog\n---\n# index\n' > "$d/docs/wiki/index.md"
  printf -- '---\nkind: catalog\n---\n# log\n' > "$d/docs/wiki/log.md"
  write_hooks_page "$d" "block" "warn" "auto=block / attended=warn"
  (cd "$d" && git init -q && git config user.email t@t && git config user.name t && git add -A && git commit -q -m init)
  echo "$d"
}

# write_hooks_page <dir> <branch-default> <diffsize-default> <irreversible-default>
write_hooks_page() {
  cat > "$1/docs/wiki/components/hooks.md" <<PAGE
---
kind: synthesis
sources: []
updated: 2026-10-23
---

# 컴포넌트 — hooks

## 현재 설계

<!-- verify: hooks-defaults -->
| hook | 걸리는 곳 | 기본 | 비고 |
|---|---|---|---|
| check-branch | PreToolUse Bash | **$2** | main 차단 |
| check-diff-size | PreToolUse Bash | $3 | 크기 |
| check-irreversible | PreToolUse Bash | **$4** | 모드별 |
PAGE
}

run_doctor() { (cd "$1" && bash "$SDD" doctor 2>&1 || true); }

echo "═══════════════════════════════════════════"
echo " wiki 사실 검증 (spec-30-02)"
echo "═══════════════════════════════════════════"

echo ""
echo "▶ Case 1: 표가 선언과 일치 → 침묵"
d="$(new_fixture match)"
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실"*"불일치"*) fail "일치인데 불일치 보고" "$out" ;; *) pass "침묵" ;; esac
case "$out" in *"wiki 사실 검증 OK"*) pass "doctor 에 통과 표시" ;; *) fail "doctor 통과 표시 없음" "$out" ;; esac

echo ""
echo "▶ Case 2: hook 기본값 변경 (표는 그대로) → 불일치 보고"
d="$(new_fixture changed)"
printf 'hook_resolve_mode "BRANCH" "warn"\n' > "$d/.harness-kit/hooks/check-branch.sh"
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*"check-branch"*) pass "check-branch 불일치 보고" ;; *) fail "불일치 미보고" "$out" ;; esac

echo ""
echo "▶ Case 3: 코드에 hook 이 있는데 표에 없음 → 보고"
d="$(new_fixture missing-row)"
printf 'hook_resolve_mode "SCOPE" "warn"\n' > "$d/.harness-kit/hooks/check-scope.sh"
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*"표에 없는 hook"*"check-scope"*) pass "표에 없는 hook 보고" ;; *) fail "미보고" "$out" ;; esac

echo ""
echo "▶ Case 4: 마커 아래에 표가 없음 → 보고"
d="$(new_fixture no-table)"
printf -- '---\nkind: synthesis\nsources: []\n---\n# x\n\n<!-- verify: hooks-defaults -->\n\n그냥 문단\n' > "$d/docs/wiki/components/hooks.md"
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*"표 없음"*) pass "표 없음 보고" ;; *) fail "미보고" "$out" ;; esac

echo ""
echo "▶ Case 5: 알 수 없는 verify 키 → 보고"
d="$(new_fixture bad-key)"
printf -- '---\nkind: synthesis\nsources: []\n---\n# x\n\n<!-- verify: no-such-key -->\n| a |\n|---|\n| b |\n' > "$d/docs/wiki/components/hooks.md"
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*"알 수 없는 verify 키"*"no-such-key"*) pass "알 수 없는 키 보고" ;; *) fail "미보고" "$out" ;; esac

echo ""
echo "▶ Case 6: sources:/covers: 경로 존재 확인 (path-exists)"
d="$(new_fixture bad-path)"
printf -- '---\nkind: synthesis\nsources:\n  - docs/decisions/ghost.md\n  - .harness-kit/hooks/check-branch.sh\ncovers:\n  - sources/nowhere/\n---\n# x\n' > "$d/docs/wiki/components/other.md"
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*"존재하지 않는 경로"*"ghost.md"*"nowhere"*) pass "없는 경로 2개 보고" ;; *) fail "미보고" "$out" ;; esac
case "$out" in *"check-branch.sh 존재"*) fail "존재하는 경로를 오보고" "$out" ;; *) pass "존재하는 경로는 보고 안 함" ;; esac
d="$(new_fixture ok-path)"
printf -- '---\nkind: synthesis\nsources:\n  - .harness-kit/hooks/check-branch.sh\ncovers:\n  - .harness-kit/hooks/\n---\n# x\n' > "$d/docs/wiki/components/other.md"
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*) fail "존재하는 경로인데 보고" "$out" ;; *) pass "존재하는 경로 침묵" ;; esac

echo ""
echo "▶ Case 7: 페이지 크기 상한 (components 200 / direction 150 / threads 300)"
d="$(new_fixture too-big)"
{ printf -- '---\nkind: synthesis\nsources: []\n---\n'; i=0; while [ "$i" -lt 210 ]; do echo "줄 $i"; i=$((i+1)); done; } > "$d/docs/wiki/components/big.md"
{ printf -- '---\nkind: synthesis\nsources: []\n---\n'; i=0; while [ "$i" -lt 160 ]; do echo "줄 $i"; i=$((i+1)); done; } > "$d/docs/wiki/direction.md"
out="$(run_doctor "$d")"
case "$out" in *"big.md"*"크기 상한 초과"*"direction.md"*"크기 상한 초과"*) pass "components/direction 초과 보고" ;; *) fail "미보고" "$out" ;; esac
{ printf -- '---\nkind: synthesis\nsources: []\n---\n'; i=0; while [ "$i" -lt 250 ]; do echo "줄 $i"; i=$((i+1)); done; } > "$d/docs/wiki/threads.md"
rm "$d/docs/wiki/components/big.md" "$d/docs/wiki/direction.md"
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*) fail "threads 250줄(<=300)인데 보고" "$out" ;; *) pass "threads 상한 이내 침묵" ;; esac

echo ""
echo "▶ Case 11: '기본' 열이 없는 표 → 검증 불가 보고"
d="$(new_fixture no-col)"
printf -- '---\nkind: synthesis\nsources: []\n---\n# x\n\n<!-- verify: hooks-defaults -->\n| hook | 모드 |\n|---|---|\n| check-branch | warn |\n' > "$d/docs/wiki/components/hooks.md"
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*"기본"*"검증 불가"*) pass "기본 열 없음 → 검증 불가 보고" ;; *) fail "조용히 통과함" "$out" ;; esac

echo ""
echo "▶ Case 8: wiki 없음 / 마커 없음 → 침묵"
d="$TMP_ROOT/no-wiki"
mkdir -p "$d/.harness-kit" "$d/backlog" "$d/specs"
echo '{"kitVersion":"0.0.0"}' > "$d/.harness-kit/installed.json"
echo '# Backlog Queue' > "$d/backlog/queue.md"
(cd "$d" && git init -q && git config user.email t@t && git config user.name t)
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*) fail "wiki 없는데 보고" "$out" ;; *) pass "wiki 없음 침묵" ;; esac
d="$(new_fixture no-marker)"
printf -- '---\nkind: synthesis\nsources: []\n---\n# x\n\n표 없음, 마커 없음\n' > "$d/docs/wiki/components/hooks.md"
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*) fail "마커 없는데 보고" "$out" ;; *) pass "마커 없음 침묵" ;; esac

echo ""
echo "▶ Case 9: 본 저장소 실측 + status 진단"
out="$(cd "$ROOT" && bash "$SDD" doctor 2>&1 || true)"
case "$out" in *"wiki 사실 검증 OK"*) pass "본 저장소 wiki 사실 불일치 0건" ;; *) fail "본 저장소에 불일치 있음" "$(printf '%s\n' "$out" | grep '사실')" ;; esac
d="$(new_fixture status-line)"
printf 'hook_resolve_mode "BRANCH" "warn"\n' > "$d/.harness-kit/hooks/check-branch.sh"
out="$(cd "$d" && bash "$SDD" status --no-drift 2>&1 || true)"
case "$out" in *"wiki 사실 불일치"*"check-branch"*) pass "sdd status 진단에 노출" ;; *) fail "status 진단에 없음" "$out" ;; esac

echo ""
echo "▶ Case 10: /hk-wiki-lint 커맨드 계약 + schema Lint 절"
LINT="$ROOT/sources/commands/hk-wiki-lint.md"
LINT_COPY="$ROOT/.claude/commands/hk-wiki-lint.md"
if [ -f "$LINT" ]; then
  for phrase in "모순" "대체" "미결" "출처" "verify" "수정하지 않는다" "(추정)" "sdd doctor"; do
    if grep -qF -- "$phrase" "$LINT"; then pass "hk-wiki-lint — '$phrase'"; else fail "hk-wiki-lint — '$phrase' 없음" ""; fi
  done
else
  fail "sources/commands/hk-wiki-lint.md 없음" ""
fi
if [ -f "$LINT_COPY" ] && cmp -s "$LINT" "$LINT_COPY"; then pass "사본 .claude/commands/ 와 동일"; else fail "사본 없음 또는 원본과 다름" ""; fi
SCHEMA="$ROOT/docs/wiki/schema.md"
for phrase in "사실 검증" "의미 lint" "/hk-wiki-lint" "보조 신호"; do
  if grep -qF -- "$phrase" "$SCHEMA"; then pass "schema.md Lint — '$phrase'"; else fail "schema.md Lint — '$phrase' 없음" ""; fi
done

# write_sdd_cli <dir> <extra-dispatch-line> <extra-table-row>
#   설치본 sdd 의 main() dispatch 와, 그 서브커맨드 표를 가진 sdd-cli.md 를 만든다.
#   별칭·플래그(help|-h|--help, version|-v|--version)와 기본값(*)은 대조에서 제외된다.
write_sdd_cli() {
  mkdir -p "$1/.harness-kit/bin"
  cat > "$1/.harness-kit/bin/sdd" <<SDD
#!/usr/bin/env bash
cmd_status() { case "\$1" in
    brief) : ;;
  esac; }
main() {
  local cmd="\${1:-help}"; shift || true
  case "\$cmd" in
    help|-h|--help) cmd_help ;;
    version|-v|--version) cmd_version ;;
    status)  cmd_status "\$@" ;;
    phase)   cmd_phase "\$@" ;;
    adr-index) cmd_adr_index "\$@" ;;
$2
    *)         err "알 수 없는 명령: \$cmd"; exit 1 ;;
  esac
}
main "\$@"
SDD
  cat > "$1/docs/wiki/components/sdd-cli.md" <<PAGE
---
kind: synthesis
sources: []
---
# 컴포넌트 — sdd CLI

<!-- verify: sdd-subcommands -->
| 서브커맨드 | 하는 일 |
|---|---|
| \`help\` | 도움말 |
| \`version\` | 버전 |
| \`sdd status\` | 상태 |
| \`phase new\` / \`phase done\` | phase |
| \`adr-index\` | ADR 인덱스 |
$3
PAGE
}

echo ""
echo "▶ Case 12: sdd-subcommands — 표 ↔ main() dispatch (spec-30-03)"
d="$(new_fixture sdd-match)"
write_sdd_cli "$d" "" ""
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*) fail "일치(별칭·플래그·하위 명령 포함)인데 보고" "$out" ;; *) pass "일치 침묵 (별칭·플래그·cmd_* 내부 case 제외)" ;; esac
d="$(new_fixture sdd-code-added)"
write_sdd_cli "$d" "    extend)   cmd_extend \"\$@\" ;;" ""
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*"표에 없는 서브커맨드"*"extend"*) pass "코드에 추가된 서브커맨드 보고" ;; *) fail "미보고" "$out" ;; esac
d="$(new_fixture sdd-table-only)"
write_sdd_cli "$d" "" "| \`ghost\` | 없는 명령 |"
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*"코드에 없는 서브커맨드"*"ghost"*) pass "표에만 있는 항목 보고" ;; *) fail "미보고" "$out" ;; esac
d="$(new_fixture sdd-no-bin)"
write_sdd_cli "$d" "" ""
rm "$d/.harness-kit/bin/sdd"
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*"sdd-subcommands"*"검증 불가"*) pass "sdd 본체 없음 → 검증 불가 보고" ;; *) fail "조용히 통과함" "$out" ;; esac

# write_commands <dir> <extra-row>
#   설치본 .claude/commands/ (hk.md, hk-*.md + 사용자 커맨드 하나)와 커맨드 표를 가진 페이지
write_commands() {
  mkdir -p "$1/.claude/commands"
  for c in hk hk-align hk-ship; do echo "# $c" > "$1/.claude/commands/$c.md"; done
  echo "# 사용자 커맨드" > "$1/.claude/commands/my-own.md"
  cat > "$1/docs/wiki/components/governance-commands.md" <<PAGE
---
kind: synthesis
sources: []
---
# 컴포넌트 — 거버넌스·커맨드

<!-- verify: commands-list -->
| 커맨드 | 하는 일 |
|---|---|
| \`/hk\` | 다음 행동 |
| \`/hk-align\` | 정렬 |
| \`/hk-ship\` | ship |
$2
PAGE
}

echo ""
echo "▶ Case 13: commands-list — 표 ↔ 설치본 .claude/commands/hk*.md (spec-30-03)"
d="$(new_fixture cmd-match)"
write_commands "$d" ""
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*) fail "일치(사용자 커맨드 제외)인데 보고" "$out" ;; *) pass "일치 침묵 (hk 외 사용자 커맨드 제외)" ;; esac
d="$(new_fixture cmd-added)"
write_commands "$d" ""
echo "# new" > "$d/.claude/commands/hk-new.md"
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*"표에 없는 커맨드"*"/hk-new"*) pass "추가된 커맨드 보고" ;; *) fail "미보고" "$out" ;; esac
d="$(new_fixture cmd-table-only)"
write_commands "$d" "| \`/hk-ghost\` | 없음 |"
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*"코드에 없는 커맨드"*"/hk-ghost"*) pass "표에만 있는 커맨드 보고" ;; *) fail "미보고" "$out" ;; esac
d="$(new_fixture cmd-no-dir)"
write_commands "$d" ""
rm -rf "$d/.claude/commands"
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*"commands-list"*"검증 불가"*) pass "커맨드 디렉토리 없음 → 검증 불가 보고" ;; *) fail "조용히 통과함" "$out" ;; esac

# write_classification <dir> <block-row-hooks>
#   분류표 페이지. fixture hook 선언: check-branch=block, check-irreversible=모드별($var), check-diff-size=warn
write_classification() {
  cat > "$1/docs/wiki/components/klass.md" <<PAGE
---
kind: synthesis
sources: []
---
# 분류

<!-- verify: hooks-classification -->
| 분류 | hook | 근거 |
|---|---|---|
| 차단 (block) | $2 | 결정론 |
| 다른 층이 차단 | check-plan-accept | pre-commit |
| 의도적 warn — 휴리스틱 | check-diff-size | 오탐 |
PAGE
}

echo ""
echo "▶ Case 14: hooks-classification — '차단' 행 ↔ 선언 block·모드별 hook (spec-30-03)"
d="$(new_fixture cls-match)"
write_classification "$d" "check-branch, check-irreversible(auto)"
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*) fail "일치(모드별 포함, 다른 행 무시)인데 보고" "$out" ;; *) pass "일치 침묵 (모드별=차단, '다른 층이 차단' 행 무시)" ;; esac
d="$(new_fixture cls-new-block)"
write_classification "$d" "check-branch, check-irreversible(auto)"
printf 'hook_resolve_mode "SECRETS" "block"\n' > "$d/.harness-kit/hooks/check-secrets.sh"
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*"차단 행에 없는 block hook"*"check-secrets"*) pass "새 block hook 이 차단 행에 없으면 보고" ;; *) fail "미보고" "$out" ;; esac
d="$(new_fixture cls-demoted)"
write_classification "$d" "check-branch, check-irreversible(auto)"
printf 'hook_resolve_mode "BRANCH" "warn"\n' > "$d/.harness-kit/hooks/check-branch.sh"
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*"차단 행"*"선언이 block"*"check-branch"*) pass "차단 행 hook 이 warn 으로 바뀌면 보고" ;; *) fail "미보고" "$out" ;; esac
d="$(new_fixture cls-no-row)"
printf -- '---\nkind: synthesis\nsources: []\n---\n# x\n\n<!-- verify: hooks-classification -->\n| 분류 | hook |\n|---|---|\n| 의도적 warn | check-diff-size |\n' > "$d/docs/wiki/components/klass.md"
out="$(run_doctor "$d")"
case "$out" in *"wiki 사실 불일치"*"차단"*"검증 불가"*) pass "차단 행 없음 → 검증 불가 보고" ;; *) fail "조용히 통과함" "$out" ;; esac

echo ""
echo "✓ wiki 사실 검증 PASS"
