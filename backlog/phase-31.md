# phase-31: update = 키트 소유 영역 덮어쓰기 (복원 없는 update)

> 본 phase 의 모든 SPEC 을 한 파일에 요점/방향성으로 나열합니다.
> *구체적* 작업 내용은 `specs/spec-31-{seq}-{slug}/spec.md` 에서 다룹니다.
>
> 본 문서는 "이번 phase 에서 무엇을 어디까지 할 것인가" 를 한 번에 보기 위한 *업무 지도* 입니다.
>
> **번호 교환 (2026-12-14)**: 이 phase 는 2026-12-13 작성 때 `phase-32` 였고 벤치마킹이 `phase-31` 이었다. 벤치마킹보다 먼저 하기로 하면서 번호를 실행 순서에 맞춰 맞바꿨다. 그날 커밋 제목과 PR #244 에는 옛 번호가 남아 있다.

## 📋 메타

| 항목 | 값 |
|---|---|
| **Phase ID** | `phase-31` |
| **상태** | In Progress |
| **시작일** | 2026-12-14 |
| **목표 종료일** | - |
| **소유자** | changsik |
| **Base Branch** | `phase-31-update-by-overwrite` |

## 🎯 배경 및 목표

### 현재 상황

update 는 `uninstall --keep-state` → install → 복원이다(spec-09-05). install 이 사용자 값이 섞인 파일까지 덮어쓰고 update 가 복원 목록으로 일부를 되살리므로, 목록에 없는 값은 조용히 사라진다. 2026-12-13 에 두 건을 재현했다 — 사용자 설정(`uxMode`·`precheck`) 초기화, 키트의 Stop·Notification hook 변경이 복원 단계 때문에 되돌아감. 코드상 `directorMode`·`extensions`·`models`, PreToolUse 안의 사용자 hook, serena 의 fragment 블록도 같은 경로로 사라진다. 상세 → `docs/wiki/components/install-update.md`, `state-config.md`.

해결 방향은 [ADR-010](../docs/decisions/ADR-010-update-by-ownership-overwrite.md)(proposed): 파일마다 소유자를 정해 **키트 소유는 통째 덮어쓰기, 사용자 소유는 쓰지 않기, 섞인 파일은 키트 몫만 표식으로 교체**. 복원 단계가 사라지고 update 는 install 재실행과 같아진다.

### 목표 (Goal)

update 경로에서 백업·복원 단계를 없애고, 사용자 설정·사용자 hook 이 어떤 버전 간 update 에서도 보존되며, 키트 변경은 빠짐없이 전달되는 상태.

### 성공 기준 (Success Criteria) — 정량 우선
1. `update.sh` 에 백업·복원 단계 0개 (사용자 hook 백업/복원, state 백업/복원, prefix 재전달, uninstall 호출 제거).
2. 기존 설치 상태 회귀 테스트(`tests/lib/fixture.sh`) 6 케이스 PASS — ① 키트 Stop hook 변경 전달 ② 사용자 hook(Stop·PreToolUse) 보존 ③ uxMode·precheck·models 보존 ④ 키트에서 뺀 커맨드 제거 ⑤ serena 블록 재생성 ⑥ update 2회 연속 결과 동일.
3. 0.22.0 설치(사용자 설정 있음) → update 이전 fixture 에서 설정 손실 0.
4. Icebox 2건(update 되돌림·설정 초기화) + in-place 리팩토링(P2) 종료, wiki install-update 반복·미결 1·2·3 처분 기록.
5. 전체 테스트 회귀 0, 이 저장소 자기 update 후 `sdd doctor` 원본↔사본 일치.

## 🧩 작업 단위 (SPEC + phase-FF)

> 본 절은 phase 의 *작업 지도* 입니다. phase 설계 시 각 작업을 크기에 맞게 미리 배치합니다 — 실질적/불확실 → **SPEC**(아래 표), 작고 가역적인 1–2 commit → **phase-FF**(맨 아래 목록, spec 산출물 없음, → ADR-004).
> SPEC 은 *요점 + 방향성 + 참조* 까지만 적습니다. 자세한 spec/task 는 `specs/spec-{N}-{seq}-{slug}/` 에서 작성합니다.
> sdd 가 `<!-- sdd:specs:start --> ~ <!-- sdd:specs:end -->` 사이를 자동 갱신하므로 마커는 그대로 두세요.

<!-- sdd:specs:start -->
| ID | 슬러그 | 우선순위 | 상태 | 디렉토리 |
|---|---|:---:|---|---|
<!-- sdd:specs:end -->

> 상태 허용값: `Backlog` / `In Progress` / `Merged`
> sdd가 ship 시 자동으로 `Merged`로 갱신합니다. `In Progress`는 active spec에 자동 마킹됩니다.

### spec-31-01 — 소유권 경계와 설정 분리

