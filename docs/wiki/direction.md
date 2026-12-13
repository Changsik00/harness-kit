---
kind: synthesis
sources:
  - CLAUDE.md
  - README.md
  - archive/backlog/phase-02.md
  - archive/backlog/phase-05.md
  - docs/decisions/ADR-004-phase-ff-first-class.md
  - docs/decisions/ADR-009-governance-by-reliability-and-blast-radius.md
  - archive/specs/spec-x-governance-distribute-workflow-patterns/walkthrough.md
  - archive/specs/spec-x-phase-lifecycle-coherence/walkthrough.md
  - CHANGELOG.md
linked:
  - "[[wiki/components/hooks]]"
  - "[[ADR-004]]"
  - "[[ADR-009]]"
  - "[[wiki/threads]]"
updated: 2026-12-13
---

# 방향 — 무엇을 하려는 프로젝트이고, 의도대로 가고 있나

> **방향 층** (3층 구조 → [[wiki/schema]]). 사람이 "이 프로젝트 지금 잘 가고 있나?"를 물을 때 가장 먼저 여는 페이지.
> "판단" 표시가 붙은 칸은 증거를 근거로 한 *해석*이며 사람이 검토해야 한다. 나머지는 출처 문서/코드에서 확인한 사실.

## 한 줄 의도

**"AI 코딩 프레임워크가 아니라, AI 보조 개발의 신뢰성 레이어."** 규칙을 문서로 적는 데서 끝나지 않고 hook·CLI·슬래시 커맨드로 *강제까지 코드로 박는다*. 이해 부채(나중에 그 코드를 설명하지 못하는 비용)를 쌓지 않게 하는 것이 목적. (출처: README §이 키트는 무엇인가)

## 원칙 대비 현황 (의도 vs 현실)

CLAUDE.md "작업 원칙" 6개를 기준으로 점검한다. 확인일 2026-10-22 (2·6행 수치는 2026-12-13 갱신).

| # | 원칙 | 현실 (확인한 사실) | 판단 |
|---|---|---|---|
| 1 | 도그푸딩 — 모든 변경은 실제로 설치·사용되어 검증 | 이 저장소가 자기 자신을 설치해 쓴다(`.harness-kit/` 사본). phase-28 의 원본↔사본 drift 검사가 사본이 뒤처진 실제 사례를 잡았다. 단 원칙이 명시한 외부 첫 사용자(nextmarket-api) 검증 여부는 이 저장소에서 확인할 수 없다 | 자기 도그푸딩 ✅ / 외부 검증 **미확인** |
| 2 | 컨텍스트 비용 0 우선 (bash > slash > skill > MCP) | 수단 선택은 지켜짐: `sdd` 단일 bash CLI(3,481줄), hook 스크립트 16개(+공유 헬퍼 `_lib.sh`·`_plan_accept_paths.sh`), 슬래시 커맨드 23개(2026-12-13 실측). 반면 *항상 로드되는 거버넌스*는 constitution+agent.md 7,902w 로 doctor 의 soft 상한 7,000w 초과(hard 8,000w) | 수단 ✅ / 거버넌스 분량 ⚠️ |
| 3 | bash 3.2+ 호환 | 규칙으로 존재하고(셸 정책은 zsh 네이티브 → bash 4.0+ → 3.2+ 로 번복 후 수렴, [[wiki/threads]] "셸 정책") 작업 시 지켜지나(이번 세션의 신규 테스트도 3.2 호환 명시), 이를 자동으로 검증하는 lint 는 확인되지 않음(shellcheck 미설치로 staged-lint 도 건너뜀) | 준수는 관행에 의존 ⚠️ |
| 4 | 한국어 산출물 | 전 산출물 한국어 유지 | ✅ |
| 5 | Hook 단계론 (휴리스틱은 경고→1주 후 차단) | 0.20.0 에서 "결정론적·fail-safe hook 은 즉시/모드 차등" 으로 정제. 그러나 *경고로 시작한 hook 의 차단 승격이 실제로 일어난 기록*이 없다 → [[wiki/components/hooks]] §반복·미결 | 정제는 ✅ / 승격 이행 ⚠️ |
| 6 | No Over-engineering, NestJS 1차 타깃 | stack adapter 는 제거(spec-x-remove-stack-adapter)돼 스택 분기가 없다. 과설계 방지는 ADR-004(right-size, phase-FF)로 제도화. 반면 최근 4 phase(27~30)가 모두 *문서·지식 계층* 계열 | 판단: 아래 §쏠림 참조 |

