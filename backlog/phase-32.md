# phase-32: 외부 하네스 벤치마킹 도입

> 본 phase 의 모든 SPEC 을 한 파일에 요점/방향성으로 나열합니다.
> *구체적* 작업 내용은 `specs/spec-32-{seq}-{slug}/spec.md` 에서 다룹니다.
>
> 본 문서는 "이번 phase 에서 무엇을 어디까지 할 것인가" 를 한 번에 보기 위한 *업무 지도* 입니다.
>
> **활성화 (2026-12-15)**: phase-31 완료·0.23.0 릴리스 후 착수. 초안은 2026-12-13 작성이라 착수 때 전제를 다시 확인했고, 바뀐 점은 "결정 기록" 의 `착수 재검토` 행에 있다.
>
> **번호 교환 (2026-12-14)**: 이 phase 는 2026-12-13 작성 때 `phase-31` 이었다(커밋 `f658806` 제목). update 재설계를 먼저 하기로 하면서 번호를 실행 순서에 맞춰 맞바꿨다.

## 📋 메타

| 항목 | 값 |
|---|---|
| **Phase ID** | `phase-32` |
| **상태** | In Progress |
| **시작일** | 2026-12-15 |
| **목표 종료일** | - |
| **소유자** | changsik |
| **Base Branch** | `phase-32-benchmark-adoption` |

## 🎯 배경 및 목표

### 현재 상황

