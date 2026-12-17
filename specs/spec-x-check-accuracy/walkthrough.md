# Walkthrough: spec-x-check-accuracy

> 조용히 틀리던 검사와 기록 세 가지를 고쳤습니다. 셋 다 과거에 한 번 이상 손댄 버그라 막는 장치를 함께 넣었습니다.

## 📌 결정 기록

| 이슈 | 선택지 | 결정 | 이유 |
|---|---|---|---|
| 시크릿 오탐·누락 | A 예외 조건 보강 / B 값 단위 판정 | B | 줄 단위 예외가 원인이다. #158 이 예외를 더하며 지금의 누락을 만들었다 |
| 코드의 따옴표 없는 값 | A 모두 통과 / B 일부는 막음 | B | A 로는 지금 막던 `process.env.X \|\| '…'`, 접속 문자열, 설정 스키마의 기본값을 새로 놓친다. 이력 비교에서 실제로 나왔다 |
| 큰 커밋 경고 | A 명령을 해석해 짐작 / B git pre-commit 으로 이동 | B | 명령 해석은 쓰는 방식이 바뀌면 또 빠뜨린다. 스테이징이 끝난 뒤 도는 자리는 여기뿐이다 |
| `run-test` 뒤의 커밋 | A 늘 조용함 / B `&&` 로 이어졌을 때만 | B | `;` 로 이으면 테스트가 실패해도 커밋된다. 그때는 경고가 맞다 |
| 사람이 적은 완료 상태 | A 덮어씀 / B 날짜가 있으면 남김 | B | `Done (2026-… main 머지 #256)` 같은 설명을 잃지 않는다 |
| 시크릿 검사가 두 곳에서 돌 때 | A Claude hook 에서 뺌 / B 명령이 스테이징을 바꿀 때만 pre-commit 에 맡김 | B | 빼면 `--no-verify` 나 pre-commit 이 없는 프로젝트에서 막을 곳이 없어진다 |
| 검사를 실행하지 못할 때 | A 통과 / B 막음 | B | 조용히 통과하는 것이 이번 문제의 본질이다 |

## 💬 사용자 협의

- **주제**: 놓치는 것과 잘못 막는 것을 함께 고칠지, RCA 2건을 쓸지, 크기 경고가 터미널 커밋에도 나오는 것
  - **합의**: 계획대로 진행 (Plan Accept, 2026-12-17)

**계획에서 달라진 것**

- 코드의 따옴표 없는 값에 예외 둘(문자열·주석 안에 붙여 쓴 것, 식에 적은 기본값)을 더했다.
- 사용자 git 설정이 시크릿 검사를 끄던 두 경우를 함께 고쳤다: 색 출력을 항상 켠 사용자는 **모든** 패턴 검사가 꺼져 있었고, 한글 폴더의 `.env` 는 통과했다.
- hook 하나만 끄는 설정(`HARNESS_HOOK_MODE_<이름>=off`)이 0.3.0 부터 경고로 동작하던 것을 고쳤다. 크기 경고가 터미널에도 나오게 되어 끌 수 있어야 한다.
- 시크릿을 지우고 `git add … && git commit` 해도 **계속 막히던 것**을 고쳤다. RCA-006 을 쓰면서 원인을 다른 hook 에 대입해 보다 찾았다. 전체 테스트를 멈추고 고친 뒤 처음부터 다시 돌렸다.
- 실행 전 상태를 보는 hook 은 2번째가 아니라 **3번째**였다. 커밋할 때 나온 과거 버그 안내(0.24.0 에서 넣은 것)가 #253 을 보여 줘서 알았다.

## 🧪 검증 결과

### 자동화 테스트
- **명령**: `bash tests/run.sh`
- **결과**: ✅ 102개 모두 통과 (`815c336`)
- 새 테스트 3개: `test-check-secrets-values` 107, `test-hook-before-run` 37, `test-sdd-phase-done-status` 19. 고치기 전 코드에서 각각 46, 14, 11가지가 실패하는 것을 먼저 확인했다. 나중에 찾은 재차단도 실패하는 사례를 먼저 커밋했다.
- Linux(debian)에서도 세 테스트 통과. 시크릿 판정은 awk 4종(mawk·gawk·busybox·original-awk)에서 같은 결과.

### 수동 검증
1. **Action**: 이 머신의 저장소 이력에 옛 판정과 새 판정을 함께 대입 (개수와 글자를 가린 모양만 봄)
   - **Result**: 큰 저장소 두 곳에서 막히는 커밋 96 → 67, 111 → 48. 풀린 줄은 모두 이유가 분류됐고 미분류 0. 놓치던 줄 14개를 새로 잡음. 지금 막는 줄의 대부분은 테스트 파일의 가짜 비밀번호다
