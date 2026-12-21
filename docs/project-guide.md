# harness-kit — 프로젝트 참조 가이드

> 자주 참조되지 않는 레퍼런스 정보를 모아둡니다.
> 핵심 작업 규칙은 [CLAUDE.md](../CLAUDE.md) 참조.

## 대상 환경

| | |
|---|---|
| **OS** | macOS (1차 타깃) — Sonoma+, Apple Silicon / Intel |
| **AI 호스트** | Claude Code 전용 |
| **Shell** | 모든 스크립트는 `bash` shebang (이식성 우선) |
| **필수 도구** | `bash 3.2+`, `jq`, `git` — bash 는 macOS 기본 (3.2.57) 으로도 동작. jq/git 은 Homebrew 권장. |

> 다른 OS / 다른 AI 호스트는 본 키트의 1차 지원 범위가 아닙니다. Linux 는 best-effort.

## 디렉토리 의미

원본→설치 위치 표는 [`sources/CLAUDE.md`](../sources/CLAUDE.md) 가 정본이다. 여기서는 요약만 둔다.

- `sources/governance/` — constitution, agent.md, align.md (행동 규약) → `.harness-kit/agent/`
- `sources/templates/` — spec/task/walkthrough 등 산출물 양식 → `.harness-kit/agent/templates/`
- `sources/commands/` — 슬래시 커맨드 → `.claude/commands/`
- `sources/hooks/` — 후크 스크립트 → `.harness-kit/hooks/` (settings.json 이 이 경로를 등록)
- `sources/bin/` — `sdd` 메타 명령 → `.harness-kit/bin/`
- `sources/claude-fragments/` — `.claude/settings.json` / `CLAUDE.md` 에 머지될 조각
- `sources/extras/` — 켤 때만 연결되는 부가 기능(`notify/` = Telegram·Discord 알림) → `.harness-kit/extras/`
- `sources/migrations/` — 버전별 정리 스크립트. 설치하지 않고 `cleanup.sh` 가 읽는다
- `tests/` — 키트 자체 테스트 (`tests/run.sh`). 고정 fixture 디렉토리는 없고 각 테스트가 `mktemp -d` 로 만든다(`tests/lib/fixture.sh`)
- `docs/design/` — 설계 근거 (Harness Engineering Review 등)
- `docs/decisions/` — ADR (`README.md` 는 `sdd adr-index` 가 frontmatter 로부터 자동 생성)
- `docs/rca/` — RCA (되풀이된 버그 카드. 막는 장치가 저장소에 들어가야 닫는다 — [`docs/rca/README.md`](rca/README.md), agent.md §10)
- `docs/wiki/` — 지식 레이어: 방향(`direction.md`)·구현(`components/`)·이슈 스레드(`threads.md`) 3층 + 출처별 로그. 갱신 `/hk-wiki-ingest`, 점검 `sdd doctor`·`/hk-wiki-lint`. 규약 → `docs/wiki/schema.md`
