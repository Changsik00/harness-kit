---
kind: synthesis
sources:
  - docs/README.md
  - docs/wiki/schema.md
  - docs/wiki/log.md
  - docs/decisions/README.md
  - docs/decisions/ADR-001-knowledge-types.md
  - docs/decisions/ADR-003-wiki-frontmatter-schema.md
  - docs/decisions/ADR-013-wiki-update-in-place.md
  - docs/rca/README.md
  - sources/governance/constitution.md
  - sources/governance/agent.md
  - sources/bin/sdd
  - specs/CLAUDE.md
  - archive/specs/spec-28-01-wiki-freshness-check/walkthrough.md
  - archive/specs/spec-30-01-wiki-three-layer-schema/walkthrough.md
  - archive/specs/spec-30-02-wiki-knowledge-lint/walkthrough.md
  - archive/specs/spec-30-03-wiki-component-pages/walkthrough.md
  - CHANGELOG.md
covers:
  - docs/
  - backlog/
  - archive/
linked:
  - "[[wiki/schema]]"
  - "[[wiki/direction]]"
  - "[[wiki/threads]]"
  - "[[wiki/components/sdd-cli]]"
  - "[[ADR-001]]"
  - "[[ADR-003]]"
  - "[[ADR-013]]"
updated: 2026-12-17
---

# 컴포넌트 — 문서·wiki 계층

> 구현 층 페이지. 이 wiki 자신도 다룬다. 검사기 동작은 `sources/bin/sdd` `cmd_doctor` 를, 실측값은 2026-12-13 이 저장소의 `sdd doctor` 출력을 근거로 했다.

## 책임

작업의 **기록**(spec 산출물, phase 계획, 결정·장애)과 그 기록에서 뽑은 **현재 지식**(wiki)을 어디에 어떤 형식으로 두는지 정하고, 낡거나 틀린 것을 검사한다. 문서를 *쓰는* 절차는 커맨드(`/hk-wiki-ingest`, `/hk-archive`)가, 검사는 `sdd doctor`·`status` 가 맡는다.

## 현재 설계

### 어디에 두는가

| 위치 | 무엇 | 형식·규칙 | 출처 |
|---|---|---|---|
| `specs/<spec-id>/` | 진행 중 spec 의 spec·task·walkthrough·pr_description | 템플릿 필수, 머지 후 수정 금지 | `specs/CLAUDE.md` |
| `backlog/queue.md` | 대시보드 | `<!-- sdd:... -->` 마커 안은 sdd 가, 밖(Icebox·대기 Phase)은 사람이 | queue.md 머리말 |
| `backlog/phase-N.md` | phase 업무 지도 | 템플릿 `phase.md`, spec 표는 마커 | 템플릿 |
| `archive/specs/`, `archive/backlog/` | 완료 phase 의 spec·phase 파일 | `sdd archive` 로 이동(`git mv`), 이후 불변 | agent.md "Archive timing", `specs/CLAUDE.md` |
| `docs/decisions/` | ADR (`ADR-NNN-slug.md`) | frontmatter `type:` 필수, 인덱스는 `README.md` 마커 안에 `sdd adr-index` 가 생성 | constitution §6.3·6.4, `docs/decisions/README.md` |
| `docs/rca/` | RCA (`RCA-NNN-slug.md`) | `type: failure-pattern` 만. 막는 장치가 들어가야 `resolved` | constitution §6.4, agent.md §10, `docs/rca/README.md` |
| `docs/wiki/` | 합성 지식 — 3층 + 출처별 로그 | `schema.md` 가 규약 | [[wiki/schema]] |
| `docs/design/`, `docs/` 루트 | 설계 스냅샷, 살아 있는 운영 문서 | `docs/README.md` 판단 순서 | `docs/README.md` |

실측(2026-12-17): `archive/specs/` 163개, `archive/backlog/` 31개, ADR 13개, RCA 7개(모두 `resolved`).

### 지식 유형 어휘 (closure)

ADR·RCA frontmatter 의 `type:` 은 `decision` / `invariant` / `failure-pattern` / `convention` / `tradeoff` 다섯 값만 허용한다. 어떤 문서에 어떤 값을 쓸 수 있는지도 정해져 있다(ADR 은 `failure-pattern` 금지, RCA 는 `failure-pattern` 만). 어휘를 바꾸는 것 자체가 ADR 대상이다(constitution §6.4, [[ADR-001]]). wiki 페이지는 `type:` 대신 `kind:` 를 써서 네임스페이스를 분리한다([[ADR-003]]).

### wiki 3층

