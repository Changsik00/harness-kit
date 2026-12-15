---
kind: synthesis
sources:
  - install.sh
  - update.sh
  - sources/bin/sdd
  - sources/bin/lib/common.sh
  - sources/bin/lib/state.sh
  - sources/bin/lib/config.sh
  - sources/bin/lib/extend.sh
  - sources/hooks/_lib.sh
  - sources/hooks/post-commit-verify.sh
  - sources/hooks/check-kit-version.sh
  - .gitignore
  - CHANGELOG.md
  - archive/backlog/phase-31.md
  - archive/specs/spec-31-02-settings-scope-split/walkthrough.md
covers:
  - .harness-kit/installed.json
  - sources/bin/lib/state.sh
  - sources/bin/lib/config.sh
linked:
  - "[[wiki/components/sdd-cli]]"
  - "[[wiki/components/hooks]]"
  - "[[wiki/components/install-update]]"
  - "[[wiki/threads]]"
  - "[[ADR-010]]"
updated: 2026-12-15
---

# 컴포넌트 — 상태·설정 (SSOT)

> 구현 층 페이지. 각 파일을 쓰고 읽는 주체는 2026-12-13 에 코드를 grep 해 확인했다. 런타임 파일(`current.json` 등)은 이 저장소에서도 gitignore 라 `covers:` 에는 추적되는 파일과 헬퍼만 둔다.

## 책임

SDD 진행 상태(어느 phase·spec 인지, Plan Accept, 모드, 테스트 기록)와 설치·사용자 설정을 **파일 하나씩에 소유권을 정해** 저장한다. 같은 값을 두 곳에 두지 않는 것이 목표다(SSOT). 상태 전이 로직은 sdd(→ [[wiki/components/sdd-cli]]), 상태를 읽어 막는 것은 hooks(→ [[wiki/components/hooks]]).

## 현재 설계

### 파일별 소유·쓰기·읽기

| 파일 | 무엇의 SSOT | 쓰는 주체 | 읽는 주체 | git (이 저장소) |
|---|---|---|---|---|
| `.claude/state/current.json` | 런타임 SDD 상태: `phase`·`spec`·`branch`·`baseBranch`·`planAccepted`·`lastTestPass`·`mode`, auto 의 `autoFailCount`. 사용자 소유 | install(없을 때만, 절 17), sdd `state_set`(`lib/state.sh` — 없으면 기본 state 생성), `post-commit-verify`(`autoFailCount`). uninstall 은 `--purge-state` 때만 삭제 | hooks `hook_state`(`_lib.sh`), sdd | 무시 (`.claude/state/`) |
| `.claude/state/intent.yaml` | turbo 의도 선언(목표·검증 명령·파일) | `sdd intent` (`clear` 는 삭제) | `post-commit-verify` | 무시 |
| `.harness-kit/installed.json` | 설치 메타: `kitVersion`·`kitOrigin`·`installedAt`·`installedCommands`. 키트 소유 | install(덮어쓰기) | sdd(status·version), `check-kit-version`, install(이전 명단으로 뺀 커맨드 삭제 — 절 7), uninstall(백업본의 installedCommands) | 추적 |
| .claude/harness.json | 프로젝트 설정: `backlogDir`·`specsDir` prefix, `gitignore`, `precheck`, `models`(director/worker/scout). 사용자 소유, 기본값과 다른 값만 | install(없고 기본값 아닌 값이 있을 때만), `sdd config precheck`, 사람(`models` 는 직접 편집 — `sdd config models` 는 조회 전용) | sdd(경로·`config`), install(prefix·gitignore), `post-commit-verify`(precheck) | 추적 (이 저장소는 모두 기본값이라 파일 없음) |
| .claude/harness.local.json | 개인·기기 설정: `uxMode`·`directorMode`·`extensions`. 사용자 소유, 기본값과 다른 값만 | `sdd config`(ux-mode·director-mode), `sdd extend`(extensions) | sdd(config·status·doctor·drift 확장 권장) | 무시 (install 이 줄 추가) |
| `.harness-kit/cache.json` | kit 새 버전 확인 24h 캐시 | `check-kit-version`(SessionStart), `sdd status`(`_drift_kit_version`) | 같은 둘 | 무시 |
| `.claude/settings.json` | Claude Code 권한·hook 배선 | install(머지 — 키트 항목만 교체), uninstall(키트 hook 만 제거) | Claude Code | 추적 |

