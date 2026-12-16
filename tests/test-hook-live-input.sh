#!/usr/bin/env bash
# test-hook-live-input.sh — hook 이 실제 Claude Code 방식으로 동작하는지 (spec-x-hook-input-delivery, RCA-002)
#
# 설치한 fixture 의 .claude/settings.json 에 등록된 명령을 그대로, stdin JSON 으로 실행한다.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
source "$SCRIPT_DIR/lib/fixture.sh"
source "$SCRIPT_DIR/lib/hook-input.sh"

# 바깥 환경의 hook 모드가 결과를 바꾸지 않게 한다
for _v in $(env | cut -d= -f1 | grep '^HARNESS_'); do unset "$_v"; done

CLEAN=()
cleanup() { local d; for d in "${CLEAN[@]:-}"; do [ -n "$d" ] && [ -d "$d" ] && rm -rf "$d"; done; }
trap cleanup EXIT

PASS=0; FAIL=0
ok()   { echo "  ✅ PASS: $*"; PASS=$((PASS + 1)); }
fail() { echo "  ❌ FAIL: $*"; FAIL=$((FAIL + 1)); }

state() { local f="$1/.claude/state/current.json" t; t="$(mktemp)"; jq "$2" "$f" > "$t" && cat "$t" > "$f"; rm -f "$t"; }

# 기대: block | warn:<보여야 할 글자> | silent
expect() {
  local label="$1" want="$2" got
  if [ -n "$HK_BROKEN" ]; then fail "$label — 실행 실패:$HK_BROKEN"; return; fi
  if [ "$HK_COUNT" -eq 0 ]; then fail "$label — 실행된 hook 0개"; return; fi
  if [ "$HK_BLOCKED" -eq 1 ]; then got="block"; elif [ -n "$HK_SEEN" ]; then got="warn"; else got="silent"; fi
  case "$want" in
    warn:*)
      if [ "$got" = "warn" ] && printf '%s' "$HK_SEEN" | grep -qF -- "${want#warn:}"; then ok "$label → 경고"
      else fail "$label — 기대 $want, 실제 $got: $(printf '%s' "$HK_SEEN" | head -2 | tr '\n' ' ')"; fi ;;
    *)
      if [ "$got" = "$want" ]; then ok "$label → $got"
      else fail "$label — 기대 $want, 실제 $got: $(printf '%s' "$HK_SEEN" | head -2 | tr '\n' ' ')"; fi ;;
  esac
}
bash_in() { run_registered "$1" Bash command "$2" "${3:-$1}"; }

echo "═══════════════════════════════════════════════════════"
echo " test-hook-live-input (spec-x-hook-input-delivery)"
echo "═══════════════════════════════════════════════════════"

F="$(make_fixture)"; CLEAN+=("$F")
git -C "$F" checkout -q -B feature-x
state "$F" '.lastTestPass = (now | todate)'

echo "▶ 1. 비가역 명령: 입력이 전달되고, 모드별로 막거나 알린다"
state "$F" '.mode = "auto"'
bash_in "$F" "git reset --hard HEAD~1";  expect "1-1 auto + reset --hard" block
bash_in "$F" "git status";               expect "1-2 auto + git status" silent
state "$F" '.mode = "governed"'
bash_in "$F" "git reset --hard HEAD~1";  expect "1-3 governed + reset --hard" "warn:비가역"

long="git reset --hard $(printf 'x%.0s' $(seq 1 5000))"
bash_in "$F" "$long";                    expect "1-4 긴 명령도 경고" "warn:비가역"
[ "${#HK_SEEN}" -lt 1200 ] && ok "1-5 긴 명령을 대화에 통째로 되돌려 보내지 않음 (${#HK_SEEN}자)" || fail "1-5 경고 길이 ${#HK_SEEN}자"

echo "▶ 7. 커밋 메시지 형식"
msg_ok() { bash_in "$F" "$2"; expect "$1" silent; }
HEREDOC="git commit -m \"\$(cat <<'EOF'
docs(app): 첫 줄

