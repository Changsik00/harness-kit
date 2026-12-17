---
kind: catalog
sources: []
linked:
  - "[[wiki/schema]]"
  - "[[wiki/decisions]]"
  - "[[wiki/patterns]]"
  - "[[wiki/direction]]"
  - "[[wiki/threads]]"
updated: 2026-12-17
---

# Wiki Index

> harness-kit 지식 그래프 카탈로그. wiki 페이지 + ADR/RCA 인벤토리.

## Wiki 페이지

| 파일 | kind | 설명 |
|---|---|---|
| [[wiki/schema]] | catalog | wiki 스키마·컨벤션·Ingest/Query/Lint 규칙 |
| [[wiki/index]] | catalog | 이 문서 — 전체 카탈로그 |
| [[wiki/log]] | catalog | 인제스트 이벤트 이력 |
| [[wiki/decisions]] | synthesis | 결정 **출처별 로그(격하)** — 상세 근거용, 현재 입장은 direction/components |
| [[wiki/patterns]] | synthesis | 패턴 **출처별 로그(격하)** — good pattern + anti-pattern |
| [[wiki/direction]] | synthesis | 방향 층 — 원칙 대비 현황·연혁·반복 이슈 |
| [[wiki/components/hooks]] | synthesis | 구현 층 — hooks 현재 설계·변경 이력·반복·미결 |
| [[wiki/components/sdd-cli]] | synthesis | 구현 층 — sdd 서브커맨드와 각자 쓰는 파일, 구조·설계 규칙 |
| [[wiki/components/governance-commands]] | synthesis | 구현 층 — 거버넌스·슬래시 커맨드·템플릿, 두 단계 로딩, 단어 예산 |
| [[wiki/components/install-update]] | synthesis | 구현 층 — install/update/uninstall 쓰기 정책, 소유권 경계, 원본↔사본 drift |
| [[wiki/components/state-config]] | synthesis | 구현 층 — 상태·설정 파일별 SSOT·쓰는 주체·읽는 주체 |
| [[wiki/components/docs-wiki]] | synthesis | 구현 층 — 문서 위치 규칙, 지식 유형 어휘, wiki 3층, doctor 검사기 |
| [[wiki/threads]] | synthesis | 이슈 스레드 층 — 번복·반복·미결 레지스트리 (상태·경과·관련 페이지) |

> **3층 구조**: 방향(`direction.md`) / 구현(`components/<name>.md`) / 이슈 스레드(`threads.md`). 현재 입장은 이 3층에서 읽고, `decisions.md`·`patterns.md` 는 출처별 로그로 쓴다. 양식·규약 → [[wiki/schema]].

## ADR 인벤토리

| ID | 제목 | type | 날짜 | 상태 |
|---|---|---|---|---|
| [[ADR-001]] | Knowledge Type Vocabulary (5어휘 closure) | decision | 2026-05-16 | accepted |
| [[ADR-002]] | Planning Economy & Inter-Spec Re-Validation | invariant | 2026-05-17 | accepted |
| [[ADR-003]] | Wiki Frontmatter — `kind:` vs `type:` 네임스페이스 분리 | convention | 2026-05-27 | accepted |
| [[ADR-004]] | phase-FF 를 phase 내 1급 작업 모드로 | decision | 2026-06-01 | accepted |
| [[ADR-005]] | 메인 에이전트 = context orchestrator | decision | 2026-06-01 | accepted |
| [[ADR-006]] | 디렉터 모드 — context-orchestration 의 사용자 호출형 운영 프로토콜 | decision | 2026-06-03 | accepted |
| [[ADR-007]] | extend — 외부 도구 opt-in 통합 규약 | decision | 2026-06-14 | accepted |
| [[ADR-008]] | 외부 확장(MCP) 조건부 우선 사용 | tradeoff | 2026-06-14 | accepted |
| [[ADR-009]] | 거버넌스를 신뢰도·blast-radius 기준으로 재배분 + 자율(auto) 모드 | decision | 2026-06-19 | accepted |
| [[ADR-010]] | update 는 키트 소유 영역 덮어쓰기 — 소유권 경계로 복원 단계를 없앤다 | decision | 2026-12-13 | accepted |
| [[ADR-011]] | RCA 는 막는 장치가 저장소에 들어가야 닫는다 | convention | 2026-12-16 | accepted |
| [[ADR-012]] | 검사는 판정할 사실이 있는 자리에서 돈다 | invariant | 2026-12-17 | accepted |
| [[ADR-013]] | wiki 는 제자리에서 고치고 이력을 남긴다 | convention | 2026-12-17 | accepted |

## RCA 인벤토리

| ID | 제목 | type | 날짜 | 상태 |
|---|---|---|---|---|
| [[RCA-001]] | sdd ship이 spec/plan/task를 git add 안 함 (4회) | failure-pattern | 2026-05-15 | resolved |
| [[RCA-002]] | Claude Code hook 이 입력을 받지 못해 조용히 통과함 | failure-pattern | 2026-12-16 | resolved |
| [[RCA-003]] | 키트를 설치한 직후의 커밋을 check-secrets 가 막음 | failure-pattern | 2026-12-16 | resolved |
| [[RCA-004]] | 변수 바로 뒤에 한글이 오면 macOS bash 가 변수 이름으로 읽어 죽음 | failure-pattern | 2026-12-16 | resolved |
| [[RCA-005]] | check-secrets 가 값이 아니라 줄의 모양으로 시크릿을 판정함 (2회) | failure-pattern | 2026-12-17 | resolved |
| [[RCA-006]] | hook 이 명령을 실행하기 전의 상태로 판정함 (3회) | failure-pattern | 2026-12-17 | resolved |
| [[RCA-007]] | `awk -v` 로 넘긴 글이 바뀌거나 실패함 (2회) | failure-pattern | 2026-12-17 | resolved |
| [[RCA-008]] | 지금 없는 경로를 모두 지워진 것으로 봄 (4회) | failure-pattern | 2026-12-17 | resolved |

## 빠른 참조

- 지금 입장·방향 → [[wiki/direction]], 컴포넌트별 → `components/`
- 무엇이 번복·반복·미결인가 → [[wiki/threads]]
- 결정의 상세 근거(출처별 로그) → [[wiki/decisions]]
- 반복 패턴 / 함정 로그 → [[wiki/patterns]]
- wiki 작동 방식 → [[wiki/schema]]
- 최근 인제스트 이력 → [[wiki/log]]
