# Task List: spec-31-03

> 모든 task 는 한 commit 에 대응합니다 (One Task = One Commit).
> 매 commit 직후 본 파일의 체크박스를 갱신해야 합니다.
> 원본(`sources/`)을 고친 task 는 같은 commit 에서 사본(`.harness-kit/`)을 `cp` 로 맞춘다.

---

## Task 1: 실패하는 테스트 작성

### 1-1. 브랜치 생성
- [x] `git checkout -b spec-31-03-settings-hook-identify` (base: `phase-31-update-by-overwrite`)

### 1-2. 테스트 작성 (TDD Red)
- [x] `tests/test-settings-kit-entries.sh` — spec 검증 계획 케이스 1~9
- [x] 테스트 실행 → Fail 확인
- [x] Commit: `test(spec-31-03): add failing tests for settings kit entry identification`

---

## Task 2: 식별 함수 + 은퇴 목록 + install 머지

### 2-1. 구현 (TDD Green: 케이스 1~7, 9)
- [x] `sources/claude-fragments/settings.retired.json` — 은퇴 권한 34개, 은퇴 hook 명령 (git 이력 대조)
- [x] `sources/bin/lib/settings.sh` — 식별 jq def, `hk_settings_merge`, `hk_settings_strip`, 내용만 덮어쓰기(모드 보존)
- [x] `install.sh`: settings.sh source, 절 13 → `hk_settings_merge` + 지운 은퇴 권한 출력, 절 3.5·4 문구
- [x] 깨지는 기존 테스트 갱신 (`test-install-settings-hook` 등) — 해당 없음: 관련 12개 그대로 PASS
- [x] 사본 동기화 (`.harness-kit/bin/lib/settings.sh`)
- [x] 테스트 실행 → 케이스 1~7, 9 Pass
- [x] Commit: `fix(spec-31-03): identify kit settings entries by command and retired list`

---

## Task 3: uninstall 이 키트 hook 만 제거

### 3-1. 구현 (TDD Green: 케이스 8)
- [x] `uninstall.sh`: `KIT_DIR`, settings.sh source, 절 3 `del(.hooks)` → `hk_settings_strip`, 머리 주석·출력 문구
- [x] 깨지는 기존 테스트 갱신 — 해당 없음: uninstall·update 를 부르는 8개 그대로 PASS
- [x] 테스트 실행 → `test-settings-kit-entries.sh` 전체 Pass
- [x] Commit: `fix(spec-31-03): remove only kit hooks on uninstall`

---

## Task 4: 결정·문서

### 4-1. ADR·phase·wiki·README
- [x] `docs/decisions/ADR-010-*.md`: Status 에 권한 결정(은퇴 목록) 기록, 열린 질문 해소
- [x] `backlog/phase-31.md`: "permissions 관리" 행 확정, "update·uninstall 손대지 않음" 행에 31-03 uninstall 예외
- [x] `docs/wiki/components/install-update.md`: install 표 `settings.json` 행, 기술 부채 처분, 변경 이력
- [x] `README.md`: "사용자 보존" 절
- [x] `sdd doctor` → wiki 사실 검증·stale ADR OK
- [x] Commit: `docs(spec-31-03): record permission retirement and hook identification`

---

## Task 5: Ship (필수)

### 🚦 Pre-Push Quality Gate

- [x] **전체 테스트 실행** (`bash tests/run.sh`) → 모두 PASS
- [x] `sdd doctor` → 원본↔사본 일치, 새 FAIL 없음
- [x] 수동 검증: 0.6.3 설치 scratch 에 `update.sh --yes` → 은퇴 deny 없음 (모드는 update.sh 4b 의 mv 로 600 — 31-04, walkthrough 발견 사항), 이 저장소 settings 변경 없음

### 📝 산출물 작성

- [x] **walkthrough.md 작성**
- [x] **pr_description.md 작성**
- [x] Commit: `docs(spec-31-03): ship walkthrough and pr description`

### 🚀 Push & PR

- [x] `git push -u origin spec-31-03-settings-hook-identify`
- [x] PR 생성 (base: `phase-31-update-by-overwrite`, `/hk-pr-gh`)