둘째 문단
EOF
)\""
msg_ok "7-1 x·2·7 이 든 제목"            'git commit -m "feat(spec-x-foo): add 27 items"'
msg_ok "7-2 작은따옴표"                  "git commit -m 'refactor(spec-31-04): replace kit files'"
msg_ok "7-3 scope 없는 형식"             'git commit -m "chore: release 0.23.1"'
msg_ok "7-4 -m 여러 개 (첫 번째가 제목)"  'git commit -q -m "fix(app): a" -m "원인: 설명 문단"'
msg_ok "7-5 heredoc"                     "$HEREDOC"
msg_ok "7-6 -am"                         'git add . && git commit -am "test(app): b"'
bash_in "$F" "$(printf "git add a && git commit -q -F - <<'EOF'\nupdate stuff\n\nfeat(app): 본문\nEOF")"
expect "7-6b -F - heredoc 의 제목도 읽음" "warn:메시지: update stuff"
msg_ok "7-7 읽을 수 없는 메시지 (-F)"     'git commit -F msg.txt'
msg_ok "7-8 읽을 수 없는 메시지 (변수)"   'git commit -m "$MSG"'
msg_ok "7-9 Merge"                       'git commit -m "Merge branch a"'
bash_in "$F" 'git commit -m "update stuff"';    expect "7-10 형식 위반" "warn:메시지: update stuff"
bash_in "$F" 'git commit -m init && echo done';  expect "7-10b 따옴표 없는 메시지" "warn:메시지: init"
printf '%s' "$HK_SEEN" | grep -q 'echo done' && fail "7-10c 뒤 명령까지 메시지로 읽음" || ok "7-10c 뒤 명령은 메시지가 아님"
bash_in "$F" 'git commit -m "feature(app): x"'; expect "7-11 없는 type" "warn:커밋 메시지"
state "$F" '.lastTestPass = "2020-01-01T00:00:00Z"'
bash_in "$F" 'git commit -m "docs: 문서만"';     expect "7-12 scope 없는 docs 커밋은 테스트 기록 면제" silent
bash_in "$F" 'git commit -m "fix(app): a"';      expect "7-13 오래된 테스트 기록" "warn:테스트 통과 기록"
state "$F" '.lastTestPass = (now | todate)'

echo "▶ 8. push 전 체크박스"
state "$F" '.spec = "spec-x-demo"'; mkdir -p "$F/specs/spec-x-demo"
printf -- '- [x] 끝\n' > "$F/specs/spec-x-demo/task.md"
bash_in "$F" "git push origin feature-x";       expect "8-1 미완료 0개" silent
err="$(cd "$F" && hook_json command "git push" | bash "$F/.harness-kit/hooks/check-task-checkbox.sh" 2>&1 >/dev/null)"
[ -z "$err" ] && ok "8-2 미완료 0개일 때 오류 출력 없음" || fail "8-2 오류 출력: $err"
printf -- '- [ ] 남음\n' >> "$F/specs/spec-x-demo/task.md"
bash_in "$F" "git push origin feature-x";       expect "8-3 미완료 1개" "warn:체크박스 1개"
state "$F" '.spec = null'

echo "▶ 9. Plan Accept 전 편집 안내가 모델에 보인다"
state "$F" '.spec = "spec-x-demo" | .planAccepted = false'
run_registered "$F" Edit file_path "$F/src/app.ts";   expect "9-1 절대경로 production 파일" "warn:Plan Accept"
run_registered "$F" Write file_path "$F/docs/a.md";   expect "9-2 문서" silent
run_registered "$F" Write file_path "/elsewhere/scratch.py"; expect "9-3 프로젝트 밖 파일" silent
state "$F" '.planAccepted = true'
mkdir -p "$F/specs/spec-x-demo"
printf '#### [MODIFY] `src/app.ts`\n' > "$F/specs/spec-x-demo/spec.md"
run_registered "$F" Edit file_path "$F/lib/other.ts"; expect "9-4 spec 범위 밖 파일" "warn:범위 밖"
run_registered "$F" Write file_path "/elsewhere/scratch.py"; expect "9-5 프로젝트 밖 파일 (scope)" silent
state "$F" '.spec = null | .planAccepted = false'