- `.harness-kit/` 은 대상 프로젝트에서는 기본적으로 통째로 gitignore 된다(install `--gitignore` 기본값). 이 저장소처럼 이미 추적 중이면(self-host) 무시 줄을 넣지 않는다(install 절 16).
- 설정 기본값은 코드 한 곳(`lib/config.sh` `hk_cfg_default`)에 있다 — uxMode `interactive`, directorMode `false`, precheck `[]`, gitignore `true`, prefix 없음, models director=opus·worker=sonnet·scout=haiku. 기본값으로 되돌리면 키를 지우고, 빈 파일은 지운다(`hk_cfg_set`).
- 기존 설치의 설정은 install 이 어떤 파일도 쓰기 전에 옮긴다(`hk_cfg_migrate`, 절 4b) — 대상에 있는 키는 덮지 않고, 기본값은 버리고, 옛 .harness-kit/harness.config.json 은 지운다. 여러 번 실행해도 같다(spec-31-02).

### 설계 규칙

- **추적 파일에는 자주 바뀌는 값을 두지 않는다**: 버전 확인 캐시를 tracked 인 `installed.json` 에서 `cache.json` 으로 옮겼다. 매 SessionStart 마다 drift 가 생겼기 때문이다(spec-17-03, `check-kit-version.sh` 머리 주석).
- **kitVersion 의 SSOT 는 `installed.json`**: `current.json` 은 gitignore 라 다른 머신에서 없을 수 있다(0.9.0). 판단(2026-12-14): 이 근거는 `.harness-kit/` 를 추적하는 모드에서만 성립한다 — 대상 프로젝트 기본 모드에선 `installed.json` 도 gitignore 다(위 목록 첫 항목). → [[wiki/components/install-update]] 반복·미결 4
- **설정 변경은 sdd 로**: 사람이 손으로 고치는 것은 프로젝트 설정의 `models`·prefix 뿐이다(`_config_models` 주석 "조회 전용 — 변경은 … 직접 편집"). 커맨드·거버넌스 문서는 파일 대신 `sdd config … effective`·`precheck list --raw` 로 읽는다.

## 변경 이력