2026-12-12 에 이름과 `hk-` 접두가 같은 외부 프로젝트 [deepklarity/harness-kit](https://github.com/deepklarity/harness-kit)(MIT, 2026-03 시작, 분석 시점 commit `2501141`)을 분석했다. 해결하려는 문제가 다르다. 저쪽은 "에이전트가 **이 코드베이스를 모른다**"(지식: CLAUDE.md 목차, flow별 breadcrumb, inspect 스크립트)이고, 우리는 "에이전트가 **규율 없이 일한다**"(거버넌스: phase/spec, Plan Accept, hook)이다. 그래서 경쟁보다 보완 관계이고, 우리에게 없는 것이 두 가지 드러났다.

1. **버그 진단 절차가 없다.** `docs/rca/` 와 RCA 템플릿(`sources/templates/rca.md`)은 *사후 기록* 형식일 뿐이고, 재현 → 원인 특정 → 수정으로 가는 *절차*는 없다. 저쪽 `/hk-rca` 는 이를 7단계로 강제한다.
2. **거버넌스의 효과를 측정할 수단이 없다.** 저쪽 `harnesskit prove` 는 같은 시나리오를 설치 전 커밋과 HEAD 의 worktree 에서 각각 실행하고, proof 명령 exit code·비용·블라인드 판정으로 비교한다. 우리는 "SDD 를 적용하면 결과가 나아진다" 를 주장만 하고 증명하지 않는다.

### 목표 (Goal)

외부 하네스에서 검증된 장치 중 우리 원칙(bash, 컨텍스트 비용 0 우선, No Over-engineering)에 맞는 것만 골라, 한국어·우리 규약으로 재작성해 도입한다.

### 성공 기준 (Success Criteria) — 정량 우선
1. `/hk-rca` 가 install/update 로 대상 프로젝트에 설치되고, 단계별 출력 블록 형식이 테스트로 고정된다.
2. 도그푸딩: 본 저장소의 실제 버그 1건 이상을 `/hk-rca` 절차로 처리하고 walkthrough 에 단계별 결과를 기록한다. 대상: phase-29 에서 `test-sdd-status-cross-check` 가 600초 넘게 멈춘 건 — 원인이 "원격 fetch 대기로 추정, 미확인" 으로 남아 있고, 그 fixture 에는 원격이 없어 추정이 틀렸을 수 있다. 재현되지 않으면 "루프를 만들지 못함" 을 절차대로 보고하는 것도 유효한 결과이며, 이때는 다른 버그 1건을 더 처리한다.
3. 경량 prove: 리서치 spec 이 go/no-go 를 내린다. Go 면 시나리오 1개 이상을 전/후 비교 실행한 결과를 기록하고, No-Go 면 근거를 기록한다 (어느 쪽이든 결정 기록이 있으면 충족).
4. 전체 테스트 회귀 0.

## 🧩 작업 단위 (SPEC + phase-FF)

> 실질적/불확실 → **SPEC**, 작고 가역적인 1–2 commit → **phase-FF** (→ ADR-004).

<!-- sdd:specs:start -->
| ID | 슬러그 | 우선순위 | 상태 | 디렉토리 |
|---|---|:---:|---|---|
<!-- sdd:specs:end -->

> 상태 허용값: `Backlog` / `In Progress` / `Merged`

### spec-32-01 — `/hk-rca` 근본 원인 분석 커맨드

- **요점**: 버그를 재현 → 위치 특정 → 가설(3~5개, 순위) → 실패 테스트 → 최소 수정 → 실환경 검증 → 기록 의 7단계로 처리하는 슬래시 커맨드. 각 단계의 출력 블록을 채팅에 남긴 뒤 다음 단계로 간다.
- **방향성**:
  - 저쪽 절차를 한국어로 재작성. 특히 가져올 것: 재현되지 않는 버그는 **pass/fail 루프부터 만든다**(실패 테스트 → 진단 스크립트 → CLI 스냅샷 diff → … → `git bisect run`), 루프를 빠르고·날카롭고·결정적으로 조인다, 디버그 로그에 고유 접두(`[DEBUG-xxxx]`)를 붙여 정리를 grep 한 번으로, 가설이 두 번 틀리면 한 발 물러선다.
  - 우리 체계에 연결: 4단계 실패 테스트 → 기존 test-trust(`check-test-trust`)·`check-test-passed` 와 맞물림. 7단계 기록 → 재발 방지 가치가 있으면 기존 `docs/rca/RCA-NNN` (rca 템플릿)으로 승격. 고위험 수정이면 `/hk-refute` 권유. 작업 크기는 기존 규약(FF / spec-x `fix` / spec)을 따른다.
  - 대상 프로젝트 경로를 하드코딩하지 않는다. "검증 명령(CLAUDE.md 에 적힌 것)" 처럼 이름으로 지칭한다 (저쪽 kit 스킬의 규칙과 같음).
  - **Plan Accept 와의 충돌 (착수 재검토)**: 저쪽은 진단에서 수정까지 승인 없이 이어진다. 우리는 3단계(가설)와 4단계(실패 테스트) 사이에 **멈춤 지점**을 두고, 진단 결과를 보고한 뒤 수정 방식(FF / spec-x `fix` / 활성 spec·phase-FF)을 사용자가 고르게 한다. 1~3단계는 production 코드를 고치지 않는다.
  - **기존 규약과의 충돌 (착수 재검토)**: `agent.md` §10 이 "RCA 는 전용 커맨드가 필요 없다" 고 적는다. §10 은 *반복된 실패의 기록*, `/hk-rca` 는 *한 버그의 진단 절차* 로 구분하고 그 문장을 고친다(단어 수 증가 없이).
  - `hitl-loop.template.sh`(사람이 클릭해야 하는 재현용)는 파일로 넣지 않는다. 설치 위치가 새로 필요하고 쓰임이 드물다. 필요할 때 임시 스크립트를 만들라고 한 줄로 안내한다. (제안 — spec-32-01 Plan Accept 로 확정)
  - "데이터 / API / 소비자" 3층은 웹 앱 전제라 "입력이 들어와 결과가 나오기까지의 경계를 앞에서부터 확인하고, 처음 어긋나는 곳에서 멈춘다" 로 일반화하고 NestJS·CLI 예를 하나씩 든다. (제안 — 같음)
  - 번역이 아니라 우리 문장으로 다시 쓴다. 차용 출처는 커맨드 본문과 README 에 적는다(phase-FF `attribution` 흡수).
- **참조**: 저쪽 `harness-kit/kit/skills/debugging/hk-rca/SKILL.md`, `docs/patterns/close-the-loop-before-claiming.md` · 우리 `sources/templates/rca.md`, `docs/rca/RCA-001-*`, `sources/commands/hk-refute.md`
- **연관 모듈**: `sources/commands/`, `sources/governance/agent.md` §10, `tests/`, `README.md`·`docs/wiki/components/governance-commands.md`(커맨드 표·개수). `install.sh`/`update.sh` 는 디렉토리 단위로 복사하므로 수정하지 않는다

### spec-32-02 — 경량 prove 리서치 (전/후 효과 측정)

- **요점**: harness-kit 적용 전/후로 같은 과제를 실행해 결과를 비교하는 장치가 우리 키트에 가능한지·가치 있는지 조사하고 go/no-go 와 설계를 낸다. 구현은 Go 일 때 후속 spec.
- **방향성**:
  - 저쪽 구조: 시나리오 파일(`question` / `outcome` / `feature` 종류, proof 명령, 숨김 테스트), worktree 두 개(baseline 커밋 / HEAD), headless 실행, 비용 상한(기본 USD 10), 블라인드 judge packet. Node CLI(`src/prove.ts`, 수천 줄).
  - 우리 쪽 질문: (1) "전" 의 정의 — 설치 전 커밋인가, `.harness-kit/`·hook 을 끈 worktree 인가 (2) 판정 — proof 명령 exit 0 (결정론)만으로 충분한가, LLM judge 는 선택인가 (3) bash 3.2 + `claude -p` 로 구현 가능한가 (4) 거버넌스의 효과는 *한 번 실행*보다 *여러 spec 에 걸친 누적*(재작업·회귀·사고 수)에서 나타나는데, 단발 시나리오가 이를 잴 수 있는가 (5) 비용·실행 시간.
  - 원칙: 상시 비용 0 — 수동 opt-in 명령으로만.
- **참조**: 저쪽 `harness-kit/kit/docs/proof.md`, `harness-kit/kit/templates/scenario.md`, `harness-kit/kit/templates/scenario-archetypes.md`, `harness-kit/src/prove.ts`
- **연관 모듈**: (리서치 산출물) `docs/design/` 또는 spec 디렉토리, ADR 후보

### phase-FF 예정 항목 (spec 미생성)

> 작고 가역적인 1–2 commit 항목. spec 산출물 없이 phase base 브랜치에 직접 커밋(phase-FF, → ADR-004). phase 승인이 항목 실행을 위임하므로 항목별 재승인 불필요. 착수 시 §11.3 재검증으로 크기를 재확인하고, 커질 경우 SPEC 으로 승격합니다. (draft — 진행 중 조정 가능)

| 항목 | 요점 | 예상 commit |
|---|---|:---:|
| patterns-signal | `docs/wiki/patterns.md` 항목에 "신호"(이 말을 하려는 순간 멈춰라 — 예: "이제 될 겁니다") 와 날짜 붙은 실제 사례 필드를 도입할지 검토. 저쪽 `docs/patterns/*.md` 형식 참고. phase-30 의 3층 구조(patterns.md = 출처별 로그)와 충돌하면 보류 | 1 |
| ~~attribution~~ | spec-32-01 로 흡수 (2026-12-15) — 커맨드와 출처 표기는 같은 PR 에 있어야 한다 | - |

## 📌 결정 기록 (Review)

| 이슈 | 선택지 | 결정 | 이유 |
|---|---|---|---|
| 벤치마킹 범위 | 통째로 / 선별 | **선별** | 문제 영역이 다름(지식 vs 거버넌스). 우리 공백(진단 절차·효과 측정)만 채운다 |
| phase-30 과의 순서 | 30 먼저 / 30 축소 / 이 phase(당시 31) 즉시 | **phase-30 먼저 마무리** | 활성 phase 는 하나. 강제 전환은 브랜치·상태 정리 비용 (2026-12-13 사용자 결정) |
| 첫 항목 | hk-rca / prove / patterns | **hk-rca** | 작고 독립적이며 기존 test-trust·hk-refute 와 맞물림. prove 는 설계 불확실성이 커서 리서치 선행 (2026-12-13 사용자 결정) |
| spec-x 로 처리 | 가능 / 불가 | **불가 → phase** | 새 커맨드는 기능 추가라 spec-x 조건(§3.3: chore·fix·docs·소규모 refactor) 밖 |
| 가져오지 않는 것 | — | odin/taskit(멀티 에이전트·보드), Node CLI 구조, `matt-*` 스킬, 감사 스킬 13종, setup 시 보드·journey | No Over-engineering, 컨텍스트 비용, bash 원칙 |
| 착수 재검토: 수정 전 승인 | 저쪽처럼 끝까지 진행 / 진단 후 멈춤 | **진단 후 멈춤** (제안, spec-32-01 에서 확정) | constitution §5.3 — 승인 전 production 코드 수정 금지. 진단 결과가 있어야 작업 크기(FF / spec-x)도 고를 수 있다 |
| 착수 재검토: 시나리오 1 전제 | 사용자 수정본 보호 / 덮어쓰기 | **덮어쓰기로 정정** | phase-31 이후 키트 커맨드는 키트 소유라 update 가 교체한다(ADR-010) |
| 본문 file:line 인용 검증 | 도입 / 보류 | **보류 (Icebox 후보)** | 저쪽은 breadcrumb 의 file:line 실존을 검사. 우리는 frontmatter `sources:`/`covers:` 경로만 검사 중(spec-30-02). 본문 인용 검증의 필요가 phase-30 운영에서 드러나면 그때 |

## 🧪 통합 테스트 시나리오 (간결)

### 시나리오 1: 설치·갱신 시 `/hk-rca` 배포
- **Given**: 빈 대상 프로젝트
- **When**: `install.sh` 실행 후, 원본 커맨드를 수정하고 `update.sh` 실행
- **Then**: `.claude/commands/hk-rca.md` 가 생기고, 갱신이 반영된다. 키트 커맨드는 키트 소유라 대상에서 직접 고친 내용은 교체되고(ADR-010), 사용자가 만든 커맨드는 남는다
- **연관 SPEC**: spec-32-01

### 시나리오 2: 출력 블록 형식 고정
- **Given**: 설치된 `hk-rca.md`
- **When**: 형식 테스트 실행
- **Then**: 7단계 제목(순서 포함)·각 단계 출력 블록의 필수 필드(증상/기대/실제/입력, 가설 순위, 실패 테스트 결과, 근본 원인·재발 방지)·3단계 뒤의 멈춤 지점이 모두 존재
- **연관 SPEC**: spec-32-01

### 통합 테스트 실행
```bash
bash tests/run.sh
```

## 🔗 의존성

- **선행 phase**: phase-30 (wiki-as-knowledge)·phase-31 (update 재설계) 완료
- **외부 시스템**: 없음 (참조만: deepklarity/harness-kit commit `2501141`). prove 는 `claude` CLI headless 실행 필요 — 리서치에서 확인
- **연관 ADR**: ADR-004 (right-size / phase-FF), ADR-009 (hook 단계론 · 모드 차등)

## 📝 위험 요소 및 완화

| 위험 | 영향 | 완화책 |
|---|---|---|
| 저쪽 내용을 그대로 옮겨 우리 규약과 어긋남 (영어, 경로 하드코딩, 스킬 형식) | 대상 프로젝트에서 동작 불일치 | 한국어 재작성, 경로는 CLAUDE.md 참조로 지칭, 우리 커맨드 형식(`sources/commands/*.md`) 준수 |
| prove 비용·시간 폭주 | 사용자 비용 | 리서치에서 예산 상한·수동 opt-in 을 전제로 설계, No-Go 도 정상 결과로 취급 |
| 이름·접두 혼동 (둘 다 harness-kit, `hk-`) | 사용자·검색 혼동 | attribution FF 에서 차이를 한 줄로 명시. 이름 변경은 본 phase 범위 밖 |
| 커맨드 수 증가로 거버넌스 단어 예산 압박 | doctor 경고 | 커맨드 본문은 호출 시에만 로드(상시 비용 0). constitution/agent.md 에는 한 줄 포인터만 |

## 🏁 Phase Done 조건

- [ ] 모든 SPEC 이 merge (`phase-32-benchmark-adoption` → main)
- [ ] 통합 테스트 전 시나리오 PASS
- [ ] 성공 기준 정량 측정 결과 (본 문서 하단 "검증 결과" 섹션에 기록)
- [ ] 사용자 최종 승인

## 📊 검증 결과 (phase 완료 시 작성)