| 층 | 파일 | 답하는 질문 |
|---|---|---|
| 방향 | `direction.md` | 원칙 대비 지금 어디에 있나 |
| 구현 | `components/*.md` (6개, 2026-12-13) | 이 부분은 지금 어떻게 되어 있고 어떻게 바뀌었나 |
| 이슈 스레드 | `threads.md` | 무엇이 번복·반복·미결인가 |
| (출처별 로그) | `decisions.md`, `patterns.md` | 출처 하나당 결정·패턴 — 격하 보존 |

갱신은 제자리 갱신 + 변경 이력, 충돌하면 사용자 확인(`/hk-wiki-ingest`). 규약 → [[wiki/schema]].

### 검사기 (`sdd doctor`)

| 검사 | 무엇을 재나 | 수준 | 2026-12-13 이 저장소 |
|---|---|---|---|
| W-2 고아 wikilink | wiki 하위 전체(spec-30-03 부터 `components/` 포함)의 `[[...]]` 대상 파일 존재 (ADR·RCA 접두, spec 디렉토리 해소) | 경고 | 0건 |
| W-3 stale 문서 | `docs/decisions`·`docs/rca` 파일의 **마지막 git 커밋**이 90일 초과 | 경고 | **11건 = 전부** |
| W-4 wiki 신선도 (보조) | wiki(index·log·schema 제외)에 없는 ADR, 마지막 인제스트(`log.md` 의 마지막 `### 날짜`, 당일 제외) 이후 archive 된 spec ≥5 | 경고 | 통과 |
| W-5 wiki 사실 검증 | `verify` 마커 표 ↔ 코드, frontmatter 경로 존재, 크기 상한 | 경고 | 통과 (키 4개: hooks-defaults·sdd-subcommands·commands-list·hooks-classification) |
| docs 무결성 | ADR id 중복·frontmatter 누락(FAIL), type 어휘·인덱스 drift·완료 phase 잔존(WARN) | FAIL/WARN | 잔존 없음 (2026-12-13 phase-28·29·30 archive) |

## 변경 이력

