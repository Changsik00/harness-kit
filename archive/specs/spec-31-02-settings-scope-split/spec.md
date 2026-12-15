# spec-31-02: 설정 범위 분리와 사용자 소유

## 📋 메타

| 항목 | 값 |
|---|---|
| **Spec ID** | `spec-31-02` |
| **Phase** | `phase-31` |
| **Branch** | `spec-31-02-settings-scope-split` |
| **Base 브랜치** | `phase-31-update-by-overwrite` |
| **상태** | Planning |
| **타입** | Refactor |
| **작성일** | 2026-12-14 |
| **소유자** | changsik |

## 배경 및 문제 정의

### 현재 상황

사용자 설정이 키트 디렉토리 안 두 파일에 흩어져 있고, install 은 둘 다 덮어쓴다 (`install.sh` 절 17).

| 파일 | 지금 담는 것 | install 동작 |
|---|---|---|
| `.harness-kit/installed.json` | 설치 메타(kitVersion·kitOrigin·installedAt·installedCommands) + 사용자 설정(uxMode·directorMode·precheck·extensions) | 덮어쓰기. `uxMode: "interactive"` 를 박아 씀 |
| `.harness-kit/harness.config.json` | prefix(backlogDir·specsDir)·gitignore + 손으로 넣는 models | 덮어쓰기 (install 인자로 다시 만듦) |
| `.claude/state/current.json` | 작업 상태 + kitVersion·installedAt 사본 | 덮어쓰기 |

대상 프로젝트의 기본 모드는 `.harness-kit/` 를 gitignore 한다(절 5b). 그래서 이 두 파일의 설정은 git 에 없다.

설정을 읽고 쓰는 곳은 파일을 직접 jq 한다 — `sdd` 의 config(ux-mode·director-mode·precheck·models)·status director 행·doctor·drift 확장 권장, `lib/extend.sh`(extensions), `lib/common.sh`(prefix), `hooks/post-commit-verify.sh`(precheck), 커맨드 `/hk-ship`(precheck)·`/hk-extend`(uxMode), `agent.md`(uxMode·models 위치).

### 문제점

1. **update 가 사용자 설정을 지운다** (2026-12-13 재현: uxMode text → interactive, precheck 소실). install 이 덮어쓰고 update 의 복원 목록에 없다.
2. **프로젝트 설정이 git 에 없다**: 기본 모드에서 prefix·precheck·models 는 새 clone 에 없다 (spec-31-01 Q3).
3. **범위가 섞여 있다**: 팀이 같이 써야 할 값(precheck)과 사람마다 다른 값(uxMode)과 머신마다 다른 값(extensions — `claude mcp add` 등록이 머신 단위)이 한 파일에 있다.
4. **state 의 kitVersion 사본이 낡는다**: 이 저장소 실측 state 0.15.0, `installed.json` 0.22.0. `sdd status --json` 이 낡은 쪽을 내보낸다.
5. **state 파일이 없으면 sdd 가 쓰다가 죽는다** (Icebox 2026-06-01: `sdd phase done` 부분 실패). `state_set` 이 파일 부재 시 die.
6. **설정 파일 위치가 프롬프트에 박혀 있다**: 커맨드·거버넌스 문서가 `.harness-kit/installed.json` 을 직접 가리켜, 위치를 옮기면 LLM 이 읽는 문서까지 고쳐야 한다.

### 해결 방안

ADR-010 소유권 표의 **설정·state 행**을 구현한다. 사용자 설정을 범위별로 `.claude/` 아래 두 파일로 옮긴다 — 프로젝트 설정은 .claude/harness.json(git 추적), 개인·기기 설정은 .claude/harness.local.json(gitignore). 두 파일과 state 는 사용자 소유다(키트는 덮어쓰지 않음). `installed.json` 은 설치 메타만 담고, `.harness-kit/harness.config.json` 은 없어진다. 기존 설치는 install 이 어떤 파일도 덮기 *전에* 옮긴다.

## 요구사항