2. **Action**: 배포된 0.24.0 을 설치한 프로젝트를 이 브랜치로 update
   - **Result**: 크기 검사의 옛 등록이 사라지고 사용자 hook 은 남음. 한 명령으로 쓴 900줄 커밋에 경고 한 번. 두 번째 update 는 바꾼 것 없음
3. **Action**: 실제 설치된 프로젝트 8개(0.6.2~0.22.0)의 복사본을 이 브랜치로 update. 원본은 건드리지 않음
   - **Result**: 모두 통과 — 설정·상태·사용자 커맨드와 hook 유지, 큰 커밋 경고 한 번, 전체 커밋이 막히지 않음
4. **Action**: 실제 Claude 세션에서 `git add … && git commit` 으로 900줄 커밋
   - **Result**: Claude 가 경고 원문을 그대로 봄
5. **Action**: 5만 줄 커밋과 1MB 한 줄 파일
   - **Result**: 1.1초, 2.6초
6. **Action**: RCA-005·006 에 적은 재현 절차를 0.24.0 과 이 브랜치에서 실행
   - **Result**: 0.24.0 에서는 문서대로 재현되고, 이 브랜치에서는 모두 기대대로 동작

## 🔍 발견 사항

- 오탐을 고칠 때는 **풀린 줄이 무엇인지** 실제 이력으로 봐야 한다. 사례만으로는 설정 스키마의 기본값을 놓칠 뻔했고, 새 오탐 3종도 이력에서 나왔다.
- hook 테스트용 공용 fixture(`tests/lib/fixture.sh`)는 설치한 뒤에 `git init` 을 해서 git pre-commit 이 깔리지 않는다. 이번 테스트는 실제 순서로 저장소를 만든다.

## 🚧 이월 항목 (Optional)

- 없음. 남은 한계는 RCA-005·006 과 wiki hooks 페이지에 적었다

## 🧷 고친 버그의 원인

<!-- sdd:causes:start -->
- 원인: 대입된 값이 아니라 줄 전체의 모양으로 판정했다. 예외 조건(변수·예시 값)이 같은 줄의 다른 대입에 맞아도 줄을 통째로 넘겼고, 값이 문자열인지 코드의 식인지 보지 않았다. — fix(spec-x-check-accuracy): judge secrets by the assigned value (`.harness-kit/hooks/check-secrets.sh`, `sources/hooks/check-secrets.sh`, `specs/spec-x-check-accuracy/spec.md`, `specs/spec-x-check-accuracy/task.md`, `tests/test-check-secrets-values.sh`)
- 원인: Claude Code 의 PreToolUse hook 은 명령이 실행되기 전에 도는데, 그 명령이 끝난 뒤의 상태(스테이징, 테스트 기록)를 보고 판정했다. — fix(spec-x-check-accuracy): check commit size after staging (`.claude/settings.json`, `.harness-kit/hooks/_lib.sh`, `.harness-kit/hooks/check-diff-size.sh`, `.harness-kit/hooks/check-test-passed.sh`, `.harness-kit/hooks/pre-commit.sh`, `README.md`, `sources/claude-fragments/settings.json.fragment`, `sources/hooks/_lib.sh`, `sources/hooks/check-diff-size.sh`, `sources/hooks/check-test-passed.sh`, `sources/hooks/pre-commit.sh`, `specs/spec-x-check-accuracy/task.md`, `tests/test-hook-before-run.sh`)
- 원인: `sdd phase done` 이 queue.md 와 state 만 쓰고 phase 파일의 상태 칸은 사람이 따로 고쳐야 했다. 2026-10-22 에 파일 4개를 손으로 고쳤지만 명령은 그대로여서 다시 쌓였다. — fix(spec-x-check-accuracy): write phase status on phase done (`.harness-kit/bin/sdd`, `sources/bin/sdd`)
- 원인: check-secrets 는 git pre-commit 말고 Claude Code hook 으로도 도는데, 이쪽은 명령이 실행되기 전의 스테이징을 본다. 시크릿을 지우고 `git add … && git commit` 해도 아직 남은 옛 내용을 보고 막았다. — fix(spec-x-check-accuracy): stop blocking a corrected file again (`.harness-kit/hooks/check-secrets.sh`, `docs/wiki/components/hooks.md`, `sources/hooks/check-secrets.sh`, `specs/spec-x-check-accuracy/task.md`)
<!-- sdd:causes:end -->
