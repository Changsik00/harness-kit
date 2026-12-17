# phase-31: update = 키트 소유 영역 덮어쓰기 (복원 없는 update)

> 본 phase 의 모든 SPEC 을 한 파일에 요점/방향성으로 나열합니다.
> *구체적* 작업 내용은 `specs/spec-31-{seq}-{slug}/spec.md` 에서 다룹니다.
>
> 본 문서는 "이번 phase 에서 무엇을 어디까지 할 것인가" 를 한 번에 보기 위한 *업무 지도* 입니다.
>
> **번호 교환 (2026-12-14)**: 이 phase 는 2026-12-13 작성 때 `phase-32` 였고 벤치마킹이 `phase-31` 이었다. 벤치마킹보다 먼저 하기로 하면서 번호를 실행 순서에 맞춰 맞바꿨다. 그날 커밋 제목과 PR #244 에는 옛 번호가 남아 있다.
>
> **전제 재검토 (2026-12-14)**: 착수 직후 ADR-010 의 전제를 다시 점검해 일부가 틀렸음을 확인했다(아래 현재 상황·결정 기록). 리서치 spec 을 맨 앞(31-01)에 넣고 기존 spec 을 하나씩 밀었다.
>
> **리서치 결과 (2026-12-14, spec-31-01)**: plugin 배포는 조건부 Go 였으나 **복사 방식 유지 + plugin 은 후속 phase 후보** 로 결정(사용자). 31-02~31-04 는 원안대로 간다 — 셋 다 plugin 전환 때도 재사용된다. 상세 `specs/spec-31-01-delivery-model-research/spec.md` § 결과.

## 📋 메타

| 항목 | 값 |
|---|---|
| **Phase ID** | `phase-31` |
| **상태** | Done (2026-12-15) |
| **시작일** | 2026-12-14 |
| **목표 종료일** | 2026-12-15 |
| **소유자** | changsik |
| **Base Branch** | phase-31-update-by-overwrite |

## 🎯 배경 및 목표

### 현재 상황

update 는 `uninstall --keep-state` → install → 복원이다(spec-09-05). install 이 사용자 값이 섞인 파일까지 덮어쓰고 update 가 복원 목록으로 일부를 되살리므로, 목록에 없는 값은 조용히 사라진다. 2026-12-13 에 두 건을 재현했다 — 사용자 설정(`uxMode`·`precheck`) 초기화, 키트의 Stop·Notification hook 변경이 복원 단계 때문에 되돌아감. 상세 → `docs/wiki/components/install-update.md`, `state-config.md`.

해결 방향은 [ADR-010](../docs/decisions/ADR-010-update-by-ownership-overwrite.md)(proposed): 파일마다 소유자를 정해 **키트 소유는 통째 덮어쓰기, 사용자 소유는 쓰지 않기, 섞인 파일은 키트 몫만 표식으로 교체**.

2026-12-14 전제 재검토에서 ADR-010 초안이 놓친 사실을 확인했다 (코드 근거는 ADR-010 Context):

- **대상 프로젝트에서 `.harness-kit/` 는 기본적으로 gitignore 된다** (install 절 5b 기본값·`--yes`). 이 저장소는 self-host 라 추적해서 보이지 않았다. 그래서 `.harness-kit/` 안의 설정은 새 clone·다른 머신·팀원에게 없다 — update 를 고쳐도 설정 소실은 clone 경로로 계속된다.
- **설정은 범위가 다르다**: 프로젝트 설정(prefix·precheck·models — 팀이 같아야 함), 개인 설정(uxMode·directorMode), 기기 설정(serena 확장, local 스코프).
- **키트 파일이 버전 분열을 일으킨다**: 기본 모드에서 `.claude/commands/`·`settings.json` hook 등록·`CLAUDE.md` 블록은 추적되고 `.harness-kit/` 는 무시된다. 한 머신의 update 커밋이 다른 머신에 새 등록 + 옛 스크립트 조합을 만든다.
- **데이터 이전은 덮어쓰기 전에 돌아야 한다**: 지금 migration(`cleanup.sh`)은 install 뒤에 돈다.
- **배포 방식 자체(프로젝트 안 복사)는 한 번도 검토되지 않았다**: Claude Code plugin 배포 검토 기록 0건.

### 목표 (Goal)

update 가 사용자 설정·사용자 hook 을 어떤 버전 간 이동에서도 보존하고 키트 변경을 빠짐없이 전달하며, 프로젝트 설정은 git 을 통해 새 clone·팀원에게도 그대로 적용되는 상태. 배포 방식은 프로젝트 안 복사를 유지한다(31-01). 머신 간 키트 버전 일치는 plugin 후속에서 다룬다.

