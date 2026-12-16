# Walkthrough: spec-x-hook-input-delivery

> 결정 과정, 사용자 협의, 검증 결과를 미래의 자신과 리뷰어에게 남깁니다.

## 📌 결정 기록

| 이슈 | 선택지 | 결정 | 이유 |
|---|---|---|---|
| 입력 방식 | 환경변수도 남김 / stdin JSON 만 | **stdin 만** | 다른 길이 남으면 테스트가 실제와 어긋나도 통과한다. 이번 버그가 그렇게 숨었다 |
| 등록 경로 | 상대 / `$CLAUDE_PROJECT_DIR` | **`$CLAUDE_PROJECT_DIR`** | 세션이 하위 폴더로 가도 동작함을 실제 세션에서 확인 |
| warn 전달 | stderr / `additionalContext` / 둘 다 | **둘 다** | 모델은 `additionalContext` 만 본다. stderr 는 디버그 기록과 기존 테스트용 |
| git 명령 감지 | 명령 시작만 / 구간 시작까지 / git pre-commit 으로 이동 | **구간 시작까지** | 시작만 보면 실제 커밋의 절반 가까이를 놓친다. pre-commit 으로 옮기면 사람의 커밋까지 막는다 |
| `cd` 위치를 알 수 없을 때 (`cd "$T" && git commit`) | 차단 / 통과 | **통과** | 임시 저장소 작업을 막는 오탐이 더 크다 |
| scope 없는 커밋 메시지 | 경고 / 허용 | **허용** | 키트가 안내하는 update·release 커밋이 이 형식이다 |
| 프로젝트 밖 파일 편집 | 경고 / 통과 | **통과** | 임시 파일을 쓸 때마다 경고가 나온다 |
| 경고에 든 명령의 길이 | 전체 / 300자 | **300자** | 켜자마자 수천 자 명령이 대화에 되풀이됐다 |
| ADR | 작성 / RCA 만 | **RCA-002** | 방향 결정이 아니라 원인과 막는 장치의 기록이다 |

## 💬 사용자 협의

- **주제**: spec-32-01(RCA)을 설계하다 찾은 이 버그를 언제 고칠지
  - **합의**: 먼저 고친다. spec-32-01 은 멈춘다 (2026-12-16)
- **주제**: main 차단이 실제로 켜지는 것
  - **합의**: 규약대로 `block` 유지로 제안했고 Plan Accept 로 승인. 경고로 시작하자는 요청은 없었다

## 🧪 검증 결과

### 자동화 테스트
- **명령**: `bash tests/run.sh`
- **결과**: ✅ 94개 통과, 실패 0 (커밋 `4b4dbe5`)
- `tests/test-hook-live-input.sh` 65개. 설치된 `settings.json` 의 명령을 실제와 같은 JSON 으로 실행한다. 수정 전 0.23.0 을 같은 방식으로 실행하면 하위 폴더에서 Bash hook 7개가 모두 exit 127 이고, 최상위에서는 main 커밋이 exit 0 으로 통과한다

### 수동 검증
1. **Action**: 공백이 든 경로의 임시 프로젝트, main 브랜치, auto 모드에서 실제 세션(`claude -p`, haiku, 2.1.347) — `cd apps/web` 뒤 명령 실행
   - **Result**: `git reset --hard` 차단, `git status && git commit` 차단, `git commit-graph verify` 실행. 차단 사유가 모델에 보임
2. **Action**: 같은 프로젝트, governed 모드, 기능 브랜치
   - **Result**: `git reset --hard` 와 형식이 틀린 커밋이 실행되고, 경고 세 개가 모델에 보임
3. **Action**: `.claude/settings.json` 의 `env` 에 `HARNESS_HOOK_MODE_BRANCH=warn` 을 넣고 main 에 커밋
   - **Result**: 커밋되고 경고가 보임
4. **Action**: 지난 세션의 Bash 명령 2,840개(중복 포함)를 고친 hook 에 재생
   - **Result**: 비정상 종료 0건. main 이라고 가정하면 `git commit` 이 든 144개 중 139개를 차단하고, 글자만 보고 막은 것은 0건. 통과한 5개는 검색 패턴, 파일로 쓰는 스크립트, 위치를 알 수 없는 임시 저장소. 메시지 오경고 32건 → 3건(모두 임시 저장소의 `-m init`). auto 의 비가역 차단 5건은 그대로
5. **Action**: Linux 컨테이너(Debian, bash 5.2, mawk)에서 커밋 메시지 판정 11개
   - **Result**: macOS 와 같음. 이미지에 `jq`·`git` 이 없어 입력 부분은 흉내 냈고, 다른 hook 은 Linux 에서 확인하지 않았다

## 🔍 발견 사항

- **hook 을 켜자 바로 다음 문제가 보였다.** 첫 커밋에서 두 번째 `-m`(본문)을 제목으로 읽는 오류가, 그다음 명령에서 경고가 명령 전체를 되돌려 보내는 문제가 나왔다. 테스트만으로는 떠올리지 못했다.
- **옛 경로를 적어 둔 테스트가 조용히 빈 검사가 됐다.** `test-update-inplace` 1번은 `.harness-kit/hooks/…` 와 정확히 같은 명령을 지우는 조건이라, 등록 명령이 바뀌자 아무것도 지우지 않고 통과했다. `endswith` 로 바꿨다.
- **wiki 의 "오탐 미관측" 은 hook 이 돌지 않아서였다.** 경고가 없다는 기록을 동작의 근거로 쓰면 안 된다.
- **`check-irreversible` 은 글자에 걸린다.** 파일로 쓰는 내용에 `git reset --hard` 같은 글자가 있으면 걸린다. 이 작업 중에도 여러 번 경고가 나왔다. auto 에서는 멈추게 되므로 실제 운영에서 잦으면 조정한다.

- **`sdd ship` 은 spec-x 에 맞지 않는다.** 커밋 제목의 scope 를 `spec-x-hook` 으로 자르고, 체크를 마친 `task.md` 를 커밋에 넣지 않는다(RCA-001 과 같은 증상). 이 spec 의 ship 커밋은 직접 만들었다.

## 🚧 이월 항목

- `sdd ship` 의 spec-x 커밋 제목과 `task.md` 누락 → `backlog/queue.md` Icebox 에 추가됨
- SessionStart 안내와 `post-commit-verify` 되돌림 알림이 모델에 보이지 않음 → `backlog/queue.md` Icebox 에 추가됨
- `permissions.deny` 의 `Write(...)` 규칙을 Claude Code 가 쓰지 않음 → Icebox 에 추가됨
- 릴리스(0.23.1) — 설치된 프로젝트는 update 해야 고쳐진다

## 📅 메타

| 항목 | 값 |
|---|---|
| **작성자** | Agent + changsik |
| **작성 기간** | 2026-12-16 |
| **최종 commit** | `4b4dbe5` (ship commit 제외) |
