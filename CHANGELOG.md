# CHANGELOG

harness-kit의 주요 변경 사항을 버전별로 정리합니다.
형식: [Semantic Versioning](https://semver.org/)

---

## [0.25.1] — 2026-12-22

> **멀쩡한 ADR 을 stale 로 알리던 문제 수정** — `sdd status`·`sdd doctor` 가 새로 복제한 저장소에서 문제없는 ADR 을 고치라고 알리던 것을 고쳤습니다.

> **업데이트 시 바뀌는 것**: ① stale 경고가 줄어듭니다. 이제 git 이력에 있었는데 지금은 없는 경로만 알립니다. ② 모노레포 별칭(`@scope/name`)이나 `{id}` 같은 자리표시를 적은 ADR 은 더 이상 판정하지 않습니다.

### Fixed
- **멀쩡한 ADR 을 stale 로 알림** — git 이 무시하는 파일, 줄여 쓴 폴더 이름, 자리표시를 적은 ADR 이 걸리던 문제. ADR 이 많은 저장소에서 검사도 빨라졌습니다(81개 기준 10초 → 1초). 원인 기록은 `docs/rca/RCA-008`. (#264)
- **새로 복제한 저장소에서 테스트 2개 실패** — 테스트가 실제 저장소의 작업 상태를 읽고 쓰던 것을 임시 저장소로 옮겼습니다. 키트 개발용 테스트에만 해당합니다. (#264)

---

## [0.25.0] — 2026-12-21

> **쓰지 않는 알림 파일을 설치하지 않음** — 루트에 생기던 `telegram.sh`·`discord.sh` 등이 기본 설치에서 빠졌습니다. 필요한 채널만 켜서 씁니다.

> **업데이트 시 바뀌는 것**: ① Telegram·Discord 알림이 기본 설치에서 빠집니다. `.env.telegram`·`.env.discord` 가 있는 채널은 켜진 채로 옮기고, 없으면 루트의 `telegram.sh`·`discord.sh`·`.env.*.example` 을 지웁니다(직접 고친 파일은 남김). ② 런처를 git 에 커밋해 둔 팀은 토큰이 없는 사람이 업데이트하면 삭제가 git 변경으로 보입니다. ③ `.harness-kit/` 을 커밋하는 팀은 새 키트 파일을 pull 로 받은 사람은 자동으로 켜지지 않으므로 `sdd extend` 로 각자 켜야 합니다. ④ 알림 스크립트를 직접 부르고 있다면 경로를 `.harness-kit/bin/` 에서 `.harness-kit/extras/notify/` 로 바꾸세요.

### Changed
- **알림 채널을 필요할 때만 켬** — `sdd extend telegram|discord` 로 켜고 `--remove` 로 끕니다. 켠 채널은 update 해도 유지되고, 끈 채널은 되살아나지 않습니다. 켜지 않으면 루트 파일도 알림 hook 도 없습니다. (#265)
- **`.gitignore`** — `.claude/settings.local.json` 을 추가합니다. (#265)

---

## [0.24.1] — 2026-12-17

> **조용히 틀리던 검사와 기록 수정** — 시크릿 검사가 놓치거나 잘못 막던 것, 큰 커밋 경고가 나오지 않던 것, `sdd` 가 문서의 글이나 목록을 바꾸거나 지우던 것을 고쳤습니다. **시크릿 검사가 통과시키던 경우가 있으므로 모든 설치에 update 를 권합니다.**

> **업데이트 시 바뀌는 것**: ① 전에 통과하던 시크릿이 막힐 수 있습니다. 걸린 곳을 `파일:줄` 로 알려 줍니다(값은 적지 않음). ② 500줄이 넘는 커밋의 경고가 터미널에서 직접 하는 커밋에도 나옵니다. 막지는 않습니다. git pre-commit 이 없는 프로젝트(husky·lefthook 등)에서는 나오지 않습니다. ③ `HARNESS_HOOK_MODE_<이름>=off` 가 이제 실제로 듣습니다. 설정해 둔 hook 은 이 버전부터 꺼집니다.

### Fixed
- **시크릿 검사가 놓치거나 잘못 막음** — 줄 전체의 모양이 아니라 이름에 대입된 값으로 판정. 같은 줄에 다른 변수가 있어도 잡고, 타입 선언이나 환경변수 읽기 같은 평범한 코드는 막지 않습니다. 원인 기록은 `docs/rca/RCA-005`. (#259)
- **시크릿 검사가 꺼지던 경우** — git 색 출력을 항상 켜 두면 패턴 검사가 모두 꺼지던 것, 한글 폴더 안의 `.env` 가 통과하던 것. (#259)
- **시크릿을 지워도 계속 막힘** — 고친 파일을 `git add … && git commit` 하면 예전 내용을 보고 막던 문제. (#259)
- **큰 커밋 경고가 나오지 않음** — `git add … && git commit` 을 한 명령으로 쓰면 빠지던 문제. Claude hook 에서 git pre-commit 으로 옮겼습니다. 원인 기록은 `docs/rca/RCA-006`. (#259)
- **hook 하나만 끄는 설정이 듣지 않음** — `HARNESS_HOOK_MODE_<이름>=off` 가 0.3.0 부터 경고로 동작했습니다. (#259)
- **테스트 기록 오경고** — `sdd test passed && git commit` 에 기록이 오래됐다고 알리던 문제. (#259)
- **`sdd phase done` 이 phase 파일의 상태를 바꾸지 않음** — `Done (날짜)` 로 바꿉니다. 완료 날짜는 UTC 가 아닌 현지 날짜입니다. (#259)
- **`sdd` 가 문서에 쓰는 글이 바뀌거나 실패함** — precheck 명령을 2개 이상 등록하면 macOS 에서 `task.md` 체크리스트가 갱신되지 않던 것, 역슬래시가 사라지던 것. 원인 기록은 `docs/rca/RCA-007`. (#261)
- **새 프로젝트의 첫 작업이 spec-x 면 끝낼 수 없음** — 대기 목록에 오르지 않고 `sdd specx done` 이 실패하던 문제. (#262)
- **`sdd specx done` 이 다른 항목도 지움** — `aa` 를 끝내면 `aa-bar` 도 대기 목록에서 사라지던 문제. (#262)

### Changed
- **README** — 반복되는 버그 관리를 단계별 표로 정리하고, `phase-FF`·git pre-commit·ADR·RCA·wiki 폴더 설명을 추가. 이미 동작하는 precheck 자동 실행이 "예정" 으로 적혀 있던 것을 정정. (#260)
- **문서** — RCA 의 동작 방식을 한곳에 정리(`docs/rca/README.md`). 이미 시행 중인 결정을 ADR 로 기록: 검사를 두는 자리(ADR-012), wiki 갱신 규칙(ADR-013). (#260)

---

## [0.24.0] — 2026-12-17

> **반복되는 버그를 막는 흐름 (phase-32)** — 버그를 고칠 때마다 원인을 남기고, 같은 원인이 다시 나오면 알려 주고, 막는 장치가 저장소에 들어가야 RCA 를 닫습니다. `sdd ship` 이 산출물을 빠뜨리던 문제와 새로 설치한 저장소의 첫 커밋이 막히던 문제도 고쳤습니다.

> **업데이트 시 바뀌는 것**: ① Claude 가 `fix` 커밋을 할 때 그 파일에서 전에 고친 버그가 최대 5줄 보입니다. 본문에 `원인:` 이 없으면 보태라고 안내합니다. 커밋을 막지는 않습니다. ② `docs/rca/` 에 `status: active` 인 RCA 가 있으면 `sdd status` 에 매번 표시됩니다. ③ `sdd ship` 은 커밋이 hook 에 막히면 실패로 끝납니다. 전에는 막혀도 완료로 기록했습니다.

### Added
- **반복 버그 흐름 (agent.md §10)** — 모든 `fix` 커밋에 `원인:` 한 줄, 고치기 전에 과거 기록 검색, 같은 원인이 2번째면 RCA 초안을 쓰고 사용자에게 확인. 결정 기록은 `docs/decisions/ADR-011`. (#255, #256)
- **`/hk-rca` 커맨드** — 원인을 모르는 버그의 진단 절차(과거 기록 → 재현 → 위치 → 가설). 코드를 고치기 전에 멈추고 어떻게 고칠지 고르게 합니다. 진단 단계는 [deepklarity/harness-kit](https://github.com/deepklarity/harness-kit)(MIT)을 참고해 새로 썼습니다. (#255)
- **`fix` 커밋 안내** — 빠진 `원인:` 과 그 파일의 과거 버그를 커밋·walkthrough 에서 찾아 보여 줌. (#255, #256)
- **`sdd ship` 이 `원인:` 을 `walkthrough.md` 에도 남김** — 커밋 본문을 버리는 squash 설정에서도 기록이 남습니다. ship 뒤에 더 고쳤다면 `sdd ship --causes`. (#256)
- **`sdd status` 에 미해결 RCA 표시**. (#255)

### Fixed
- **`sdd ship` 이 일부 산출물만 커밋** — spec 디렉토리 전체를 커밋하고, 커밋이 막히면 실패로 끝나며 상태를 바꾸지 않음. 원인 기록은 `docs/rca/RCA-001`. (#256)
- **설치 직후 첫 커밋이 막힘** — `check-secrets` 가 키트 자신의 주석을 시크릿으로 봄(#241). (#256)

### Changed
- **RCA 는 막는 장치가 들어가야 `resolved`** — 테스트·hook·구조 변경처럼 저장소에 남는 장치가 기준입니다. RCA 템플릿에 발생 이력과 막는 장치 칸을 추가. (#255)
- **README** — 반복 버그 흐름 사용 예시와 squash 머지 설정 권장을 추가. (#255, #256)

---

## [0.23.1] — 2026-12-16

> **Claude Code hook 이 실제로 동작하도록 수정** — 첫 버전부터 PreToolUse hook 9개가 명령 내용을 받지 못해 조용히 통과하고 있었습니다. main 직접 커밋 차단과 auto 모드의 비가역 명령 차단이 이 버전부터 동작합니다. **모든 설치에 update 를 권합니다. auto 모드를 쓴다면 꼭 update 하세요.**

> **업데이트 시 바뀌는 것**: ① Claude 가 main 에서 실행하는 `git commit`·`git push` 가 막힙니다(터미널에서 직접 하는 커밋은 막지 않음). 경고로 바꾸려면 `.claude/settings.json` 의 `env` 에 `"HARNESS_HOOK_MODE_BRANCH": "warn"` 을 넣으세요. update 해도 남습니다. ② auto 모드에서 `git reset --hard`·force push 같은 명령이 막힙니다. ③ 경고 hook 의 메시지가 Claude 의 대화에 보입니다. ④ 이미 열려 있는 Claude Code 세션은 다시 시작하는 것이 안전합니다.

### Fixed
- **hook 이 도구 입력을 받지 못함** — 존재하지 않는 환경변수 대신 Claude Code 가 주는 stdin JSON 을 읽음. 원인 기록은 `docs/rca/RCA-002`. (#252)
- **하위 폴더에서 hook 이 실행되지 않음** — 상대 경로로 등록하던 명령을 `"$CLAUDE_PROJECT_DIR"/…` 로 등록. 기존 설치의 옛 명령은 update 가 교체하고 사용자 hook 은 보존. (#252)
- **경고가 Claude 에게 보이지 않음** — `additionalContext` 로 전달(항목당 300자). (#252)
- **이어 쓴 명령 판정** — `git add . && git commit` 처럼 뒤에 오는 커밋도 검사하고, 같은 명령 안의 `cd`·`git checkout` 을 따라가 브랜치를 판정. `git push …; tail -n +3` 을 force push 로, `rm -rf ./build; ls /` 를 광범위 삭제로 보지 않음. (#252, #253)
- **커밋 메시지 검사 오경고** — macOS 에서 제목이 `x`·`2`·`7` 에서 잘리던 문제, 본문 `-m` 을 제목으로 읽던 문제. `chore: …` 처럼 scope 없는 형식도 허용. (#252)
- **push 전 체크박스 검사의 오류 출력**, **프로젝트 밖 파일을 편집할 때의 오경고**. (#252)

### Changed
- **main 에서 태그 push·다른 브랜치 push 와 저장소 첫 커밋은 통과** — 릴리스 태그 작업을 막지 않음. (#252)
- **README** — hook 차단·경고 설명과 우회 방법을 실제 동작에 맞춤. (#252)

---

## [0.23.0] — 2026-12-15

> **update 재설계 (phase-31) + 지식으로서의 wiki (phase-30)** — update 가 사용자 설정을 지우거나 키트 변경을 되돌리던 문제를 구조로 해결(update = install 재실행), wiki 사실 주장을 코드와 대조.

> **업데이트 시 바뀌는 것**: ① `installed.json` 과 `.harness-kit/harness.config.json` 의 설정이 `.claude/harness.json`·`.claude/harness.local.json` 으로 **자동 이전**됩니다. `installed.json` 에서 `uxMode`·`precheck` 등을 직접 읽던 외부 스크립트는 `sdd config …` 로 바꿔야 합니다. ② 키트가 예전에 넣었다가 뺀 권한이 `.claude/settings.json` 에서 지워집니다(지운 목록을 출력). ③ `.harness-kit/agent·bin·hooks` 는 통째로 교체되므로 그 안을 직접 고친 내용은 남지 않습니다.

### Added
- **범위별 설정 파일 (phase-31)** — 프로젝트 설정은 `.claude/harness.json`(git 추적: prefix·gitignore·precheck·models), 개인·기기 설정은 `.claude/harness.local.json`(gitignore: uxMode·directorMode·extensions). 둘 다 사용자 소유라 update 가 덮어쓰지 않고, 프로젝트 설정은 새 clone 에도 적용됨. 0.22.0 이하 설정은 install 이 자동 이전. (#246)
- **`sdd config precheck list --raw`·`sdd config ux-mode effective`** — 설정 파일 위치를 몰라도 되는 읽기 명령. (#246)
- **wiki 사실 검증 (phase-30)** — `<!-- verify: <키> -->` 마커가 붙은 wiki 표(hook 기본값·hook 분류·서브커맨드·커맨드 목록)를 코드와 대조하고 출처 경로·크기 상한을 검사, 불일치를 `sdd doctor`(W-5)·`sdd status` 가 경고. (#240, #242)
- **`/hk-wiki-lint` 커맨드** — 모순·대체됐는데 현재형인 주장·장기 보류·출처 없는 주장을 점검(보고서만, 파일 수정 없음). (#240)
- **wiki 컴포넌트 페이지 템플릿** — `templates/wiki-component.md`. (#239)
- **ADR `type:` 어휘 검사 (phase-29)** — `decision | invariant | convention | tradeoff` 밖의 값을 `sdd doctor` 가 경고. (#238)

### Fixed
- **update 가 사용자 설정을 초기화** — uxMode·precheck·directorMode·models 등이 update 때 기본값으로 돌아가던 문제. (#246, #248)
- **키트의 Stop·Notification hook 변경이 기존 설치에 전달되지 않음** — update 가 옛 배열을 복원하던 문제. 키트 hook 을 이벤트 이름이 아닌 명령으로 식별해 그것만 교체하고, 사용자 hook 은 어느 이벤트에 있든 보존. (#247, #248)
- **키트가 뺀 권한이 기존 설치에 계속 남음** — 은퇴 목록(34개)으로 제거. (#247)
- **update 후 serena 안내 블록 소실, `settings.json` 파일 모드가 600 으로 바뀜**. (#247, #248)
- **state 파일이 없으면 `sdd` 쓰기 명령이 실패** — 기본 state 를 만들고 진행. (#246)
- **ADR 검사기 정확도 (phase-29)** — frontmatter 밖의 `id:` 줄을 읽던 문제, 모노레포 alias 경로(`@app/foo/bar.ts`)를 npm 패키지로 오인해 건너뛰던 문제. (#238)
- **`sdd hooks` 가 hook 11개 중 4개만 표시** — hook 파일의 선언에서 읽도록 변경. (#243)
- **doctor wikilink 오탐** — `[[spec-NN-NN]]` 을 `archive/specs/` 로 해소. (#243)
- **`/hk-wiki-ingest` 가 가장 오래된 날짜를 마지막 인제스트로 집음**. (#244)

### Changed
- **update = install 재실행 (phase-31, ADR-010)** — uninstall·백업·복원 단계를 없애고 migration → install → doctor 로 단순화. 키트에서 빠진 커맨드·파일은 지워지고 git pre-commit 블록은 교체됨. (#248)
- **uninstall 이 작업 상태를 기본으로 보존** — `.claude/state/` 까지 지우려면 `--purge-state`. `.gitignore` 에서도 토큰 파일(`.env.telegram`/`.env.discord`)·개인 설정을 보호하는 줄은 남김. (#249)
- **wiki 3층 구조 (phase-30)** — 방향(`direction.md`)·구현(`components/`)·이슈(`threads.md`). `/hk-wiki-ingest` 는 덧붙이기 대신 영향받은 컴포넌트 페이지를 제자리에서 고치고 변경 이력을 남기며, 기존 주장과 충돌하면 먼저 사용자에게 확인. 에이전트가 spec 착수 전 wiki 를 먼저 보도록 `CLAUDE.fragment.md` 에 질의 규칙 추가. (#238, #239)
- **Plan Accept 안전 경로 단일화** — `check-plan-accept` 와 git pre-commit 이 같은 목록(`_plan_accept_paths.sh`)을 공유. (#243)
- **문서 정정** — README·project-guide 의 hook 설명·경로·명령 목록을 실제 동작에 맞춤. (#243, #244)

---

## [0.22.0] — 2026-10-21

> **docs-freshness (phase-28)** — 문서 낡음·원본↔사본 drift 를 `sdd doctor`/`status` 가 감지 + 검사기 오탐 교정.

### Added
- **wiki 신선도 검사 (phase-28)** — wiki `decisions.md`/`patterns.md` 에 없는 ADR, 마지막 인제스트 이후 archive 된 walkthrough ≥5 를 `sdd doctor`(W-4)·`sdd status` 진단이 `/hk-wiki-ingest` 안내와 함께 경고. (#233)
- **원본↔사본 drift 검사 (phase-28)** — 키트 저장소에서 `sources/` 원본과 설치 사본(`.harness-kit/`, `.claude/commands/`)을 `cmp` 비교, 불일치·사본 누락 파일을 경고. 다운스트림은 침묵. (#234)
- **`docs/assumption-registry.md`** — 하네스 구성요소가 전제하는 "모델이 못 하는 것"과 완화 신호, 모델 매핑 변경 시 재검토 트리거. (#181, #231)
- **`docs/README.md`** — docs/ 위치 규약과 기존 문서 분류. (#235)

### Fixed
- **`sdd config models` SSOT** — `.harness-kit/harness.config.json` 을 우선 읽도록 통일(루트 파일 폴백 유지). (#231)
- **doctor wikilink 오탐** — `[[ADR-NNN]]`/`[[RCA-NNN]]` 을 slug 파일명(`ADR-NNN-slug.md`)으로 해소. (#235)
- **status 진단 "머지됨" 오탐** — spec ID 단순 grep 대신 PR 머지 표식(`(#N)`/Merge)이 있는 커밋만 머지로 간주, 실행 불가한 "sdd ship 실행 권장" 문구 교체. (#235)

### Changed
- **wiki 갱신** — phase 20~27 및 ADR-004~009, spec-x 증분 인제스트. (#232, #235)

---

## [0.21.0] — 2026-07-05

> **docs-integrity (phase-27)** — ADR/backlog 문서 무결성 도구 3종(인덱스 생성·doctor 검사·status 가시성) + auto 안전망 잔여 마감(phase-26).

### Added
- **`sdd adr-index [--check]` (phase-27)** — ADR frontmatter 로부터 `docs/decisions/README.md` 마커 구간을 (재)생성. `--check`: drift 시 exit 1, CI/doctor 게이트용. macOS awk `-v` 멀티라인 버그를 피해 bash 라인 루프로 마커 치환. (GitHub #168, #226)
- **`sdd doctor` docs 무결성 검사 (phase-27)** — ADR id 중복·frontmatter 누락(FAIL) + ADR 인덱스 drift·완료 phase 의 backlog 잔존(WARN) 4항목 추가. (GitHub #168, #227)
- **`sdd status` 완료 phase 잔존 진단 (phase-27)** — 완료 phase 인데 `backlog/phase-N.md` 가 아직 아카이브되지 않았으면 `/hk-align` 마다 노출. (GitHub #168, #228)

### Fixed
- **stale ADR 오탐 — npm 스코프 패키지 / IAM role (phase-27)** — `_drift_stale_adr` 가 `@scope/pkg@ver`, `roles/x.y` 같은 비-경로 토큰을 파일 경로로 오인해 stale 로 잘못 보고하던 문제 수정. (GitHub #167)
- **git push 게이팅 SSOT 위반 (phase-26, spec-26-01)** — mode-toggle 이 git push 를 `permissions.ask` 로 올려 constitution §5.7("Plan Accept 후 push 완전 자동")과 충돌하던 `_settings_mode_patch` 토글 제거. force-push 차단은 기존 deny/hook 이 계속 담당. (#225)

### Changed
- **비가역 가드 fail-safe 강화 (phase-26 W1/W2)** — narrow 경계 밖 변형(`git -C <path> reset --hard` 등)을 회귀 테스트로 명시 고정, 모드 불명 시 block(fail-safe) 로 통일. (#225)
- **README/project-guide 문서 동기화** — `sdd adr-index` 반영, install 경로 설명의 stale 경로(`scripts/harness/*`) 를 실제 경로(`.harness-kit/bin`, `.claude/scripts/harness/hooks`)로 수정.

---

## [0.20.1] — 2026-06-23

> 0.20.0 후속 — install/update doctor 오탐 수정 + auto UX(`/hk-auto`) + "검증 단계" 용어 정리.

### Fixed
- **doctor.sh plan.md 오탐 (#204)** — 루트 `doctor.sh` 가 폐기된 `plan.md` 를 필수 템플릿으로 체크해 install/update 말미 `✗ plan.md 없음` FAIL 1건. 목록을 실제 `sources/templates/*.md` 와 동기화(plan.md 제거 + phase-ship.md 추가) + 목록 정합 회귀 테스트로 재드리프트 봉인. (#222)

### Added
- **`/hk-auto` 커맨드** — governed↔auto 모드 토글 + unattended 안전 안내(정지규칙·사후검증·`/hk-refute`). `/hk-turbo`(attended)와 대칭이던 비대칭 해소. (#223)

### Changed
- **"칸N → 검증 N단계" 용어 개명** — #212 "비용 사다리/칸" 비유가 직관과 어긋나(원어민도 "space 2?" 오해) **"위험 비례 검증 단계 / 검증 0·1·2단계"** 로 정리(번호↑ = 검증 강도·비용↑). 운영/정규 문서(README·`hk-refute`·hook 경고·agent.md·ADR-009·CHANGELOG) 일괄. (#223)

---

## [0.20.0] — 2026-06-22

> **Auto 모드 구현** — phase 전체를 사람 없이(unattended) 자율 수행하는 3번째 실행 모드 + 안전장치(논블로킹 백스톱·정지규칙·사후 테스트 신뢰·모드 차등 정지). 0.19.0 에서 *proposed* 였던 ADR-009 를 phase-24·25 로 구현하고 phase-review 로 검증.

### Added
- **Auto 모드 (phase-24)** — `sdd mode auto`: governed/turbo 위 3번째 모드. phase 전체를 fire-and-forget 으로 수행, 결정은 기본값+로그(논블로킹), `phase-ship` PR 1회 검토. `sdd status` 에 모드 표시. (#207)
- **정지규칙 엔진 + 결정 로그** — 비가역 행동 감지(`check-irreversible` ②) + 반복 테스트 실패 카운터(③, N회 후 hard-stop) + `sdd decision add`/`list --phase` rollup(phase-ship 일괄 노출). (#210, #213)
- **commit-time scope check** — MCP/Serena 편집이 `Edit|Write` 매처를 우회해도 *커밋 시점* 에 blast-radius 검사(`check-scope` dual-mode, 경고). (#208)
- **AskUserQuestion 기계적 백스톱 (phase-25)** — auto 에서 `AskUserQuestion` 호출을 PreToolUse hook(`check-askquestion-auto`)으로 차단+리다이렉트. 논블로킹을 산문이 아닌 코드로 강제. 24-04 의 "hook 으로 못 막음" 전제를 공식문서+라이브 spike 로 반증. (#215)
- **사후 테스트 신뢰 (#212 위험 비례 검증 단계)** — 검증 0단계 commit-time 가짜 green 휴리스틱(`check-test-trust`: 구현 변경에 테스트 동반했나/단언 있나) + 검증 2단계 의도-앵커 적대적 반증 골격(`/hk-refute`). (#216)
- **auto 통합 e2e** — 실제 install fixture 에서 auto 사이클 기계적 안전장치 구동, 결정 로그 누적 실증(phase-24 의 0건이 *미사용* 이었음). (#217)

### Changed
- **비가역 행동 2층 모델 + 모드 차등 정지 (phase-25)** — `deny`=never-justify(force push·rm -rf /·sudo) / `check-irreversible`=context-dependent(reset --hard·rebase --onto). auto 에선 **block(fail-safe·실제 정지)**, attended 에선 warn. Hook 단계론(CLAUDE.md #5)을 "결정론적·fail-safe hook 은 즉시/모드 차등" 으로 정제. deny→hook 이관으로 데드락(W3) 실해소. (#218, #219)
- **README 개편** — auto 모드를 실제 구현 상태로(사용법·안전모델·4모드 표·정지규칙·결정 로그), 거버넌스 변경 반영. (this PR)
- **거버넌스 — ADR-009 + Addendum** — 거버넌스를 agent 신뢰도 반비례·blast-radius 비례로 재배분, 예산을 사전 게이트→사후 검증으로 이동. auto 의 멈춤을 routine(기본값+로그)과 정지규칙 ①(decision+턴종료)로 분리. (#200, #205, #219)

### Fixed
- **refspec `+` force push 우회 차단** — `git push origin +main`(deny·hook 양층 우회)을 감지. (#219)
- **pre-commit turbo 버그 / scope 정합** — phase-24 착수 시 수정(turbo 에서 편집은 통과시키며 커밋만 막던 불일치 해소). (#207)

---

## [0.19.0] — 2026-06-19

> 확장(Serena) 사용성 개선 — 설치 시 사용 규칙 자동 노출 + plan→spec 통합 드리프트 정리 + 풀 라이프사이클 e2e.

### Added
- **`/hk-extend serena` 설치 시 사용 규칙 자동 주입** — 설치본 `CLAUDE.fragment.md` 에 "확장 우선" 마커 블록을 주입해, `/hk-align` 없이도 매 세션 serena 사용 규칙이 컨텍스트에 노출. 켠 프로젝트만 비용 부담(원본 fragment 불변), `--remove` 시 함께 제거. (#198)
- **SDD 풀 라이프사이클 e2e 테스트** — 격리 디렉토리 install → phase → spec → plan-accept 게이트 → ship 검증을 실제 구동(`tests/test-e2e-lifecycle.sh`, 22 assertion). 기존 fixture 단위 테스트가 못 잡던 풀 파이프라인 회귀를 커버. (#201)

### Changed
- **README** — 확장 섹션에 fragment 자동 주입 동작 명시, 실행 모드에 `auto`(자율·unattended) 모드 예고(proposed), 커맨드 표 plan→spec 통합 잔재 정리. (#202)

### Fixed
- **plan.md→spec.md 통합 드리프트 정리** — 통합이 템플릿/`sdd`/`agent.md §4.2` 에만 반영되고 커맨드·가이드·훅 메시지엔 미전파된 stale 참조 정리(`hk-plan-accept`·`hk`·`hk-spec-critique`·`specs/CLAUDE.md`·`agent.md` 4곳·`check-plan-accept.sh` 위반 메시지·ADR-002). 사용자에게 더 이상 존재하지 않는 `plan.md` 작성/승인을 안내하던 오안내 제거. spec.md 템플릿에 통합 시 누락됐던 '롤백 계획'·'Base 브랜치' 섹션 복원. (#199)

---

## [0.18.0] — 2026-06-15

> 외부 확장(Serena/LSP) opt-in 통합 + "확장 우선 사용" 거버넌스 + 진단/테스트 정합성 정리.

### Added
- **`/hk-extend` + Serena 통합 (phase-22)** — LSP 코드 인텔리전스 MCP(Serena)를 opt-in(local/user 스코프)으로 설치/제거. 심볼 rename·find-references 를 grep 다단계 대신 단일 호출로. python 3.13 pin, 설치 후 재시작 안내. (#192)
- **확장 우선 사용 거버넌스 (phase-23)** — agent.md §6.5 "Extension-First (conditional)": 확장이 설치돼 있고 그 도구의 강점 영역(LSP 심볼 작업 등)이면 raw grep 보다 우선 사용. ADR-008(tradeoff)로 MCP 상시비용 vs 컨텍스트 절감 근거 기록. (#195)
- **`sdd status` 확장 권장** — 코드 프로젝트(LSP 언어 tracked 파일)인데 확장 미설치 시 drift 섹션에 `/hk-extend` 권장 1줄 출력. (#195)

### Changed
- **`hk-extend` 권장 톤** — opt-in 유지하되 LSP 코드 프로젝트엔 설치 권장 톤으로 전환(상시비용 경고 보존). (#195)
- **`/hk-align` 모드 부각 + intent 잔재 정리** — 상태 보고에 Active Mode 항상 표기, governed 인데 stale intent 남으면 정리 제안. (#193)

### Fixed
- **stale ADR 오탐** — `sdd status` 의 stale ADR 검사가 ADR 본문의 glob 패턴(`docs/wiki/*.md` 등 설명용 예시)을 실파일로 오인하던 문제. glob 메타문자(`*`,`?`) 토큰 제외. (#194)
- **사전 실패 테스트 5건 정리** — version-bump(README dynamic badge 검증 + 메타-러너 제거), update-stateful(폐기 `plan` 템플릿 잔재 제거), wiki-structure(archive 된 `sources:` 경로 archive-aware fallback), pr-merge-detect(gh 부재 시뮬레이션 hermetic 화), phase17-integration(CHANGELOG 룰 이동 경로 반영). full 스위트 65 PASS / 0 FAIL. (#196)

---

## [0.17.1] — 2026-06-13

### Fixed
- **Turbo 모드 권한** — `sdd mode turbo` 전환 시 `settings.json`의 `git push`를 `ask` → `allow`로 자동 이동. `sdd mode governed` 복귀 시 원복.
- **`hk-update` 에이전트 실행** — 에이전트 직접 실행 줄을 `bash <(curl ...)` 형태로 유지 (deny 룰 `curl * | bash:*` 충돌 방지).

### Changed
- **README** — 실행 모드(Governed / Turbo / FF) 비교 표·Mermaid 다이어그램 추가. 설치 명령을 `curl ... | bash -s -- --yes` 파이프 패턴으로 변경.

---

## [0.17.0] — 2026-06-13

> Ceremony 경량화 — Turbo 모드(Plan Accept bypass + 자동 검증) + spec+plan 산출물 통합.

### Added
- **Turbo 모드 (phase-21)** — `sdd mode turbo`로 Plan Accept 게이트 없이 자유 편집. 커밋 후 `post-commit-verify` Stop hook이 자동 실행, 테스트 실패 시 `git revert` 자동 수행. `sdd mode governed`로 복귀. (#187)
- **`sdd intent`** — Turbo 모드용 의도 선언 (`sdd intent "목표" --test "bash tests/run.sh"`). `.claude/state/intent.yaml` 기록, post-commit-verify가 이 명령을 실행. (#187)
- **`/hk-turbo`** — Turbo ↔ Governed 모드 토글 슬래시 커맨드. (#187)
- **`post-commit-verify.sh`** — Stop hook. Turbo 모드에서 precheck 또는 intent.test 실행, 실패 시 자동 revert + stderr 리포트. (#187)

### Changed
- **`spec.md` + `plan.md` → 단일 `spec.md`** — 항상 같은 세션에서 연속 작성되던 두 파일을 통합. `plan.md` 템플릿 삭제, `sdd spec new`가 spec.md + task.md 2파일만 생성. (#187)
- **`check-scope.sh`** — 스코프 소스를 `plan.md` → `spec.md`의 Proposed Changes 섹션으로 변경. (#187)
- **`task.md` 템플릿** — Pre-flight 섹션(메타 ceremony)·진행 요약 테이블 제거. (#187)
- **`walkthrough.md` 템플릿** — 빈 placeholder 섹션(관련 문서·메타 테이블·ADR 승격 가이드 prose) 제거. (#187)
- **거버넌스 문서** — constitution.md, agent.md의 plan.md 참조 → spec.md로 일괄 업데이트. (#187)

---

## [0.16.0] — 2026-06-04

> 디렉터 모드(Director Mode) — context-preserving orchestration. ADR-005 의 orchestrator–worker 전략을 사용자가 켜는 명시적 운영 모드로 구체화. + kit 버그 리포팅 명령.

### Added
- **디렉터 모드 (phase-20)** — `/hk-director on/off/toggle` 로 켜는 명시적 오케스트레이션 모드. 디렉터(Opus)가 의도·게이트를 보유하고 ceremony 작성·구현은 워커(Sonnet)에 위임, 증류 보고만 수신해 **context(의도의 흐름) 보존**. `installed.json directorMode` 플래그 + `sdd status`/doctor 노출 (#179)
- **디렉터 운영 프로토콜 (agent.md §6.8)** — 의도 합의 핸드셰이크 / scoped brief 위임 / distilled contract 반납 / **검증=행동·증류, 전문 재흡수 금지** / 게이트는 디렉터 보유 / over-dispatch 금지. [[ADR-006]] (#179)
- **SDD ceremony 분업 계약 (agent.md §6.1)** — 디렉터=의도·plan 핵심결정·게이트·검수 / 워커=task 분해·문서 직접쓰기·Strict Loop·산출물 커밋 (#179)
- **review 페르소나 패널** — `hk-code-review`/`hk-spec-critique`/`hk-phase-review` 에 렌즈별(correctness/security/perf/test-coverage) 워커 병렬 → 디렉터 종합·중재 옵션. 소규모 diff 는 단일 리뷰어 fallback (#179)
- **`/hk-report-issue`** — harness-kit 자체 버그를 kit GitHub 저장소에 컨텍스트(kitVersion/OS/doctor)와 함께 이슈로 리포팅. 시크릿 점검 + 사용자 확인 게이트, gh 부재 시 graceful 안내
- **ADR-005 (context-orchestration)** / **ADR-006 (director-mode)** + `docs/wiki/patterns.md` `mediated-design-dialogue` 패턴

### Changed
- **모델 분배 de-hardcode (agent.md §6.6)** — 2-tier 모델이름 표 → director/worker/scout **역할 기반** 표. 실제 모델은 `harness.config.json` `models` 매핑(`sdd config models` 조회). 모델 세대 churn 에 거버넌스 불변 (#179)

---

## [0.15.1] — 2026-06-01

> 버그픽스 — sdd/템플릿/hook 견고성 정리 + 도그푸딩 설치본 drift 수습.

### Fixed
- **`sdd phase new` 번호 산정 사망** — `backlog/` 에 비표준 파일명(`phase-N-slug.md`, 번호 뒤 비숫자 접미사)이 하나라도 있으면 `sed` 결과가 `$((n+1))` 산술에서 unbound variable 로 죽던 버그. 순수 숫자 토큰만 `grep -E '^[0-9]+$'` 필터 + `10#$n` base-10 강제(선행 0 8진수 오류 방어) (#166)
- **task.md 템플릿 브랜치 토큰 치환 누락** — 브랜치 생성/push 명령이 마지막 토큰을 `{slug}` 가 아닌 `<slug>` 로 작성해 `sdd spec new`/`specx new` 가 브랜치명에 `<slug>` 잔재(또는 채울 시 `spec-x-foo-foo` 중복)를 만들던 문제. 두 곳 `{slug}` 로 통일
- **check-secrets hook 이 `.env.*.example` 차단** — `.env` staged 검사가 `install.sh` 가 생성하는 추적 대상 example 템플릿까지 막던 footgun. `.example`/`.sample`/`.template` 접미사 화이트리스트 (실제 시크릿은 계속 차단)

### Changed
- 도그푸딩 설치본 재동기화 — 이전 릴리스가 `version.json` 만 올리고 자기 자신에 install 재실행을 안 해 `.harness-kit/`·`.claude/` 설치본이 `sources/` 원본보다 drift 한 것을 `update.sh` 로 수습 (위 fix 들 + notify-channels 산출물 반영, 타 머신 `rootDir` 잔재 제거)

---

## [0.15.0] — 2026-06-01

> SDD 경제성 재설계 — phase-FF 1급화 + context orchestration 규약화. 작은 작업의 ceremony 비용 제거 + 메인 context 보존 전략.

### Changed
- **phase-FF 1급화** — phase 안의 모든 작업을 spec 으로 처리하던 암묵 강제 제거. 항목별 right-size: 실질적/불확실 → spec, 작고 가역적인 1–2 commit → phase-FF(phase base 브랜치 직접 커밋, spec 산출물 없음, phase 승인이 항목 실행을 위임). constitution §3.1 In-Phase Work Sizing + agent.md §11.4 + phase.md 템플릿 phase-FF 계획 섹션 (#171, ADR-004)
- **context orchestration 규약화** — 메인 세션 = context orchestrator 명시 + sub-agent offloading 정책(무엇을 offload / scoped slice in / distilled result out / 검증 보유 / fan-out). agent.md §6.6 `Model Allocation Strategy` → `Model & Context Allocation Strategy` (#172, ADR-005)
- 거버넌스 단어 상한 6000→8000 (테스트 + constitution §13 일치), always-on `CLAUDE.fragment` ≤150w 트림(208→150, 패턴 상세는 `docs/wiki/patterns.md` 위임), 도그푸딩 복사본 재동기화 (#171)

### Fixed
- **pre-push quality gate de-hardcode** — agent.md §6.3 + task.md 템플릿이 `pnpm run ci`/`turbo`/`prettier` 를 하드코딩하던 것을 스택 무관 + `sdd config precheck` 위임으로 교체. 제네릭 키트가 비-pnpm 프로젝트에 깨진 게이트를 배포하던 문제 (다운스트림 전용 명령이 #165 로 키트에 역류) (#171)

---

## [0.14.0] — 2026-06-01

> Telegram / Discord 알림 채널 완성 — 루트 런처 + env 템플릿 설치 메커니즘 신설.

### Added
- 알림 채널 (Telegram / Discord) — 휴면 상태였던 알림 dispatcher 의 빠진 절반(런처 + 토큰 템플릿)을 완성. install 이 프로젝트 루트에 `telegram.sh`/`discord.sh` 런처와 `.env.*.example` 템플릿을 설치하고, `.env.telegram`/`.env.discord` 를 `.gitignore` 에 멱등 등록. 입력 대기 hook 이 채널로 알림을 발송 (#169, #157 대체)
- `sources/root/` — 프로젝트 루트로 설치되는 파일을 위한 키트 디렉토리 신설 (루트 설치 메커니즘 자체가 부재했음) (#169)
- `.gitattributes` — `*.sh text eol=lf` 강제로 Windows CRLF → `bash\r` 실행 오류 방지 (#169)

### Changed
- 런처에서 비표준 `--channels plugin:*@claude-plugins-official` 플래그 제거 — 채널 선택은 `NM_NOTIFY_CHANNEL` env 로 dispatcher 가 처리하므로 불필요했고, 표준 Claude Code CLI 에 없어 일반 사용자 실행 시 오류 (#169)
- 런처의 `--dangerously-skip-permissions` 를 `HARNESS_SKIP_PERMISSIONS=1` opt-in 으로 전환 (기본 비활성) (#169)

### Security
- 시크릿 안전 불변식 — 키트는 실제 토큰을 보유·배포·덮어쓰지 않음. install 은 placeholder(`.env.*.example`)만 생성하고 실제 `.env.*` 는 건드리지 않으며, uninstall(=update 의 일부)도 사용자 토큰을 보존 (#169)

---

## [0.13.9] — 2026-05-31

> `/hk-update` 의 에이전트 실행 경로가 TTY 부재로 항상 취소되던 hotfix.

### Fixed
- `/hk-update` 스킬 — 에이전트 직접 실행 명령에 `--yes` 누락. 에이전트 Bash 환경엔 controlling TTY 가 없어 `update.sh` 의 `read -r _ans < /dev/tty` 확인 프롬프트가 빈 값으로 읽혀 항상 "취소됨"으로 종료 → 에이전트가 `/hk-update` 를 설계대로 완료할 수 없던 문제. 스킬 step 4 에서 이미 사용자 승인을 받으므로 `get.sh ... --update --yes` 로 `update.sh` 의 재확인 프롬프트를 건너뛰도록 수정. 사람이 `!` prefix·터미널에서 직접 실행하는 수동 경로(TTY 존재)는 `--yes` 없이 유지. `sources/commands/hk-update.md` 와 도그푸딩 복사본 `.claude/commands/hk-update.md` 동시 수정 (#165)

---

## [0.13.8] — 2026-05-30

> lefthook × core.hooksPath 충돌을 doctor 가 조기 진단 (issue #161).

### Fixed
- `sdd doctor` / 루트 `doctor.sh` — `lefthook 사용 + core.hooksPath 로컬 설정` 충돌 감지 + `git config --unset --local core.hooksPath` 가이드 출력(비차단). lefthook v2.x 가 hooksPath 명시 설정 시 `lefthook install`(prepare)을 거부해 pnpm install/turbo 가 연쇄 실패하던 문제를, turbo 의 모호한 실패 대신 1줄 진단으로 전환. harness 는 사용자 git 설정을 변경하지 않음 (#162, issue #161)

---

## [0.13.7] — 2026-05-30

> 하네스 운영 footgun 3종 수정 + 문서 지식 그래프(wiki 레이어) 부트스트랩.

### Added
- 문서 지식 그래프 — `docs/wiki/` 레이어 부트스트랩 + wiki ingest 파이프라인 (`/hk-wiki-ingest`). archive 된 spec 의 walkthrough 를 읽어 wiki 페이지를 증분 갱신 (#154)

### Fixed
- 시크릿 가드 오탐 제거 — `check-secrets.sh` 가 `${VAR}`·`$(..)`·`${VAR:-default}`(bash 기본값 연산자)·placeholder(`changeme` 등) 를 시크릿으로 오탐하던 정규식 수정. 실제 하드코딩 시크릿은 계속 차단 (#158)
- `update.sh` / `/hk-update` — 업데이트 산물(`.harness-kit/*`·`.claude/*`) 미커밋 시 커밋 안내 추가. 미커밋 산물이 새 spec 브랜치를 오염시키던 문제 예방 (#158)
- `sdd spec new` / `sdd specx new` — 미커밋 install drift 감지 시 비차단 경고 (`_warn_install_drift`) (#158)
- `sdd phase activate --base` — `--base=<branch>` 인자 지원 + phase.md `Base Branch` 메타 자동 기입 + 이미 active 인 같은 phase 재활성화 시 active spec 보존 (#158)

---

## [0.13.6] — 2026-05-23

> `install.sh` — `curl|bash` 설치 시 `kitOrigin` 빈값 기록 버그 수정.

### Fixed
- `install.sh` — `git remote get-url origin` 실패 시 (curl|bash, 로컬 아카이브 설치 등) `kitOrigin` 이 빈값으로 기록되어 `/hk-update` 가 동작하지 않던 버그 수정. 폴백으로 기본 GitHub URL 하드코딩

---

## [0.13.5] — 2026-05-23

> `check-secrets.sh` 듀얼 모드 — 사용자 직접 `git commit` 시 시크릿 검사 우회 수정.

### Fixed
- `check-secrets.sh` — `HARNESS_GIT_HOOK_MODE=1` 명시 신호 기반 듀얼 모드 구현. Claude Code PreToolUse / git pre-commit hook 양쪽에서 동작. BSD grep `-----BEGIN` 옵션 오인식 수정 (`--` 추가), staged diff 추가 라인(`+`)만 검사하도록 변경 (#149)
- `pre-commit.sh` — `HARNESS_GIT_HOOK_MODE=1 bash check-secrets.sh` 호출 추가. 사용자 직접 commit 시 시크릿 감지 발동 (#149)

---

## [0.13.4] — 2026-05-21

> `hk-ship` typecheck 감지 로직 개선 — 에이전트 판단 기반으로 전환.

### Fixed
- `hk-ship` 품질 게이트 2-B — typecheck 감지를 정적 스크립트명 매칭에서 에이전트 판단으로 전환. husky/lefthook pre-push hook 존재 시 위임 skip, `installed.json` precheck 등록 시 2-D 위임, 없을 때는 turbo.json → package.json scripts → tsc 직접 순으로 자동 감지 (#148)

---

## [0.13.3] — 2026-05-21

> lint 품질 게이트 강화 — staged-lint 로컬 eslint 탐색 + hk-ship 명시적 차단.

### Fixed
- `check-staged-lint.sh` — 글로벌 eslint 대신 `node_modules/.bin/eslint` 우선 탐색, 없을 때만 글로벌 폴백. pnpm/npm/yarn 무관하게 로컬 설치 eslint 사용 (#147)
- `hk-ship` 품질 게이트 — 패키지 매니저 자동 감지(pnpm/yarn/npm) + `lint`/`type-check`/`test` 스크립트 순차 실행 + `precheck` 배열 순차 실행. 실패 시 즉시 차단 (기존: 모호한 "실행 권고") (#147)

---

## [0.13.2] — 2026-05-21

> `/hk-update` kitOrigin 빈 문자열 오류 반복 수정.

### Fixed
- `/hk-update` bash 코드의 `$SDD_ROOT` → `$(pwd)` 변경 — 에이전트 bash 환경에서 `SDD_ROOT` 미설정 시 `/.harness-kit/installed.json` 경로로 치환되어 kitOrigin 빈 문자열 경고가 매 세션 반복되던 문제 수정 (#146)

---

## [0.13.1] — 2026-05-19

> `sdd_find_root()` 파일시스템 앵커링 전환으로 다중 디바이스 환경의 rootDir 절대경로 크리티컬섹션 수정.

### Fixed
- `sdd_find_root()` — `harness.config.json`의 `rootDir` 절대경로 의존 제거, `.harness-kit/` 위치 기반 파일시스템 앵커링으로 교체. git 추적 상태에서 다른 디바이스/경로 환경의 사일런트 오작동 방지 (#143)
- `install.sh` — `harness.config.json` 출력에서 `rootDir` 필드 제거. 신규 설치 시 절대경로 미저장 (#143)
- `sources/hooks/check-branch.sh` — 주석의 constitution 섹션 번호 `§9.1` → `§10.1` 수정 (#143)

---

## [0.13.0] — 2026-05-19

> `sdd config precheck` CLI로 PR 사전 검증 명령 등록·관리. installed.json 기반 동적 task.md 동기화.

### Added
- `sdd config precheck list` — installed.json에 등록된 precheck 명령 목록 출력 (#141)
- `sdd config precheck add <command>` — precheck 명령 추가. 중복 시 warn + skip. 활성 spec task.md의 `<!-- sdd:precheck:start/end -->` 마커 자동 동기화 (#141)
- `sdd config precheck remove <index>` — 1-기반 인덱스로 precheck 제거. 마커 자동 동기화 (#141)

---

## [0.12.2] — 2026-05-19

> sdd specx new Branch 필드 중복 버그 + 테스트 glob 불일치 수정.

### Fixed
- `sdd specx new <slug>` 생성된 `spec.md` Branch 필드 중복 수정 — `spec-x-foo-foo` → `spec-x-foo` (#139)
- `tests/test-uninstall-cmd-list.sh` Scenario 1 glob `hk-*.md` → `*.md` (install.sh 동작과 일치) (#139)

---

## [0.12.1] — 2026-05-18

> kit 업데이트 알림 전달 버그 수정 + 에이전트 직접 실행 UX 개선. 디렉토리별 CLAUDE.md 도입.

### Added
- `sources/CLAUDE.md`, `specs/CLAUDE.md` — 디렉토리 특화 컨텍스트 (kit-origin / work-log 시점 분리) (#136)

### Fixed
- `sdd status --brief` 에 `→UPDATE:X.Y.Z` suffix 추가 — SessionStart compact 포맷에 업데이트 알림 포함되어 에이전트에 안정적으로 도달 (#137)
- `/hk-update` step 5: 사용자 승인 시 에이전트가 `bash <(curl...) --update` 직접 실행 (임시 동의 기반). 거절 시 `!` prefix 수동 안내 (#137)
- SessionStart IMPORTANT 에코에 `→UPDATE:` 패턴 감지 지시 추가 (#137)

### Changed
- `root CLAUDE.md` 슬림화 — 릴리스 전략 섹션을 `docs/release-strategy.md` 로 분리 (108→71줄) (#135)
- `agent.md §6.6` docs-only task dispatch 예외 명시 — 순수 마크다운 작업은 main thread 에서 처리 (FF)
- `README.md` — 누락된 커맨드 4개, sdd 서브커맨드 4개, 모델 분배 예외 노트 동기화 (FF)

---

## [0.12.0] — 2026-05-18

> UX 토글 + 아카이브 통합 검색. `uxMode` 가 한 번에 뒤집히고, archived spec/ADR/RCA 가 grep wrapper 로 닿는다.

### Added
- `sdd config ux-mode toggle` — 현재값 자동 반전 (interactive ↔ text) (#132)
- `/hk-ask-mode` 슬래시 커맨드 — uxMode 토글 단일 명령 (#132)
- `sdd search <keyword> [--scope=<s>] [--ignore-case]` — 마크다운 자산 통합 검색 wrapper. scope: `all`(기본) / `active` / `archive` / `decisions` / `rca` / `backlog`. 카테고리별 그룹 헤더 + `<rel path>:<line>:<text>` 출력 (#133)
- `tests/test-sdd-search.sh` — fixture 기반 8 시나리오 단위 테스트 (#133)

### Changed
- `agent.md §8.4` AskUserQuestion Tool Preference — 변경 방법 안내에 `toggle` 액션 + `/hk-ask-mode` 슬래시 명시 (#132)

### Fixed
- `sdd search` 단일 파일 scope 결과 경로 누락 — `grep -H` 추가로 always-prefix path (single-file 디렉토리 회귀 방지 테스트 포함) (#133)

---

## [0.11.0] — 2026-05-17

> Planning Economy (SDD ceremony 비용 인식 + phase 내 inter-spec 재검증) + state.json 단일평면 footgun 가드.

### Added
- `agent.md §11` Planning Economy & Inter-Spec Re-Validation — SDD ceremony 비용 인식 (6-8K 토큰), scope economy thresholds (FF / spec-x / spec), phase 내 매 spec 시작 시 재검증 4 질문 (#129)
- `sources/bin/sdd cmd_spec_new` pre-spec validation — phase 활성 + 직전 merged spec 존재 시 walkthrough carry-over + 잔여 spec + 재검증 질문 자동 출력 (attention prompt, not gate) (#129)
- `docs/decisions/ADR-002-planning-economy.md` — Planning Economy 거버넌스 결정 기록 (type: decision) (#129)
- `sources/bin/lib/state.sh die_if_active_spec` helper — 활성 spec(spec-x 또는 SDD-P) 존재 시 die 하고 컨텍스트별 해결 명령 안내 (#130)
- `tests/test-sdd-state-guard.sh` — `phase activate` / `phase new` / `spec new` 가드 + `--force` 우회 + 회귀 13 check (#130)

### Fixed
- `sources/bin/sdd phase_activate` / `phase_new` / `spec_new` — 활성 spec 컨텍스트 silent reset footgun 가드 추가. `--force` 플래그로 우회 가능 (`phase_new` 는 기존 플래그 의미 확장) (#130)

---

## [0.10.0] — 2026-05-17

> phase-17 — 운영 성숙도 (Operational Maturity). 외부 접근성 (`/hk` + curl) + 내부 신뢰성 (cache 분리 + integration test + governance/test 정합) 5 spec.

### Added
- `sources/commands/hk.md` — `/hk` 단일 진입점 슬래시 커맨드. `sdd status` 기반 8 상태 분기, 다음 행동 1 줄 안내 (#123)
- README onboarding (Step 1 의 `/hk` 진입점 안내, curl 인스톨러 명시) (#123)
- `tests/test-sdd-marker-idempotent.sh` — sdd CLI marker 멱등성 회귀 테스트 3/3 (#122)
- `tests/test-phase16-integration.sh` — phase-16 통합 시나리오 3 자동화. `phase-NN-integration.sh` 명명 규약 신설 (#124)
- `tests/test-phase17-integration.sh` — phase-17 통합 시나리오 4 (3 PASS / 1 skip) 자동화 (#126)
- README "슬래시 커맨드" 표에 `/hk`, `/hk-update` 행 추가 (review W3 해소) (release)
- `.harness-kit/cache.json` — `lastVersionCheck` / `latestKnownVersion` 캐시 필드 분리. `.gitignore` 추가 (#124)
- `doctor.sh` 확장 — `docs/rca/`, `docs/decisions/` optional dir + `rca.md` / `adr.md` 템플릿 점검 (#124)
- `sources/templates/adr.md` 의 stale 검사 경로 가이드 Note 블록 (#125)
- `CLAUDE.md` "릴리스 전략" 의 `Phase ship 시 CHANGELOG draft` 룰 (#125)

### Fixed
- `sources/bin/sdd` `cmd_spec_new` / `cmd_ship` / `queue_mark_done` marker 멱등성 — RCA-001 prevention 직접 구현 (#122)
- `sources/governance/constitution.md` §6.4 closure 표 "Used in" 열 표현 명확화 (`ADR only` / `RCA only` / `(shared)` 마크) (#125)
- `tests/test-drift-stale-adr.sh` Step 3 회귀 마커 self-contained 화 — `ADR-998-valid-paths-fixture` 사용 (#125)
- `install.sh` 가 신규 installed.json 에 cache 필드 작성하던 잔재 제거 (#126)
- `sources/commands/hk-update.md` 의 cache 갱신 destination 을 `.harness-kit/cache.json` 으로 정정 (#126)
- `.harness-kit/installed.json.installedCommands` 에 신규 `hk` 추가 (도그푸딩 매니페스트 정합) (#126)
- `backlog/queue.md` Icebox 의 spec-17-02 / spec-17-03 매핑 swap (#126)

### Changed
- phase-17 재정의: "정합성 fix (3 spec)" → "운영 성숙도 (4 spec + pre-ship sweep)" — 사용자 피드백 (phase 단위 피로감) 반영 (#123)

---

## [0.9.1] — 2026-05-13

### Added
- `sources/hooks/check-kit-version.sh` — SessionStart hook 에서 새 kit 버전 알림. 24h 캐시 공유, 어떤 실패도 silent skip, `HARNESS_HOOK_MODE_KIT_VERSION=off` 로 비활성 가능 (#112)
- `sources/claude-fragments/settings.json.fragment` SessionStart 배열에 `check-kit-version` hook entry 등록 (#112)

### Changed
- `sources/commands/hk-update.md` §5 안내를 **원격 curl 1차 + 로컬 fallback 2차** 형태로 전환 — 로컬 kit clone 없이 `bash <(curl ...) --update` 한 줄로 갱신 가능 (#111)
- `sources/bin/sdd` 의 kit 새 버전 알림 문구를 `/hk-update` 단일 진입점으로 단순화 (#111)
- `README.md` 키트 진입점 표에 원격 갱신 명령 행 추가 (#111)

---

## [0.9.0] — 2026-05-12

### Added
- `sdd config ux-mode [interactive|text]` 커맨드 — `installed.json` `uxMode` 필드 조회/변경 (#108)
- `agent.md §8.4` AskUserQuestion 툴 사용 가이드라인 — 주요 결정 포인트에서 SHOULD, `uxMode` 필드 연동 (#108)
- `installed.json` 기본값에 `"uxMode": "interactive"` 추가 — install.sh 신규 설치 시 포함 (#108)
- `agent.md §8.1` 파일 경로 리스팅 규칙 — 전체 상대경로 한 줄 출력, indented 포맷 금지 (#109)

### Fixed
- `sdd status` / `sdd version` kitVersion SSOT를 `installed.json`으로 수정 — `current.json`(gitignored) 의존 제거 (#107)
- `sdd spec show` 파일 목록 → 전체 상대경로 출력 — Claude Code에서 클릭-열기 가능 (#109)
- `hk-ship.md` Push 정보 블록 → Markdown 테이블 — 렌더링 일관성 (#109)

---

## [0.8.0] — 2026-05-10

### Added
- `sdd archive` 가 완료된 spec-x 디렉토리도 정리 — `queue.md` done 섹션 등록 기준 (#102)
- `agent.md §6.3.2` Post-Merge Protocol for Phase 신설 — base/non-base mode 분기 + Phase living decision log (#105)
- `agent.md §6.7` Workflow Patterns 신설 — model transparency, parallel-by-default, background (visibility 룰 포함: 침묵 금지, Monitor/peek 으로 진척 노출), sub-agent dispatch threshold, archive timing, version+CHANGELOG paired update (THIS)
- `phase.md` 템플릿 `📌 결정 기록 (Review)` 섹션 — Phase 레벨 living decision log (#105)
- `tests/test-sdd-dir-archive.sh` Check 7~9 — spec-x archive / dry-run / drift 보호 (#102, #103)
- `tests/test-git-precommit-hook.sh` Test 12~13 — no-active-spec bypass / legacy state 호환 (#104)

### Fixed
- `sdd archive` 의 `git add -A` 가 무관한 워킹트리 변경을 흡수 — `git mv` 가 이미 stage 했으므로 add 라인 제거 (#103)
- pre-commit / check-plan-accept hook 이 활성 SPEC 없을 때도 production commit 차단 — `state.spec == null` 시 통과 추가, FF 모드 정상화 (#104)
- `install.sh` self-host 모드에서 `# harness-kit` 헤더 잡음 추가 — self-host guard 뒤로 이동 + 한도 헤더 skip (FF 85d2462)
- `/hk-phase-ship` 의 `sdd phase done` 호출 시점 — PR 생성 → 사용자 phase 머지 신호 후로 이동 (base mode), Phase PR review 중 컨텍스트 손실 방지 (#105)

### Changed
- `constitution §3.1` Phase Exit Condition — `(base mode) Phase PR merge` 추가, state 리셋 boundary 명시 (#105)
- `constitution §5.6` Opinion Divergence — 결정 기록 대상에 `walkthrough.md` 추가 + PR review 분기 명시 (FF f48cc4c)
- `constitution §6.3` ADR 위치 — escalation 트리거 한 줄 (architectural / cross-Spec / long-lived) (#105)
- `agent.md §6.3 bullet 7` Living artifacts during review — scope 별 분기 (walkthrough/plan.md/ADR) (FF f48cc4c, #105)
- 거버넌스 word 한도 5000 → 6000 — generic-useful workflow 패턴 거버넌스화 헤드룸 확보 (THIS)

---

## [0.7.0] — 2026-05-09

### Added
- `sdd status` drift 섹션 kit 버전 자동 감지 — `curl` 로 GitHub `version.json` 조회, 새 버전 있으면 알림 표시 (#100)
- 24시간 캐시 — `installed.json` 에 `lastVersionCheck` + `latestKnownVersion` 기록 (#100)
- `installed.json` 에 `kitOrigin` 필드 추가 (install 시 kit 저장소 URL 기록) (#100)
- `/hk-update` 슬래시 커맨드 — 버전 확인 후 `update.sh` 실행 안내 (#100)
- git pre-commit hook Plan Accept 안전망 — `planAccepted=false` 상태에서 커밋 차단 (#96)
- `get.sh` curl 한 줄 원격 인스톨러 + `--uninstall` 플래그 (#95)
- `sdd status` drift 감지 섹션 — 원격 behind/ahead, 워킹트리, 정합성, install 부산물 (#93)

### Fixed
- pre-commit hook 재설치 시 `chmod +x` 누락 버그 — 기존 hook 파일 경로에서도 실행 권한 항상 적용 (#99)
- push/PR 확인 UX 단일화 — `constitution §5.7` 신설, push 자동화·PR `[Y/n]` 형식 고정 (#98)

### Changed
- `sdd` / `doctor.sh` 경로 출력 상대 경로화 — Warp 터미널 클릭 가능 링크 (#97)
- `doctor.sh` hook 권한 섹션 표 포맷 개선 (#97)
- `agent.md §8` 출력 형식 규칙 추가 — 경로·이모지·표 형식 정의 (#97)

---

## [0.6.3] — 2026-05-09

### Fixed
- **`install.sh` self-host gitignore 중복 추가** — `.harness-kit/`이 git 추적 중(self-host 모드)일 때 `.gitignore`에 `.harness-kit/` 항목을 추가하지 않도록 가드 추가 (→ spec-x-install-fragment-fixes)
- **`settings.json.fragment` permissions ask 목록에 `git push` 잔존** — 불필요한 `git push` 권한 요청 제거 (→ spec-x-install-fragment-fixes)

### Tests
- `tests/test-gitignore-config.sh` — self-host 모드 gitignore 가드 시나리오
- `tests/test-install-settings-hook.sh` — settings.json ask 목록 검증

---

## [0.6.2] — 2026-04-28

### Added
- **`sdd phase activate <phase-NN> [--base]`** — 사용자가 `backlog/`에 미리 작성해둔 phase 파일을 활성화하는 명령. 본문은 일체 변경하지 않고 state.json + queue.md 의 active 마커만 갱신. `--base` 옵션은 phase.md 메타 표의 `Base Branch` 필드(`phase-NN-<slug>` 형식)를 읽어 baseBranch 로 설정 — 채워져 있지 않으면 die. 사전 정의 phase 가 여럿이거나 active phase 가 다른 ID 인 경우 거부 (→ spec-x-sdd-phase-activate)

### Fixed
- **`sdd phase new` 사일런트 잘못된 생성** — 사용자가 `backlog/phase-03.md ~ phase-07.md` 처럼 phase 를 미리 정의해 둔 상태에서 `sdd phase new <slug>` 실행 시, sdd가 사전 정의 파일을 인지하지 못하고 max+1 번호로 새 phase 를 만들어 버리던 문제. 이제 done 도 active 도 아닌 phase 파일이 존재하면 die + `sdd phase activate <id>` 안내. `--force` 플래그로 우회 가능

### Tests
- `tests/test-sdd-phase-activate.sh` — phase activate 정상/실패 시나리오 + phase new 가드 + `--force` 우회 + 회귀 (총 13 checks)

---

## [0.6.1] — 2026-04-27

### Fixed
- **`update.sh` 의 state 손실 버그** — 기존엔 4개 필드(`phase`, `spec`, `planAccepted`, `lastTestPass`)만 백업/복원하여 `branch`, `baseBranch` 가 update 후 영구 소실되던 문제. 이제 6개 필드를 `jq * merge` 로 일괄 보존 (→ spec-x-update-preserve-state)
- **`install.sh` 의 state 템플릿** — 신규 설치 시 `baseBranch: null` 필드 명시 추가. `sdd phase new --base` 모드 사용 시 update 후에도 일관된 스키마 유지

### Tests
- `tests/test-update.sh` — `branch`/`baseBranch` 보존, `planAccepted`/`lastTestPass` 보존, `kitVersion` 동기화(state.json == installed.json == VERSION), 신규 install 직후 `baseBranch` 필드 존재 검증 추가 (총 11 checks)

---

## [0.6.0] — 2026-04-23

### Added
- **`sdd doctor`** — 설치 환경 진단 체크리스트 (bash 4.0+, jq, git, gh 설치 여부 / `.harness-kit/installed.json` / `constitution.md` 접근 / hook 실행 권한). 종합 PASS/FAIL 판정 출력 (→ phase-13, spec-13-01)
- **`sdd pr-watch <pr-number>`** — PR merge 자동 감지 (30초 폴링, 60분 타임아웃). merge 감지 시 post-merge 절차 자동 출력. gh CLI 미설치 환경에서는 graceful skip (→ phase-13, spec-13-02)
- **`sdd run-test <cmd...>`** — 테스트 결과 자동 기록 wrapper. exit 0 시 `sdd test passed` 자동 호출로 수동 기록 불필요 (→ phase-13, spec-13-03)
- **`/hk-doctor` 슬래시 커맨드** — 설치 환경 점검을 Claude Code 안에서 한 단어로 실행

---

## [0.5.0] — 2026-04-16

### Changed
- **`sdd archive` → `sdd ship` 리네이밍** — 실제 동작에 맞는 이름으로 변경. 기존 `sdd archive` 호출은 deprecation 경고 후 동작 (→ phase-11에서 디렉토리 아카이브로 교체)
- **식별자 2자리 패딩** — `phase-01`, `spec-01-01` 형식. 파일 시스템 정렬 보장
- **zsh 호환 코드 제거** — bash 4.0+ 전용. `_self()` ZSH 분기, `install.sh --shell=zsh`, `test-zsh-compat.sh` 삭제

### Added
- **`sdd archive [--keep=N] [--dry-run]`** — 완료된 phase의 spec/backlog를 `archive/` 디렉토리로 이동
- **아카이브 검색 통합** — `sdd spec list`, `sdd phase list/show` 등에서 `archive/` fallback + `(archived)` 표시
- **`/hk-archive` 슬래시 커맨드** — dry-run 미리보기 → 확인 → 실행 대화형 UX
- **`sdd status` 아카이브 진단** — specs/ 20개+ 시 아카이브 제안, archive 항목 수 표시
- **walkthrough 실시간 갱신** — `sdd spec new` 시 walkthrough.md 생성, Strict Loop step 7 추가

### Removed
- `test-zsh-compat.sh`
- `docs/REFERENCE.md` (README.md에 통합)
- `install.sh --shell` 옵션 및 `do_fix_shebang()`

---

## [0.4.0] — 2026-04-11

### Added
- **5개의 PreToolUse 훅 신규 추가**
  - `check-commit-msg` — 커밋 메시지 형식 검증 (`type(spec-NN-NN): 설명` 패턴)
  - `check-diff-size` — 비정상적으로 큰 diff 감지 (기본 임계값: 500줄, `HARNESS_DIFF_LIMIT` 으로 조정)
  - `check-scope` — 스펙 범위 이탈 감지
  - `check-secrets` — 시크릿/자격증명 노출 방지 (API 키, 토큰 패턴 스캔)
  - `check-task-checkbox` — task.md 체크박스 업데이트 검증 (One Task = One Commit 강제)
- **`update.sh` 버전 인식 마이그레이션 시스템** — 설치 버전 비교 후 마이그레이션 자동 실행
- **`CHANGELOG.md`** — 버전 히스토리 관리 파일 신설
- 모델 분배 전략 문서화 (`agent.md` — Opus=판단/기획, Sonnet=구현, Opus sub-agent=리뷰/분석)
- `update.sh` — `--shell=` 옵션 패스스루 지원

### Removed
- `/hk-spec-review` 슬래시 커맨드 — `/hk-code-review` 로 통합됨

### Changed
- Task 자동 진행 규칙 변경 (spec-6-002)
- README 전면 재작성 (현재 디렉토리 구조 반영)

### Migration (0.3.x → 0.4.0)
`update.sh` 실행 시 자동으로:
- `.claude/commands/hk-spec-review.md` 제거 (폐기된 커맨드)
- 구 명칭 커맨드 제거 — `hk-` prefix 이전 파일명 (`align.md`, `spec-new.md`, `plan-accept.md` 등)
- `.harness-backup-*` 임시 디렉토리 정리 안내 (git history 로 대체됨)
- 신규 훅 모드 설정 안내 출력

---

## [0.3.0] — 2026-04-10

### Added
- **슬래시 커맨드 `hk-` prefix 일괄 적용** (spec-6-001) — 충돌 방지 및 네임스페이스 정리
- `/hk-code-review` — 독립 서브에이전트 코드 리뷰 커맨드 (Opus 모델)
- `/hk-bb-pr` — Bitbucket Cloud PR 지원 (토큰 기반 인증)
- `zsh` 네이티브 스크립트 모드 (`--shell=zsh` 옵션, macOS 기본 zsh 사용 가능)
- Phase 4 도그푸딩 — harness-kit 자기 자신에 install 적용

### Changed
- 훅 모드 분리 (`warn` / `block` / `off`) 및 전환 UX
- 거버넌스 문서 중복 제거 및 실효성 정리 (spec-2-001)
- CLAUDE.md 2단계 로딩 전략 도입 (user/project 분리, spec-2-002)

### Removed
- `.harness-backup-*` 자동 생성 중단 — git history 가 보호 수단으로 충분
- 하드코딩 백업 참조 코드 제거

---

## [0.2.0] — 2026-04 (Phase 2)

### Added
- 훅 경고/차단 모드 분리 (`HARNESS_HOOK_MODE`, `HARNESS_HOOK_MODE_{NAME}`)
- CLAUDE.md 2단계 로딩 전략 — 거버넌스 중복 방지
- 권한 프롬프트 마찰 해소 (spec-1-001) — Claude Code 권한 사전 등록

---

## [0.1.0] — 2026-04 (Phase 1)

### Added
- 최초 릴리스
- `install.sh` / `uninstall.sh` / `doctor.sh` 기본 구조
- Claude Code 전용 SDD 거버넌스 부트스트랩
- Pre-commit 훅 3종 — `check-branch`, `check-plan-accept`, `check-test-passed`
- `sdd` CLI 메타 명령 (status, phase, spec, plan, task, archive 등)
- NestJS / Generic 스택 어댑터
- 슬래시 커맨드 초기 세트 (align, spec-new, plan-accept, spec-status, handoff, gh-pr)