### 성공 기준 (Success Criteria) — 정량 우선
1. spec-31-01 이 배포 모델(Claude Code plugin / 프로젝트 내 복사 + 추적 방식)에 근거 있는 Go/No-Go 를 내고, ADR-010 이 그 결과로 개정·Accepted 된다. — 31-01: plugin 조건부 Go → 복사 유지 (2026-12-14). Accepted 는 31-02 머지 때.
2. 새 clone 시나리오(통합 시나리오 3)에서 clone 후 install 만으로 프로젝트 설정(prefix·precheck·models)이 그대로 적용되고, 개인 설정(uxMode·directorMode)은 git 에 올라가지 않는다.
3. update 경로에 백업·복원 단계 0개. *(31-01 확정: 복사 유지)*
4. 기존 설치 상태 회귀 6 케이스 PASS — ① 키트 Stop hook 변경 전달 ② 사용자 hook(Stop·PreToolUse) 보존 ③ uxMode·precheck·models 보존 ④ 키트에서 뺀 커맨드 제거 ⑤ serena 블록 재생성 ⑥ update 2회 연속 결과 동일. *(31-01 확정: 복사 유지)*
5. 0.22.0 설치(사용자 설정 있음) → 이전 후 설정 손실 0, 각 설정이 범위에 맞는 파일에 있음.
6. Icebox 2건(update 되돌림·설정 초기화) + in-place 리팩토링(P2) 종료, wiki install-update 반복·미결 1·2·3 처분 기록.
7. 전체 테스트 회귀 0, 이 저장소 자기 동기화 후 `sdd doctor` 원본↔사본 일치.

## 🧩 작업 단위 (SPEC + phase-FF)

> 본 절은 phase 의 *작업 지도* 입니다. phase 설계 시 각 작업을 크기에 맞게 미리 배치합니다 — 실질적/불확실 → **SPEC**(아래 표), 작고 가역적인 1–2 commit → **phase-FF**(맨 아래 목록, spec 산출물 없음, → ADR-004).
> SPEC 은 *요점 + 방향성 + 참조* 까지만 적습니다. 자세한 spec/task 는 `specs/spec-{N}-{seq}-{slug}/` 에서 작성합니다.
> sdd 가 `<!-- sdd:specs:start --> ~ <!-- sdd:specs:end -->` 사이를 자동 갱신하므로 마커는 그대로 두세요.

<!-- sdd:specs:start -->
| ID | 슬러그 | 우선순위 | 상태 | 디렉토리 |
|---|---|:---:|---|---|
| `spec-31-01` | delivery-model-research | P? | Merged | `specs/spec-31-01-delivery-model-research/` |
| `spec-31-02` | settings-scope-split | P? | Merged | `specs/spec-31-02-settings-scope-split/` |
| `spec-31-03` | settings-hook-identify | P1 | Merged | `specs/spec-31-03-settings-hook-identify/` |
| `spec-31-04` | update-inplace | P1 | Merged | `specs/spec-31-04-update-inplace/` |
<!-- sdd:specs:end -->

> 상태 허용값: `Backlog` / `In Progress` / `Merged`
> sdd가 ship 시 자동으로 `Merged`로 갱신합니다. `In Progress`는 active spec에 자동 마킹됩니다.

### spec-31-01 — 배포 모델·설정 범위 리서치 (Research)

- **요점**: update 설계의 전제를 확정한다 — (1) 키트를 Claude Code plugin 으로 배포할 수 있는가 (2) 아니라면 기본 gitignore 모드에서 키트 파일을 어떻게 추적해 버전 분열을 막는가 (3) 설정 범위 분류와 파일 위치.
- **방향성**:
  - plugin 이 sdd CLI 호출 경로·hook·거버넌스 상시 로드(`CLAUDE.md` `@import`)·템플릿·버전 고정·팀 배포·자기 저장소 개발 루프를 감당하는지 공식 문서로 확인. 필요하면 scratch 에서 최소 시제품.
  - 설정 전수 분류(프로젝트/개인/기기)와 위치 확정 — 잠정 `.claude/harness.json`(추적)·`.claude/harness.local.json`(gitignore). Claude Code 가 쓰는 이름과 충돌하지 않는지 확인.
  - 실사용 근거: nextmarket-api 가 `.harness-kit/` 를 추적하는지 (사용자 확인).
  - 산출물: 결론 보고 + ADR-010 개정 + 이 문서의 spec 목록 재배치(사용자 승인). 키트 코드 변경 없음.
- **결과** (2026-12-14): plugin 조건부 Go(권한·git pre-commit 이 프로젝트에 남음, 커맨드 네임스페이스, 전환 비용) → 복사 유지 + plugin 후속. 설정 위치 확정. nextmarket-api 는 gitignore 모드·혼자·머신 1대. 새 선택지 `.claude/rules/` → 31-04 검토.
- **참조**: 아래 결정 기록 "update 설계의 전제", ADR-010, `archive/specs/spec-15-01-upgrade-danger-audit/spec.md` (P2 "확정 전 별 research spec 필요")