- **요점**: 사용자 설정(uxMode·directorMode·precheck·extensions)을 `installed.json` → `harness.config.json` 으로 옮기고, `harness.config.json`·state 를 사용자 소유(없을 때만 생성)로 바꾼다. ADR-010 Accepted.
- **방향성**:
  - 설정 기본값은 코드에, 파일엔 사용자가 바꾼 값만 (`models` 선례).
  - 설정을 읽는 곳이 파일을 직접 jq 하지 않고 sdd 를 거치게 해 파일 위치를 구현 세부로 만든다(검토).
  - state 의 kitVersion·installedAt 사본 제거.
  - 기존 설치 이전: `installed.json` 이 덮이기 *전에* 사용자 키를 옮기는 migration (순서가 핵심).
  - 소유권 표를 ADR-010 과 wiki install-update 에 현재판으로 (phase-15 성공 기준 3 의 미작성 정책 문서를 대신).
- **참조**: ADR-010, `archive/specs/spec-15-01-upgrade-danger-audit/spec.md` §5 (4분류), wiki state-config 반복·미결 1
- **연관 모듈**: `install.sh` 절 17, `sources/bin/sdd` (config), `sources/bin/lib/extend.sh`, `sources/hooks/post-commit-verify.sh`, `sources/commands/hk-ship.md`·`hk-extend.md`, `sources/governance/agent.md` (uxMode 안내, 단어 예산 주의), `sources/migrations/`

### spec-31-02 — settings.json 키트 항목을 명령 경로로 식별

- **요점**: install 머지·uninstall·update 가 키트 hook 을 이벤트 이름이 아니라 명령 경로(`.harness-kit/hooks/`)로 식별하는 공통 함수를 쓴다.
- **방향성**:
  - 키트 항목만 교체, 다른 항목은 어느 이벤트에 있든 보존 → Stop·Notification 되돌림과 "같은 이벤트 안 사용자 hook 소실"(audit Pattern B)을 함께 해결.
  - uninstall 의 `del(.hooks)` → 키트 항목만 제거.
  - 옛 설치 경로의 키트 항목도 식별(legacy 경로 패턴).
  - permissions 를 설치 명단으로 관리할지 착수 시 결정 (아래 결정 기록).
- **참조**: ADR-010, wiki install-update 기술 부채, `archive/specs/spec-15-06-user-hook-preserve/`
- **연관 모듈**: `install.sh` 절 13, `uninstall.sh`, `update.sh` 1a·4b, `sources/claude-fragments/settings.json.fragment`

### spec-31-03 — update = install 재실행 (in-place)

- **요점**: update 에서 uninstall 단계와 백업·복원 블록을 지우고, 이전 설치 명단 기준으로 낡은 키트 파일을 제거한 뒤 덮어쓴다.
- **방향성**:
  - 키트 디렉토리(agent·hooks·bin)는 통째 교체, 커맨드는 `installedCommands` 명단 기준.
  - serena 등 파생 블록은 덮어쓴 뒤 `extensions` 설정에서 재생성 (ADR-010 예외 1개).
  - uninstall 은 사용자 설정을 기본 보존.
  - 회귀 테스트 6 케이스(성공 기준 2)를 기존 설치 상태 fixture 로 고정.
  - README "사용자 보존" 절, wiki install-update 갱신.
- **참조**: ADR-010, `archive/specs/spec-09-05-update-rewrite/`, spec-15-01 P2 (`inplace-upgrade-rewrite`)
- **연관 모듈**: `update.sh`, `install.sh`, `uninstall.sh`, `cleanup.sh`, `tests/lib/fixture.sh`, `tests/test-update-stateful.sh`

### phase-FF 예정 항목 (spec 미생성)

> 작고 가역적인 1–2 commit 항목. spec 산출물 없이 phase base 브랜치에 직접 커밋(phase-FF, → ADR-004). phase 승인이 항목 실행을 위임하므로 항목별 재승인 불필요. 착수 시 §11.3 재검증으로 크기를 재확인하고, 커질 경우 SPEC 으로 승격합니다. (draft — 진행 중 조정 가능)

| 항목 | 요점 | 예상 commit |
|---|---|:---:|
| (없음 — 착수 시 재검토) | | |

## 📌 결정 기록 (Review)

> Phase PR review 중 발생한 결정·합의·발견을 누적합니다. Spec walkthrough 의 결정 기록과 동일 패턴이며 Phase 레벨 living decision log 역할 (→ agent.md §6.3.2).
> review 핑퐁으로 success criterion / 통합 테스트 시나리오 / spec 구성이 바뀌면 본 문서 해당 섹션을 직접 갱신하고, *왜* 그렇게 결정했는지의 이유를 본 표에 추가로 남깁니다.
> PR body 동기화가 필요하면 `gh pr edit --body-file` 사용.