echo "▶ 10. 입력이 없거나 이상해도 멈추지 않는다"
H="$F/.harness-kit/hooks/check-branch.sh"
# 5초 안에 끝나야 한다 (stdin 을 기다리면 안 되는 경우)
within() { ( "$@" ) & local p=$! i=0; while kill -0 "$p" 2>/dev/null; do i=$((i + 1)); [ "$i" -gt 50 ] && { kill "$p" 2>/dev/null; return 99; }; sleep 0.1; done; wait "$p"; }
c_empty()  { cd "$F" && bash "$H" </dev/null >/dev/null 2>&1; }
c_broken() { cd "$F" && printf '{oops' | bash "$H" >/dev/null 2>&1; }
within c_empty  && ok "10-1 stdin 비어 있음 → exit 0" || fail "10-1 stdin 비어 있음 (rc=$?)"
within c_broken && ok "10-2 깨진 JSON → exit 0"       || fail "10-2 깨진 JSON (rc=$?)"
# git hook 모드는 stdin 을 읽지 않는다: 남긴 입력이 그대로 있어야 한다
left="$(cd "$F" && printf 'KEEP\n' | { HARNESS_GIT_HOOK_MODE=1 bash "$F/.harness-kit/hooks/check-secrets.sh" >/dev/null 2>&1; cat; })"
[ "$left" = "KEEP" ] && ok "10-3 git hook 모드는 stdin 을 건드리지 않음" || fail "10-3 git hook 모드가 stdin 을 읽음"
# git hook 모드의 경고는 JSON 이 아니라 사람이 읽는 글이어야 한다
echo 'echo 1' > "$F/impl.sh"; git -C "$F" add impl.sh
out="$(git -C "$F" commit -q -m "test: precommit output" 2>&1)"
printf '%s' "$out" | grep -q hookSpecificOutput && fail "10-4 git commit 출력에 JSON 이 섞임" || ok "10-4 git commit 출력에 JSON 없음"

echo "▶ 2. main 직접 커밋 차단"
M="$(make_fixture)"; CLEAN+=("$M")
git -C "$M" branch -M main
state "$M" '.lastTestPass = (now | todate)'
bash_in "$M" 'git commit -m "feat(app): a"';   expect "2-1 main 에서 commit" block
bash_in "$M" 'git status && git log -1';     expect "2-2 main 에서 읽기 명령" silent
git -C "$M" checkout -q -b feature-y
bash_in "$M" 'git commit -m "feat(app): a"';   expect "2-3 기능 브랜치에서 commit" silent
git -C "$M" checkout -q main

echo "▶ 4. 복합 명령 안의 git commit"
C='git commit -m "feat(app): a"'
mkdir -p "$M/apps"
bash_in "$M" "git add . && $C";              expect "4-1 git add . && git commit" block
bash_in "$M" "cd $M && $C";                  expect "4-2 cd <프로젝트> && git commit" block
bash_in "$M" "sed -i '' s/a/b/ x.md; $C";    expect "4-3 ; 뒤의 git commit" block
bash_in "$M" "echo hi
$C";                                         expect "4-4 줄바꿈 뒤의 git commit" block
bash_in "$M" "$C" "$M/apps";                 expect "4-5 하위 폴더에서 commit" block
bash_in "$M" "HARNESS_HOOK_MODE=off $C";     expect "4-6 문서화된 우회" silent
bash_in "$M" "git -C . commit -m x";         expect "4-7 git -C (의도적 미감지)" silent
bash_in "$M" "git commit-graph verify";      expect "4-8 git commit-graph" silent
bash_in "$M" 'grep -n "git add\|git commit" a.md'; expect "4-9 글자로만 들어간 git commit" silent