### spec-31-02 — 설정 범위 분리와 사용자 소유

- **요점**: 설정을 범위로 나눠 프로젝트 설정은 `.claude/harness.json`(추적), 개인·기기 설정은 `.claude/harness.local.json`(gitignore — 줄은 키트가 추가)에 둔다(31-01 확정, 범위 분류는 31-01 § 결과 Q3). `installed.json` 은 설치 메타만, state 는 사용자 소유.
- **방향성** (2026-12-14 초안에서 이어받음):
  - 설정 기본값은 코드에, 파일엔 사용자가 정한 값만 (`models` 선례).
  - install 은 설정·state 파일을 없을 때만 만들고, 기존 설정에서 prefix·gitignore 를 읽는다(인자와 다르면 경고 후 파일 값).
  - 기존 설치 이전은 install 한 곳에서 `installed.json` 을 덮기 *전에* — 여러 번 실행해도 같은 결과, 기본값과 같은 값은 옮기지 않음.
  - 커맨드·거버넌스 프롬프트는 파일 경로 대신 sdd 로 설정을 읽는다(`sdd config ux-mode effective`, `sdd config precheck list --raw` 신설). bash 소비자는 공통 함수로 직접.
  - state 의 kitVersion·installedAt 사본 제거. sdd 가 state 를 쓸 때 파일이 없으면 만든다 (Icebox "`sdd phase done` state 부재 시 exit 1" 흡수).
  - `update.sh`·`uninstall.sh` 는 손대지 않는다 (31-04).
- **참조**: ADR-010, wiki state-config 반복·미결 1
- **연관 모듈**: `install.sh` 절 5b·17, `sources/bin/sdd` (config·status director 행·drift 확장 권장·precheck task 마커), `sources/bin/lib/common.sh` (no-jq 경로), `sources/bin/lib/state.sh`, `sources/bin/lib/extend.sh`, `sources/hooks/post-commit-verify.sh`, `sources/commands/hk-ship.md`·`hk-extend.md`, `sources/governance/agent.md` (uxMode 안내, 단어 예산 주의)

### spec-31-03 — settings.json 키트 항목을 명령 경로로 식별

- **요점**: install 머지·uninstall 이 키트 hook 을 이벤트 이름이 아니라 명령 경로(`.harness-kit/hooks/`)로 식별하는 공통 함수를 쓴다. update 의 hook 백업·복원(1a·4b)은 고치지 않는다 — 31-04 에서 지울 코드다. *(31-01: plugin 으로 가도 권한이 `settings.json` 에 남고 옛 hook 등록을 지워야 해 재사용)*
- **방향성**:
  - 키트 항목만 교체, 다른 항목은 어느 이벤트에 있든 보존 → Stop·Notification 되돌림과 "같은 이벤트 안 사용자 hook 소실"(audit Pattern B)을 함께 해결.
  - uninstall 의 `del(.hooks)` → 키트 항목만 제거.
  - 옛 설치 경로의 키트 항목도 식별(legacy 경로 패턴).
  - permissions 를 설치 명단으로 관리할지 착수 시 결정 (아래 결정 기록).
- **참조**: ADR-010, wiki install-update 기술 부채, `archive/specs/spec-15-06-user-hook-preserve/`
- **연관 모듈**: `install.sh` 절 13, `uninstall.sh`, `sources/claude-fragments/settings.json.fragment`

### spec-31-04 — update = install 재실행 (in-place)

- **요점**: update 에서 uninstall 단계와 백업·복원 블록을 지우고, 이전 설치 명단 기준으로 낡은 키트 파일을 제거한 뒤 덮어쓴다. *(31-01: 명단 기준 제거는 plugin 전환 때 복사본을 걷어내는 데도 재사용)*
- **방향성**:
  - 키트 디렉토리(agent·hooks·bin)는 통째 교체, 커맨드는 `installedCommands` 명단 기준.
  - 사용자 설정에서 파생되는 내용(serena 블록)은 키트 fragment 와 분리된 별도 파일로 — ADR-010 예외가 없어지고 `CLAUDE.fragment.md` 가 drift 검사 대상으로 돌아옴(검토).
  - 상시 fragment 를 사용자 `CLAUDE.md` 마커 블록 대신 키트 소유 `.claude/rules/` 파일로 — `paths` 없는 rule 은 시작 시 `CLAUDE.md` 와 같은 우선순위로 로드(memory 문서). 섞인 파일이 하나 줄어듦(검토, 31-01 Q3).
  - 데이터 이전은 덮어쓰기 전 단계로 고정 (지금 `cleanup.sh` 는 install 뒤).
  - 자기 저장소 동기화를 install 재실행 한 번으로 — 매 커밋 `cp` 와 Icebox "릴리스 때 self re-sync" 흡수(검토).
  - 회귀 테스트 6 케이스(성공 기준 4)를 기존 설치 상태 fixture 로 고정. README "사용자 보존" 절, wiki install-update 갱신.