| 시점 | 이전 입장 → 현재 입장 | 이유 | 출처 |
|---|---|---|---|
| 2026-04-16 (0.5.0) | 완료 spec 이 `specs/` 에 쌓임 → `sdd archive` 로 `archive/` 이동 | `specs/` 누적 (status 가 20개+ 에서 제안) | CHANGELOG 0.5.0 |
| 2026-05-16 | type 값 자유 → 5 어휘 closure | grep 도구가 닫힌 집합에 의존 | [[ADR-001]] |
| 2026-05-27~28 (phase-19) | (없음) → wiki 레이어(decisions·patterns 합성, log, index, schema) + doctor W-2·W-3. wiki 는 `kind:` | 흩어진 결정을 한곳에서 | [[ADR-003]], #154 |
| 2026-07-05 (0.21.0, phase-27) | ADR 인덱스 수기 → `sdd adr-index` 생성 + docs 무결성 검사 | 인덱스 drift, 중복 id | CHANGELOG 0.21.0 (#226~228) |
| 2026-10-21 (0.22.0, phase-28) | (없음) → 신선도 검사 W-4. 신호 A 는 ADR 이 `decisions.md`·`patterns.md` 에 있는지 봄(`index.md` 는 ADR 인벤토리가 전부 나열해 오판하므로 제외) | "인제스트를 잊음" 감지 | spec-28-01 walkthrough |
| 2026-10-23 (phase-30) | W-4 신호 A 대상: `decisions.md`·`patterns.md` → wiki 전체(index·log·schema 제외) | 인제스트가 격하된 로그를 더 이상 편집하지 않는다 | spec-30-02, `sources/bin/sdd` `_wiki_freshness_report` 주석 |
| 2026-10-23 (phase-30) | append-only 출처별 로그 → 3층(방향·구현·스레드) 제자리 갱신, decisions/patterns 는 격하 보존, 신선도는 보조로 격하하고 사실 검증 W-5 가 주 신호 | 출처 단위로는 "지금 입장·번복·미결" 에 답하지 못함 | spec-30-01·02 |
| 2026-12-13 (phase-30) | 구현 층은 시범 1개(hooks) → 컴포넌트 페이지 6개 + `threads.md`. W-2 고아 링크 범위 wiki 최상위 → 하위 전체 | 3층이 질의에 답하려면 컴포넌트 전체가 필요, `components/` 링크가 검사 밖이었음 | spec-30-03 (#242) |

## 반복·미결

1. **검사기가 측정하는 것과 이름이 어긋난다.** phase-28 의 신선도는 "인제스트했나" 만 재서 phase-30 에서 보조로 격하됐다. W-3 은 메시지가 "90일+ 미참조" 지만 실제로는 *마지막 수정* 시각을 잰다. 그래서 본래 잘 고치지 않는 ADR 이 전부 걸린다(이 저장소 `docs/decisions/`·`docs/rca/` 11/11 — ADR 9 · RCA 1 · README, 2026-12-13). **상태: 미결** — W-3 은 잡음이 된 상태.
2. **고아 링크 검사(W-2)가 `docs/wiki/*.md` 최상위만 보고 `components/` 는 보지 않는다.** spec-30-03 Task 2 중 발견, 같은 spec 의 요구사항 8 로 처리했다(2026-12-13 사용자 승인, `find` 로 wiki 하위 전체 순회 + `test-doctor-wikilink-adr.sh` case 8). **상태: 해소.**
3. **완료 phase 의 archive 가 밀린다.** phase-28·29 가 main 머지(2026-10-21·22, #235·#238) 후 2026-12-13 까지 `backlog/` 에 남아 doctor 가 경고했다(phase-30 ship 전에 archive). agent.md 는 archive 를 "의도적 체크포인트" 로 두어 자동화하지 않는다. **상태: 수용** (판단 — 경고가 이미 있고 정리 시점은 사람이 고른다).

## 기술 부채

- **닫힌 RCA 의 장치 경로를 기계가 확인하지 않는다**: [[ADR-011]] 은 `resolved` 에 장치의 경로를 요구하지만 검사는 없다. 2026-12-17 에 7건을 직접 확인했고 모두 있다. `backlog/queue.md` Icebox.
- **ADR 후보가 쓰이지 않고 잊힌다**: spec 의 "ADR 후보" 칸은 다시 찾아 주는 것이 없다. 2026-12-17 점검에서 "사용자 결정 대기" 로 두 달 남은 후보 1건을 찾아 [[ADR-013]] 으로 썼다. 판단: 드물어서 문서 점검 때 함께 보는 것으로 충분하다.
- ~~`docs/README.md` 의 wiki 설명이 낡았다~~ → **해소 (2026-12-13 문서 정리)**: 3층 + 출처별 로그로 고쳤다. 같은 정리에서 `docs/project-guide.md`·`sources/CLAUDE.md`·루트 README 의 낡은 경로·목록도 고쳤다.
- **`sdd archive` 가 wiki 의 `sources:` 경로를 고치지 않는다**: phase-30 archive 직후 `threads.md` 의 `backlog/phase-30.md`·`specs/spec-30-01-…` 가 깨졌고 W-5 가 잡았다(2026-12-13, 수동 정정). 경고가 잡아 주므로 **수용** (판단) — archive 후 `sdd doctor` 를 한 번 보면 된다.
- **W-3 은 decisions·rca 만 보고 wiki 는 보지 않는다**: wiki 의 정확성은 W-5 와 `/hk-wiki-lint` 가 맡는다.
- ~~`log.md` 마지막 인제스트가 2026-10-20~~ → **해소 (2026-12-13)**: 새 규약으로 첫 인제스트(phase-28). phase-30 산출물 자체는 인제스트가 아니라 직접 작성으로 들어왔다.
- **인제스트의 `covers:` 매핑이 내용 소관 페이지를 놓친다** (2026-12-13 첫 실사용에서 발견): 매핑은 spec 의 Proposed Changes *파일 경로* 기준인데, 검사기(W-*)·원본↔사본 drift 같은 여러 컴포넌트의 구현이 `sources/bin/sdd` 한 파일에 있어 전부 sdd-cli 로만 간다. phase-28 인제스트에서 실제 대상(docs-wiki·install-update·hooks)은 사용자 확인으로 추가했다. 사본 경로(`.harness-kit/bin/sdd` 등)와 `tests/` 는 어느 `covers:` 에도 맞지 않아 거의 모든 spec 에서 "매핑 불가" 질문이 생긴다. **미결** — `/hk-wiki-ingest` 규칙 보강 후보(사본 = 원본 컴포넌트, walkthrough 발견 사항의 소관 페이지 판단).
- **docs 루트의 레거시 문서**: `harness-kit-bug-*.md`, `retrospective-*.md` 는 `docs/README.md` 가 "레거시" 라 부르는 위치에 남아 있다.

## 관련 결정

- [[ADR-001]] — 지식 유형 5 어휘 closure
- [[ADR-003]] — wiki `kind:` 와 ADR/RCA `type:` 네임스페이스 분리
- [[ADR-013]] — wiki 는 제자리에서 고치고 이력을 남긴다
- spec-30-01 — 3층 구조와 제자리 갱신 규약
- spec-30-02 — 사실 검증 W-5 와 `/hk-wiki-lint`