echo "▶ 13. 같은 명령 안의 브랜치 이동"
git -C "$M" branch -f feature-y; echo a > "$M/file.md"
bash_in "$M" "git checkout -b new-a && $C";            expect "13-1 새 브랜치를 만들고 commit" silent
bash_in "$M" "git switch -q -c new-a; git add . && $C"; expect "13-2 switch -c 뒤 commit" silent
bash_in "$M" "git checkout feature-y && $C";           expect "13-3 있는 브랜치로 옮기고 commit" silent
bash_in "$M" "git checkout -b \"\$B\" && $C";          expect "13-4 이름을 알 수 없는 새 브랜치" silent
bash_in "$M" "git checkout -b new-a && git push -u origin new-a"; expect "13-5 새 브랜치 push" silent
bash_in "$M" "git checkout file.md && $C";             expect "13-6 파일 되돌리기는 이동이 아님" block
bash_in "$M" "git checkout feature-y -- file.md && $C"; expect "13-7 다른 브랜치의 파일 가져오기" block
bash_in "$M" "git checkout -b feature-y; $C";          expect "13-8 이미 있는 이름이라 만들지 못함" block
bash_in "$M" "git checkout -b new-a && cd apps && $C"; expect "13-9 이동 뒤 하위 폴더" silent
git -C "$M" checkout -q feature-y
bash_in "$M" "git checkout main && $C";                expect "13-10 기능 브랜치에서 main 으로 옮기고 commit" block
bash_in "$M" "git switch main && git pull && git switch feature-y && $C"; expect "13-11 main 을 거쳐 돌아옴" silent
bash_in "$M" "git checkout main && git pull -q";       expect "13-12 main 으로 옮기기만 함" silent
bash_in "$M" "git checkout main && git push";          expect "13-13 main 으로 옮기고 push" block
git -C "$M" checkout -q main

echo "▶ 5. main 에서 push"
bash_in "$M" "git push";                          expect "5-1 git push" block
bash_in "$M" "git push origin main";              expect "5-2 git push origin main" block
bash_in "$M" "git push -u origin HEAD";           expect "5-3 git push -u origin HEAD" block
bash_in "$M" "git push origin feature-y:main";    expect "5-4 다른 브랜치를 main 으로" block
bash_in "$M" "git push origin v1.0.0";            expect "5-5 태그" silent
bash_in "$M" "git tag -a v1.0.0 -m x && git push -q origin v1.0.0 2>&1 | tail -1"; expect "5-6 태그 + 리디렉션" silent
bash_in "$M" "git push --tags";                   expect "5-7 --tags" silent
bash_in "$M" "git push -u origin feature-y";      expect "5-8 다른 브랜치" silent

echo "▶ 6. 막으면 안 되는 저장소"
N_BASE="$(mktemp -d)"; CLEAN+=("$N_BASE"); N="$N_BASE/new"; mkdir -p "$N"
git -C "$N" init -q; git -C "$N" symbolic-ref HEAD refs/heads/main
bash "$ROOT/install.sh" --yes "$N" >/dev/null 2>&1
state "$N" '.lastTestPass = (now | todate)'
bash_in "$N" "$C";                           expect "6-1 첫 커밋 전의 main" silent
P2="$N_BASE/plain"; mkdir -p "$P2"; git -C "$P2" init -q; git -C "$P2" symbolic-ref HEAD refs/heads/main
git -C "$P2" -c user.email=t@l -c user.name=t commit -q --allow-empty -m init
bash_in "$M" "cd $P2 && $C";                 expect "6-2 cd 로 키트 없는 저장소" silent
bash_in "$M" "(cd $P2 && $C)";               expect "6-3 (cd … && git commit)" silent
bash_in "$M" "$C" "$P2";                     expect "6-4 세션이 키트 없는 저장소에 있음" silent
bash_in "$M" 'T=$(mktemp -d); cd "$T" && git init && '"$C"; expect "6-5 cd 위치를 알 수 없음" silent