- **참조**: ADR-010, `archive/specs/spec-09-05-update-rewrite/`, spec-15-01 P2 (`inplace-upgrade-rewrite`)
- **연관 모듈**: `update.sh`, `install.sh`, `uninstall.sh`, `cleanup.sh`, `tests/lib/fixture.sh`, `tests/test-update-stateful.sh`

### phase-FF 예정 항목 (spec 미생성)

> 작고 가역적인 1–2 commit 항목. spec 산출물 없이 phase base 브랜치에 직접 커밋(phase-FF, → ADR-004). phase 승인이 항목 실행을 위임하므로 항목별 재승인 불필요. 착수 시 §11.3 재검증으로 크기를 재확인하고, 커질 경우 SPEC 으로 승격합니다. (draft — 진행 중 조정 가능)

| 항목 | 요점 | 예상 commit |
|---|---|:---:|
| uninstall 사용자 소유 경계 (phase-ship 때 결정) | 기본 uninstall 이 state 보존(`--purge-state`), `.gitignore` 는 지운 것의 줄만 삭제, `tests/test-uninstall-user-owned.sh` | 1 (2d46149) |

## 📌 결정 기록 (Review)

> Phase PR review 중 발생한 결정·합의·발견을 누적합니다. Spec walkthrough 의 결정 기록과 동일 패턴이며 Phase 레벨 living decision log 역할 (→ agent.md §6.3.2).
> review 핑퐁으로 success criterion / 통합 테스트 시나리오 / spec 구성이 바뀌면 본 문서 해당 섹션을 직접 갱신하고, *왜* 그렇게 결정했는지의 이유를 본 표에 추가로 남깁니다.
> PR body 동기화가 필요하면 `gh pr edit --body-file` 사용.
>
> spec 번호는 2026-12-14 리서치 spec 삽입 뒤 기준이다. 그 전에 적힌 행의 31-01·02·03 은 지금의 31-02·03·04 다.

