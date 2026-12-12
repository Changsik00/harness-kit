#!/usr/bin/env bash
set -euo pipefail

# test-wiki-schema-v2.sh
# spec-30-01: wiki 3층 구조 · 제자리 갱신 규약의 정적 계약 검증
#   (인제스트는 LLM 절차라 행동은 검증하지 못한다 — 문구·섹션·마커·크기만 고정)
#   1. 컴포넌트 페이지 템플릿
#   2. schema.md 규약 문구
#   4. 시범 페이지 섹션·크기 상한
#   3. /hk-wiki-ingest 계약
#   5. verify 마커
#   6. decisions/patterns 격하 배너 + index 안내
#   7. CLAUDE fragment 조회 순서
#  11. 컴포넌트 페이지 5개 + threads.md 형식 (spec-30-03)

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

FAIL=0

pass() { echo "  ✓ $1"; }
fail() { echo "  ✗ $1"; FAIL=$((FAIL + 1)); }

echo "═══════════════════════════════════════════"
echo " wiki schema v2 (spec-30-01)"
echo "═══════════════════════════════════════════"

# ─────────────────────────────────────────────
echo ""
echo "▶ Case 1: 컴포넌트 페이지 템플릿"
TPL="$ROOT/sources/templates/wiki-component.md"
TPL_COPY="$ROOT/.harness-kit/agent/templates/wiki-component.md"

if [ -f "$TPL" ]; then
  pass "sources/templates/wiki-component.md 존재"
  for field in kind sources covers linked updated; do
    if awk 'NR==1&&/^---/{f=1;next} f&&/^---/{exit} f' "$TPL" | grep -q "^${field}:"; then
      pass "frontmatter $field:"
    else
      fail "frontmatter $field: 없음"
    fi
  done
  for sec in "책임" "현재 설계" "변경 이력" "반복·미결" "기술 부채" "관련 결정"; do
    if grep -q "^## ${sec}" "$TPL"; then
      pass "섹션 ## $sec"
    else
      fail "섹션 ## $sec 없음"
    fi
  done
else
  fail "sources/templates/wiki-component.md 없음"
fi

if [ -f "$TPL_COPY" ] && cmp -s "$TPL" "$TPL_COPY"; then
  pass "사본 .harness-kit/agent/templates/ 와 동일"
else
  fail "사본 없음 또는 원본과 다름"
fi

# ─────────────────────────────────────────────
echo ""
echo "▶ Case 2: schema.md 규약 문구"
SCHEMA="$ROOT/docs/wiki/schema.md"
for phrase in "direction.md" "components/" "threads.md" "변경 이력" "충돌" "사용자 확인" "<!-- verify:" "200줄" "150줄" "300줄" "covers"; do
  if grep -qF -- "$phrase" "$SCHEMA"; then
    pass "schema.md — '$phrase'"
  else
    fail "schema.md — '$phrase' 없음"
  fi
done
if grep -qE "삭제하거나 교체하지 않는다|삭제·교체하지 않는다" "$SCHEMA"; then
  fail "schema.md — append-only 문구가 남아 있음"
else
  pass "schema.md — append-only 문구 없음"
fi

# ─────────────────────────────────────────────
echo ""
echo "▶ Case 4: 시범 페이지 섹션·크기 상한"
DIR="$ROOT/docs/wiki/direction.md"
for sec in "한 줄 의도" "원칙 대비 현황" "연혁" "반복되는 방향 이슈" "열린 질문"; do
  if grep -q "^## ${sec}" "$DIR"; then pass "direction.md ## $sec"; else fail "direction.md ## $sec 없음"; fi
done
lines="$(wc -l < "$DIR" | tr -d ' ')"
if [ "$lines" -le 150 ]; then pass "direction.md ${lines}줄 (<=150)"; else fail "direction.md ${lines}줄 (>150)"; fi

