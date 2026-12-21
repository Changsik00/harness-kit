---
kind: synthesis
sources:
  - install.sh
  - update.sh
  - uninstall.sh
  - cleanup.sh
  - doctor.sh
  - get.sh
  - sources/claude-fragments/settings.json.fragment
  - sources/claude-fragments/settings.retired.json
  - sources/bin/lib/settings.sh
  - sources/bin/lib/extend.sh
  - sources/bin/lib/extend-notify.sh
  - sources/bin/sdd
  - archive/backlog/phase-09.md
  - archive/backlog/phase-15.md
  - archive/backlog/phase-31.md
  - archive/specs/spec-09-05-update-rewrite/walkthrough.md
  - archive/specs/spec-15-01-upgrade-danger-audit/spec.md
  - archive/specs/spec-15-01-upgrade-danger-audit/walkthrough.md
  - archive/specs/spec-28-02-source-sync-drift/spec.md
  - archive/specs/spec-28-02-source-sync-drift/walkthrough.md
  - archive/specs/spec-31-01-delivery-model-research/spec.md
  - archive/specs/spec-31-03-settings-hook-identify/walkthrough.md
  - archive/specs/spec-31-04-update-inplace/walkthrough.md
  - CHANGELOG.md
covers:
  - install.sh
  - update.sh
  - uninstall.sh
  - cleanup.sh
  - doctor.sh
  - get.sh
  - sources/claude-fragments/settings.json.fragment
  - sources/claude-fragments/settings.retired.json
  - sources/bin/lib/settings.sh
  - sources/bin/lib/extend-notify.sh
  - sources/migrations/
linked:
  - "[[wiki/direction]]"
  - "[[wiki/components/hooks]]"
  - "[[wiki/components/sdd-cli]]"
  - "[[wiki/components/state-config]]"
  - "[[wiki/threads]]"
  - "[[ADR-010]]"
updated: 2026-12-21
---

# 컴포넌트 — 설치·업데이트·원본↔사본

> 구현 층 페이지. 2026-12-13 에 각 스크립트를 직접 읽고 확인했다. 줄 번호는 낡기 쉬워 적지 않고 스크립트의 절 번호(`# 13.` 등)로 가리킨다.

## 책임

키트 원본(`sources/`)을 대상 프로젝트에 **설치·갱신·제거**한다. 이때 사용자 영역(사용자 설정·state·작성물)은 보존한다. 키트 저장소 자신도 대상이다(도그푸딩). 설치된 파일이 하는 일은 각 컴포넌트 페이지에서 다룬다.

## 현재 설계

### 진입점

| 스크립트 | 하는 일 |
|---|---|
| `get.sh` | curl 한 줄 원격 설치 (`--update`, `--uninstall` 위임) — 0.7.0 |
| `install.sh` | 설치. `--dry-run`·`--no-hooks`·`--yes`·`--[no-]gitignore`·`--prefix`·`--export-format=cursor\|copilot` |
| `update.sh` | 갱신 = **install 재실행** — v0.3 잔재 제거 → 버전별 migration(`cleanup.sh`, install 전) → `install.sh --yes`(제자리) → doctor. uninstall·백업·복원 단계 없음 (spec-31-04, 머리 주석) |
| `uninstall.sh` | 키트 소유만 제거. 사용자 소유(설정 두 파일·state·사용자 hook·권한·실제 토큰 파일)와 그것을 지키는 `.gitignore` 줄은 남긴다 — state 는 `--purge-state` 때만 삭제(phase-31 phase-FF). update 는 더 이상 부르지 않는다 |
| `doctor.sh` | 설치 결과 점검 (install/update 말미). `sdd doctor` 와 별개 |

### 무엇을 어디에, 어떻게 쓰나 (install.sh)

