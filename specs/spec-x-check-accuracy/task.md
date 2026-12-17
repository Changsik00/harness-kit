# Task List: spec-x-check-accuracy

> 모든 task 는 한 commit 에 대응합니다 (One Task = One Commit).
> 매 commit 직후 본 파일의 체크박스를 갱신해야 합니다.

---

## Task 1: 준비

- [x] `git checkout -b spec-x-check-accuracy`
- [x] Plan Accept (2026-12-17)
- [x] Commit: `docs(spec-x-check-accuracy): add spec and task`

## Task 2: 시크릿을 값으로 판정

### 2-1. 테스트 (Red)
- [x] `tests/test-check-secrets-values.sh` — spec 의 24가지 + 파일 종류별 판정
- [x] 실행 → Fail 확인
- [x] Commit: `test(spec-x-check-accuracy): add failing cases for secret values`

### 2-2. 구현 (Green)
- [x] `sources/hooks/check-secrets.sh`
- [x] 실행 → Pass, 기존 `test-check-secrets-dual-mode`·`test-install-first-commit` Pass
- [x] 저장소 이력 비교(개수만), Linux 확인
- [x] Commit: `fix(spec-x-check-accuracy): judge secrets by the assigned value`

## Task 3: 명령 실행 전 상태를 보던 hook

### 3-1. 테스트 (Red)
- [x] `tests/test-hook-before-run.sh` — 한 명령으로 쓴 커밋의 크기 경고, 한 번만 나옴, 테스트 기록 오경고, 등록된 hook 전수 검사
- [x] 실행 → Fail 확인
- [x] Commit: `test(spec-x-check-accuracy): add failing cases for hooks that run too early`

### 3-2. 구현 (Green)
- [x] `check-diff-size.sh`, `pre-commit.sh`, `settings.json.fragment`, `check-test-passed.sh`
- [x] 실행 → Pass, 0.24.0 설치본 update 확인
- [x] Commit: `fix(spec-x-check-accuracy): check commit size after staging`

### 3-3. 시크릿을 지워도 다시 막히는 것 (마무리 중 발견, 같은 원인)
- [x] 테스트 → Fail 확인 — Commit: `test(spec-x-check-accuracy): add failing case for a corrected file blocked again`
- [x] `check-secrets.sh` — Commit: `fix(spec-x-check-accuracy): stop blocking a corrected file again`

## Task 4: phase done 이 상태 칸을 쓴다

### 4-1. 테스트 (Red)
- [x] `tests/test-sdd-phase-done-status.sh`
- [x] 실행 → Fail 확인
- [x] Commit: `test(spec-x-check-accuracy): add failing cases for phase done status`

### 4-2. 구현 (Green)
- [x] `sources/bin/sdd`
- [x] Commit: `fix(spec-x-check-accuracy): write phase status on phase done`

### 4-3. 지난 파일 정정
- [x] `archive/backlog/phase-*.md` 19개의 상태 칸
- [x] Commit: `docs(spec-x-check-accuracy): correct status of finished phases`

## Task 5: RCA

- [x] `docs/rca/RCA-005-*.md` (시크릿 판정) — Commit: `docs(rca-005): ...`
- [x] `docs/rca/RCA-006-*.md` (실행 전 상태를 보는 hook) — Commit: `docs(rca-006): ...`

## Task 6: 문서와 사본

- [x] README, wiki(hooks·sdd-cli·threads), queue Icebox
- [x] `./update.sh --yes .` 로 사본 동기화 (각 구현 커밋에 함께 넣음)
- [x] Commit: `docs(spec-x-check-accuracy): update readme and wiki`

## Task 7: Ship (필수)

### 🚦 Pre-Push Quality Gate

- [x] **전체 테스트 실행** → 모두 PASS
- [x] 실제 Claude 세션 확인 (spec 검증 3)

### 📝 산출물 작성

- [x] **walkthrough.md 작성**
- [x] **pr_description.md 작성**
- [x] Commit: `docs(spec-x-check-accuracy): ship walkthrough and pr description`

### 🚀 Push & PR

- [x] `git push -u origin spec-x-check-accuracy`
- [x] PR 생성
