---
kind: synthesis
sources:
  - sources/bin/sdd
  - sources/bin/lib/common.sh
  - sources/bin/lib/state.sh
  - sources/bin/lib/extend.sh
  - sources/governance/agent.md
  - sources/governance/align.md
  - docs/design/Harness_Buildout_Plan_2026-04-09.md
  - docs/rca/RCA-001-sdd-ship-spec-add-missing.md
  - docs/rca/RCA-007-awk-v-changes-text.md
  - docs/rca/RCA-008-missing-is-not-deleted.md
  - archive/specs/spec-17-01-sdd-marker-bugs-fix/walkthrough.md
  - archive/specs/spec-28-01-wiki-freshness-check/walkthrough.md
  - archive/specs/spec-28-02-source-sync-drift/walkthrough.md
  - archive/specs/spec-30-02-wiki-knowledge-lint/walkthrough.md
  - backlog/queue.md
  - CHANGELOG.md
covers:
  - sources/bin/
linked:
  - "[[wiki/direction]]"
  - "[[wiki/components/hooks]]"
  - "[[wiki/components/state-config]]"
  - "[[wiki/threads]]"
  - "[[RCA-001]]"
  - "[[RCA-007]]"
  - "[[RCA-008]]"
updated: 2026-12-17
---

# 컴포넌트 — sdd CLI

> 구현 층 페이지. 서브커맨드 표는 `sources/bin/sdd` 의 `main()` dispatch 와 `cmd_help`, 각 `cmd_*` 함수 본문에서 확인한 사실이다(2026-12-13). 표는 `sdd-subcommands` 키로 코드와 대조된다.

## 책임

SDD 작업의 상태 전이(phase·spec 생성과 완료, Plan Accept, 모드, ship, archive)와 진단(status·doctor)을 **사람과 에이전트가 같은 명령으로** 수행하게 하는 bash 진입점이다(`sources/bin/sdd` 1행 주석, `docs/design/Harness_Buildout_Plan_2026-04-09.md` "사람과 모델이 같은 인터페이스를 공유"). 맡지 않는 것: 규약 강제(→ [[wiki/components/hooks]]), 설치·갱신(→ [[wiki/components/install-update]]). 같은 디렉토리의 `bb-pr`·`notify*.sh` 는 별도 도구로 이 페이지 범위 밖이다.

## 현재 설계

### 서브커맨드

"쓰는 것" 은 각 `cmd_*` 와 그 하위 함수가 실제로 쓰는 파일이다. 비어 있으면 읽기 전용이다.