| 원본 → 설치 위치 | 정책 | install.sh 절 |
|---|---|---|
| 이전 설치가 있으면 낡은 키트 파일 제거 | `.harness-kit/agent·bin·hooks` 를 비우고 다시 복사(`--no-hooks` 면 hooks 제외), 이전 `installedCommands` 에 있고 새 키트에 없는 커맨드 삭제(명단 없는 옛 설치는 `hk-*.md` 중 새 키트에 없는 것). 설정 이전 뒤·복사 전 (spec-31-04) | 7 |
| `sources/governance/*.md` → `.harness-kit/agent/` | 덮어쓰기 (디렉토리 glob) | 9 |
| `sources/templates/*.md` → `.harness-kit/agent/templates/` | 덮어쓰기 (glob) | 9 |
| `sources/commands/*.md` → `.claude/commands/` | 덮어쓰기 (glob), 명단은 `installed.json.installedCommands` — 명단 밖 사용자 커맨드는 건드리지 않음 | 10 |
| `sources/hooks/*.sh` → `.harness-kit/hooks/` (+x) | 덮어쓰기 (glob) | 11 |
| git `.git/hooks/pre-commit` | `# harness-kit:start/end` 블록 추가, 있으면 블록 안을 현재 내용으로 교체(블록 밖 사용자 줄 보존, 내용만 덮어써 실행 권한 유지 — spec-31-04, 그전엔 건너뜀) | 11b |
| `sources/bin/` → `.harness-kit/bin/` | 덮어쓰기 (재귀) | 12 |
| `.claude/settings.json` | **머지** (`lib/settings.sh` `hk_settings_merge`, spec-31-03): hooks 는 키트 항목을 명령으로 식별해 그것만 교체 — 명령에 `.harness-kit/hooks/`(옛 `scripts/harness/hooks/`) 경로가 있거나 fragment·은퇴 목록 명령과 정확히 같으면 키트 항목. 사용자 hook 은 어느 이벤트·matcher 그룹에 있든 보존. permissions 는 은퇴 목록(`settings.retired.json` — 키트가 넣었다 뺀 규칙)을 지우고 fragment 와 합집합, 지운 규칙은 출력. 그 밖의 키 보존. 내용만 덮어써 파일 모드 유지. uninstall 은 키트 hook 만 지우고 권한은 둔다(`hk_settings_strip`) | 13 |
| `sources/claude-fragments/CLAUDE.fragment.md` → `.harness-kit/CLAUDE.fragment.md` | 덮어쓰기 + 개인·기기 설정에 기록된 확장의 블록(serena) 재생성 — `lib/extend.sh` `hk_ext_fragment_sync`, 블록 문구는 그 파일 한 곳 (spec-31-04) | 15 |
| `CLAUDE.md` | `<!-- HARNESS-KIT:BEGIN/END -->` 사이에 `@.harness-kit/CLAUDE.fragment.md` 한 줄 (멱등 교체, 내용만 덮어써 권한 유지 — spec-31-04) | 15 |
| `.gitignore` | 라인별 멱등 추가. 기본값은 `.harness-kit/` 무시(절 5b, `--yes` 포함 — `--no-gitignore` 면 추적), self-host 면 추가 생략 | 5b·16 |
| 기존 설정 이전 (`hk_cfg_migrate`) | 확인 뒤, 어떤 파일도 쓰기 전에 옛 위치(`installed.json` 의 사용자 키, 옛 .harness-kit/harness.config.json, state 의 kitVersion·installedAt)를 새 위치로 옮김. 대상 키 보존·기본값 버림·멱등 (spec-31-02) | 4b |
| `installed.json` | 덮어쓰기 — 설치 메타만(`kitVersion`·`kitOrigin`·`installedAt`·`installedCommands`), 키트 소유. 같은 버전 재실행이면 `installedAt` 유지(= 이 버전을 처음 설치한 시각, 재실행 결과가 같도록 — spec-31-04) | 17 |
| .claude/harness.json (프로젝트 설정) | 사용자 소유. 있으면 쓰지 않고 그 값으로 prefix·gitignore 를 정한다(인자가 다르면 경고, 파일이 이김). 없으면 기본값과 다른 값이 있을 때만 생성 | 5·17 |
| .claude/harness.local.json (개인·기기 설정) | 쓰지 않음(`sdd config`·`sdd extend` 가 만듦). `.gitignore` 줄만 추가 | 16 |
| `.claude/state/current.json` | 사용자 소유 — 없을 때만 생성 | 17 |

### update = install 재실행 (update.sh, spec-31-04)