| 시점 | 이전 입장 → 현재 입장 | 이유 | 출처 |
|---|---|---|---|
| 2026-05-12 (0.9.0) | kitVersion 을 `current.json` 에서 → `installed.json` | current.json 은 gitignore | CHANGELOG 0.9.0 (#107) |
| 2026-05-12~19 (0.9.0·0.13.0) | (없음) → `installed.json` 에 사용자 설정(`uxMode` 0.9.0, `precheck` 0.13.0) 추가 | `sdd config` 도입 | CHANGELOG (#108, #141) |
| 2026-05-17 (0.10.0, phase-17 spec-17-03) | 버전 캐시를 `installed.json` → `cache.json` | tracked 파일이 매 세션 drift | `check-kit-version.sh` 주석, CHANGELOG (#126) |
| 2026-05-19 (0.13.1) | `harness.config.json` 에 절대경로 `rootDir` → 제거 | 머신마다 다른 값이 커밋됨 | CHANGELOG (#143) |
| 2026-06-04 (0.16.0) | 모델명을 거버넌스에 하드코딩 → `harness.config.json` `models` 역할 매핑 | 모델 세대 교체에 거버넌스 불변 | CHANGELOG 0.16.0 (#179) |
| 2026-06-19~22 (phase-24) | state 에 auto 용 `autoFailCount` 추가 | 정지규칙 ③ (연속 검증 실패 hard-stop) | `post-commit-verify.sh`, [[ADR-009]] |
| 2026-12-14 (phase-31 spec-31-02) | 사용자 설정이 키트 디렉토리 두 파일(installed.json·harness.config.json)에 섞임, install 이 덮어씀 → 범위별 사용자 소유 두 파일(.claude/harness.json 추적·.claude/harness.local.json 무시), installed.json 은 설치 메타만. state 도 사용자 소유(install 은 없을 때만, kitVersion·installedAt 사본 삭제, sdd 가 쓸 때 없으면 생성) | update 가 사용자 설정을 지움(2026-12-13 재현), 기본 모드에서 프로젝트 설정이 git 에 없음 | [[ADR-010]], `sources/bin/lib/config.sh` |
| 2026-12-15 (phase-31 spec-31-04·phase-FF) | update 가 state·사용자 hook 을 백업했다 복원, uninstall 이 기본으로 state 삭제 → update 는 state·설정을 건드리지 않음(install 재실행), uninstall 도 기본 보존(`--purge-state` 로 삭제) | 사용자 소유 파일은 키트가 쓰지도 지우지도 않는다 | [[ADR-010]], [[wiki/components/install-update]] |

## 반복·미결

1. **update 가 사용자 설정을 지운다.** install 은 `installed.json`·`harness.config.json` 을 덮어쓰고, update 는 state·prefix·gitignore·일부 hook 만 복원한다. 그래서 `uxMode`·`precheck`(재현), `directorMode`·`extensions`·`models`(코드 경로로 확인)가 update 후 초기화된다. 2026-12-13 scratch 설치에서 재현했다: uxMode `text` → `interactive`, precheck `["echo ok"]` → 없음. spec-15-01 audit 의 "사용자 영역/키트 영역 경계 정책 부재" 와 같은 뿌리다. 경과: 처음엔 spec-x 로 복원 목록을 보완하기로 했다가(2026-12-13 사용자 결정), 같은 날 "update = 키트 소유 영역 덮어쓰기" 방향으로 바꿨다: 사용자 설정을 사용자 소유 `harness.config.json` 으로 옮겨 키트가 쓰지 않게 한다([[ADR-010]] 당시 proposed, `archive/backlog/phase-31.md` spec-31-02). 2026-12-14 개정: 한 파일이 아니라 **범위 분리** — 기본 모드에서 `.harness-kit/` 는 gitignore 라 그 안의 설정은 새 clone·팀원에게 없고, 설정마다 범위(프로젝트·개인·기기)가 다르다. 프로젝트 설정(prefix·precheck·models)은 추적 파일, 개인 설정(uxMode·directorMode)은 로컬 파일 — 위치 .claude/harness.json·.claude/harness.local.json — 2026-12-14 spec-31-01 에서 확정(Claude Code 문서상 이름 충돌 없음, 로컬 파일 gitignore 줄은 키트가 추가; 범위 결정은 사용자). **2026-12-14 install 쪽 해소 (spec-31-02)**: 설정이 위 두 파일로 옮겨져 install 이 덮지 않는다(현재 설계 표). ~~**상태: 진행 중**~~ → **2026-12-15 처분: 해소 (spec-31-04)** — update 가 uninstall 없이 install 재실행이 되어, 0.22.0 설치를 update 해도 설정이 범위에 맞는 두 파일로 옮겨지고(실제 v0.22.0 설치로 확인) 이미 옮긴 두 파일은 바이트 단위로 같다(`tests/test-update-inplace.sh` 케이스 3·4). → [[wiki/components/install-update]], [[wiki/threads]]

## 기술 부채

- ~~state 에 kitVersion·installedAt 사본이 남아 있다~~ → **해소 (2026-12-14 spec-31-02)**: install 이 더는 쓰지 않고, `hk_cfg_migrate` 가 기존 사본을 지운다. 원 기록 — install 이 `current.json` 에도 두 필드를 썼다(절 17). `sdd status --json` 이 state 를 그대로 내보내 이 저장소 2026-12-13 실측 kitVersion `0.15.0` vs `installed.json` `0.22.0`.
- ~~`installed.json` 이 설치 메타와 사용자 설정을 함께 담는다~~ → **해소 (2026-12-14 spec-31-02)**: `installed.json` 은 설치 메타만(키트 소유), 사용자 설정은 범위별 두 파일. 기각안: update 가 사용자 키를 복원(목록 보완).
- ~~빈 .harness-kit/lib/~~ → **해소 (2026-12-15 spec-31-04)**: install 이 더는 만들지 않고, 기존 설치의 빈 디렉토리는 절 7 이 지운다. 원 기록 — 절 8 이 만들지만 무엇도 쓰지 않았다(용도 기록 미확인).
- ~~state 파일이 없으면 `sdd phase done` 이 부분 실패한다~~ (Icebox, 2026-06-01) → **해소 (2026-12-14 spec-31-02)**: `state_set` 이 파일이 없으면 기본 state 를 만든다(`state_ensure`). → [[wiki/components/sdd-cli]]

## 관련 결정

- [[ADR-009]] — auto 모드와 정지규칙 ③ (`autoFailCount`)
- [[ADR-006]] — 디렉터 모드 (`directorMode`)
- [[ADR-007]] — 확장 opt-in (`extensions`)