<!-- verify: sdd-subcommands -->
| 서브커맨드 | 하는 일 | 쓰는 것 |
|---|---|---|
| `status` | 상태·동기화·진단 출력 (`--brief`/`--json`/`--no-drift`) | `.harness-kit/cache.json` (kit 버전 확인 캐시, `_drift_kit_version`) |
| `queue` | `backlog/queue.md` 출력 | |
| `phase` | `new`/`activate`/`list`/`show`/`done` | `backlog/phase-N.md`, `queue.md` 마커, state |
| `spec` | `new`/`list`/`show` | `specs/<id>/`, `phase-N.md` spec 표, `queue.md`, state |
| `plan` | `accept` / `reset` (`reset` 은 help 에 없음) | state `planAccepted` |
| `config` | `ux-mode`/`director-mode`/`models`/`precheck` | `precheck` 는 .claude/harness.json(과 task.md 마커), `ux-mode`·`director-mode` 는 .claude/harness.local.json, `models` 는 조회 전용 |
| `task` | `done <num>` | `task.md` 체크박스 |
| `test` | `passed` | state `lastTestPass` |
| `run-test` | 명령 실행, exit 0 이면 `test passed` | state `lastTestPass` |
| `ship` | walkthrough·pr_description 검증 후 `원인:` 을 walkthrough 에 옮기고 spec 디렉토리 전체를 ship 커밋. 커밋이 막히면 실패하고 상태 유지. `--causes` 는 ship 뒤 원인만 다시 옮김 | git 커밋, `phase-N.md` Merged, state 리셋 |
| `archive` | 완료 phase 의 spec·backlog 를 `archive/` 로 | `git mv` |
| `specx` | `new`/`done` | `specs/spec-x-*/`, `queue.md`, state |
| `mode` | `governed`/`turbo`/`auto` 전환 | state `mode` (settings.json 권한 토글은 0.21.0 에서 제거 — `cmd_mode` 주석) |
| `intent` | turbo 의도 선언 | `.claude/state/intent.yaml` |
| `decision` | `add`/`list [--phase]` | 활성 spec `walkthrough.md` |
| `hooks` | hook 모드 현황. `block\|warn\|off <name>` 은 **전환 명령을 안내만** 한다 | |
| `doctor` | 환경·설치·문서 무결성·wiki 사실 검증 | |
| `adr-index` | ADR 인덱스 (재)생성, `--check` 는 drift 시 exit 1 | `docs/decisions/README.md` |
| `pr-watch` | PR 머지 감지(폴링) 후 안내 | |
| `search` | 마크다운 자산 통합 검색 | |
| `extend` | `serena` opt-in 설치/제거 | .claude/harness.local.json `extensions`, CLAUDE fragment (`lib/extend.sh`) |
| `help` | 도움말 (`-h`·`--help` 별칭) | |
| `version` | kit 버전 (`installed.json` 기준, `-v` 별칭) | |

state = `.claude/state/current.json` (`lib/state.sh` `state_set`). 소유 관계는 [[wiki/components/state-config]].

### 구조

- 본체 `sources/bin/sdd` 한 파일(3,558줄, 2026-12-17 기준) + `lib/` 5개: `common.sh`(로그·`sdd_find_root`·마커 헬퍼 `sdd_marker_*`), `state.sh`(current.json 읽기/쓰기), `config.sh`(설정 두 파일 읽기/쓰기·기본값·이전), `extend.sh`(phase-22 serena 통합), `settings.sh`(settings.json 키트 항목 식별·머지 — install·uninstall 이 사용). 뒤의 셋은 install 도 source 한다.
- 설치본은 `.harness-kit/bin/` 이고 자기 위치에서 `lib/` 를 찾는다(`SDD_BIN_DIR`). 원본↔사본 drift 는 phase-28 검사가 잡는다 → [[wiki/components/install-update]].
- 마커 구간(`<!-- sdd:specs:start -->` 등) 안만 sdd 가 다시 쓴다. 그 밖의 `queue.md`·`phase-N.md` 본문은 사람이 편집한다(`backlog/queue.md` 머리말).

### 설계 규칙

- **bash 3.2 호환**: `declare -A`·`mapfile`·`${var,,}` 금지(`lib/common.sh`·`lib/extend.sh` 머리 주석, CLAUDE.md 원칙 3).
- **단일 명령 원칙**: 에이전트는 Bash 호출 하나에 명령 하나, 여러 단계가 필요하면 sdd 로 위임한다(agent.md §6.4, align.md). 판단: sdd 서브커맨드가 늘어나는 이유 중 하나.
- **활성 spec 가드**: `phase new`/`activate`, `spec new` 는 활성 spec 이 있으면 거부하고 `--force` 로만 우회(0.11.0).
- **미리 쓴 phase 존중**: `backlog/` 에 미활성 phase 파일이 있으면 `phase new` 는 거부하고 `phase activate` 를 안내(0.6.2).

## 변경 이력