1. **두 파일과 키**:

   | 파일 | 범위 | 키 |
   |---|---|---|
   | .claude/harness.json | 프로젝트 (git 추적) | `backlogDir`·`specsDir`·`gitignore`·`precheck`·`models` |
   | .claude/harness.local.json | 개인·기기 (gitignore) | `uxMode`·`directorMode`·`extensions` |
   | `.harness-kit/installed.json` | 키트 소유 | `kitVersion`·`kitOrigin`·`installedAt`·`installedCommands` 만 |

   범위 분류는 spec-31-01 § 결과 Q3. `.harness-kit/harness.config.json` 은 더 이상 만들지도 읽지도 않는다.
2. **기본값은 코드에**: 파일엔 기본값과 다른 값만 있다. 기본값 — uxMode `interactive`, directorMode `false`, precheck `[]`, gitignore `true`, backlogDir `backlog`, specsDir `specs`, models는 director opus·worker sonnet·scout haiku. 두 파일이 없으면 모든 설정이 기본값이다. install 은 기본값만 있을 때 파일을 만들지 않는다.
3. **사용자 소유 — install**: install 은 두 설정 파일과 state 를 덮어쓰지 않는다. `.claude/harness.json` 이 있으면 prefix·gitignore 를 거기서 읽고 프롬프트를 생략한다. 명시한 install 인자(`--prefix`·`--gitignore`·`--no-gitignore`)가 파일 값과 다르면 경고하고 파일 값을 따른다. 파일이 없고 인자·프롬프트로 기본값과 다른 값이 정해지면 그 값만으로 파일을 만든다.
4. **state 사용자 소유**: install 은 `current.json` 이 없을 때만 만들고 `kitVersion`·`installedAt` 을 쓰지 않는다. sdd 가 state 에 쓸 때 파일이 없으면 기본 state 로 만든 뒤 쓴다 (문제 5).
5. **`.gitignore`**: install 은 `.claude/harness.local.json` 줄을 추가한다 — gitignore 모드·self-host 와 무관하게 항상 (Claude Code 는 자기가 만든 `settings.local.json` 만 자동 gitignore — spec-31-01 Q3).
6. **기존 설치 이전** (`hk_cfg_migrate`):
   - 원천: `installed.json` 의 uxMode·directorMode·precheck·extensions, `.harness-kit/harness.config.json` 의 backlogDir·specsDir·gitignore·models, 루트 `harness.config.json` 의 models(옛 폴백 위치 — 읽기만, 파일은 남김).
   - 요구사항 1 의 파일로 옮긴다. 대상 파일에 이미 있는 키는 덮지 않는다. 기본값과 같은 값은 옮기지 않는다.
   - 옮긴(또는 버린) 키는 원천에서 지운다 — `installed.json` 은 메타만 남고, `.harness-kit/harness.config.json` 은 삭제, state 의 kitVersion·installedAt 삭제.
   - install 한 곳에서, 어떤 파일도 쓰기 전(절 5 prefix 결정 전)에 실행한다. 여러 번 실행해도 결과가 같다. `--dry-run` 에선 쓰지 않는다.
7. **update·uninstall 은 건드리지 않는다** (phase 결정 기록): 이 spec 동안 0.22.0 → 새 키트 update 는 uninstall 이 `installed.json` 을 먼저 지워 개인 설정을 잃는다. 31-04 에서 update = install 재실행이 되면 요구사항 3·6 만으로 보존된다. base 브랜치 모드라 중간 상태는 배포되지 않는다. (참고: 새 두 파일은 `.claude/` 에 있어 지금 uninstall 도 지우지 않는다.)
8. **프롬프트는 sdd 경유**: 커맨드·거버넌스 문서는 파일 경로 대신 sdd 로 설정을 읽는다 — uxMode 는 `sdd config ux-mode effective`, precheck 는 `sdd config precheck list --raw`(신설: 한 줄에 명령 하나, 없으면 빈 출력). bash 소비자(sdd 내부·hook)는 공통 함수 또는 jq 한 줄로 파일을 직접 읽는다.
9. **회귀 0**: 전체 테스트 PASS. 설정 위치를 가정한 기존 테스트는 새 위치로 고친다.

## Out of Scope