install 이 사용자 영역(설정 두 파일·state·사용자 hook·권한·작성물)을 쓰지 않고 키트 소유 파일을 제자리에서 교체하므로, update 는 되살릴 것이 없다. 순서: 설치 확인·preflight → v0.3 잔재(`agent/`·`scripts/harness/`) 제거 → `cleanup.sh --from --to`(버전별 migration) → `install.sh --yes` → `doctor.sh` → 커밋 안내.

- **migration 은 install 전**: 옛 파일이 남아 있을 때 돌아야 옛 위치의 데이터를 옮길 수 있다(계약은 `cleanup.sh` 머리 주석). 사용자 설정 이전은 install 단독 실행에서도 돌아야 해 install 절 4b 의 `hk_cfg_migrate` 가 맡는다.
- **prefix·gitignore 를 넘기지 않는다**: install 이 옛 설정을 옮긴 뒤 .claude/harness.json 을 직접 읽는다.
- **멱등**: update 를 두 번 연속 실행하면 두 번째는 경로·권한·내용 변경 0 (`tests/test-update-inplace.sh` 케이스 7).
- 지운 보존 장치 (예전 update): uninstall 전에 prefix·gitignore 를 읽어 install 인자로 넘김(spec-09-05), state 를 `kitVersion`·`installedAt` 만 빼고 백업해 `. * $saved` 로 복원(phase-15 #91), `PreToolUse`·`SessionStart` 를 뺀 이벤트를 사용자 hook 으로 백업해 `.hooks + $saved` 로 복원(spec-15-06 — Stop·Notification 키트 변경을 되돌리던 원인), 백업 디렉토리 정리.

### 원본↔사본 drift (phase-28)

키트 저장소에서만 동작한다(`sources/bin/sdd` 와 사본이 둘 다 있을 때). `_source_sync_report` 가 6쌍(bin, bin/lib, hooks, governance, templates, commands)을 `cmp` 로 비교해 `sdd doctor`·`status` 에 경고한다. 비교는 원본 기준이다 — 원본에 있는데 사본에 없거나 다르면 drift, 사본에만 있는 파일은 설치 부산물·캐시라 무시한다. 의도된 차이 제외 목록은 두지 않았다: 설정 파일·머지 산출물(`settings.json`, `CLAUDE.md`)은 애초에 매핑 대상이 아니다(spec-28-02 착수 시 실측 drift 0). 기존 원본↔사본 sync 테스트는 그대로 둔다 — 테스트는 CI 고정, 이 검사는 운영 중 조기 경보로 역할이 다르다(spec-28-02). `CLAUDE.fragment.md` 는 대상이 아니다. 판단: `sdd extend` 가 사본에 블록을 주입하므로(2026-12-13 실제로 serena 블록 차이 확인) 일부러 뺀 것으로 보인다. spec-31-04 부터 install 이 그 블록을 설정에서 다시 만들어 사본 = 원본 + 설정 파생 블록으로 정해지지만, 블록을 빼고 비교하는 검사는 이득이 작아 넣지 않았다. 다운스트림 프로젝트에서는 침묵한다.

원본을 고친 뒤 사본에 반영하는 방법은 두 가지다(경고 문구 "update.sh 또는 cp 로 동기화"). 키트 저장소 작업 중에는 바꾼 파일만 해당 사본 경로로 `cp` 한다(예: `sources/bin/sdd` → `.harness-kit/bin/sdd`, spec-30-03 의 각 task). 릴리스 후나 대상 프로젝트에서는 `update.sh` 를 쓴다. 릴리스 절차의 자기 동기화도 `./update.sh --yes .` 다(`docs/release-strategy.md` 절차 2, spec-31-04) — update 가 제자리라 이 저장소에 돌려도 두 번째 실행부터 추적 파일 변경 0 (첫 실행은 손으로 관리하던 `installed.json` 의 낡은 커맨드 명단을 실제로 맞췄다). 원본만 고치고 사본을 잊으면 hook·sdd 는 옛 사본으로 동작하므로, 테스트는 원본을(`tests/` 가 `sources/` 경로를 실행) 통과하는데 실제 세션은 옛 동작을 하는 어긋남이 생긴다(판단 — 0.15.x 의 사본 낙후가 이 경우).

## 변경 이력

| 시점 | 이전 입장 → 현재 입장 | 이유 | 출처 |
|---|---|---|---|
| 2026-04-11 (0.4.0) | (없음) → `update.sh` 버전 인식 마이그레이션 | 버전 간 이동 | CHANGELOG 0.4.0 |
| 2026-04-16~17 (phase-09) | 루트 `agent/`·`scripts/harness/` → 숨김 `.harness-kit/` + CLAUDE.md `@import` + 충돌 감지, update 를 uninstall+install 로 재작성 | 대상 프로젝트와의 충돌 방어 | phase-09, spec-09-05 |
| 2026-04-29~30 (phase-15, #91) | "빈 fixture 에서 시작하는 테스트" → stateful upgrade fixture + 과거 버그 회귀 고정, 하드코딩 목록 → 디렉토리 glob, state 화이트리스트 → 전체 키 백업, 커맨드 제거 → `installedCommands` 명단 | update 후 기존 사용자 환경이 조용히 깨지는 버그 4건 반복 | phase-15, spec-15-01 audit |
| 2026-05-09 (0.7.0) | 로컬 clone 필요 → `get.sh` curl 한 줄 설치, `kitOrigin` 기록 | 접근성 | CHANGELOG 0.7.0 |
| 2026-06-01 (0.14.0) | (없음) → 시크릿 안전 불변식: 키트는 실제 토큰을 보유·덮어쓰지 않고 `.env.*.example` 만 생성 | 알림 채널 도입 | CHANGELOG 0.14.0 (#169) |
| 2026-10-21 (0.22.0, phase-28) | 원본↔사본 일치는 사람이 기억 → `cmp` drift 검사 | 0.15.x 에서 자기 설치본이 원본보다 낡은 일이 실제로 발생 | CHANGELOG 0.15.1·0.22.0 |
| 2026-12-14 (phase-31 spec-31-03) | settings.json hooks 는 이벤트 이름 단위로 키트 권위, 권한은 합집합, uninstall 은 `del(.hooks)` → 키트 항목을 명령으로 식별해 그것만 교체·제거, 키트가 뺀 권한은 은퇴 목록으로 제거 | 같은 이벤트 사용자 hook 소실, 고친 권한 규칙이 기존 설치에 안 감(재현) | [[ADR-010]], `sources/bin/lib/settings.sh` |
| 2026-12-14 (phase-31 spec-31-02) | install 이 설정·state 를 덮어씀 → 설정은 사용자 소유 두 파일(없을 때만·기본값 아닌 값만), state 는 없을 때만, 쓰기 전 이전(절 4b) | update 가 사용자 설정을 지움, 기본 모드에서 프로젝트 설정이 git 에 없음 | [[ADR-010]], `sources/bin/lib/config.sh` |
| 2026-12-15 (phase-31 spec-31-04) | update = uninstall → install → 복원 → install 재실행(제자리). install 이 키트 디렉토리를 비우고 다시 복사·커맨드 명단 차이 삭제·pre-commit 블록 교체·serena 블록 재생성, 같은 버전이면 `installedAt` 유지, migration 은 install 전 | 복원 단계가 Stop·Notification 키트 변경을 되돌림, uninstall 이 설정 이전 전에 `installed.json` 을 지움, serena 블록 소실, 권한 600 | [[ADR-010]], `tests/test-update-inplace.sh` |
| 2026-12-15 (phase-31 phase-FF) | uninstall 이 기본으로 state 삭제·`.gitignore` 키트 블록을 연속된 알려진 줄까지 삭제 → state 기본 보존(`--purge-state`), 지운 것의 줄만 삭제 | ADR-010 의 사용자 소유(state)와 불일치, 줄 3개가 우연히 남던 동작을 규칙으로 | [[ADR-010]], `tests/test-uninstall-user-owned.sh` |
| 2026-12-21 (spec-x-notify-opt-in) | 알림 런처·토큰 템플릿·hook 을 항상 설치 → 원본만 `extras/notify/` 에 두고 켠 채널만 연결. 기록은 개인 설정 `extensions`, hook 은 `settings.local.json`. 옛 설치본은 첫 update 때 토큰 파일 유무로 켜거나 정리. 루트 파일은 키트가 만든 내용과 같을 때만 덮거나 지움 | 쓰지 않는 파일이 루트에 생기고 지워도 update 마다 되살아남 | `sources/bin/lib/extend-notify.sh`, `tests/test-extend-notify.sh` |

## 반복·미결

1. **"update 후 기존 사용자 환경이 조용히 깨진다" 가 반복됐다.** state 필드 소실(#82), 템플릿 미복사(#83), 미리 쓴 phase 무시(#84), `.gitignore` 중복 → phase-15 가 stateful fixture 로 대응. 근본 원인은 "사용자 영역과 키트 영역의 명시적 경계 정책 부재"(spec-15-01 §4.2). ~~**상태: 미결** (판단)~~ — 개별 버그는 고정됐으나 아래 2·3 이 남았고, 2026-12-13 에 같은 유형이 2건 더 재현됐다(아래 기술 부채 첫 항목 Stop·Notification 되돌림, [[wiki/components/state-config]] 반복·미결 1 사용자 설정 초기화) → [[wiki/threads]] "update 가 사용자 영역을 덮어쓴다". 2026-12-13 방향 결정: [[ADR-010]](당시 proposed) — 소유권 경계로 복원 단계를 없앤다, `archive/backlog/phase-31.md`. 2026-12-14 전제 재검토로 ADR-010 개정 — 아래 4, 설정 범위 분리. 2026-12-14 ADR-010 Accepted: spec-31-02 가 설정·state 를 사용자 소유로 옮겨 install 이 덮지 않는다. 남은 것: `settings.json` 키트 항목(spec-31-03), update = install 재실행(spec-31-04). 2026-12-14 spec-31-03: `settings.json` 키트 항목을 명령으로 식별(install·uninstall), 키트가 뺀 권한은 은퇴 목록으로 제거 — 남은 것은 update.sh 의 복원 단계(spec-31-04). **2026-12-15 처분: 해소** — spec-31-04 가 복원 단계를 지우고 update 를 install 재실행으로 바꿨다. 성공 기준 4 의 6 케이스를 기존 설치 fixture 로 고정(`tests/test-update-inplace.sh`), v0.22.0 실제 설치에서 update 로 설정·hook·serena 블록 보존 확인. uninstall 쪽 경계도 같은 날 phase-FF 로 해소(아래 기술 부채). main 머지 #249.
2. **경계 정책 문서가 없다.** phase-15 성공 기준 3 은 `docs/design/upgrade-policy.md` 였으나 작성되지 않았다. 분류표(OVERWRITE / MERGE / SKIP-IF-EXISTS / APPEND-IDEMPOTENT)는 archive 된 spec-15-01 §5 에만 있고 이 페이지의 표가 현재판이다. phase-15 의 "검증 결과" 절도 비어 있다. ~~**상태: 진행 중**~~ — [[ADR-010]] 의 소유권 표(키트 소유 / 사용자 소유 / 섞인 파일)가 정책 문서를 대신한다. 2026-12-14 Accepted(spec-31-02 가 설정·state 행 구현, 위 install 표가 현재판). 섞인 파일(`settings.json`) 행은 spec-31-03 에서 구현(hook 식별 + 권한 은퇴 목록, ADR-010 결정 표에 permissions 행 추가). **2026-12-15 처분: 해소** — spec-31-04 로 키트 소유 행(통째 교체·명단 차이 삭제)과 파생 내용(serena 재생성)까지 구현돼 ADR-010 소유권 표가 정책 문서 역할을 한다. 별도 `upgrade-policy.md` 는 만들지 않는다.
3. **uninstall+install 모델 자체.** spec-15-01 은 "OVERWRITE-then-restore 가 모든 보존 로직의 부담 원천" 이라며 in-place upgrade 리팩토링을 P2·별도 research 로 미뤘다. 이후 Icebox·후속 phase 어디에도 등록되지 않은 것을 2026-12-13 wiki 작성 중 발견해 Icebox 에 등록했고, 같은 날 [[ADR-010]](당시 proposed)·`archive/backlog/phase-31.md`(spec-31-04 "update = install 재실행")으로 흡수했다. ~~**상태: 미결**~~ → **2026-12-15 처분: 해소** — spec-31-04: update = install 재실행, uninstall·백업·복원 단계 제거 → [[wiki/threads]].
4. **설치가 두 모드로 갈리고, 결정들이 한쪽만 가정했다** (2026-12-14 전제 재검토에서 확인). install 기본값(절 5b, `--yes` 포함)은 `.harness-kit/` 를 gitignore 하는 것이고, 이 저장소만 self-host 라 추적한다. 그런데 0.9.0(kitVersion 기준 = `installed.json`), 0.13.1(rootDir 이 커밋됨), spec-17-03(추적 파일 drift)은 추적 모드를 가정했다. 기본 모드에서는 ① `.harness-kit/` 안 설정이 새 clone·팀원에게 없고 ② `.claude/commands/`·`settings.json` hook 등록·`CLAUDE.md` 블록은 추적되는데 스크립트는 무시돼, 한 머신의 update 커밋이 다른 머신에 새 등록 + 옛 스크립트 조합(버전 분열)을 만든다. 새 clone 의 `settings.json` 은 없는 hook 스크립트를 상대 경로로 가리킨다. **상태: 미결** — 설정은 범위 분리로 방향 결정([[ADR-010]] 2026-12-14 개정). 배포 방식은 spec-31-01 리서치 뒤 **프로젝트 안 복사 유지**로 결정(2026-12-14 사용자) — Claude Code plugin 은 조건부 Go(SessionStart 주입·`bin/` PATH 는 시제품 확인, 권한·git pre-commit 은 프로젝트에 남고 커맨드가 `/<plugin>:<name>` 이 됨)였으나 실사용이 혼자·머신 1대라 이득이 잠재적. 따라서 머신 간 버전 분열은 남고, plugin 전환(후속 후보, `backlog/queue.md` 대기 Phase)이 그 해법. 2026-12-15 새 clone 확인(phase-31 통합 시나리오 3): 커밋한 프로젝트 설정은 clone 에 그대로 오고 개인 설정은 기본값이며, install 한 번이면 `settings.json` hook 이 가리키는 파일이 모두 생긴다 — 설정 쪽은 해소, 남은 미결은 머신 간 키트 버전 분열.

## 기술 부채

- ~~**update 가 키트의 Stop·Notification hook 변경을 되돌린다**~~ → **해소 (2026-12-15 spec-31-04)**: update 에서 복원 단계(1a·4b)를 지웠다. 원 기록 (2026-12-13 재현). update.sh 는 `PreToolUse`·`SessionStart` 만 키트 키로 보고 나머지 이벤트를 "사용자 hook" 으로 백업했다가 `.hooks + $saved` 로 덮는다. 그런데 키트 fragment 도 `Stop`·`Notification` 을 쓴다. 그래서 업데이트 전의 Stop·Notification 배열이 새 키트 것을 이긴다. 재현: 설치 → settings 의 키트 Stop hook 명령을 바꿈 → `update.sh --yes` → 바뀐 값이 그대로 남음. 영향: 키트가 이 두 이벤트에 hook 을 추가·변경하면(예: 0.17.0 의 `post-commit-verify`) 기존 사용자에게 update 로 전달되지 않는다. 2026-12-14 spec-31-03: install 경로는 해소(키트 항목을 명령으로 식별해 교체). update 경로는 원인이 update.sh 의 복원 단계라 남음 → spec-31-04 (복원 단계 제거).
- ~~문서가 옛 hook 설치 경로를 가리킨다~~ → **해소 (2026-12-13 문서 정리)**: `sources/CLAUDE.md`·`docs/project-guide.md` 를 실제 경로 `.harness-kit/hooks/` 로 고쳤다(install.sh 절 11, settings.json). CHANGELOG 0.21.0 항목은 릴리스 기록이라 고치지 않는다.
- ~~settings 의 같은 이벤트 안 사용자 hook~~ → **해소 (2026-12-14 spec-31-03)**: install·uninstall 이 키트 hook 을 명령으로 식별해 그것만 교체·제거한다. update 경로에서도 PreToolUse 사용자 hook 이 남는다(scratch 확인). 원 기록 — 키트 이벤트 키(예: PreToolUse)에 사용자가 넣은 hook 은 install 머지에서 사라졌고(audit P2 "Pattern B"), uninstall 은 `del(.hooks)` 로 사용자 hook 까지 지웠다.
- ~~키트가 뺀 권한이 기존 설치에 남는다~~ → **해소 (2026-12-14 spec-31-03)**: 은퇴 목록(`settings.retired.json`, 34개)을 install 이 지운다. 원 기록 — install 의 권한 머지가 합집합이라, 0.6.3 설치를 update 해도 #96 이 "오버브로드 deny" 로 고친 `Edit(~/**)`·`Write(~/**)` 와 spec-25-04 가 `check-irreversible` 모드 차등으로 바꾼 `git reset --hard`·`git rebase --onto` deny 가 남았다(2026-12-14 재현). 누락 방지: 테스트가 fragment 의 git 이력과 대조.
- ~~install 머지 뒤 `settings.json` 권한이 600~~ → **해소 (2026-12-14 spec-31-03)**: `mktemp` 파일을 `mv` 하던 것을 내용만 덮어쓰기로.
- ~~옛 설정 파일(.harness-kit/harness.config.json) 덮어쓰기~~ → **해소 (2026-12-14 spec-31-02)**: 사용자 설정을 사용자 소유 두 파일(.claude/harness.json·.claude/harness.local.json)로 옮겨 install 이 쓰지 않는다. 남았던 틈(0.22.0 설치를 update 하면 uninstall 이 `installed.json` 을 먼저 지워 개인 설정을 잃음)은 2026-12-15 spec-31-04 로 해소 — update 가 uninstall 을 부르지 않는다.
- ~~install 재실행 때 `CLAUDE.md` 권한 600, `--dry-run` 이 UTF-8 로캘에서 실패~~ → **해소 (2026-12-15 spec-31-04)**: 절 15 가 `mktemp` 파일을 `mv` 하던 것을 내용만 덮어쓰기로. 절 4b 출력의 `$HK_CFG_PROJECT_REL·` 에서 bash 가 `·` 첫 바이트를 변수 이름으로 읽어 `--dry-run` 이 항상 죽던 것(31-02 부터)을 `${…}` 로 — install `--dry-run` 을 돌리는 테스트가 없어 못 잡았다(케이스 11 추가).
- ~~uninstall 의 사용자 소유 경계~~ → **해소 (2026-12-15 phase-31 phase-FF, 사용자 결정)**: uninstall 이 기본으로 state 를 남기고(`--purge-state` 로 삭제, `--keep-state` 는 하위 호환), `.gitignore` 는 지운 것의 줄(`.harness-kit/`·`.harness-backup-*/`)만 지운다. 남는 파일을 지키는 줄(`.claude/state/`·`.claude/harness.local.json`·`.env.telegram`·`.env.discord`)과 헤더는 의도적으로 남김 — 지우면 남은 개인 설정·토큰 파일이 git 에 올라갈 수 있다. `tests/test-uninstall-user-owned.sh`. 원 기록 — 31-02 가 넣은 줄이 블록 중간에 있어 블록 인식이 끊겨 줄 3개가 우연히 남았고, 기본 uninstall 이 state 를 지웠다(ADR-010 과 불일치).
- **첫 install 뒤 다시 install 하면 `settings.json` 권한 순서·서식이 한 번 바뀐다** (2026-12-15 phase-31 시나리오 3 에서 발견, 그 전부터 있던 동작): 파일이 없으면 fragment 를 그대로 복사하고, 있으면 병합 경로(`hk_settings_merge` 의 `unique`)가 정렬한다(절 13). 내용은 같고 그 뒤로는 안정. 새 clone 에서 처음 install 한 사람에게 추적 파일 diff 가 한 번 생긴다 (`backlog/queue.md` Icebox).
- **Linux 는 best-effort·미검증** (install.sh 머리 주석). → [[wiki/threads]]

## 관련 결정

- [[ADR-010]] (accepted) — update = 키트 소유 영역 덮어쓰기. spec-09-05(uninstall+install)·spec-15-05(state 복원)·spec-15-06(사용자 hook 복원) 을 대체 (2026-12-15 spec-31-04 에서 코드로 제거)
- spec-15-01 — upgrade 위험 audit (정책 분류표, P0~P2)
- phase-09 — 숨김 디렉토리 + `@import` 레이아웃
- spec-28-02 — 원본↔사본 drift 검사