| 시점 | 이전 입장 → 현재 입장 | 이유 | 출처 |
|---|---|---|---|
| 2026-04-09 | (없음) → `bin/sdd` 를 하네스의 중심 진입점으로 | 사람과 모델이 같은 인터페이스를 공유 | Harness_Buildout_Plan §535, commit `8d90fcc` |
| 2026-04-16 (0.5.0) | `sdd archive` = ship 동작 → `ship` 으로 개명, `archive` 는 디렉토리 아카이브로 재정의 | 이름이 실제 동작과 어긋남 | CHANGELOG 0.5.0 |
| 2026-04-28 (0.6.2) | `phase new` 가 max+1 로 새로 만듦 → 미리 쓴 phase 파일이 있으면 거부 | 사용자가 미리 정의한 phase 를 조용히 무시하던 버그 | CHANGELOG 0.6.2 |
| 2026-05-12 (0.9.0) | kitVersion 을 current.json 에서 → `installed.json` 을 SSOT 로 | current.json 은 gitignore 대상 | CHANGELOG 0.9.0 |
| 2026-05-17 (0.11.0) | 활성 spec 이 있어도 phase/spec 생성 → 가드 + `--force` | 활성 spec 컨텍스트 silent reset footgun | CHANGELOG 0.11.0 |
| 2026-06-13 (0.17.0) | 모드 하나(governed) → `mode turbo` + `intent` | Plan Accept 없이 진행하되 커밋 후 자동 검증 | CHANGELOG 0.17.0 |
| 2026-06-22 (0.20.0) | → `mode auto` + `decision add/list` | unattended 자율 실행, 결정은 기본값+로그 | CHANGELOG 0.20.0, [[ADR-009]] |
| 2026-07-05 ~ 10-21 (0.21.0·0.22.0) | doctor = 환경 진단 → 문서 무결성(ADR·인덱스)·신선도·원본↔사본 drift 까지 | 문서 계층을 도구로 검사 (phase-27·28) | CHANGELOG 0.21.0, 0.22.0 |
| 2026-10~12 (phase-30, 미릴리스) | 신선도(인제스트했나) → wiki **사실 검증**(코드와 일치하나)이 주 신호 | 신선도는 정확성을 재지 못함 | spec-30-02 (W-5), spec-30-03 (W-2 하위 전체) |
| 2026-12-16 (phase-32) | `ship` 이 이름을 적어 둔 파일 두 개만 커밋하고 실패를 보지 않음 → spec 디렉토리 전체를 커밋하고, 막히면 실패하며 상태를 바꾸지 않음. 커밋의 `원인:` 을 walkthrough 에 옮김(`--causes`) | 산출물 누락 4회([[RCA-001]]), squash 설정에 따라 커밋 본문이 사라짐 | [[ADR-011]], #256 |
| 2026-12-14 (phase-31 spec-31-02) | `config`·`extend` 가 `installed.json` 에 씀 → 범위별 사용자 소유 두 파일에 씀. 커맨드·거버넌스는 파일 대신 `sdd config … effective`·`precheck list --raw` 로 읽음 | install 이 덮는 파일에 사용자 값이 섞여 있었음 | [[ADR-010]], [[wiki/components/state-config]] |
| 2026-12-17 | `phase done` 이 `queue.md`·state 만 씀 → phase 파일의 상태 칸도 `Done (날짜)` 로 바꿈. 완료 날짜 UTC → 현지 날짜 | 끝난 phase 32개 중 20개가 `Planning`·`In Progress` 로 남았다. 지난 파일은 정정 | spec-x-check-accuracy, `tests/test-sdd-phase-done-status.sh` |
| 2026-12-17 | 마커 함수가 글을 `awk -v` 로 넘김 → 환경변수(`ENVIRON`)로 넘김. 실패하면 임시 파일을 지움 | 역슬래시가 바뀌고 macOS 에서 여러 줄이 실패했다 | [[RCA-007]], `tests/test-marker-text-verbatim.sh` |
| 2026-12-17 | `specx` 는 `queue.md` 가 있다고 봄 → 없으면 만든다. `specx done` 은 slug 가 든 줄을 모두 지움 → 처음 나오는 ID 가 같은 줄만 지운다 | 새 프로젝트의 첫 spec-x 를 끝낼 수 없었고, `aa` 를 끝내면 `aa-bar` 도 목록에서 사라졌다 | `tests/test-specx-queue.sh` |
| 2026-12-17 | `status` 의 stale ADR = 지금 없는 경로 → git 에 있었는데 지금 없는 경로. 모양으로 빼던 예외(glob·npm 등)는 지움 | 걸린 경로의 80% 가 저장소에 있던 적 없는 글이었고, 새로 복제하면 git 이 무시하는 파일도 걸렸다 | [[RCA-008]], `tests/test-drift-stale-adr.sh` |