- `update.sh`·`uninstall.sh` 변경 전부, update 경로의 설정 보존 검증(phase 성공 기준 5) → spec-31-04
- `settings.json` hook·permissions 식별 → spec-31-03
- 키트 버전을 state 대신 다른 곳에 노출하는 새 기능 (`sdd version`·`status` 헤더는 이미 `installed.json` 을 읽음)
- 개인 파일로 프로젝트 설정을 덮어쓰는 기능 (예: 개인 models) — 수요가 생기면 (spec-31-01 Q3)
- uninstall 이 두 설정 파일을 지울지 — 사용자 소유라 지우지 않는 것이 ADR-010 과 일치. 안내 문구는 31-04

## 🛑 사용자 검토 필요

> [!IMPORTANT]
> - [ ] **키 분류** (요구사항 1) — spec-31-01 Q3 그대로. 판단이 들어간 두 개: `models` 는 프로젝트(팀 관례), `directorMode` 는 개인(작업 방식·비용 선택)
> - [ ] **기본값만이면 파일을 만들지 않음** (요구사항 2·3) — 대상 저장소에 `{}` 같은 빈 파일을 남기지 않는다. 대안: 항상 `.claude/harness.json` 생성(설정 위치가 눈에 보임)
> - [ ] **install 인자와 기존 파일이 다르면 파일을 따름** (요구사항 3) — 키트가 사용자 소유 파일을 쓰지 않는다는 원칙. prefix 를 바꾸려면 파일을 고친다(디렉토리 이동은 지금도 수동)
> - [ ] **프롬프트는 sdd 경유, bash 는 파일 직접** (요구사항 8) — 프롬프트는 테스트로 지키기 어려워 경로를 빼고, hook 은 sdd 호출 비용 대신 jq 한 줄. 대안: 전부 경로만 교체(변경 최소)
> - [x] **update·uninstall 은 손대지 않음** (요구사항 7, 2026-12-14 사용자 지적 반영 — phase 결정 기록)

> [!WARNING]
> - [ ] **`installed.json` 의 설정 키를 직접 읽던 외부 스크립트**는 값을 못 찾는다. 키트 안은 전부 옮긴다 (phase ship 의 CHANGELOG 에 명시).
> - [ ] **추적 모드(`--no-gitignore`) 설치**에선 이전 뒤 `.harness-kit/harness.config.json` 삭제와 `.claude/harness.json` 추가가 git 변경으로 보인다 — 커밋 대상.
> - [ ] **이 저장소(self-host)**: 사본을 `cp` 로 맞추므로 이전 함수를 한 번 직접 실행한다 (Task 2). `installed.json`(추적)에서 uxMode·extensions 가 빠지고, models 는 기본값과 같아 옮기지 않으므로 `.claude/harness.json` 은 생기지 않는다(판단 — 실행 결과로 확인).

## 핵심 전략

```mermaid
flowchart LR
  subgraph 원천["기존 위치 (키트 디렉토리)"]
    I["installed.json<br/>uxMode·directorMode·precheck·extensions"]
    H[".harness-kit/harness.config.json<br/>backlogDir·specsDir·gitignore·models"]
    S["state<br/>kitVersion·installedAt"]
  end
  subgraph 대상["사용자 소유 (.claude/)"]
    P["harness.json (추적)<br/>backlogDir·specsDir·gitignore·precheck·models"]
    L["harness.local.json (gitignore)<br/>uxMode·directorMode·extensions"]
  end
  I -->|precheck| P
  I -->|uxMode·directorMode·extensions| L
  H --> P
  S -->|삭제| X["—"]
  N["install.sh 절 5 전"] -.->|hk_cfg_migrate| 원천
```

