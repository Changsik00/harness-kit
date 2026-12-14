# Task List: spec-31-01

> 모든 task 는 한 commit 에 대응합니다 (One Task = One Commit).
> 매 commit 직후 본 파일의 체크박스를 갱신해야 합니다.
> Research spec — 키트 코드 변경 없음. 시제품은 저장소 밖 scratch 에서만.

---

## Task 1: Q1 — plugin 배포 가능성 (문서 조사)

### 1-1. 브랜치 생성
- [x] `git checkout -b spec-31-01-delivery-model-research` (base: `phase-31-update-by-overwrite`)

### 1-2. 조사
- [x] Claude Code 공식 문서(plugins, hooks, settings, memory/`CLAUDE.md` import, slash commands)로 1a~1i 확인
- [x] spec.md "§ 결과 — Q1" 표 작성 (항목별 지원 / 부분 / 불가 / 미확인 + 근거 URL)
- [x] Commit: `docs(spec-31-01): record plugin delivery findings from docs`

---

## Task 2: Q1 — 문서로 안 풀린 항목 시제품 (조건부)

### 2-1. 최소 시제품
- [x] Task 1 에서 "미확인" 으로 남은 항목만 — 없으면 이 task 를 "불필요" 로 표시하고 건너뜀
- [x] 실행 전 사용자에게 설치·제거할 것을 알리고 확인 (사용자 Claude Code 설정을 건드릴 수 있음)
- [x] 저장소 밖 scratch 에서 실행, 출력·제거 명령을 "§ 결과 — Q1" 에 추가
- [x] Commit: `docs(spec-31-01): record plugin prototype results`

---

## Task 3: Q2·Q3·Q4

### 3-1. 버전 분열 대책·설정 범위·실사용 근거
- [x] Q2: 후보 (가)(나)(다)의 새 clone 절차·비용 비교 — 키트 코드 위치 근거
- [x] Q3: 설정 키 전수 분류표, `.claude/` 아래 잠정 이름의 충돌 여부(공식 문서), 로컬 파일 gitignore 주체
- [x] Q4: 사용자에게 nextmarket-api 추적 여부·사용 인원 확인
- [x] Commit: `docs(spec-31-01): record version-skew options, settings scopes and usage facts`

---

## Task 4: 판정과 반영

### 4-1. 결론
- [x] "§ 결과 — 판정": 요구사항 5 기준으로 Go / 조건부 Go / No-Go
- [x] phase-31 재배치안을 사용자에게 제시 → 승인
- [x] 승인안 반영: `docs/decisions/ADR-010-*.md`, `backlog/phase-31.md`, wiki(install-update·state-config·threads·direction)
- [x] `sdd doctor` → wiki 사실 검증·ADR 인덱스 OK
- [x] Commit: `docs(spec-31-01): decide delivery model and replan phase-31`

---

## Task 5: Ship (필수)

### 🚦 Pre-Push Quality Gate

- [x] **전체 테스트 실행** (`bash tests/run.sh`) → 모두 PASS

### 📝 산출물 작성

- [x] **walkthrough.md 작성**
- [x] **pr_description.md 작성**
- [x] Commit: `docs(spec-31-01): ship walkthrough and pr description`

### 🚀 Push & PR

- [x] `git push -u origin spec-31-01-delivery-model-research`
- [x] PR 생성 (base: `phase-31-update-by-overwrite`, `/hk-pr-gh`)