| 이슈 | 선택지 | 결정 | 이유 |
|---|---|---|---|
| "덮어쓰기가 update" 의 의미 | A. 키트 소유만 덮어쓰기 / B. 전부 덮어쓰기(설정 손실 수용) | A (2026-12-13 사용자 확인) | B 는 `sdd config`·`/hk-extend` 가 저장하는 값을 update 마다 무효로 만들어 기능과 모순 |
| update 버그 처리 형식 | spec-x(복원 목록 보완) / phase(소유권 재설계) | phase (2026-12-13 제안 수락) | 복원 목록 보완은 다음 새 키에서 재발 — ADR-010 기각안. 기존 "spec-30-03 후 spec-x" 결정을 대체 |
| 벤치마킹 phase 와의 순서 | 이 phase 먼저 / 벤치마킹 먼저 | **이 phase 먼저** (2026-12-14 사용자) | 이미 재현된 사용자 영향 버그이고 기존 사용자의 update 마다 발생. 2026-12-13 결정 "phase-30 다음은 벤치마킹" 을 번복 |
| phase 번호 | 그대로(번호 ≠ 실행 순서) / 맞바꿈 | 맞바꿈 — 이 phase 32 → 31, 벤치마킹 31 → 32 (2026-12-14 사용자 제안) | 번호를 실행 순서에 맞춤. 두 phase 모두 초안이라 고칠 참조는 현재 문서 8개뿐. 옛 번호가 남은 커밋 제목·PR #244 는 이 행과 phase 머리말로 연결 |
| permissions 관리 | 설치 명단(`installedPermissions`)으로 정확히 교체 / 지금처럼 합집합 유지 | **미정** (spec-31-02 착수 시) | 합집합이면 키트가 뺀 권한이 사용자 파일에 남음 |
| spec-15-01 의 "확정 전 별 research spec 필요" | research spec 추가 / 생략 | 생략 (잠정) | 2026-12-13 재현 2건 + 코드 분석(ADR-010 Context)이 research 역할. spec-31-01 착수 시 install 산출물 전수 표로 재확인 |

## 🧪 통합 테스트 시나리오 (간결)

### 시나리오 1: 사용자 설정이 있는 기존 설치의 update
- **Given**: 0.22.0 으로 설치하고 uxMode=text, precheck 1개, models 지정, serena extend, 사용자 Stop·PreToolUse hook 추가, 키트 Stop hook 명령을 임의로 변경
- **When**: 새 키트로 `update.sh --yes`
- **Then**: 사용자 설정·사용자 hook·serena 블록이 그대로, 키트 Stop hook 은 새 값, 키트에서 뺀 커맨드는 제거, 설정은 `harness.config.json` 에 있고 `installed.json` 에는 설치 메타만
- **연관 SPEC**: spec-31-01, 31-02, 31-03

### 시나리오 2: 멱등성과 uninstall
- **Given**: 시나리오 1 직후
- **When**: update 를 한 번 더 실행한 뒤 uninstall
- **Then**: 두 번째 update 는 변경 0. uninstall 은 키트 소유만 제거하고 사용자 hook·`harness.config.json`·state·작업 산출물은 남김
- **연관 SPEC**: spec-31-02, 31-03

### 통합 테스트 실행
```bash
bash tests/test-update-stateful.sh
bash tests/run.sh
```

## 🔗 의존성

- **선행 phase**: 없음 (벤치마킹 phase-32 와 독립, 순서상 먼저)
- **외부 시스템**: 없음
- **연관 ADR**:
  - `docs/decisions/ADR-010-update-by-ownership-overwrite.md`

## 📝 위험 요소 및 완화

| 위험 | 영향 | 완화책 |
|---|---|---|
| 기존 설치 이전 순서 오류 | `installed.json` 이 먼저 덮이면 사용자 설정 영구 손실 | migration 을 덮어쓰기 *전* 단계로 고정, 0.22.0 fixture 로 테스트 (성공 기준 3) |
| 외부 검증 경로 없음 (threads F8) | 기존 사용자 전체에 영향하는 변경을 실사용 프로젝트에서 못 봄 | 릴리스 전 nextmarket-api 수동 update 확인을 Phase Done 조건에 추가할지 착수 시 결정 |
| 거버넌스 단어 예산 (hard 까지 98w) | agent.md uxMode 안내 수정이 상한 초과 | 문구 길이 유지, 초과 시 sdd 위임 안내로 축약 |
| 키트 파일 손 수정 손실 | 사용자가 거버넌스·hook 을 직접 고쳤다면 update 때 잃음 | 지금도 같음. README·update 출력에 규칙 명시 |

## 🏁 Phase Done 조건

- [ ] 모든 SPEC 이 merge (base branch 모드: `phase-31-update-by-overwrite` → main)
- [ ] 통합 테스트 전 시나리오 PASS
- [ ] 성공 기준 정량 측정 결과 (본 문서 하단 "검증 결과" 섹션에 기록)
- [ ] 사용자 최종 승인

## 📊 검증 결과 (phase 완료 시 작성)