for page in "$ROOT"/docs/wiki/components/*.md; do
  name="components/$(basename "$page")"
  for sec in "책임" "현재 설계" "변경 이력" "반복·미결" "기술 부채" "관련 결정"; do
    if grep -q "^## ${sec}" "$page"; then pass "$name ## $sec"; else fail "$name ## $sec 없음"; fi
  done
  lines="$(wc -l < "$page" | tr -d ' ')"
  if [ "$lines" -le 200 ]; then pass "$name ${lines}줄 (<=200)"; else fail "$name ${lines}줄 (>200)"; fi
done

# ─────────────────────────────────────────────
echo ""
echo "▶ Case 3: /hk-wiki-ingest 계약"
ING="$ROOT/sources/commands/hk-wiki-ingest.md"
ING_COPY="$ROOT/.claude/commands/hk-wiki-ingest.md"
for phrase in "covers" "Proposed Changes" "사용자 확인" "변경 이력" "제자리" "threads.md"; do
  if grep -qF -- "$phrase" "$ING"; then pass "hk-wiki-ingest — '$phrase'"; else fail "hk-wiki-ingest — '$phrase' 없음"; fi
done
for phrase in "삭제하거나 교체하지 않는다" "섹션 하단에 추가"; do
  if grep -qF -- "$phrase" "$ING"; then fail "hk-wiki-ingest — 구 규약 문구 잔존: '$phrase'"; else pass "hk-wiki-ingest — 구 규약 문구 없음: '$phrase'"; fi
done
if [ -f "$ING_COPY" ] && cmp -s "$ING" "$ING_COPY"; then pass "사본 .claude/commands/ 와 동일"; else fail "사본 없음 또는 원본과 다름"; fi

# ─────────────────────────────────────────────
echo ""
echo "▶ Case 6: decisions/patterns 격하 배너 (내용 불감소)"
# 격하 전 줄 수(320/343) 이상이어야 한다 — 배너만 추가, 삭제 없음
for pair in "decisions.md:320" "patterns.md:343"; do
  f="${pair%%:*}"; base="${pair##*:}"
  page="$ROOT/docs/wiki/$f"
  if grep -qF "출처별 로그" "$page" && grep -qF "direction.md" "$page"; then
    pass "$f — 격하 배너(출처별 로그 → direction)"
  else
    fail "$f — 격하 배너 없음"
  fi
  lines="$(wc -l < "$page" | tr -d ' ')"
  if [ "$lines" -ge "$base" ]; then pass "$f — ${lines}줄 (>=${base}, 삭제 없음)"; else fail "$f — ${lines}줄 (<${base}, 내용이 줄었음)"; fi
done
INDEX="$ROOT/docs/wiki/index.md"
for phrase in "3층" "threads.md" "출처별 로그"; do
  if grep -qF -- "$phrase" "$INDEX"; then pass "index.md — '$phrase'"; else fail "index.md — '$phrase' 없음"; fi
done

# ─────────────────────────────────────────────
echo ""
echo "▶ Case 7: CLAUDE fragment 조회 순서"
for frag in "$ROOT/sources/claude-fragments/CLAUDE.fragment.md" "$ROOT/.harness-kit/CLAUDE.fragment.md"; do
  fname="${frag#$ROOT/}"
  line="$(grep -F 'docs/wiki/' "$frag" | grep -F 'schema.md' | head -1 || true)"
  for phrase in "direction.md" "components/" "threads.md"; do
    case "$line" in *"$phrase"*) pass "$fname — '$phrase'" ;; *) fail "$fname — 질의 문구에 '$phrase' 없음" ;; esac
  done
done

# ─────────────────────────────────────────────
echo ""
echo "▶ Case 5: hooks.md verify 마커 (표 바로 위)"
HOOKS="$ROOT/docs/wiki/components/hooks.md"
marker_next="$(grep -A1 -F '<!-- verify: hooks-defaults -->' "$HOOKS" | tail -1 || true)"
case "$marker_next" in
  "|"*) pass "hooks-defaults 마커 바로 아래가 표" ;;
  *)    fail "hooks-defaults 마커 없음 또는 표가 바로 아래에 없음" ;;
esac

# ─────────────────────────────────────────────
echo ""
echo "▶ Case 11: 컴포넌트 페이지 5개 + threads.md (spec-30-03)"
# 섹션·크기는 Case 4 가 components/*.md 전부에 적용한다 — 여기서는 존재·covers·연결·threads 형식
for name in sdd-cli governance-commands install-update state-config docs-wiki; do
  page="$ROOT/docs/wiki/components/$name.md"
  if [ ! -f "$page" ]; then fail "components/$name.md 없음"; continue; fi
  pass "components/$name.md 존재"
  # covers: 아래에 '  - <경로>' 가 하나 이상
  ncov="$(awk 'NR==1&&/^---/{f=1;next} f&&/^---/{exit} f&&/^covers:/{c=1;next} f&&c&&/^  - /{n++;next} f&&c{c=0} END{print n+0}' "$page")"
  if [ "$ncov" -ge 1 ]; then pass "components/$name.md covers: ${ncov}개"; else fail "components/$name.md covers: 비어 있음"; fi
  if grep -qF "[[wiki/components/$name]]" "$INDEX"; then pass "index.md — [[wiki/components/$name]]"; else fail "index.md — [[wiki/components/$name]] 없음"; fi
done

THREADS="$ROOT/docs/wiki/threads.md"
if [ ! -f "$THREADS" ]; then
  fail "threads.md 없음"
else
  pass "threads.md 존재"
  lines="$(wc -l < "$THREADS" | tr -d ' ')"
  if [ "$lines" -le 300 ]; then pass "threads.md ${lines}줄 (<=300)"; else fail "threads.md ${lines}줄 (>300)"; fi

  # 스레드 = '### ' 블록. 블록마다 상태·경과·관련 페이지, 상태는 어휘 이내
  bad="$(awk '
    function check() {
      if (title == "") return
      if (!st)  print title " — 상태 없음"
      if (!ev)  print title " — 경과 없음"
      if (!rel) print title " — 관련 페이지 없음"
      if (st && !okst) print title " — 상태 어휘 밖: " stv
    }
    /^### /{ check(); title=$0; st=ev=rel=okst=0; stv=""; next }
    /^## /{ check(); title=""; next }
    title != "" && /^- \*\*상태\*\*:/ {
      st=1; stv=$0; sub(/^- \*\*상태\*\*:[[:space:]]*/, "", stv)
      if (stv ~ /^(해소|수용|미결|⚠ 충돌 대기)/) okst=1
    }
    title != "" && /^- \*\*경과\*\*:/ { ev=1 }
    title != "" && /^- \*\*관련 페이지\*\*:/ { rel=1 }
    END { check() }
  ' "$THREADS")"
  if [ -z "$bad" ]; then pass "threads.md — 스레드마다 상태·경과·관련 페이지, 상태 어휘 이내"; else
    echo "$bad" | while IFS= read -r l; do echo "    · $l"; done
    fail "threads.md — 스레드 형식 위반"
  fi
  n="$(grep -c '^### ' "$THREADS" || true)"
  if [ "$n" -ge 11 ]; then pass "threads.md — 스레드 ${n}개 (>=11)"; else fail "threads.md — 스레드 ${n}개 (<11)"; fi

  # 필수 스레드 (spec-30-03 요구사항 2) — 제목 줄에서 키워드로 확인
  for kw in "경량화" "셸 정책" "단계론" "정책 불일치" "단어 상한" "append-only" "크로스 에이전트" "외부 검증" "Linux CI" "phase 파일 상태" "supersedes"; do
    if grep '^### ' "$THREADS" | grep -qF -- "$kw"; then pass "threads.md 스레드 — '$kw'"; else fail "threads.md 스레드 — '$kw' 없음"; fi
  done
fi
if grep -qF "[[wiki/threads]]" "$DIR"; then pass "direction.md → [[wiki/threads]]"; else fail "direction.md → [[wiki/threads]] 링크 없음"; fi
if grep -qF "[[wiki/threads]]" "$INDEX"; then pass "index.md → [[wiki/threads]]"; else fail "index.md → [[wiki/threads]] 없음"; fi

echo ""
if [ "$FAIL" -eq 0 ]; then
  echo "✓ wiki schema v2 PASS"
  exit 0
fi
echo "✗ wiki schema v2 FAIL: $FAIL"
exit 1
