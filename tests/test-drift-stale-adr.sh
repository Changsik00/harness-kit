#!/usr/bin/env bash
# test-drift-stale-adr.sh — sdd status 의 stale ADR 검사 (_drift_stale_adr)
#
# 기준: ADR 이 적은 경로가 git 에 있었는데 지금 없으면 stale 이다.
# 한 번도 없던 것(예시·줄여 쓴 이름·패키지 이름)과 git 이 무시하는 것은 stale 이 아니다 (RCA-008).
# 임시 저장소에서 돈다 — 실제 저장소의 파일이나 새로 복제했는지에 따라 결과가 달라지지 않는다.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=tests/lib/fixture.sh
source "$ROOT/tests/lib/fixture.sh"

PASS=0; FAIL=0
ok()   { echo "  ✅ PASS: $*"; PASS=$((PASS + 1)); }
fail() { echo "  ❌ FAIL: $*"; FAIL=$((FAIL + 1)); }

F="$(make_fixture)"
trap 'rm -rf "$F"' EXIT
g() { git -C "$F" "$@"; }
put() { mkdir -p "$F/$(dirname "$1")"; echo "${2:-x}" > "$F/$1"; }
commit() { g add -A && g commit -q --no-verify -m "$1"; }

# ADR 하나만 두고 stale 줄을 읽는다
adr() { mkdir -p "$F/docs/decisions"; rm -f "$F"/docs/decisions/ADR-*.md; printf '# ADR-001: t\n\n%s\n' "$1" > "$F/docs/decisions/ADR-001-t.md"; }
stale() { ( cd "${1:-$F}" && HARNESS_DRIFT_FETCH=0 bash .harness-kit/bin/sdd status 2>&1 ) | grep 'stale ADR' | sed $'s/\033\\[[0-9;]*m//g; s/^ *//'; }
yes_() { adr "$2"; local o; o="$(stale)"; [ "$o" = "stale ADR: 1 (missing-path) — docs/decisions/ADR-001-t.md" ] && ok "$1" || fail "$1 — 알려야 하는데: ${o:-조용함}"; }
no_()  { adr "$2"; local o; o="$(stale)"; [ -z "$o" ] && ok "$1" || fail "$1 — 조용해야 하는데: $o"; }

put src/keep.ts; put src/gone.ts; put src/old-name.ts "$(seq 1 30)"; put lib/dead/a.ts; put lib/dead/b.ts; put lib/live.ts
put src/back.ts; put @app/core/gone.ts; put @app/core/keep.ts; put "문서/옛 설계.md"; put build/out.js; put .env.sample
commit base
g rm -q src/gone.ts src/back.ts @app/core/gone.ts "문서/옛 설계.md"; g rm -rq lib/dead; g mv src/old-name.ts src/new-name.ts; commit remove
put src/back.ts again; commit "bring back"
printf '%s\n' 'build/' 'dist/' '.env.local' >> "$F/.gitignore"; g rm -rq --cached build; rm -rf "$F/build"; commit "ignore build"

echo "▶ 1. 있다가 없어진 경로는 알린다"
yes_ "1-1 지운 파일" '`src/gone.ts` 를 쓴다'
yes_ "1-2 이름을 바꾼 파일" '`src/old-name.ts`'
yes_ "1-3 지운 폴더" '`lib/dead/` 아래에 둔다'
yes_ "1-4 한글·공백이 든 경로" '`문서/옛 설계.md`'
yes_ "1-5 ./ 를 붙인 경로" '`./src/gone.ts`'
yes_ "1-6 한 ADR 에 여러 개여도 1건" '`src/gone.ts` `lib/dead/` `src/old-name.ts`'
yes_ "1-7 다른 낱말 사이에 섞여 있어도" '`{id}/x.ts` `src/keep.ts` `@scope/pkg@1.2` `src/gone.ts`'
yes_ "1-8 @ 로 시작하는 폴더의 지운 파일" '`@app/core/gone.ts`'

echo "▶ 2. 지금 있는 경로는 조용하다"
no_ "2-1 파일과 폴더" '`src/keep.ts` `lib/` `src/new-name.ts`'
no_ "2-2 지웠다가 다시 만든 파일" '`src/back.ts`'

echo "▶ 3. git 이 무시하는 파일은 없어도 조용하다 (새로 복제한 저장소)"
no_ "3-1 처음부터 무시한 것" '`dist/` `dist/app.js` `conf/.env.local`'
no_ "3-2 추적하다가 무시로 바꾼 것" '`build/` `build/out.js`'
rm -f "$F/.harness-kit/cache.json"
no_ "3-3 키트가 실행 중에 만드는 것" '`.claude/state/` `.harness-kit/cache.json`'

echo "▶ 4. 저장소에 있던 적이 없는 글은 조용하다"
no_ "4-1 glob" '`docs/wiki/*.md` `docs/decisions/ADR-*.md`'
no_ "4-2 npm 패키지·IAM role (#167)" '`@google-cloud/speech@6.7.1` `@scope/pkg` `roles/speech.editor`'
no_ "4-3 모노레포 별칭 — 실제 경로로 풀 수 없어 판정하지 않는다" '`@web/foo/bar.ts`'
no_ "4-4 자리표시" '`specs/{id}/spec.md` `src/<name>/index.ts`'
no_ "4-5 줄여 쓴 이름" '`dead/` `keep/` `old/gone.ts`'
no_ "4-6 URL·절대 경로·만들지 않은 파일" '`https://example.com/a.html` `/etc/hosts.conf` `src/planned.ts`'

echo "▶ 5. 개수와 목록"
rm -f "$F"/docs/decisions/ADR-*.md
for n in 1 2 3 4; do printf '`src/gone.ts`\n' > "$F/docs/decisions/ADR-00$n-t.md"; done
out="$(stale)"
case "$out" in "stale ADR: 4 (missing-path) — docs/decisions/ADR-001-t.md; docs/decisions/ADR-002-t.md; docs/decisions/ADR-003-t.md; …") ok "5-1 4건이면 3개와 …" ;; *) fail "5-1 실제: ${out:-조용함}" ;; esac

echo "▶ 6. 판정할 이력이 없으면 조용하고 status 는 성공한다"
adr '`src/gone.ts`'; commit adr
git clone -q --depth 1 "file://$F" "$F.shallow" 2>/dev/null
mkdir -p "$F.shallow/.harness-kit" && cp -R "$F/.harness-kit/." "$F.shallow/.harness-kit/"
o="$(stale "$F.shallow")"; ( cd "$F.shallow" && HARNESS_DRIFT_FETCH=0 bash .harness-kit/bin/sdd status >/dev/null 2>&1 ); rc=$?
[ -z "$o" ] && [ "$rc" = 0 ] && ok "6-1 이력 없이 복제한 저장소" || fail "6-1 rc=$rc ${o:-조용함}"
rm -rf "$F.shallow"
g config color.ui always; o="$(stale)"; [ -n "$o" ] && ok "6-2 git 색 출력을 항상 켜 두어도 같다" || fail "6-2 git 색 출력을 항상 켜 두어도 같다 — 조용함"

echo ""
echo "  결과: PASS=$PASS  FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