## 반복·미결

1. **마커 갱신 버그가 반복됐다.** `spec-14-01`(queued 마커 미구현), `spec-17-01`(spec new·ship·phase done 마커 3건을 한 번에 수정). **상태: 해소** — spec-17-01 이후 같은 유형의 재발 기록을 찾지 못했다(판단: 기록 부재가 근거). 2026-12-17 에 찾은 글이 바뀌는 문제는 마커를 빠뜨린 것이 아니라 글을 넘기는 방법의 문제라 따로 다룬다([[RCA-007]]).
2. **`ship` 이 spec 산출물을 빠뜨렸다 (4회).** `walkthrough.md`·`pr_description.md` 만 커밋에 넣었다. spec-17-01 로 해소됐다고 잘못 적혀 있었다. **상태: 해소** (2026-12-16 phase-32 FF — spec 디렉토리 전체를 커밋, `tests/test-sdd-ship-artifacts.sh`) → [[RCA-001]].
3. **`sdd ship` 없이 머지하면 phase 표가 `Active` 로 남는다.** 보정 명령(`sdd reconcile` 류)이 없다. phase-24 에서 2회 발생. `ship` 을 PR 생성 시점의 Merged 확정으로 보는 결정(2026-10-19, won't fix)과 별개로 남아 있다. **상태: 미결** (`backlog/queue.md` Icebox).
4. **state 파일 부재 시 `phase done` 이 부분 실패한다** (queue 는 갱신되고 state 리셋에서 exit 1). **상태: 해소** (2026-12-14 spec-31-02) — state 를 사용자 소유로 바꾸며 `state_set` 이 파일이 없으면 기본 state 를 만든다(`lib/state.sh` `state_ensure`). Icebox(2026-06-01 발견) 항목은 흡수 표시.

## 기술 부채

- **`set -uo pipefail` (`-e` 없음)**: CLAUDE.md 원칙 3 은 `set -euo pipefail` 필수인데 sdd 는 도입 커밋(`8d90fcc`)부터 `-e` 가 없다. 이유 기록은 찾지 못했다(미확인). 판단: 많은 함수가 비-0 반환을 분기에 쓰므로 의도일 가능성이 크지만, 규칙과의 차이가 문서화돼 있지 않다.
- **`decision` 이 `sdd help` 에 없다**: `main()` dispatch 에는 있다(2026-12-13 확인).
- **단일 파일 3,558줄**: lib 로 나간 것은 설정(`config.sh`)·serena(`extend.sh`)·settings 머지(`settings.sh`)뿐이고 서브커맨드는 모두 본체에 있다. 이 크기가 문제를 일으킨 기록은 없다.
- **kit 새 버전 알림의 도달이 약하다**: `status` drift 섹션 한 줄(Icebox). `--brief` 에 `→UPDATE:X.Y.Z` 를 붙이는 보완은 0.12.1 에 들어갔다.

## 관련 결정

- [[ADR-009]] — auto 모드, 결정 로그 (`mode auto`, `decision`)
- [[RCA-001]] — `ship` 이 spec 산출물을 커밋에 다 넣지 않던 문제와 그 장치
- [[RCA-007]] — 마커 함수가 사람이 쓴 글을 바꾸던 문제와 그 장치
- [[RCA-008]] — 지금 없는 경로를 지워진 것으로 보던 stale ADR 검사와 그 장치
- agent.md §6.4 — Bash 단일 명령 원칙