| 컴포넌트 | 전략 | 이유 |
|:---:|:---|:---|
| **공통 함수** | `sources/bin/lib/config.sh` 신설 — 파일 경로를 인자로 받는 함수(`hk_cfg_get`·`hk_cfg_set`·`hk_cfg_del`·`hk_cfg_migrate`). common.sh 가 경로 변수(`SDD_CFG_PROJECT`·`SDD_CFG_LOCAL`)를 정하고 sdd 가 source. install 은 `$KIT_DIR/sources/bin/lib/config.sh` 를 source | 설정 접근을 한 곳에. common.sh(die·SDD_ROOT 의존)와 분리해 install 에서도 부작용 없이 source |
| **쓰기** | `hk_cfg_set` 은 파일이 없으면 `{}` 에서 시작, 임시 파일 + mv. 값을 기본값으로 되돌리면 키를 지우고, 파일이 `{}` 가 되면 파일을 지움 | 사용자 소유 파일이라 부분 쓰기로 깨지면 안 됨. "파일엔 기본값과 다른 값만"(요구사항 2)을 쓰기 경로에서도 유지 |
| **이전 시점** | install 한 곳, 절 5 전 | prefix·gitignore 결정이 이전된 값을 봐야 함. update 는 31-04 에서 install 재실행이 되므로 update 전용 경로를 만들지 않는다 |
| **no-jq 경로** | common.sh 의 backlogDir/specsDir grep 을 공백 허용으로 | 이제 jq 가 들여쓰기해 쓴다 (지금까진 install 만 압축 JSON) |
| **state 부재** | `state_set` 이 파일 부재 시 기본 state 생성 후 쓰기. 기본 state 는 install 과 같은 모양을 한 함수로 | 사용자 소유 = "없어도 동작". Icebox 항목 흡수 |
| **ADR-010** | 이 spec 머지로 Accepted (phase 결정) | 첫 구현 spec |

## Proposed Changes

#### [NEW] `sources/bin/lib/config.sh`
`hk_cfg_get <file> <jq-path> <default>`, `hk_cfg_set <file> <key> <json-value> <default-json>`(기본값이면 삭제), `hk_cfg_del <file> <key>`, `hk_cfg_migrate <root>`. source 만으로는 부작용 없음. bash 3.2.

#### [MODIFY] `sources/bin/lib/common.sh`
`SDD_CFG_PROJECT`·`SDD_CFG_LOCAL` 경로, prefix 를 `.claude/harness.json` 에서 읽기, no-jq grep 공백 허용. 루트 탐지(`sdd_find_root`)에서 `.harness-kit/harness.config.json` 표지 제거(`installed.json`·state 로 충분).

#### [MODIFY] `sources/bin/lib/state.sh`
`state_set` 이 파일 부재 시 기본 state 생성.

#### [MODIFY] `sources/bin/sdd`
- `source lib/config.sh`
- config ux-mode·director-mode → `SDD_CFG_LOCAL`, precheck(list·add·remove·task 마커 동기화) → `SDD_CFG_PROJECT`, `precheck list --raw` 추가, models → `SDD_CFG_PROJECT`(루트 폴백 제거 — 이전이 흡수). "installed.json 없음" die 제거
- status director 행, doctor directorMode 행, `_drift_extension_recommend` → `SDD_CFG_LOCAL`
- help 텍스트: 설정 위치

#### [MODIFY] `sources/bin/lib/extend.sh`
extensions 기록·삭제 → `SDD_CFG_LOCAL`.

#### [MODIFY] `sources/hooks/post-commit-verify.sh`
precheck 를 `.claude/harness.json` 에서 읽기.

#### [MODIFY] `install.sh`
- config.sh source, 절 3.5 뒤·절 5 전 `hk_cfg_migrate` (dry-run 제외)
- 절 5·5b: `.claude/harness.json` 이 있으면 prefix·gitignore 를 거기서 읽고 프롬프트 생략, 인자 충돌 시 경고
- 절 16: `.claude/harness.local.json` 줄
- 절 17: installed.json 은 메타만(uxMode 제거), harness.config.json 쓰기 제거 → `.claude/harness.json` 은 없고 기본값 아닌 값이 있을 때만 생성, state 는 없을 때만·kitVersion·installedAt 없이
- 설치 계획 출력(절 4): 두 설정 파일·state 를 "없을 때만" 으로 표시, `harness.config.json` 줄 제거

#### [MODIFY] `sources/commands/hk-ship.md`, `sources/commands/hk-extend.md`
precheck·uxMode 를 sdd 명령으로 읽기.

#### [MODIFY] `sources/governance/agent.md`
uxMode 확인 안내 → `sdd config ux-mode effective`, models 위치 → `.claude/harness.json` (단어 수 증가 없이 — hard 상한까지 98w).

