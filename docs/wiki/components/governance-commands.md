---
kind: synthesis
sources:
  - sources/governance/constitution.md
  - sources/governance/agent.md
  - sources/governance/align.md
  - sources/commands/
  - sources/templates/
  - sources/claude-fragments/CLAUDE.fragment.md
  - sources/bin/sdd
  - archive/specs/spec-30-01-wiki-three-layer-schema/walkthrough.md
  - archive/specs/spec-30-02-wiki-knowledge-lint/walkthrough.md
  - tests/test-governance-dedup.sh
  - tests/test-two-tier-loading.sh
  - CHANGELOG.md
covers:
  - sources/governance/
  - sources/commands/
  - sources/templates/
  - sources/claude-fragments/CLAUDE.fragment.md
linked:
  - "[[wiki/direction]]"
  - "[[wiki/components/sdd-cli]]"
  - "[[wiki/components/install-update]]"
  - "[[wiki/threads]]"
  - "[[ADR-002]]"
  - "[[ADR-004]]"
  - "[[ADR-008]]"
  - "[[ADR-009]]"
  - "[[ADR-011]]"
updated: 2026-12-17
---

# 컴포넌트 — 거버넌스·커맨드·템플릿

> 구현 층 페이지. 커맨드 표는 `sources/commands/*.md` 의 frontmatter `description` 에서 옮겼고, 설치본 `.claude/commands/hk*.md` 와 `commands-list` 키로 대조된다(2026-12-16).

## 책임

에이전트가 따를 **규약**(constitution·agent·align), 그 규약을 절차로 실행하는 **슬래시 커맨드**(`/hk-*`), 산출물 **양식**(templates)을 제공한다. 규약을 *코드로* 막는 것은 hooks(→ [[wiki/components/hooks]]), 상태 전이를 실행하는 것은 sdd(→ [[wiki/components/sdd-cli]])가 맡는다.

## 현재 설계

### 구성과 설치 위치

| 원본 | 설치 위치 | 내용 |
|---|---|---|
| `sources/governance/` | `.harness-kit/agent/` | `constitution.md`(규칙), `agent.md`(절차), `align.md`(정렬 체크) |
| `sources/commands/` | `.claude/commands/` | 슬래시 커맨드 24개 (2026-12-16) |
| `sources/templates/` | `.harness-kit/agent/templates/` | adr · phase · phase-ship · pr_description · queue · rca · spec · task · walkthrough · wiki-component (10개) |
| `sources/claude-fragments/CLAUDE.fragment.md` | `.harness-kit/CLAUDE.fragment.md` (CLAUDE.md 에서 `@` import) | 항상 로드되는 요약 |

### 두 단계 로딩

| 단계 | 무엇을 | 언제 | 크기 |
|---|---|---|---|
| 1. 항상 | `CLAUDE.fragment.md` — 핵심 규칙 요약 + wiki 조회 순서 | 모든 세션 | 149w / 목표 ≤150w (`test-two-tier-loading.sh` Check 4) |
| 2. 필요 시 | constitution + agent + align 전체 | `/hk-align` 이 `@.harness-kit/agent/*.md` 로 로드 | 7,894w (constitution 2,957 + agent 4,937, 2026-12-17 `wc -w`) + align 688 |

fragment 와 CLAUDE.md 에는 `@agent/` import 를 두지 않는다(Check 1·2). 거버넌스 전체가 항상 로드되는 것을 막는 장치다.

### 단어 예산 (constitution + agent.md)

| 기준 | 값 | 출처 |
|---|---|---|
| soft — `sdd doctor` 경고 | 7,000w | `sources/bin/sdd` `_check_gov_size` (`sources/governance/` 가 있을 때만, 즉 키트 저장소에서만 동작) |
| hard — 테스트 실패 | 8,000w | `tests/test-governance-dedup.sh`, `tests/test-director-protocol.sh` `LIMIT=8000` |
| constitution 문구 | "8,000 words … `sdd doctor` warns when exceeded" | constitution §13 — **doctor 실제 임계(7,000)와 다름** (→ 기술 부채) |

### 슬래시 커맨드

