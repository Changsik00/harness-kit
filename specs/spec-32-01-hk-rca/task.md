# Task List: spec-32-01

> 모든 task 는 한 commit 에 대응합니다 (One Task = One Commit).
> 매 commit 직후 본 파일의 체크박스를 갱신해야 합니다.

## Pre-flight

- [x] 선행: hook 입력 버그 수정 머지 (#252, #253 — 0.23.1)
- [x] Plan Accept

---

## Task 1: 미해결 RCA 표시 (관리)

### 1-1. 브랜치 생성
- [x] `git checkout -b spec-32-01-hk-rca` (`phase-32-benchmark-adoption` 에서)
- [x] Commit: `docs(spec-32-01): add spec and task for rca flow`

### 1-2. 테스트 작성 (TDD Red)
- [x] 케이스 1~3 작성: `tests/test-rca-flow.sh`
- [x] 테스트 실행 → Fail 확인
- [x] Commit: `test(spec-32-01): add failing test for open rca report`

### 1-3. 구현 (TDD Green)
- [x] `sources/bin/sdd` 에 `_open_rca_report`, `_status_diagnose` 연결, 설치본 동기화
- [x] 테스트 실행 → Pass 확인
- [x] Commit: `feat(spec-32-01): show open rca in sdd status`

---

## Task 2: `fix` 커밋의 원인 안내 (기록)

- [x] 케이스 4~5 추가 (stdin JSON 입력, `additionalContext` 출력) → Fail 확인
- [x] `sources/hooks/check-commit-msg.sh` 구현, 설치본 동기화 → Pass 확인
- [x] Commit: `feat(spec-32-01): remind fix commits to state the cause`

---

## Task 3: 규약과 템플릿 (쓰임 정의)

- [x] 케이스 6~7 추가 → Fail 확인
- [x] `agent.md` §10 개정 (단어 수 7,894 이하), `rca.md` 템플릿 개정, 설치본 동기화
- [x] `test-rca-flow`·`test-governance-dedup`·`test-director-protocol` → Pass 확인
- [x] Commit: `docs(spec-32-01): define rca as a card closed by a guard`

---

## Task 4: `/hk-rca` 진단 커맨드

- [x] 케이스 8~9 추가 → Fail 확인
- [x] `sources/commands/hk-rca.md` 작성, `./update.sh --yes .` 동기화 → Pass 확인
- [x] Commit: `feat(spec-32-01): add hk-rca diagnosis command`

---

## Task 5: 문서 반영

- [x] `README.md`, `docs/wiki/components/governance-commands.md`, `docs/assumption-registry.md`
- [x] `test-wiki-verify` → Pass, `sdd doctor` 새 경고 0건 확인
- [x] Commit: `docs(spec-32-01): document rca flow in readme and wiki`

---

## Task 6: 도그푸딩

- [x] `/hk-rca` 로 `check-secrets` 오탐(#241) 진단 → RCA 초안, 사용자 확인
- [x] `RCA-001` 발생 이력·미이행 기록, `docs/wiki/threads.md`·`components/sdd-cli.md`·`backlog/queue.md` 정정, `docs/wiki/index.md` 목록
- [x] `sdd status` 에 미해결 RCA(001·003·004)가 보이는지 확인
- [x] 드러난 문제로 커맨드·규약 보정
- [x] Commit: `docs(spec-32-01): track recurring bugs as open rca`

### 실제 세션에서 드러난 문제 (실행 중 추가)

- [x] `git commit -F - <<EOF` 로 만든 `fix` 커밋에 안내가 나오지 않음 → 실패하는 테스트 → hook 수정, 안내 문구 변경
- [x] Commit: `fix(spec-32-01): read commit messages given on stdin`
- [x] 과거 검색이 squash 로 합쳐진 커밋 속의 `fix` 를 놓침 (리뷰 중 사용자 질문) → 실패하는 테스트 → 검색식 수정
- [x] Commit: `fix(spec-32-01): find past fixes inside squashed commits`

---

## Task 7: Ship (필수)

### 🚦 Pre-Push Quality Gate

- [x] **전체 테스트 실행** → 모두 PASS (실행 중 저장소 파일을 고치지 않음)

### 📝 산출물 작성

- [x] ADR 작성 여부 사용자 확인 → `ADR-011-rca-closes-with-guard`
- [x] **walkthrough.md 작성** (도그푸딩 결과 포함)
- [x] **pr_description.md 작성**
- [x] Commit: `docs(spec-32-01): ship walkthrough and pr description`

### 🚀 Push & PR

- [x] `git push -u origin spec-32-01-hk-rca`
- [x] PR 생성 (대상: `phase-32-benchmark-adoption`)
