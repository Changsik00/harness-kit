# Task List: spec-31-02

> 모든 task 는 한 commit 에 대응합니다 (One Task = One Commit).
> 매 commit 직후 본 파일의 체크박스를 갱신해야 합니다.
> 원본(`sources/`)을 고친 task 는 같은 commit 에서 사본(`.harness-kit/`, `.claude/commands/`)을 `cp` 로 맞춘다.

---

## Task 1: 실패하는 테스트 작성

### 1-1. 브랜치 생성
- [x] `git checkout -b spec-31-02-settings-scope-split` (base: `phase-31-update-by-overwrite`)

### 1-2. 테스트 작성 (TDD Red)
- [x] `tests/test-settings-scope.sh` — spec 검증 계획 케이스 1~9
- [x] 테스트 실행 → Fail 확인
- [x] Commit: `test(spec-31-02): add failing tests for settings scope split`

---

## Task 2: 설정 위치 전환 (쓰는 쪽·읽는 쪽 함께)

> 읽는 쪽만 옮기면 그 사이 install 이 옛 위치에 써서 prefix 등이 깨진다 — 한 commit 에서 같이 옮긴다.

### 2-1. 공통 함수 + 이전 + 소비자 + install (TDD Green: 케이스 2~8 의 설정 단언)
- [x] `sources/bin/lib/config.sh` 신설 — `hk_cfg_get`·`hk_cfg_set`·`hk_cfg_del`·`hk_cfg_migrate`(설정 키만)
- [x] `sources/bin/lib/common.sh`: `SDD_CFG_PROJECT`·`SDD_CFG_LOCAL`, prefix 읽기 위치, no-jq grep 공백 허용, 루트 표지 정리
- [x] `sources/bin/sdd`: config ux-mode·director-mode·precheck(+ `list --raw`)·models·task 마커·status director 행·doctor·drift 확장 권장
- [x] `sources/bin/lib/extend.sh`: extensions → local 파일
- [x] `sources/hooks/post-commit-verify.sh`: precheck → project 파일
- [x] `install.sh`: config.sh source, 절 5 전 이전, 기존 project 파일에서 prefix·gitignore 읽기(인자 충돌 경고), 절 16 local 파일 줄, 절 17 = installed.json 메타만·harness.config.json 쓰기 제거·project 파일은 기본값 아닌 값 있을 때만, 설치 계획 출력
- [x] `update.sh`·`uninstall.sh` 는 손대지 않음 (요구사항 7)
- [x] 설정 위치를 가정한 기존 테스트 갱신 (깨지는 것만)
- [x] 사본 동기화 + 이 저장소 설정 이전 1회 (`hk_cfg_migrate`), `.gitignore` 에 `.claude/harness.local.json`
- [x] 테스트 실행 → 케이스 2~8 설정 단언 + 갱신한 기존 테스트 Pass (state 단언은 Task 3)
- [x] Commit: `refactor(spec-31-02): move settings into project and local files`

---

## Task 3: state 사용자 소유

### 3-1. install 은 없을 때만, sdd 는 쓸 때 만들기 (TDD Green: 케이스 1·5 의 state 단언·9)
- [x] `install.sh` 절 17: state 는 없을 때만, kitVersion·installedAt 없이
- [x] `hk_cfg_migrate`: state 의 kitVersion·installedAt 삭제
- [x] `sources/bin/lib/state.sh`: `state_set` 이 파일 부재 시 기본 state 생성
- [x] state kitVersion 을 기대하던 기존 테스트 갱신 (`test-update`·`test-update-stateful` 등, 깨지는 것만)
- [x] 사본 동기화, 이 저장소 state 에서 두 키 제거, `backlog/queue.md` Icebox "state 파일 부재 시 exit 1" 흡수 표시
- [x] 테스트 실행 → `test-settings-scope.sh` 전체 Pass
- [x] Commit: `fix(spec-31-02): treat state as user-owned and create it on first write`

---

## Task 4: 프롬프트가 설정을 sdd 로 읽기

### 4-1. 커맨드·거버넌스 문구
- [x] `sources/commands/hk-ship.md`: precheck → `sdd config precheck list --raw`
- [x] `sources/commands/hk-extend.md`: uxMode → `sdd config ux-mode effective`
- [x] `sources/governance/agent.md`: uxMode 안내 → `sdd config ux-mode effective`, models 위치 → `.claude/harness.json` (단어 수 증가 없음 — `sdd doctor` 로 확인)
- [x] 사본 동기화, 남은 설정 경로 참조 0 확인 (`grep -rn "harness.config.json" sources`, `installed.json` 의 uxMode·precheck·directorMode·extensions 참조)
- [x] Commit: `docs(spec-31-02): read settings via sdd in commands and governance`

---

## Task 5: ADR-010 Accepted + 문서

### 5-1. 결정·지식·사용자 문서
- [x] `docs/decisions/ADR-010-*.md`: status accepted, ADR 인덱스 재생성
- [x] `docs/wiki/components/state-config.md`·`install-update.md`: 파일 표·소유권 현재판, 반복·미결·부채 처분 (변경 이력 보존)
- [x] `README.md`: 설치 트리 설명, 설정 저장 위치
- [x] `sdd doctor` → wiki 사실 검증·ADR 인덱스 OK
- [x] Commit: `docs(spec-31-02): accept ADR-010 and document settings scopes`

---

## Task 6: Ship (필수)

### 🚦 Pre-Push Quality Gate

- [ ] **전체 테스트 실행** (`bash tests/run.sh`) → 모두 PASS
- [ ] `sdd doctor` → 원본↔사본 일치, 새 FAIL 없음

### 📝 산출물 작성

- [ ] **walkthrough.md 작성**
- [ ] **pr_description.md 작성**
- [ ] Commit: `docs(spec-31-02): ship walkthrough and pr description`

### 🚀 Push & PR

- [ ] `git push -u origin spec-31-02-settings-scope-split`
- [ ] PR 생성 (base: `phase-31-update-by-overwrite`, `/hk-pr-gh`)