| 이슈 | 선택지 | 결정 | 이유 |
|---|---|---|---|
| "덮어쓰기가 update" 의 의미 | A. 키트 소유만 덮어쓰기 / B. 전부 덮어쓰기(설정 손실 수용) | A (2026-12-13 사용자 확인) | B 는 `sdd config`·`/hk-extend` 가 저장하는 값을 update 마다 무효로 만들어 기능과 모순 |
| update 버그 처리 형식 | spec-x(복원 목록 보완) / phase(소유권 재설계) | phase (2026-12-13 제안 수락) | 복원 목록 보완은 다음 새 키에서 재발 — ADR-010 기각안. 기존 "spec-30-03 후 spec-x" 결정을 대체 |
| 벤치마킹 phase 와의 순서 | 이 phase 먼저 / 벤치마킹 먼저 | **이 phase 먼저** (2026-12-14 사용자) | 이미 재현된 사용자 영향 버그이고 기존 사용자의 update 마다 발생. 2026-12-13 결정 "phase-30 다음은 벤치마킹" 을 번복 |
| 설정 분리·hook 식별 동안 update 를 살릴지 | 임시 연결(uninstall `--keep-state` 가 config 보존, update 가 uninstall 전에 이전, hook 식별 spec 이 update 1a·4b 수정) / update·uninstall 은 31-04 까지 손대지 않음 | **손대지 않음** (2026-12-14 사용자 지적: "uninstall → install 구조가 버그를 만들어 update 가 꼬이는 것 아닌가") | 임시 연결은 버그의 원인인 uninstall → install 구조에 보존 장치를 또 붙이고, 31-04 에서 바로 지울 코드다. base 브랜치 모드라 중간 상태는 배포되지 않는다. 이전 경로도 install 하나로 끝난다. update 경로 보존 검증(성공 기준 5)은 31-04 에서. **예외 (2026-12-14, spec-31-03 Plan Accept)**: uninstall 의 hook 제거를 `del(.hooks)` → 키트 hook 만으로 바꿈 — 31-04 에서 지울 임시 장치가 아니라 uninstall 의 최종 동작이라 이 결정의 취지에 어긋나지 않음. 덤으로 update 경로에서도 PreToolUse 사용자 hook 이 보존됨 |
| phase 번호 | 그대로(번호 ≠ 실행 순서) / 맞바꿈 | 맞바꿈 — 이 phase 32 → 31, 벤치마킹 31 → 32 (2026-12-14 사용자 제안) | 번호를 실행 순서에 맞춤. 두 phase 모두 초안이라 고칠 참조는 현재 문서 8개뿐. 옛 번호가 남은 커밋 제목·PR #244 는 이 행과 phase 머리말로 연결 |
| update 설계의 전제 | ADR-010 초안 그대로 / 전제 재검토 후 개정 | **재검토 후 개정** (2026-12-14 사용자 요청: "가설·제약 전면 검토") | 틀린 전제 확인 — ① `.harness-kit/` 추적 가정(실제 기본은 gitignore, 0.9.0·0.13.1·spec-17-03 결정도 추적 모드 가정) ② 설정 한 종류 가정 ③ `.harness-kit/` 통째 키트 소유(예외 3개) ④ migration 은 install 뒤 ⑤ uninstall 이 이미 사용자 영역 보존(spec-09-05, 10일 뒤 #82) ⑥ update 는 릴리스를 받음(실제 `main`, 부수). 맞는 전제 — 복원 목록이 버그 원인. 미검토 — 배포 방식. 상세 ADR-010 Context |
| 설정 위치·범위 | `.harness-kit/harness.config.json` 하나 / 범위 분리 — 프로젝트 설정 추적 파일 + 개인 설정 gitignore 파일 | **범위 분리** (2026-12-14 사용자). 이름 `.claude/harness.json`·`.claude/harness.local.json` — 31-01 확정(Claude Code 문서상 충돌 없음) | 기본 모드에서 `.harness-kit/` 안 설정은 git 에 없다. Claude Code 의 `settings.json`/`settings.local.json` 관례와 같은 축. `.claude/` 아래라 루트를 건드리지 않아 ADR-010 대안 3 의 기각 이유(phase-09 충돌 방어)가 해당하지 않음 |
| 배포 모델·버전 분열 | 리서치 선행 / 기본 모드를 키트 파일 추적으로 바로 전환 / 이번 phase 범위 밖 | **리서치 선행** — spec-31-01 (2026-12-14 사용자) | plugin 이 가능하면 제자리 update 작업(31-03·31-04)의 상당 부분이 버릴 코드가 된다 — 바로 위 "지울 코드는 만들지 않는다" 와 같은 원칙. 설정 범위 분리(31-02)는 어느 길이든 필요 |
| 배포 방식 (31-01 결과) | 복사 유지 + plugin 후속 / plugin 전환으로 phase 재정의 / 복사 유지 + 키트 파일 추적 기본화 | **복사 유지 + plugin 후속** (2026-12-14 사용자) | plugin 은 조건부 Go — 시제품으로 SessionStart 주입·`bin/` PATH 는 됐으나 권한·git pre-commit 이 프로젝트에 남고 커맨드가 `/<plugin>:<name>` 이 되며 전환 비용이 큼. 실사용(혼자·머신 1대)에서 머신 간 분열은 잠재, 실제 통증은 같은 머신 update. 31-02~31-04 는 plugin 전환 때도 재사용. 추적 기본화는 대상 저장소에 키트 파일 ~65개를 채워 비채택. 재검토 계기: 여러 머신·팀 사용, update 통증 재발 |
| permissions 관리 | 설치 명단(`installedPermissions`)으로 정확히 교체 / 지금처럼 합집합 유지 / 은퇴 목록(키트가 넣었다 뺀 규칙을 키트 안에 두고 install 이 지움) | **은퇴 목록** (2026-12-14, spec-31-03 Plan Accept) | 합집합이면 키트가 뺀 권한이 남음 — 재현: 0.6.3 설치 update 후 #96·spec-25-04 가 뺀 deny 4개 잔존. 설치 명단은 기존 설치에 명단이 없어 은퇴 목록이 어차피 필요하고 코드가 두 배. 누락은 git 이력 대조 테스트가 잡음. 대가: 사용자가 같은 규칙을 일부러 둔 경우도 지움(install 이 출력) |
| spec-15-01 의 "확정 전 별 research spec 필요" | research spec 추가 / 생략 | ~~생략 (잠정)~~ → **추가** (2026-12-14 번복) | 처음엔 2026-12-13 재현 2건 + 코드 분석으로 충분하다고 봤으나, 전제 재검토에서 코드 분석이 대상 프로젝트의 기본 모드를 놓쳤음이 드러남 → spec-31-01 |
| 키트 디렉토리 교체 방식 | 통째 교체(비우고 다시 복사) / 이전 명단과 비교해 지우기 | **통째 교체** (2026-12-15, spec-31-04 Plan Accept) | 가장 단순·확실하고 ADR-010 이 이미 키트 소유로 정한 영역. 명단 비교는 디렉토리마다 명단이 필요하고 명단 없는 기존 설치엔 어차피 통째 교체가 필요. 대가: 사용자가 그 디렉토리에 둔 파일은 지워짐(예전 update 도 uninstall 로 같음, README 명시). 커맨드는 `installedCommands` 명단 기준 |
| 설정에서 파생되는 블록(serena) | install 이 설정에서 다시 만듦 / fragment 와 분리된 별도 파일 | **다시 만듦** (2026-12-15, spec-31-04 Plan Accept) | 별도 파일은 키트 fragment 에 그 파일을 부르는 `@import` 가 있어야 해 확장을 안 켠 프로젝트에서 없는 파일을 가리키고, 기기 설정이라 gitignore 위치도 따로 필요. 다시 만들면 fragment = 키트 원본 + 설정 파생 블록이라 update 결과가 설정만으로 정해짐. 블록 문구는 `lib/extend.sh` 한 곳 |
| 상시 fragment 를 `.claude/rules/` 로 (31-01 이 찾은 선택지) | 옮김 / 안 옮김 | **안 옮김** (2026-12-15, spec-31-04 Plan Accept) | `CLAUDE.md` 의 키트 몫은 마커 안 `@import` 한 줄이고 교체는 이미 멱등·테스트 고정이라 이득이 작음. 옮기면 기본 모드에서 추적되는 키트 파일이 늘어 버전 분열 면적이 커지고 기존 설치 전부의 블록 이전이 필요. plugin 으로 가면 SessionStart 주입이 대신함. 재검토 계기: plugin 전환 |
| update 의 migration 순서 | install 뒤(예전) / install 전 | **install 전** (2026-12-15, spec-31-04 Plan Accept) | 데이터를 옮기는 migration 은 옛 파일이 남아 있을 때 돌아야 함(ADR-010 "데이터 이전 시점"). 지금 있는 0.4.0 은 파일 삭제뿐이라 순서 무관. 계약은 `cleanup.sh` 머리 주석 |
| 자기 저장소 동기화 | 릴리스 때 `./update.sh --yes .` + task 중 `cp` 유지 / 매 task install 재실행 | **릴리스 때만 update** (2026-12-15, spec-31-04 Plan Accept) | update 가 제자리라 이 저장소에 돌려도 두 번째부터 변경 0(확인 — 첫 실행은 손으로 관리하던 `installed.json` 의 낡은 커맨드 명단을 실제로 맞춤). task 중엔 바꾼 파일만 `cp` 가 빠르고 원본↔사본 drift 검사가 누락을 잡음. Icebox "self re-sync" 흡수 |
| uninstall 의 state (시나리오 2 부분 실패) | 기본값을 보존으로(`--purge-state` 로 삭제) / 시나리오 문구만 고침 | **기본 보존** (2026-12-15 phase-ship, 사용자) | ADR-010 이 state 를 사용자 소유로 정했고 시나리오 2 도 그렇게 적었음. 기본 uninstall 이 지우던 것은 spec-09-05 가 update 용으로 `--keep-state` 를 붙여 쓰던 시절의 잔재. phase-FF 로 처리, `--keep-state` 는 하위 호환 |
| uninstall 뒤 `.gitignore` 에 남는 키트 줄 | 남기는 것을 의도로 / 파일이 없을 때만 줄 제거 / Icebox 유지 | **남기는 것을 의도로** (2026-12-15 phase-ship, 사용자) | 그 줄들은 uninstall 뒤에도 남는 사용자 파일(개인 설정·state·토큰)을 지킴. 규칙을 "지운 것의 줄만 지운다" 로 정리 — 위 행으로 state 를 남기게 되며 `.claude/state/` 줄도 남겨야 했음(안 그러면 state 가 추적 안 된 파일로 보임) |
| nextmarket-api 실사용 확인 (위험 요소 "외부 검증 경로 없음") | Phase Done 조건에 추가 / 릴리스 전에 확인 / 확인 안 함 | **릴리스 전에 확인** (2026-12-15 phase-ship, 사용자) | phase 는 자동 테스트·실제 v0.22.0 scratch 검증으로 main 에 머지. 실사용 프로젝트 update 는 릴리스 절차의 조건부 항목으로(`docs/release-strategy.md` 절차 2) |

## 🧪 통합 테스트 시나리오 (간결)

### 시나리오 1: 사용자 설정이 있는 기존 설치의 update
- **Given**: 0.22.0 으로 설치하고 uxMode=text, precheck 1개, models 지정, serena extend, 사용자 Stop·PreToolUse hook 추가, 키트 Stop hook 명령을 임의로 변경
- **When**: 새 키트로 update
- **Then**: 사용자 설정·사용자 hook·serena 블록이 그대로, 키트 Stop hook 은 새 값, 키트에서 뺀 커맨드는 제거, 프로젝트 설정은 추적 설정 파일·개인 설정은 로컬 설정 파일에, `installed.json` 에는 설치 메타만
- **연관 SPEC**: spec-31-02, 31-03, 31-04

### 시나리오 2: 멱등성과 uninstall
- **Given**: 시나리오 1 직후
- **When**: update 를 한 번 더 실행한 뒤 uninstall
- **Then**: 두 번째 update 는 변경 0. uninstall 은 키트 소유만 제거하고 사용자 hook·사용자 설정·state·작업 산출물은 남김
- **연관 SPEC**: spec-31-03, 31-04

### 시나리오 3: 새 clone (팀원·다른 머신)
- **Given**: 설치 후 prefix·precheck 를 정하고 개인 설정(uxMode=text)도 바꾼 뒤 커밋
- **When**: 다른 디렉토리에 clone 하고 install 실행 (31-01 결정: 복사 유지)
- **Then**: 프로젝트 설정은 같고 개인 설정은 기본값, install 뒤 `settings.json` 의 hook 이 없는 파일을 가리키지 않음. 키트 버전이 커밋한 쪽과 같은지는 범위 밖(plugin 후속)
- **연관 SPEC**: spec-31-02

### 통합 테스트 실행
```bash
bash tests/test-update-stateful.sh
bash tests/run.sh
```

## 🔗 의존성

- **선행 phase**: 없음 (벤치마킹 phase-32 와 독립, 순서상 먼저)
- **외부 시스템**: 없음 (Claude Code plugin 은 31-01 조사 후 후속으로)
- **연관 ADR**:
  - `docs/decisions/ADR-010-update-by-ownership-overwrite.md`

## 📝 위험 요소 및 완화

| 위험 | 영향 | 완화책 |
|---|---|---|
| ~~리서치가 plugin Go 를 냄~~ | ~~31-03·31-04 와 phase 제목·성공 기준 3·4 가 크게 바뀜~~ | 해소 (2026-12-14) — 조건부 Go 였으나 복사 유지로 결정, spec 목록 원안 유지 |
| 설정 파일을 `.claude/` 로 옮김 | Claude Code 가 쓰는 이름과 충돌하거나 향후 예약될 수 있음 | 31-01 에서 문서로 확인 — 현재 충돌 없음. 향후 예약 위험은 남음(낮음) |
| 로컬 설정 파일이 커밋됨 | 개인 설정이 팀에 퍼짐 | Claude Code 는 자기가 만든 `settings.local.json` 만 자동 gitignore — `.claude/harness.local.json` gitignore 줄은 키트가 추가(31-02) |
| 기존 설치 이전 순서 오류 | `installed.json` 이 먼저 덮이면 사용자 설정 영구 손실 | 이전을 덮어쓰기 *전* 단계로 고정, 0.22.0 fixture 로 테스트 (성공 기준 5) |
| 외부 검증 경로 없음 (threads F8) | 기존 사용자 전체에 영향하는 변경을 실사용 프로젝트에서 못 봄 | **결정 (2026-12-15 phase-ship)**: Phase Done 조건이 아니라 릴리스 전에 확인 — `docs/release-strategy.md` 절차 2. 원 기록: 릴리스 전 nextmarket-api 수동 update 확인을 Phase Done 조건에 추가할지 phase-ship 전에 결정 (31-01 에서 다루지 않음 — Q4 로 nextmarket-api 가 기본 gitignore 모드 사용자임은 확인돼, 대표 시나리오로 쓸 수 있음) |
| 거버넌스 단어 예산 (hard 까지 98w) | agent.md uxMode 안내 수정이 상한 초과 | 문구 길이 유지, 초과 시 sdd 위임 안내로 축약 |
| 키트 파일 손 수정 손실 | 사용자가 거버넌스·hook 을 직접 고쳤다면 update 때 잃음 | 지금도 같음. README·update 출력에 규칙 명시 |

## 🏁 Phase Done 조건

- [x] 모든 SPEC 이 merge (spec 4/4 → phase 브랜치. `phase-31-update-by-overwrite` → main 은 Phase PR)
- [x] 통합 테스트 전 시나리오 PASS (시나리오 2 는 phase-FF 후 PASS)
- [x] 성공 기준 정량 측정 결과 (본 문서 하단 "검증 결과" 섹션에 기록)
- [x] 사용자 최종 승인 (2026-12-15 phase-ship Go)

## 📊 검증 결과 (phase 완료 시 작성)

측정일 2026-12-15, 브랜치 `phase-31-update-by-overwrite` (spec 4개 머지 + phase-FF 1개).

### 성공 기준

| # | 기준 | 결과 | 증거 |
|---|---|---|---|
| 1 | 배포 모델 Go/No-Go, ADR-010 개정·Accepted | ✅ | spec-31-01 — plugin 조건부 Go(시제품: SessionStart 주입·`bin/` PATH 됨, 권한·git pre-commit 은 프로젝트 쪽에 남음) → 복사 유지 + plugin 후속. ADR-010 `status: accepted`(31-02) |
| 2 | 새 clone — 프로젝트 설정 적용, 개인 설정은 git 밖 | ✅ | 아래 시나리오 3 (phase-ship 때 scratch 실행) |
| 3 | update 경로 백업·복원 단계 0개 | ✅ | `update.sh` 에 uninstall·백업·복원 코드 없음(grep 0). `test-update-inplace.sh` 케이스 10 — 백업 디렉토리 0, state 바이트 동일 |
| 4 | 회귀 6 케이스 | ✅ | `test-update-inplace.sh` 케이스 1(키트 Stop 전달)·2(사용자 hook)·3(설정)·5(뺀 커맨드·낡은 파일)·6(serena)·7(update 2회 변경 0) |
| 5 | 0.22.0 → 설정 손실 0, 범위별 파일 | ✅ | 케이스 4 + spec-31-04 수동 검증 1(`git archive v0.22.0` 실제 설치 → update: uxMode·extensions 는 `.claude/harness.local.json`, precheck·models 는 `.claude/harness.json`, `installed.json` 은 메타 4키) |
| 6 | Icebox 2건 + in-place(P2) 종료, wiki 반복·미결 1·2·3 처분 | ✅ | `backlog/queue.md` 두 항목 ✓ 해소, `docs/wiki/components/install-update.md` 반복·미결 1·2·3 해소, threads "update 가 사용자 영역을 덮어쓴다" 해소 |
| 7 | 전체 테스트 회귀 0, 자기 동기화 후 원본↔사본 일치 | ✅ | phase-FF 후 base 브랜치 `tests/run.sh` PASS 93 / FAIL 0. 이 저장소 `./install.sh --yes .` 두 번째 실행 변경 0, `sdd doctor` 원본↔사본 일치 |

### 통합 테스트 시나리오

- **시나리오 1 (기존 설치 update)**: ✅ spec-31-04 수동 검증 1 — v0.22.0 실제 설치에 uxMode text·precheck·models·serena·사용자 Stop/PreToolUse hook·키트 Stop 명령 변경을 넣고 새 키트로 update. 설정이 범위별 두 파일로 옮겨지고, serena 블록·사용자 hook·state 가 남고, 키트 Stop 은 새 값. `tests/test-update-stateful.sh`·`test-update-inplace.sh` PASS.
- **시나리오 2 (멱등성 + uninstall)**: ✅ (phase-FF 후) — 두 번째 update `diff -rq` 차이 0. uninstall 은 처음엔 state 를 지워 부분 실패였고, phase-ship 결정으로 기본 보존으로 고침(위 결정 기록). 이제 사용자 hook·설정 두 파일·state·`CLAUDE.md` 사용자 내용과 그 파일들을 지키는 `.gitignore` 줄이 남는다 — `tests/test-uninstall-user-owned.sh` 20/20.
- **시나리오 3 (새 clone)**: ✅ scratch — A 에 `--prefix=hk-` 설치, precheck·models·uxMode text 설정 후 커밋 → bare 로 clone 한 B 에 install. `.claude/harness.json` A/B 동일, B 에 `.claude/harness.local.json` 없음(uxMode interactive 기본값), `hk-backlog` 사용, `settings.json` hook 이 가리키는 파일 14개 모두 존재. 단 B 의 추적 파일 `.claude/settings.json` 에 권한 정렬 diff 가 한 번 생김(내용 동일 — 아래 이월).

### phase 중 발견 · 이월

- install `--dry-run` 이 31-02 부터 UTF-8 로캘에서 항상 실패(변수 바로 뒤 `·`) → spec-31-04 에서 수정·테스트 추가
- 재설치 때 `CLAUDE.md`·`settings.json` 권한이 600 이 됨(`mktemp`+`mv`) → 31-03·31-04 에서 내용만 덮어쓰기로
- 이 저장소의 `installed.json` 커맨드 명단이 손 관리로 낡아 있었음 → 자기 동기화, 릴리스 절차를 `./update.sh --yes .` 로
- 첫 install 뒤 재설치 때 `settings.json` 권한 순서·서식이 한 번 바뀜(main 에도 있던 동작) → `backlog/queue.md` Icebox
- `check-scope` hook 이 Proposed Changes 제목 하나의 두 번째 경로를 못 읽음 → spec 쪽 제목 분리로 회피(hook 미수정, 경고 모드)
- 실사용 프로젝트(nextmarket-api) update 확인 → 릴리스 전 (`docs/release-strategy.md` 절차 2)
- Claude Code plugin 배포 → 후속 phase 후보 (spec-31-01 결과)