#### [MODIFY] 테스트
- [NEW] `tests/test-settings-scope.sh` — 아래 검증 계획 1~9
- 설정 위치를 가정한 기존 테스트: `test-path-config`, `test-gitignore-config`, `test-director-mode`, `test-sdd-config`, `test-sdd-precheck-config`, `test-extend`, `test-drift-extension-recommend`, `test-turbo-hooks`, `test-ask-mode-auto`, `test-stop-rules`, `test-intent-block`, `test-sdd-root-detection`, `test-update`(prefix 확인 위치), `test-install-layout` — 실제로 깨지는 것만 고친다

#### [MODIFY] 문서
- `docs/decisions/ADR-010-*.md`: status accepted + ADR 인덱스 재생성
- `docs/wiki/components/state-config.md`·`install-update.md`: 파일 표·소유권 현재판, 반복·미결·부채 처분 (변경 이력 보존)
- `README.md`: 설치 트리 설명, precheck 등 설정 저장 위치
- `backlog/queue.md`: Icebox "state 파일 부재 시 exit 1" → 흡수 표시

#### [MODIFY] 사본 동기화
`.harness-kit/bin/`·`hooks/`·`agent/`, `.claude/commands/` 를 원본과 맞춤. 이 저장소 설정 이전 1회, `.gitignore` 에 `.claude/harness.local.json`.

## 검증 계획

```bash
bash tests/test-settings-scope.sh
bash tests/run.sh
./.harness-kit/bin/sdd doctor
```

`test-settings-scope.sh` 케이스:
1. 새 설치(`--yes`): installed.json 키 = 메타 4개, `.claude/harness.json`·`.claude/harness.local.json`·`.harness-kit/harness.config.json` 없음, state 에 kitVersion·installedAt 없음, `.gitignore` 에 `.claude/harness.local.json`
2. 새 설치(`--yes --prefix hk- --no-gitignore`): `.claude/harness.json` = backlogDir·specsDir·gitignore false 만
3. `sdd config ux-mode text`·`director-mode on` → local 파일, `precheck add` → project 파일, installed.json 불변. `ux-mode interactive` 로 되돌리면 키 삭제(파일이 비면 삭제)
4. `sdd config precheck list --raw` → 한 줄에 명령 하나 / 비었으면 빈 출력
5. 0.22.0 형태(installed.json 에 uxMode text·directorMode true·precheck 2개·extensions, harness.config.json 에 hk- prefix·gitignore true·models, state 에 kitVersion·phase) → `install.sh --yes` → project 파일에 backlogDir·specsDir·precheck·models(gitignore 없음), local 파일에 uxMode·directorMode·extensions, installed.json 메타만, harness.config.json 없음, state 의 phase 유지·kitVersion 없음, `backlog/` 새로 생기지 않음
6. 이전 2회 연속 → 결과 동일. 기본값과 같은 값(uxMode interactive·directorMode false·precheck [])은 옮기지 않음
7. 대상 파일에 이미 precheck 가 있고 installed.json 에도 다른 precheck → 대상 유지
8. `.claude/harness.json` 에 hk- prefix + `install.sh --yes --prefix xx-` → 경고, 파일 불변, `xx-backlog` 안 생김
9. state 파일 삭제 후 `sdd test passed` → 성공, state 에 lastTestPass

수동 검증:
1. 이 저장소에서 이전 실행 후 `sdd config ux-mode`·`sdd config models`·`sdd status`·`sdd doctor` — 기대: 기존 값(serena 확장 포함) 그대로, `sdd status --json` 에 kitVersion 없음

## 롤백 계획

- 코드: `git revert`.
- 이미 이전된 설치: 설정이 `.claude/` 두 파일로 옮겨진 상태라 되돌린 키트는 그 값을 못 읽고 기본값으로 동작한다(데이터는 남아 있음). 필요하면 jq 로 두 파일의 키를 옛 위치에 다시 넣는다. state 에서 지운 kitVersion 은 읽는 코드가 없어 영향 없음.

## ADR 후보

- [x] ADR 가치 있는 결정 있음 → ADR-010 을 proposed → **accepted** 로 갱신 (새 ADR 아님)
- [ ] 없음

## ✅ Definition of Done

- [ ] 모든 테스트 PASS
- [ ] `walkthrough.md` 와 `pr_description.md` 작성 및 ship commit
- [ ] `spec-31-02-settings-scope-split` 브랜치 push 완료