<!-- verify: commands-list -->
| 커맨드 | 하는 일 |
|---|---|
| `/hk` | sdd 상태 기반 다음 행동 1줄 안내 |
| `/hk-align` | 세션 정렬 — 규약 로드 + `sdd status` + 단 하나의 질문 |
| `/hk-plan-accept` | spec.md 실행 계획 승인 → Strict Loop |
| `/hk-spec-critique` | spec.md 를 서브에이전트로 비판 (유사 기법·대안) |
| `/hk-code-review` | spec 브랜치 변경을 독립 서브에이전트로 리뷰 |
| `/hk-refute` | 고위험 변경을 spec 의도에 앵커해 적대적으로 반증 (#212 검증 2단계) |
| `/hk-rca` | 원인을 모르는 버그 진단 — 과거 기록·재현·위치·가설 뒤 멈추고 작업 크기를 고르게 함 |
| `/hk-ship` | walkthrough·pr_description 검증 후 push + PR |
| `/hk-pr-gh` | GitHub PR 생성 (gh) |
| `/hk-pr-bb` | Bitbucket Cloud PR 생성 |
| `/hk-phase-review` | phase 회고 — 서브에이전트 비판 검증 |
| `/hk-phase-ship` | phase 성공 기준 검증 + 통합 테스트 + go/no-go 후 main PR |
| `/hk-archive` | 완료 phase 의 spec·backlog 를 archive 로 |
| `/hk-cleanup` | 동기화 불일치·잔여 파일·stale 요소 정리 |
| `/hk-doctor` | 환경 진단 체크리스트 |
| `/hk-update` | 설치 버전 확인 + 새 버전 업데이트 안내 |
| `/hk-report-issue` | 키트 자체 버그를 키트 저장소 이슈로 |
| `/hk-turbo` | governed ↔ turbo 토글 |
| `/hk-auto` | governed ↔ auto 토글 |
| `/hk-director` | 디렉터 모드 on/off/toggle |
| `/hk-ask-mode` | AskUserQuestion interactive ↔ text |
| `/hk-extend` | 외부 도구(Serena) opt-in 설치/제거 |
| `/hk-wiki-ingest` | archive 된 spec 이 바꾼 컴포넌트 페이지만 제자리 갱신 |
| `/hk-wiki-lint` | wiki 의미 lint — 보고서만 |

### 반복 버그 흐름 (agent.md §10)

| 단계 | 규칙 | 기계 신호 |
|---|---|---|
| 기록 | `fix` 커밋 본문에 `원인:` 한 줄. 커밋이 색인이고, 사람이 관리하는 장부는 두지 않는다 | `check-commit-msg` 가 빠진 커밋을 안내(차단 안 함), `sdd ship` 이 `walkthrough.md` 에 옮김 |
| 알아채기 | 고치기 전에 과거 `원인:`·`fix` 커밋(squash 속까지)·walkthrough·`docs/rca/` 검색 | 항상 읽히는 요약(`CLAUDE.fragment.md`)의 한 줄 + `check-commit-msg` 가 `fix` 커밋 때 그 파일의 과거 버그를 최대 5줄 보여 줌. 같은 원인인지는 에이전트 판단, 애매하면 사용자 |
| 올리기 | 같은 원인 2번째 · 사용자 요청 · 데이터나 사용자 설정 손실 | 2번째인 경우만 — 과거 버그를 보여 줄 때 "같은 버그면 `docs/rca/` 초안" 이라고 함께 안내. 나머지 둘은 없음 |
| 닫기 | 막는 장치가 저장소에 들어간 뒤에만 `resolved` | `sdd status` 가 `active` RCA 를 매 세션 표시 |

`/hk-rca` 는 이 흐름의 입구가 아니라 *원인을 모를 때* 쓰는 진단 절차다. 흐름은 커맨드 없이도 적용된다. 흐름도와 구현 위치 → `docs/rca/README.md`.

### 설계 규칙

- **수단 우선순위**: bash > slash > skill > MCP (CLAUDE.md 원칙 2). 커맨드 본문은 호출 시에만 로드되므로 상시 비용이 없다.
- **커맨드는 sdd 를 부른다**: 상태 전이는 커맨드가 직접 파일을 고치지 않고 `sdd` 서브커맨드로 위임한다(예: `/hk-plan-accept` → `sdd plan accept`, `/hk-align` → `sdd status`). 판단: 대부분의 커맨드가 이 형태이나 전수 확인은 하지 않았다.
- **모델명 비하드코딩**: agent.md §6.6 은 director/worker/scout *역할*만 정하고 실제 모델은 프로젝트 설정 `models` (0.16.0 — 당시 harness.config.json, 2026-12-14 spec-31-02 부터 .claude/harness.json).

## 변경 이력

| 시점 | 이전 입장 → 현재 입장 | 이유 | 출처 |
|---|---|---|---|
| 2026-04-16 (0.5.0) | (없음) → 거버넌스 단어 상한 5,000w 를 테스트로 | 비대화 방지 | `925a2f5`, test-governance-dedup |
| 2026-05-10 (0.8.0) | 5,000 → 6,000w ("무절제 상향 금지 — 6500+ 은 별도 정당화") | Workflow Patterns(§6.7) 신설로 5,000 에 도달 | `be193e7` 주석 |
| 2026-05-28 (phase-19) | 상한은 테스트만 → `sdd doctor` 가 7,000w 에서 경고 | 사용자에게 보이는 신호 | #154 |
| 2026-06-01 (0.15.0) | 6,000 → 8,000w (constitution §13 과 일치), fragment 208 → 150w | §8.5·§13 누적 + phase-FF 1급화로 7,155w 도달 | #171, CHANGELOG 0.15.0 |
| 2026-06-13 (0.17.0) | spec.md + plan.md → spec.md 하나 | 항상 같은 세션에서 연속 작성됨 | #187 |
| 2026-06-19 (0.19.0) | 통합이 템플릿·sdd 에만 반영 → 커맨드·가이드·훅 메시지까지 정리 | `plan.md` 를 안내하는 오안내 | #199 |
| 2026-06-22 (0.20.0) | 사전 게이트 중심 → 신뢰도·blast-radius 비례 재배분(사후 검증) | auto 모드 | [[ADR-009]] |
| 2026-10~12 (phase-30, 미릴리스) | fragment 의 wiki 조회 = `decisions.md`·`patterns.md` → 방향·구현·스레드 3층 먼저(로그는 상세 근거). `/hk-wiki-ingest` append → 컴포넌트 단위 제자리 갱신·충돌 시 사용자 확인. `/hk-wiki-lint`·템플릿 `wiki-component.md` 신설(커맨드 23개·템플릿 10개) | 출처별 로그로는 "지금 입장·번복·미결" 에 답하지 못함 | spec-30-01, spec-30-02 |
| 2026-12-16 (phase-32) | RCA = 2회 이상 반복 시 쓰는 기록 → **막는 장치가 들어갈 때까지 닫히지 않는 카드**. `/hk-rca` 재도입(커맨드 24개) | "2회면 RCA(MUST)" 규약이 7개월 동안 지켜지지 않았고, 조치가 문서에만 적힌 RCA 3건은 닫히지 않았다. 2026-05-15 에 뺀 `/hk-rca` 는 양식 생성기였고 이번은 진단 절차다 | spec-32-01, [[ADR-011]] |
| 2026-12-16 (phase-32 FF) | 과거 검색 = agent.md §10 의 문장 → **항상 읽히는 요약 한 줄 + 커밋 hook 이 과거 버그를 보여 줌** | agent.md 는 `/hk-align` 을 하거나 스스로 열어야 읽힌다. 커맨드 없이 2번째를 알아챈 세션이 1/5 였다(바꾼 뒤 13/13) | [[ADR-011]], #256 |

## 반복·미결

1. **단어 상한 상향이 되풀이된다.** 5,000 → 6,000 → 7,000(soft) → 8,000(hard). 현재 7,894w(2026-12-17) 로 hard 까지 106w 남았다. 6,000 때 남긴 "무절제 상향 금지" 다음 단계에서 다시 올렸다. constitution §13 의 Rule Prune 은 *검토 후보 조건*만 정하고 실행 기록은 없다(판단: 기록 부재). **상태: 미결** → [[wiki/threads]] (F7).
2. **규약 변경이 다른 자산으로 전파되지 않는다.** plan→spec 통합(0.17.0)이 커맨드·가이드·훅 메시지에 미전파(0.19.0 #199 에서 정리), 루트 `doctor.sh` 가 폐기된 `plan.md` 를 필수 템플릿으로 검사(0.20.1 #204, 목록 정합 테스트로 봉인), pre-push gate 의 pnpm 명령 하드코딩이 키트로 역류(0.15.0 #171). **상태: 수용** (판단) — 사례마다 테스트로 봉인했고, phase-28 의 원본↔사본 drift 검사와 phase-30 사실 검증이 일반 대응이다.

## 기술 부채

- **constitution §13 과 doctor 임계가 다르다**: 문구는 8,000w 에서 doctor 가 경고한다고 하나 실제 doctor 는 7,000w 에서 경고한다(2026-12-13 확인). 어느 쪽을 고칠지 결정 필요.
- **예산 검사는 키트 저장소에서만 돈다**: `_check_gov_size` 가 `sources/governance/` 를 읽으므로 설치된 프로젝트에서는 조용히 건너뛴다. 판단: 예산은 키트의 관심사라 의도로 보이나 기록은 없다.
- **`hk-update.md` 에 frontmatter `description` 이 없다**: 다른 23개는 있다. 커맨드 목록에서 설명 없이 노출된다.
- **fragment 149w / 150w**: 여유 1w. 항목을 더하려면 다른 줄을 빼야 한다.

## 관련 결정

- [[ADR-002]] — Planning Economy
- [[ADR-004]] — phase-FF 1급화 (right-size)
- [[ADR-008]] — Extension-First (agent.md §6.5)
- [[ADR-009]] — 거버넌스를 신뢰도·blast-radius 로 재배분
- [[ADR-011]] — RCA 는 막는 장치가 들어가야 닫는다
