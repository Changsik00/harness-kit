# Task List: spec-31-04

> 모든 task 는 한 commit 에 대응합니다 (One Task = One Commit).
> 매 commit 직후 본 파일의 체크박스를 갱신해야 합니다.
> 원본(`sources/`)을 고친 task 는 같은 commit 에서 사본(`.harness-kit/`)을 `cp` 로 맞춘다.

---

## Task 1: 실패하는 테스트 작성

### 1-1. 브랜치 생성
- [x] `git checkout -b spec-31-04-update-inplace` (base: `phase-31-update-by-overwrite`)

### 1-2. 테스트 작성 (TDD Red)
- [x] `tests/test-update-inplace.sh` — spec 검증 계획 케이스 1~10
- [x] 테스트 실행 → Fail 확인 (12/39 실패: 1·4-1·4-2·4-6·5-4·5-7·6-1·7·8-1·8-4·9 install. 나머지 27개는 지금 update 로도 통과 — 회귀 고정용)
- [x] Commit: `test(spec-31-04): add failing tests for in-place update`

---

## Task 2: install 이 키트 파일을 제자리에서 교체

### 2-1. 구현 (TDD Green: 케이스 5·8·9, install 재실행)
- [x] `install.sh` 절 7: 이전 설치가 있으면 `.harness-kit/agent·hooks·bin` 비우기(`--no-hooks` 면 hooks 제외), 커맨드 명단 차이 삭제(명단 없으면 `hk-*.md` 중 새 키트에 없는 것), 빈 `.harness-kit/lib` 제거
- [x] `install.sh` 절 8: `.harness-kit/lib` 생성 제거
- [x] `install.sh` 절 11b: pre-commit 블록이 있으면 블록 안 교체, 내용만 덮어쓰기
- [x] `install.sh` 절 15: `CLAUDE.md` 내용만 덮어쓰기
- [x] `install.sh` 절 17: 같은 버전이면 `installedAt` 유지
- [x] `install.sh` 절 3.5·4 문구
- [x] (발견) `install.sh` 절 4b: `$HK_CFG_PROJECT_REL·` → `${HK_CFG_PROJECT_REL}·` — UTF-8 로캘 bash 가 `·` 첫 바이트를 변수 이름으로 읽어 `--dry-run` 이 항상 실패(31-02 부터). 테스트 케이스 11 추가
- [x] 깨지는 기존 테스트 갱신 — 해당 없음: install 을 쓰는 19개 그대로 PASS
- [x] 테스트 실행 → 해당 케이스 Pass (5-4·5-7·8-4·9 install·11)
- [x] Commit: `fix(spec-31-04): replace kit files in place on reinstall`

---

## Task 3: serena 블록을 설정에서 다시 만든다

### 3-1. 구현 (TDD Green: 케이스 6)
- [x] `sources/bin/lib/extend.sh`: `_extend_fragment_inject` 경로 인자, `hk_ext_fragment_sync` 추가
- [x] `install.sh`: extend.sh source, 절 15 fragment 복사 뒤 `hk_ext_fragment_sync`
- [x] 사본 동기화 (`.harness-kit/bin/lib/extend.sh`)
- [x] 테스트 실행 → 케이스 6 Pass, `sdd extend` 관련 기존 테스트 Pass (test-extend·test-drift-extension-recommend·test-install-claude-import·test-install-layout·test-source-sync-drift)
- [x] Commit: `fix(spec-31-04): regenerate extension fragment blocks on install`

---

## Task 4: update = install 재실행

### 4-1. 구현 (TDD Green: 케이스 1~4·7·10)
- [x] `update.sh`: uninstall·1a·4b·state 백업 복원·백업 디렉토리 삭제·옛 설정 prefix 읽기 제거, v0.3 잔재 제거 단계, `cleanup.sh` 를 install 앞으로, 머리 주석
- [x] `cleanup.sh`·`sources/migrations/0.4.0.sh`: 순서 계약 주석
- [x] `tests/test-update.sh`: 시나리오 B 검사 대상 → `.claude/harness.json`, 머리 주석
- [x] 깨지는 기존 테스트 갱신 — 해당 없음: install·update·uninstall·cleanup·fixture 를 쓰는 45개 그대로 PASS
- [x] 테스트 실행 → `test-update-inplace.sh` 전체 Pass (42/42)
- [x] Commit: `refactor(spec-31-04): make update rerun install without uninstall or restore`

---

## Task 5: 결정·문서

### 5-1. ADR·phase·queue·wiki·README·릴리스 절차
- [x] `docs/decisions/ADR-010-*.md`: Status(31-04), Decision "파생 내용" 확정, Alternatives `.claude/rules/`
- [x] `backlog/phase-31.md`: 결정 기록 — 3행 예정이었으나 🛑 5건을 모두 남겨 5행 (디렉토리 교체·파생 블록·`.claude/rules/`·migration 순서·자기 동기화)
- [x] `backlog/queue.md`: Icebox self re-sync 해소, uninstall 의 사용자 소유 경계(`.gitignore` 잔존 줄 + 기본 uninstall 의 state 삭제 — 수동 검증 2 에서 발견) 등록
- [x] `docs/wiki/components/install-update.md`·`state-config.md`·`threads.md`·`log.md`
- [x] `README.md`: `update.sh` 설명, "사용자 보존" 절
- [x] `docs/release-strategy.md`: 절차 2 자기 동기화
- [x] `.harness-kit/installed.json`: 자기 동기화 결과(낡은 커맨드 명단 → 실제 명단), spec Proposed Changes 에 추가
- [x] `sdd doctor` → wiki 사실 검증·stale ADR OK (ADR 의 없는 경로 `.claude/rules/` 는 백틱 없이)
- [x] Commit: `docs(spec-31-04): record in-place update and self-sync`

---

## Task 6: Ship (필수)

### 🚦 Pre-Push Quality Gate

- [x] **전체 테스트 실행** (`bash tests/run.sh`) → 모두 PASS (92/92)
- [x] `sdd doctor` → 원본↔사본 일치, 새 FAIL 없음 (기존 WARN 2건만)
- [x] 수동 검증 1·2: v0.22.0 설치 scratch → 새 키트 update → 보존·전달 확인, 재 update 변경 0, uninstall 결과 (state 는 기본 uninstall 이 지움 — walkthrough 발견 사항, Icebox)
- [x] 수동 검증 3: 이 저장소 `./install.sh --yes .` → 추적 변경 0 (첫 실행은 낡은 `installed.json` 명단 정정, 두 번째부터 0)

### 📝 산출물 작성

- [x] **walkthrough.md 작성**
- [x] **pr_description.md 작성**
- [x] Commit: `docs(spec-31-04): ship walkthrough and pr description`

### 🚀 Push & PR

- [x] `git push -u origin spec-31-04-update-inplace`
- [x] PR 생성 (base: `phase-31-update-by-overwrite`, `/hk-pr-gh`) — #248
