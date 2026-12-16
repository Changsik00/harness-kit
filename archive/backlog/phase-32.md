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
| **상태** | Done (2026-12-17 main 머지 #256) |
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
1. 반복 버그 흐름(기록 → 알아채기 → 올리기 → 닫기)이 install/update 로 대상 프로젝트에 설치되고, 각 단계가 테스트로 고정된다.
2. 도그푸딩: 본 저장소에서 실제로 **반복된** 버그 2건(`check-secrets` 오탐 #241, `RCA-001` ship 산출물 누락)을 이 흐름으로 처리해, 막는 장치가 코드에 들어가고 `resolved` 로 닫힌다. 결과는 walkthrough 에 기록한다.
3. *(2026-12-16 이연 — 결정 기록 "phase 범위 축소")* 경량 prove: 리서치 spec 이 go/no-go 를 내린다. Go 면 시나리오 1개 이상을 전/후 비교 실행한 결과를 기록하고, No-Go 면 근거를 기록한다 (어느 쪽이든 결정 기록이 있으면 충족).
4. 전체 테스트 회귀 0.

## 🧩 작업 단위 (SPEC + phase-FF)

> 실질적/불확실 → **SPEC**, 작고 가역적인 1–2 commit → **phase-FF** (→ ADR-004).

<!-- sdd:specs:start -->
| ID | 슬러그 | 우선순위 | 상태 | 디렉토리 |
|---|---|:---:|---|---|
| `spec-32-01` | hk-rca | P? | Merged | `specs/spec-32-01-hk-rca/` |
<!-- sdd:specs:end -->

> 상태 허용값: `Backlog` / `In Progress` / `Merged`

### spec-32-01 — 반복되는 버그를 막는 흐름 (`/hk-rca`)

- **요점**: RCA 를 "분석 보고서" 가 아니라 *막는 장치가 생길 때까지 닫히지 않는 카드* 로 정의한다. 모든 `fix` 커밋에 `원인:` 한 줄(기록) → 고치기 전에 과거 기록 확인(알아채기) → 2번째·손실·사용자 요청이면 RCA(올리기) → 장치가 들어가면 `resolved`(닫기). `/hk-rca` 는 원인을 모르는 버그의 진단 절차다.
- **방향성**:
  - 쓰임 정의를 먼저 하고 커맨드는 그 일부로 둔다 (2026-12-15 사용자 지적 — 질문마다 빠진 내용이 나왔다). 정의 전문은 spec.md.
  - `agent.md` §10 의 "2번 이상이면 RCA" 규약은 7개월 동안 지켜지지 않았다. 사람이 기억해야 하는 자리에 기계 신호(커밋 hook 안내, `sdd status` 미해결 표시)를 둔다.
  - 2026-05-15 spec-16-01 에서 뺀 `/hk-rca` 는 양식 생성기였다. 이번 것은 진단 절차라 이유가 다르다.
  - 진단 뒤 멈추고 사용자가 작업 크기를 고른다(constitution §5.3). 멈춤 전에는 production 코드를 고치지 않는다.
  - 저쪽에서 가져오는 것: pass/fail 루프부터 만들기, 순위 있는 가설, 임시 로그 접두, "두 번째 마찰은 구조를 고치라는 뜻". 우리 문장으로 다시 쓰고 출처를 적는다(phase-FF `attribution` 흡수).
- **선행**: hook 입력 버그 수정 — 완료 (2026-12-16, 0.23.1, `RCA-002`)
- **참조**: 저쪽 `harness-kit/kit/skills/debugging/hk-rca/SKILL.md`, `docs/patterns/second-friction-structural-fix.md` · 우리 `sources/templates/rca.md`, `docs/rca/RCA-001-*`
- **연관 모듈**: `sources/governance/agent.md` §10, `sources/templates/rca.md`, `sources/hooks/check-commit-msg.sh`, `sources/bin/sdd`, `sources/commands/`, `tests/`, `README.md`, `docs/wiki/`

### ~~spec-32-02~~ — 경량 prove 리서치 (전/후 효과 측정) → 다음 phase 후보로 이연

> 2026-12-16 이연. `backlog/queue.md` 대기 Phase 에 후보로 올렸고, 아래 내용이 그 입력이다.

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
| ⏭ patterns-signal (Icebox 로 이연) | `docs/wiki/patterns.md` 항목에 "신호"(이 말을 하려는 순간 멈춰라 — 예: "이제 될 겁니다") 와 날짜 붙은 실제 사례 필드를 도입할지 검토. 저쪽 `docs/patterns/*.md` 형식 참고. phase-30 의 3층 구조(patterns.md = 출처별 로그)와 충돌하면 보류 | 1 |
| ✅ RCA-001 막는 장치 | `sdd ship` 이 spec 디렉토리 전체를 커밋, 막히면 실패로 끝냄 (2026-12-16) | 1 |
| ✅ 원인을 walkthrough 에도 | `sdd ship` 이 `원인:` 을 `walkthrough.md` 에 옮기고 과거 검색이 둘 다 봄 (2026-12-16) | 1 |
| ✅ RCA-003 막는 장치 | 설치한 파일을 전부 커밋해 보는 테스트, hook 문구 수정 → #241 (2026-12-16) | 1 |
| ✅ RCA-004 막는 장치 | 셸 스크립트를 훑어 중괄호 빠진 변수를 잡는 테스트 (2026-12-16) | 1 |
| ✅ 과거 버그를 hook 이 보여 줌 | `fix` 커밋 때 그 파일의 과거 버그를 안내, 항상 읽히는 요약에 한 줄 (2026-12-16, PR #256 리뷰 중) | 1 |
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
| spec-32-01 범위 (2026-12-15 개정) | 진단 커맨드만 / 반복 버그 흐름 전체 | **흐름 전체** (제안, Plan Accept 로 확정) | RCA 문서 5개 실측: 조치가 코드로 들어간 2개만 닫혔다. 커맨드만 넣으면 같은 결과가 된다 |
| `/hk-rca` 없이도 알아채기 | 규약 문장만 / hook 이 과거를 보여 줌 | **hook + 요약 한 줄** (2026-12-16 사용자 질문) | 시험해 보니 커맨드 없이 2번째를 알아챈 것은 opus 뿐이었다(sonnet·haiku 0/4). hook 이 알려 주는 `원인:` 기록은 모든 세션이 지켰다 |
| 버그 원인의 색인 | 커밋만 / walkthrough 만 / 둘 다 | **둘 다** (2026-12-16 사용자 지적) | 커밋은 squash 설정에 따라 본문이 사라지고, walkthrough 는 FF 에 없다. ADR-011 결정 3 |
| phase 범위 축소 | prove 리서치까지 하고 릴리스 / 지금까지를 먼저 릴리스 | **먼저 릴리스** (2026-12-16 사용자 결정) | 반복 버그 흐름은 이것만으로 완성돼 있다. `sdd ship` 산출물 누락과 #241 은 이미 설치된 프로젝트에도 있는 버그다. prove 는 설계가 불확실해 독립된 phase 로 다루는 편이 낫다 |
| 본문 file:line 인용 검증 | 도입 / 보류 | **보류 (Icebox 후보)** | 저쪽은 breadcrumb 의 file:line 실존을 검사. 우리는 frontmatter `sources:`/`covers:` 경로만 검사 중(spec-30-02). 본문 인용 검증의 필요가 phase-30 운영에서 드러나면 그때 |

## 🧪 통합 테스트 시나리오 (간결)

### 시나리오 1: 설치·갱신 시 `/hk-rca` 배포
- **Given**: 빈 대상 프로젝트
- **When**: `install.sh` 실행 후, 원본 커맨드를 수정하고 `update.sh` 실행
- **Then**: `.claude/commands/hk-rca.md` 가 생기고, 갱신이 반영된다. 키트 커맨드는 키트 소유라 대상에서 직접 고친 내용은 교체되고(ADR-010), 사용자가 만든 커맨드는 남는다
- **연관 SPEC**: spec-32-01

### 시나리오 2: 반복 버그 흐름
- **Given**: 설치된 프로젝트에 `status: active` RCA 1건
- **When**: `원인:` 없는 `fix` 커밋을 시도하고 `sdd status` 를 실행
- **Then**: 커밋은 되지만 에이전트에게 안내가 전달되고, `sdd status` 에 미해결 RCA 가 보인다. RCA 를 `resolved` 로 바꾸면 표시가 사라진다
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

- [x] 모든 SPEC 이 merge (`phase-32-benchmark-adoption` → main, #256 2026-12-17)
- [x] 통합 테스트 전 시나리오 PASS
- [x] 성공 기준 정량 측정 결과 (본 문서 하단 "검증 결과" 섹션에 기록)
- [x] 사용자 최종 승인 (2026-12-16 phase-ship Go)

## 📊 검증 결과 (phase 완료 시 작성)

측정일 2026-12-16, 브랜치 `phase-32-benchmark-adoption` (spec 1개 머지 + phase-FF 5개).

### 성공 기준

| # | 기준 | 결과 | 증거 |
|---|---|---|---|
| 1 | 반복 버그 흐름이 설치·갱신으로 들어가고 각 단계가 테스트로 고정 | ✅ | `tests/test-rca-flow.sh` 101개(기록·알아채기·올리기·닫기·배포), `test-sdd-ship-causes.sh` 18개. 0.23.1 설치본을 update 해 확인(시나리오 1) |
| 2 | 반복된 버그 2건을 장치로 닫음 | ✅ | [[RCA-001]] → `tests/test-sdd-ship-artifacts.sh` + `cmd_ship` 구조 변경, [[RCA-003]](#241) → `tests/test-install-first-commit.sh`. 도중에 찾은 [[RCA-004]] 도 `tests/test-shell-var-nonascii.sh` 로 닫음 |
| 3 | 경량 prove go/no-go | ⏭ 이연 | 결정 기록 "phase 범위 축소" |
| 4 | 전체 테스트 회귀 0 | ✅ | `bash tests/run.sh` PASS 99 / FAIL 0 (`dc2dee4`) |

### 통합 테스트 시나리오

임시 프로젝트에 `git archive v0.23.1` 을 설치한 뒤 이 브랜치로 update 해서 실행했다.

- **시나리오 1 (`/hk-rca` 배포)**: ✅ 0.23.1 에는 없던 커맨드가 update 로 들어온다. 직접 고친 내용은 원본으로 교체되고, 사용자가 만든 커맨드는 남는다.
- **시나리오 2 (반복 버그 흐름)**: ✅ `원인:` 없는 `fix` 커밋은 막히지 않고 안내가 전달된다. `active` RCA 가 `sdd status` 에 보이고 `resolved` 로 바꾸면 사라진다.
- **추가 (커밋 본문을 버리는 squash)**: ✅ PR 제목만 남긴 squash 커밋(본문 없음)에서도 `/hk-rca` 의 검색이 walkthrough 에서 원인을 찾는다. 이어서 같은 유형의 버그를 심고 실제 Claude 세션(opus)에서 `/hk-rca` 를 실행하니 "2번째" 라고 알리고, 코드를 고치지 않은 채 막는 장치 후보와 RCA 초안을 내고 멈췄다.
- **추가 (`/hk-rca` 없이 "고치고 커밋해줘")**: 처음에는 ❌ — 2번째를 알아챈 것이 opus 1/1, sonnet·haiku 0/4. hook 과 요약 한 줄을 넣은 최종본에서 ✅ 13/13(opus 1, sonnet 7, haiku 5). RCA 초안까지 쓴 것은 7/13, 나머지는 쓸지 물었고, 확인 없이 커밋한 세션은 없다. 중간 판에서 하나가 놓쳤는데, 수정·add·커밋을 한 명령으로 하면 hook 이 바뀐 파일을 못 보던 빈틈이라 고쳤다. 원인이 다른 버그(sonnet 1, haiku 1)에서는 잘못 엮지 않았다.

### phase 중 발견 · 이월

- 선행 작업으로 hook 입력 버그(RCA-002)를 먼저 고쳐 0.23.1 로 릴리스했다
- ship 커밋이 hook 에 막혀도 `Merged` 로 표시하던 문제 → RCA-001 과 함께 수정
- `원인:` 안내는 막지 않는다. 실제 세션에서 opus 는 바로 보탰고 haiku 는 되물었다
- `check-secrets` 가 한 줄에 다른 변수 대입이 있으면 시크릿을 놓침, `/hk-extend` 의 serena 탭 문제 → `backlog/queue.md` Icebox
- 경량 prove 리서치 → 대기 Phase, patterns-signal → Icebox
