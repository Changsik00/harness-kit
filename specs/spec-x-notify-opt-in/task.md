# Task List: spec-x-notify-opt-in

> 모든 task 는 한 commit 에 대응합니다 (One Task = One Commit).
> 매 commit 직후 본 파일의 체크박스를 갱신해야 합니다.

---

## Task 1: 준비

- [x] `git checkout -b spec-x-notify-opt-in` (`main` 에서 분기)
- [x] Plan Accept (2026-12-21)
- [x] Commit: `docs(spec-x-notify-opt-in): add spec and task`

## Task 2: 실패하는 테스트 (Red)

- [x] `tests/test-extend-notify.sh` — spec 검증 계획의 8가지
- [x] 실행 → Fail 확인
- [x] Commit: `test(spec-x-notify-opt-in): add failing cases for opt-in notify`

## Task 3: 기본 설치에서 빼고 `sdd extend` 로 켜기 (Green)

> 파일 이동과 설치·제거 변경을 나누면 중간 commit 에서 알림이 깨지므로 한 commit 으로 한다.

- [x] `sources/extras/notify/` 로 이동, 경로 수정
- [x] `sources/bin/lib/extend-notify.sh`, `extend.sh`, `sdd`
- [x] `settings.json.fragment`, `settings.retired.json`
- [x] `install.sh`, `uninstall.sh`
- [x] `tests/test-extend-notify.sh` 와 설치·설정·uninstall 관련 기존 테스트 → Pass 확인
- [x] Commit: `refactor(spec-x-notify-opt-in): install notify channels only on request`

## Task 4: 문서

- [ ] `README.md`, `hk-extend.md`, `sources/CLAUDE.md`, `docs/project-guide.md`, wiki 2개, `CHANGELOG.md`
- [ ] Commit: `docs(spec-x-notify-opt-in): describe opt-in notify channels`

## Task 5: 도그푸딩

- [ ] 이 저장소에 `update.sh` 실행 → 루트 알림 파일 4개 제거, `sdd doctor` 확인
- [ ] Commit: `chore(spec-x-notify-opt-in): apply kit update to this repository`

## Task 6: Ship (필수)

### 🚦 Pre-Push Quality Gate

- [ ] `bash tests/run.sh` → 모두 PASS

### 📝 산출물 작성

- [ ] **walkthrough.md 작성**
- [ ] **pr_description.md 작성**
- [ ] Commit: `docs(spec-x-notify-opt-in): ship walkthrough and pr description`

### 🚀 Push & PR

- [ ] `git push -u origin spec-x-notify-opt-in`
- [ ] PR 생성 (`/hk-pr-gh`)
