# Task List: spec-x-hook-input-delivery

> 모든 task 는 한 commit 에 대응합니다 (One Task = One Commit).
> 매 commit 직후 본 파일의 체크박스를 갱신해야 합니다.
> 각 task 는 테스트를 먼저 쓰고 실패를 확인한 뒤 구현하고, 함께 커밋합니다.

## Pre-flight

- [x] Plan Accept

---

## Task 1: 브랜치와 계획

- [x] `git checkout -b spec-x-hook-input-delivery` (`main` 에서)
- [x] Commit: `docs(spec-x-hook-input-delivery): add spec and task`

---

## Task 2: 입력과 출력

- [x] `tests/lib/hook-input.sh`, `tests/test-hook-live-input.sh` 케이스 1·9·10 → Fail 확인
- [x] `_lib.sh`: stdin JSON 입력, `HARNESS_ROOT`, warn 의 `additionalContext`
- [x] 환경변수로 입력하던 기존 테스트 8개 교체
- [x] 관련 테스트 Pass 확인, 설치본 동기화
- [x] Commit: `fix(spec-x-hook-input-delivery): read tool input from stdin json`

---

## Task 3: 등록 경로

- [x] 케이스 3·12, 정적 검사 11 → Fail 확인
- [x] fragment 명령을 `"$CLAUDE_PROJECT_DIR"` 로, 은퇴 목록 추가
- [x] `test-settings-kit-entries` 포함 Pass 확인, 설치본 동기화
- [x] Commit: `fix(spec-x-hook-input-delivery): register hooks by project dir`

---

## Task 4: git 명령 감지와 main 차단

- [x] 케이스 2·4·5·6 → Fail 확인
- [x] `_lib.sh` 감지 헬퍼, `check-branch.sh`, 나머지 hook 5개 적용
- [x] Pass 확인, 설치본 동기화
- [x] Commit: `fix(spec-x-hook-input-delivery): detect git commands in compound commands`

---

## Task 5: 켜지면서 드러나는 오류

- [x] 케이스 7·8 → Fail 확인
- [x] `check-commit-msg.sh`, `check-task-checkbox.sh` 수정
- [x] Pass 확인, 설치본 동기화
- [x] Commit: `fix(spec-x-hook-input-delivery): correct commit message and checkbox checks`

---

## Task 6: 실제 세션 확인과 문서

- [ ] 실제 Claude Code 세션으로 차단·경고 확인 (수동 검증 1)
- [ ] 지난 명령 재생, 정상 작업을 막는 건 확인 (수동 검증 2)
- [ ] RCA-002, wiki `hooks.md`·`index.md`, `README.md`, Icebox 2건
- [ ] `test-wiki-verify`·`sdd doctor` 확인
- [ ] Commit: `docs(spec-x-hook-input-delivery): record rca and hook delivery`

---

## Task 7: Ship (필수)

### 🚦 Pre-Push Quality Gate

- [ ] **전체 테스트 실행** → 모두 PASS (실행 중 저장소 파일을 고치지 않음)

### 📝 산출물 작성

- [ ] **walkthrough.md 작성**
- [ ] **pr_description.md 작성**
- [ ] Commit: `docs(spec-x-hook-input-delivery): ship walkthrough and pr description`

### 🚀 Push & PR

- [ ] `git push -u origin spec-x-hook-input-delivery`
- [ ] PR 생성 (대상: `main`)
