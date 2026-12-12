# Task List: spec-30-03

> 모든 task 는 한 commit 에 대응합니다 (One Task = One Commit).
> 매 commit 직후 본 파일의 체크박스를 갱신해야 합니다.
> **각 페이지 task 의 공통 규칙**: 주장마다 현재 파일에서 직접 확인(grep/read) → 출처 병기. 확인 못한 것은 `(미확인)`, 해석은 "판단". 기계 검증 가능한 표는 `verify` 마커.

---

## Task 1: 브랜치 + 계약 테스트 골격 (Red)

- [x] `git checkout -b spec-30-03-wiki-component-pages`
- [x] `tests/test-wiki-schema-v2.sh` 에 Case 11 추가: 신규 페이지 5개 + `threads.md` 존재, 섹션·크기(Case 4 가 자동 포함), `covers:` 필드, threads.md 형식·상태 어휘·필수 스레드 키워드 → Fail 확인
- [x] Commit: `test(spec-30-03): add failing test for component pages and threads`

## Task 2: `sdd-subcommands` 키 + `sdd-cli.md`

### 2-1. 테스트 (Red)
- [x] `test-wiki-verify.sh` Case 12 (일치 침묵 / 서브커맨드 추가 시 보고 / 표에만 있는 항목 보고) → Fail
- [x] Commit: `test(spec-30-03): add failing test for sdd-subcommands verification`

### 2-2. 구현 (Green)
- [x] `_wiki_verify_sdd_subcommands` + 레지스트리 등록 → 사본 `cp`
- [x] `docs/wiki/components/sdd-cli.md` 작성 (서브커맨드 표에 마커)
- [x] Pass → Commit: `feat(spec-30-03): add sdd-subcommands verification and sdd-cli page`

## Task 3: `commands-list` 키 + `governance-commands.md`

- [x] `test-wiki-verify.sh` Case 13 추가 → Fail → Commit: `test(spec-30-03): add failing test for commands-list verification`
- [x] `_wiki_verify_commands_list` + 레지스트리 → 사본 `cp`
- [x] `docs/wiki/components/governance-commands.md` 작성 (단어 예산·상한 상향 이력, 커맨드 표에 마커)
- [x] Pass → Commit: `feat(spec-30-03): add commands-list verification and governance-commands page`

## Task 4: `install-update.md`

- [x] `install.sh`·`update.sh`·`uninstall.sh`·`doctor.sh`·drift 검사·CHANGELOG(phase-09~15 이력)를 직접 읽고 작성 (키 없음, `path-exists`·계약 테스트가 보호)
- [x] Case 11 중 해당 페이지 Pass → Commit: `docs(spec-30-03): add install-update component page`

## Task 5: `state-config.md`

- [x] `.harness-kit/` 의 상태·설정 파일(`state.json`, `installed.json`, `harness.config.json` 등 실존하는 것만)과 읽고 쓰는 주체를 코드에서 grep 으로 확인해 작성
- [x] Pass → Commit: `docs(spec-30-03): add state-config component page`

## Task 6: `docs-wiki.md`

- [x] ADR/RCA 체계, `adr-index`, wiki 3층, doctor W-* 검사기, archive 정책을 확인해 작성
- [x] Pass → Commit: `docs(spec-30-03): add docs-wiki component page`

## Task 7: `hooks-classification` 키 + `hooks.md` 보강

- [ ] `test-wiki-verify.sh` Case 14 추가 → Fail → Commit: `test(spec-30-03): add failing test for hooks-classification verification`
- [ ] `_wiki_verify_hooks_classification` + 레지스트리 → 사본 `cp`
- [ ] `hooks.md` 분류표 마커, §기술 부채 출처 표기 보강
- [ ] Pass → Commit: `feat(spec-30-03): add hooks-classification verification and cite hooks debt sources`

## Task 8: 고아 wikilink 검사 범위 확장 (W-2, 요구사항 8 — 2026-12-13 추가)

- [ ] `test-doctor-wikilink-adr.sh` Case 8 (`components/` 하위 고아 링크 감지 / 해소되는 링크 침묵) → Fail → Commit: `test(spec-30-03): add failing test for orphan wikilinks in wiki subdirectories`
- [ ] `_check_wiki_layer` W-2 를 wiki 하위 재귀(`find`)로 → 사본 `cp`
- [ ] Pass → Commit: `fix(spec-30-03): scan wiki subdirectories for orphan wikilinks`

## Task 9: `threads.md` + 연결

- [ ] 각 스레드의 경과를 `direction.md`·`hooks.md`·각 신규 페이지·CHANGELOG·ADR 에서 확인해 작성 (상태는 증거 근거, 해석은 "판단")
- [ ] `direction.md` "반복되는 방향 이슈" → 요약 + `[[wiki/threads]]` 링크, `index.md` 표 갱신, `schema.md` Lint 지원 키 목록 갱신, 페이지 `linked:` 상호 참조
- [ ] 전체 `bash tests/run.sh` PASS, `sdd doctor` 사실 검증 OK · 고아 링크 0
- [ ] Commit: `docs(spec-30-03): add threads registry and link wiki layers`

## Task 10: Ship (필수)

### 🚦 Pre-Push Quality Gate
- [ ] **전체 테스트 실행** → 모두 PASS
- [ ] 수동 검증 1 (키 3개 임시 어긋남 → 보고 → 원복), 2 (`/hk-wiki-lint` 절차 수행), 3 (질의 3개) 결과 정리

### 📝 산출물 작성
- [ ] **walkthrough.md 작성**
- [ ] **pr_description.md 작성**
- [ ] Commit: `docs(spec-30-03): ship walkthrough and pr description`

### 🚀 Push & PR
- [ ] `git push -u origin spec-30-03-wiki-component-pages`
- [ ] PR 생성 (`gh pr create --base phase-30-wiki-as-knowledge`)