## 연혁 (phase 흐름)

| 구간 | phase | 주제 | 읽는 법 |
|---|---|---|---|
| 기초 | 01~08 | 설치 마찰 해소, 토큰 최적화·거버넌스 경량화(02), queue·phase base branch 모델(08) | 최소 동작 + 작업 관리 모델 확립 |
| 방어 | 09~15 | 설치 충돌 방어, 상태 진단 신뢰성, 식별자·아카이브, DX, 정합성·멱등성 버그 일괄(14), 업데이트 안전성(15) | **설치/업데이트 버그가 주 비용** — 사용자 환경 침범과 정합성 |
| 신뢰성 | 16~19 | Reliability Layer, 운영 성숙도, 문서 지식 그래프(19) | 지식 계층(ADR/wiki) 도입 |
| 자율화 | 20~26 | 디렉터 모드(20), ceremony 경량화·turbo(21), extend(22~23), auto 모드(24~26) | **사전 게이트 → 사후 검증**으로 무게중심 이동 (ADR-009) |
| 문서 도구 | 27~29 | docs-integrity, docs-freshness, doctor-accuracy | 지식 계층을 *도구로 지키는* 단계 |
| 지식 정확성 | 30 | wiki-as-knowledge — wiki 3층(방향·구현·스레드), 사실 검증 W-5, 컴포넌트 페이지 6개 | "문서가 정리됐나" → "지식이 코드와 맞나" 로 측정 대상을 옮김 (2026-12-13 머지, #243) |

## 반복되는 방향 이슈 (스레드)

번복·반복·미결의 상세 경과와 상태는 [[wiki/threads]] 가 관리한다(2026-12-13 이관). 방향 층에서 볼 요약만 남긴다.

1. **경량화가 반복된다** (phase-02 → 21 → ADR-004/009) — 수용, 분량은 "단어 상한" 스레드(미결, 7,902w / hard 8,000w)가 추적.
2. **셸 정책이 3단계로 번복돼 bash 3.2+ 로 수렴했다** — 수용. Linux CI 는 별도 미결.
3. **크로스 에이전트 호환은 No-Go** (spec-05-01) — 수용, 재검토 조건 미기록.
4. **phase 파일 상태 어긋남** — 해소 (phase-30 F5).
5. **update 가 사용자 영역을 덮어쓰는 문제가 반복된다** (phase-15 → 2026-12-13 재현 2건) — 미결. 2026-12-13 방향 결정: update = 키트 소유 영역 덮어쓰기([[ADR-010]] proposed, phase-31 초안).

## 쏠림 점검 (판단)

최근 phase 27→30 네 개가 모두 문서·지식 계층이다. 2026-10-22 에 **"측정 대상이 '문서가 정리됐는가'에 머물고 '지식이 맞는가'로 가지 못했다"**(wiki 가 요약 색인에 그친다)는 지적이 나왔고, phase-30 이 이를 받아 3층 구조와 사실 검증(W-5)으로 옮겼다(2026-12-13 머지, #243). 이 진단 자체가 *의도 대비 현실* 점검의 사례라 방향 층에 남긴다.

판단(2026-12-13): 그 지적은 해소됐다. 남은 것은 **순서의 균형**이다. 같은 계열이 4 phase 이어졌고, 대기 중인 phase-32(외부 하네스 벤치마킹, 첫 spec `/hk-rca`)도 지식 계층 도구다. 반면 사용자 환경에 직접 닿는 미결 — update 가 사용자 영역을 덮어쓴다(2026-12-13 재현 2건, [[wiki/threads]]) — 은 코드 쪽에 남아 있다. → 2026-12-14 결정: update 재설계(phase-31)를 벤치마킹(phase-32)보다 먼저.

## 열린 질문

- 외부 프로젝트(nextmarket-api)에서의 실제 적용 결과는 어디에 기록되는가? (원칙 1 의 근거가 이 저장소 밖에 있음)
- spec-05-01 의 No-Go("멀티 에이전트 지원, 현재")를 재검토할 조건은 무엇인가? (재검토 트리거가 기록돼 있지 않음)
- Linux CI 는 계속 없이 가는가? (macOS 전용 선언인지, 미결인지)
- 거버넌스 분량 상한을 더 올리는 대신 줄일 것인가(rule prune)? 현재 7,902w, hard 8,000w.