echo "▶ 3. 하위 폴더와 공백이 든 경로에서도 동작한다"
state "$F" '.mode = "auto"'
mkdir -p "$F/apps/web"
bash_in "$F" "git reset --hard" "$F/apps/web"; expect "3-1 하위 폴더에서 auto + reset --hard" block
SP_BASE="$(mktemp -d)"; CLEAN+=("$SP_BASE")
SP="$SP_BASE/my project"; mkdir -p "$SP/sub"
git -C "$SP" init -q; bash "$ROOT/install.sh" --yes "$SP" >/dev/null 2>&1
state "$SP" '.mode = "auto"'
bash_in "$SP" "git reset --hard" "$SP/sub";    expect "3-2 공백이 든 경로 + 하위 폴더" block

echo "▶ 11. 같은 문제가 다시 숨지 않게 하는 정적 검사"
hits="$(grep -rnE 'CLAUDE_TOOL_INPUT|[^_A-Za-z]TOOL_INPUT_' "$ROOT/sources" "$ROOT/tests" --include='*.sh' 2>/dev/null | grep -v 'test-hook-live-input.sh')"
[ -z "$hits" ] && ok "11-1 환경변수 입력을 쓰는 hook·테스트 0개" || fail "11-1 환경변수 입력 사용: $(printf '%s' "$hits" | head -2)"
bad="$(jq -r '.hooks[][].hooks[].command | select(test("\\.harness-kit/")) | select(startswith("\"$CLAUDE_PROJECT_DIR\"/") | not)' "$ROOT/sources/claude-fragments/settings.json.fragment")"
[ -z "$bad" ] && ok "11-2 fragment 의 키트 명령이 모두 \$CLAUDE_PROJECT_DIR 로 시작" || fail "11-2 상대 경로 명령 $(printf '%s\n' "$bad" | grep -c .)개: $(printf '%s' "$bad" | head -1)"

echo "▶ 12. 옛 설치를 update 하면 등록 경로가 바뀐다"
O="$(make_fixture)"; CLEAN+=("$O")
t="$(mktemp)"
jq '(.hooks[][].hooks[].command) |= sub("^\"\\$CLAUDE_PROJECT_DIR\"/"; "")
    | .hooks.PreToolUse += [{"matcher":"Bash","hooks":[{"type":"command","command":"echo MY_OWN_HOOK"}]}]' \
  "$O/.claude/settings.json" > "$t" && cat "$t" > "$O/.claude/settings.json"; rm -f "$t"
before="$(jq -r '.hooks[][].hooks[].command' "$O/.claude/settings.json" | grep -c '^\.harness-kit/')"
bash "$ROOT/update.sh" --yes "$O" >/dev/null 2>&1
cmds="$(jq -r '.hooks[][].hooks[].command' "$O/.claude/settings.json")"
[ "$before" -gt 0 ] && ok "12-0 전제: update 전 상대 경로 ${before}개" || fail "12-0 전제: 상대 경로 fixture 생성 실패"
[ "$(printf '%s\n' "$cmds" | grep -c '^\.harness-kit/')" -eq 0 ] && ok "12-1 update 후 상대 경로 명령 0개" || fail "12-1 상대 경로 명령이 남음: $(printf '%s\n' "$cmds" | grep '^\.harness-kit/' | head -2 | tr '\n' ' ')"
[ "$(printf '%s\n' "$cmds" | grep -c 'check-branch.sh')" -eq 1 ] && ok "12-2 hook 중복 없음" || fail "12-2 check-branch 등록 수: $(printf '%s\n' "$cmds" | grep -c 'check-branch.sh')"
printf '%s\n' "$cmds" | grep -q MY_OWN_HOOK && ok "12-3 사용자 hook 유지" || fail "12-3 사용자 hook 사라짐"

echo ""
echo "  결과: PASS=$PASS  FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
