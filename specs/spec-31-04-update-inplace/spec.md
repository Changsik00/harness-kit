# spec-31-04: update = install 재실행 — 제자리 교체, 백업·복원 단계 제거

## 📋 메타

| 항목 | 값 |
|---|---|
| **Spec ID** | `spec-31-04` |
| **Phase** | `phase-31` |
| **Branch** | `spec-31-04-update-inplace` |
| **Base 브랜치** | `phase-31-update-by-overwrite` |
| **상태** | Planning |
| **타입** | Fix |
| **작성일** | 2026-12-15 |
| **소유자** | changsik |

## 배경 및 문제 정의

### 현재 상황

`update.sh` 는 다음 순서로 돈다 (머리 주석·코드 2026-12-15 확인).

| 단계 | 하는 일 |
|---|---|
| 준비 | 옛 위치 .harness-kit/harness.config.json 에서 prefix·gitignore 를 읽어 install 인자로 넘길 준비 |
| 1a | `settings.json` 에서 PreToolUse·SessionStart 를 뺀 이벤트를 "사용자 hook" 으로 백업 |
| 1 | `uninstall.sh --yes --keep-state` — `.harness-kit/` 통째 삭제, 키트 hook·커맨드·`CLAUDE.md` 블록·`.gitignore` 블록·pre-commit 블록 제거, v0.3 잔재 제거 |
| 2·4 | state 를 백업했다가 install 뒤 `jq '. * $saved'` 로 복원 |
| 3 | `install.sh --yes [--prefix] [--gitignore]` |
| 4b | 백업한 이벤트를 `.hooks + $saved` 로 덮음 |
| 5 | `cleanup.sh --from --to` (버전별 migration) |
| 6 | `.harness-backup-*`·`.harness-uninstall-backup-*` 디렉토리 삭제 |
| 7 | `doctor.sh` |

31-02·31-03 으로 install 은 이미 사용자 영역을 지킨다. 설정 두 파일과 state 는 없을 때만 만들고, 옛 설정은 쓰기 전에 옮기며(절 4b), `settings.json` 은 키트 항목만 교체한다. 그런데 update 는 여전히 uninstall 을 먼저 부르고 복원한다.

### 문제점

1. **키트 Stop·Notification hook 변경이 되돌아간다** (2026-12-13 재현). 1a 가 이 두 이벤트를 사용자 hook 으로 백업했다가 4b 로 덮기 때문이다.
2. **0.22.0 설치를 update 하면 개인 설정을 잃는다.** uninstall 이 `.harness-kit/installed.json` 을 지운 뒤 install 의 설정 이전(절 4b)이 돌아서, `uxMode`·`directorMode`·`precheck`·`extensions` 가 사라진다. 31-02 가 남긴 틈이다(wiki install-update 기술 부채).
3. **serena 블록이 사라진다.** install 이 `.harness-kit/CLAUDE.fragment.md` 를 키트 원본으로 덮고 블록을 다시 넣지 않는다. 설정에는 serena 가 켜져 있는데 상시 규칙이 없다.
4. **파일 권한이 600 이 된다.** update 경로에서 `settings.json` 이 그렇게 되는데, 원인은 4b·state 복원의 `mktemp`+`mv` 다. install 을 다시 실행해도 `CLAUDE.md` 가 600 이 된다(절 15, 2026-12-15 scratch 재현).
5. **install 을 다시 실행해도 갱신이 끝나지 않는다.** update 는 uninstall 에 기대고 있어서 install 이 혼자 하지 못하는 일이 있다.
   - 키트에서 뺀 커맨드·hook 스크립트·bin 파일을 지우지 않는다.
   - git pre-commit 블록이 이미 있으면 내용을 바꾸지 않는다.
   - `installed.json` 의 `installedAt` 이 매번 바뀐다.
   그래서 update 를 install 로 바꾸려면 이 일들을 install 이 맡아야 한다.
6. **migration(`cleanup.sh`)이 덮어쓰기 뒤에 돈다.** 지금 있는 0.4.0 은 파일 삭제뿐이라 문제가 없다. 하지만 데이터를 옮기는 migration 은 옛 파일이 덮이기 전에 돌아야 한다(ADR-010 "데이터 이전 시점").

### 해결 방안

install 이 키트 소유 파일을 **제자리에서 교체**하게 만든다. 이전 설치가 있으면 키트 디렉토리를 비우고, 키트에서 뺀 커맨드를 지우고, 마커 블록을 교체하고, 설정에서 파생되는 블록을 다시 만든다. 그 위에서 update 는 uninstall·백업·복원 없이 **migration → install → doctor** 만 한다(ADR-010 결정 "update = install 재실행").

## 요구사항

1. **키트 디렉토리 교체**: 이전 설치(`.harness-kit/installed.json`)가 있으면 install 이 `.harness-kit/agent/`·`hooks/`·`bin/` 을 지운 뒤 다시 복사한다. 키트에서 뺀 파일은 이렇게 사라진다. `--no-hooks` 면 hooks 는 지우지 않는다(다시 복사하지 않으므로). 쓰이지 않는 빈 디렉토리 `.harness-kit/lib/` 는 만들지 않고, 있으면 비었을 때 지운다.
2. **커맨드 명단 기준 제거**: 이전 `installed.json` 의 `installedCommands` 에 있었는데 새 키트에 없는 커맨드 파일을 지운다. 명단이 없는 옛 설치는 `hk-*.md` 가운데 새 키트에 없는 것을 지운다(지금 uninstall 의 대체 경로와 같은 범위). 명단 밖 사용자 커맨드는 그대로 둔다.
3. **serena 블록 재생성**: install 이 fragment 를 복사한 뒤, 개인·기기 설정(.claude/harness.local.json)에 `extensions.serena` 가 있으면 블록을 넣는다. 블록 문구는 `lib/extend.sh` 한 곳에 두고 `sdd extend` 와 install 이 같이 쓴다. 기록이 없으면 블록도 없다.
4. **마커 블록 교체**: git pre-commit 에 `# harness-kit:start/end` 블록이 이미 있으면 건너뛰지 않고 블록 안을 현재 내용으로 바꾼다(블록 밖 사용자 줄 보존). `CLAUDE.md` 블록은 지금도 교체한다.
5. **파일 권한 보존**: install 이 기존 `CLAUDE.md`·pre-commit 을 고칠 때 내용만 덮어쓴다(`settings.json` 은 31-03 에서 처리). pre-commit 의 실행 권한도 유지한다.
6. **`installedAt` 유지**: 기존 `installed.json` 의 `kitVersion` 이 새 버전과 같으면 `installedAt` 을 그대로 둔다. 의미는 "이 버전을 처음 설치한 시각" 이다. 코드에서 이 값을 읽는 곳은 없다(grep 확인).
7. **update.sh**:
   - 지울 것: uninstall 호출, 1a·4b(hook 백업·복원), 2·4(state 백업·복원), 6(백업 디렉토리 삭제), 옛 설정 파일에서 prefix·gitignore 를 읽어 넘기는 코드. install 이 설정을 옮긴 뒤 .claude/harness.json 을 직접 읽는다.
   - 남는 순서: 설치 확인 → 버전 표시·preflight·확인 → v0.3 잔재 제거(지금 uninstall 1-b 와 같은 코드) → `cleanup.sh`(**install 전**) → `install.sh --yes` → `doctor.sh` → 커밋 안내.
8. **migration 순서 계약**: `cleanup.sh`·`sources/migrations/` 머리 주석에 "키트 파일을 덮어쓰기 전에 돈다 — 옛 위치의 데이터를 옮기는 migration 도 여기" 를 적는다.
9. **멱등**: update 를 두 번 연속 실행하면 두 번째는 아무것도 바꾸지 않는다. `.git` 을 뺀 모든 파일의 경로·권한·내용이 같아야 한다.
10. **보존**: 사용자 설정 두 파일, state, 사용자 hook(어느 이벤트든), 사용자 권한, 사용자 커맨드, `CLAUDE.md`·`.gitignore`·pre-commit 의 블록 밖 내용, backlog·specs 는 update 뒤 바이트 단위로 같다. 바뀌는 것은 키트 항목뿐이다.
11. **자기 저장소 동기화**: 이 저장소에 `./install.sh --yes .` 를 실행해도 추적 파일 변경이 0 이고 `sdd doctor` 가 원본↔사본 일치로 나와야 한다. 릴리스 절차의 "`installed.json` 수동 갱신" 은 "`./update.sh --yes .`" 로 바꾼다(Icebox "self re-sync" 흡수).
12. **회귀 0**: 전체 테스트 PASS.

## Out of Scope

- **`.claude/rules/` 로 상시 fragment 옮기기**: 하지 않는다(아래 🛑, phase 결정 기록에 남김).
- **uninstall 이 `.gitignore` 키트 줄 3개를 남기는 문제** (초안을 쓰며 재현, 31-02 에서 생김): 31-02 가 `.claude/harness.local.json` 줄을 블록 중간에 넣어, uninstall 의 블록 인식이 그 줄에서 끊긴다. 그래서 그 줄과 `.env.telegram`·`.env.discord` 가 남는다.
  - 어느 쪽으로 고칠지가 별도 결정이다. 블록을 다 지우면 남아 있는 토큰 파일이 git 에 노출되고, 남기면 지금 동작이 된다.
  - update 는 이제 uninstall 을 부르지 않아 이 spec 과 무관하다. queue Icebox 에 등록한다.
- **루트 런처(`telegram.sh`·`discord.sh`)를 키트에서 뺄 때의 제거**: 명단이 없다. 지금 뺄 계획이 없으니 필요할 때 migration 으로 한다.
- **`CLAUDE.fragment.md` 를 원본↔사본 drift 검사에 넣기**: serena 블록을 빼고 비교하면 가능하지만 이득이 작다.
- **plugin 배포, 머신 간 버전 분열**: 후속 phase 후보(31-01).
- **uninstall.sh 변경**: 없다. 최종 제거 명령으로 그대로 남는다(`--keep-state` 포함).

## 🛑 사용자 검토 필요

> [!IMPORTANT]
> - [ ] **키트 디렉토리는 통째 교체** (요구사항 1). `.harness-kit/agent·hooks·bin` 을 지우고 다시 복사한다.
>   - 이유: 낡은 파일을 지우는 가장 단순하고 확실한 방법이다. ADR-010 이 이미 키트 소유로 정한 영역이라 새 규칙도 아니다.
>   - 대안 — 이전 명단과 비교해 지우기: 디렉토리마다 명단이 필요해 `installed.json` 이 커지고, 명단 없는 기존 설치에는 어차피 통째 교체가 필요하다.
>   - 대가: 사용자가 이 디렉토리에 둔 파일은 지워진다. 지금도 uninstall 이 같은 일을 한다. README 에 적는다.
> - [ ] **serena 블록은 install 이 설정에서 다시 만든다** (요구사항 3).
>   - 대안 — fragment 와 분리된 별도 파일(phase 방향성의 "검토"): 그 파일을 부를 `@import` 줄이 키트 fragment 에 있어야 한다. 그러면 확장을 안 켠 프로젝트에서는 없는 파일을 가리키게 된다.
>   - 또 그 파일은 기기 설정이라 gitignore 위치가 필요한데, 그러면 fragment 를 `.claude/rules/` 로 옮기는 안과도 맞지 않는다.
>   - 재생성 방식은 fragment 가 "키트 원본 + 설정에서 파생된 블록" 으로 정해져, update 결과가 설정만으로 결정된다(ADR-010 "파생 내용" 결정 그대로).
> - [ ] **`.claude/rules/` 로 옮기지 않는다** (31-01 이 찾은 선택지).
>   - 이득이 작다: `CLAUDE.md` 의 키트 몫은 마커 안 `@import` 한 줄이고, 교체는 이미 멱등이며 테스트로 고정돼 있다.
>   - 비용: 기본 모드에서 `.claude/rules/` 파일은 git 에 추적되어 버전 분열 면적이 늘어난다(커맨드와 같은 처지). 기존 설치 전부의 `CLAUDE.md` 블록을 걷어내는 이전도 필요하다.
>   - plugin 으로 가면 SessionStart 주입이 이 역할을 대신한다. 재검토 계기는 plugin 전환이다.
> - [ ] **migration 을 install 전에 돌린다** (요구사항 7·8). 지금 있는 0.4.0 migration(옛 커맨드 파일 삭제)은 순서와 무관하다. 앞으로 데이터를 옮기는 migration 이 생기면 옛 파일이 남아 있을 때 돌아야 한다.
> - [ ] **자기 저장소 동기화 범위** (요구사항 11).
>   - 릴리스 때만 `./update.sh --yes .` 로 바꾼다.
>   - task 마다 하는 `cp` 는 유지한다. 바꾼 파일만 빠르게 맞추고, 원본↔사본 drift 검사가 누락을 잡는다.
>   - install 재실행으로 대신할 수도 있지만 출력이 길고 느리다. 대신 install 재실행으로도 결과가 같은 것만 확인한다.

> [!WARNING]
> - [ ] **`.harness-kit/agent·hooks·bin` 에 사용자가 둔 파일은 update·install 재실행 때 지워진다.** 지금도 update 가 uninstall 로 지운다. README "사용자 보존" 절에 명시한다.
> - [ ] **update 가 백업 디렉토리를 더 만들지도 지우지도 않는다.** 예전 update 는 마지막에 `.harness-uninstall-backup-*` 를 지웠다. 이제 만들지 않으니 지우지도 않는다. 사용자가 uninstall 로 만든 백업은 남는다.
> - [ ] **기존 설치에서 update 한 번에 바뀌는 것**:
>   - 키트 Stop·Notification hook 이 새 값이 된다.
>   - 0.22.0 설치의 설정이 새 두 파일로 옮겨진다(31-02 이전 경로가 update 에서도 동작).
>   - `CLAUDE.md`·pre-commit 권한이 원래대로 유지된다.
>   - phase ship 의 CHANGELOG 에 적는다.

## 핵심 전략

```mermaid
flowchart LR
  subgraph 지금
    A1[1a hook 백업] --> A2[uninstall] --> A3[state 백업] --> A4[install] --> A5[state·hook 복원] --> A6[migration] --> A7[백업 정리]
  end
  subgraph 바뀐 뒤
    B1[v0.3 잔재 제거] --> B2[migration] --> B3["install (제자리)<br/>설정 이전 → 키트 디렉토리 비우기·뺀 커맨드 삭제<br/>→ 복사·머지·블록 교체·serena 재생성"] --> B4[doctor]
  end
```

| 컴포넌트 | 전략 | 이유 |
|:---:|:---|:---|
| **install 절 7** | 비어 있는 "(백업 제거됨)" 절을 "낡은 키트 파일 제거" 로 바꾼다. 이전 `installed.json` 이 있을 때만 키트 디렉토리를 지우고, 커맨드 명단 차이를 지운다. 설정 이전(절 4b) 다음이고 복사(절 8~) 전이다 | 이전 명단은 절 17 이 `installed.json` 을 덮기 전에만 읽을 수 있다 |
| **serena 블록** | `lib/extend.sh` 에 `hk_ext_fragment_sync <fragment> <local-cfg>` 를 둔다. install 은 config.sh·settings.sh 처럼 키트의 extend.sh 를 source 한다 | 블록 문구가 한 곳에 있다. extend.sh 는 source 만으로 부작용이 없다(함수 정의와 변수 하나) |
| **블록 교체·쓰기** | awk 결과를 임시 파일에 쓰고, 기존 파일에 내용만 덮어쓴다(`cat tmp > file`) | 권한 보존. 31-03 의 settings.json 과 같은 방식 |
| **update.sh** | 보존 장치를 모두 지우고 install 을 한 번 부른다 | 사용자 영역을 install 이 쓰지 않으니 복원할 것이 없다 |
| **회귀 테스트** | `tests/test-update-inplace.sh` 신설. 성공 기준 4 의 6 케이스 + 성공 기준 5 + 권한·블록·백업. 헬퍼는 이 파일 안에 둔다 | phase 성공 기준을 기존 설치 상태 fixture 로 고정 |

## Proposed Changes

#### [MODIFY] `install.sh`
- extend.sh source
- 절 3.5 "이미 설치됨" 경고 문구: "제자리 갱신합니다 — 버전별 정리·점검까지 하려면 update.sh"("이미 설치됨" 은 유지 — test-preflight)
- 절 4 설치 계획: "기존 설치가 있으면 키트 디렉토리를 비우고 다시 복사, 키트에서 빠진 커맨드 삭제" 줄
- 절 7: 낡은 키트 파일 제거 (요구사항 1·2)
- 절 8: `.harness-kit/lib` 생성 제거
- 절 11b: pre-commit 블록 교체 (요구사항 4·5)
- 절 15: `CLAUDE.md` 내용만 덮어쓰기, fragment 복사 뒤 `hk_ext_fragment_sync` (요구사항 3·5)
- 절 17: 같은 버전이면 `installedAt` 유지 (요구사항 6)

#### [MODIFY] `sources/bin/lib/extend.sh`
`_extend_fragment_inject` 가 경로 인자를 받게 하고, `hk_ext_fragment_sync` 를 추가한다. `sdd extend` 동작은 그대로다.

#### [MODIFY] `update.sh`
요구사항 7. 머리 주석의 "동작" 절도 바꾼다.

#### [MODIFY] `cleanup.sh`
머리 주석에 순서 계약(요구사항 8)을 적는다.

#### [MODIFY] `sources/migrations/0.4.0.sh`
머리 주석의 호출 경로와 "layout migration 은 update.sh 에서 처리됨" 문구를 고친다.

#### [NEW] `tests/test-update-inplace.sh`
아래 검증 계획 케이스 1~10.

#### [MODIFY] 기존 테스트
- `tests/test-update.sh`: 시나리오 B 가 없는 .harness-kit/harness.config.json 을 검사한다. 지금은 jq 가 없을 때의 대체 분기로 통과한다 → `.claude/harness.json` 의 `backlogDir` 로 바꾼다. 머리 주석 "update.sh = uninstall + install" 도 고친다.
- `update.sh`·`install.sh` 재실행을 가정하는 그 밖의 테스트 — 깨지는 것만 고친다.

#### [MODIFY] 문서
- `docs/decisions/ADR-010-*.md`: Status 에 31-04 구현을 기록한다. Decision 의 "파생 내용" 검토 항목을 재생성으로 확정하고, `.claude/rules/` 비채택을 Alternatives 에 넣는다.
- `backlog/phase-31.md`: 결정 기록 3행(serena 재생성, `.claude/rules/` 비채택, 자기 동기화 범위)
- `backlog/queue.md`: Icebox "self re-sync" 해소, uninstall `.gitignore` 잔존 줄 신규 등록
- `docs/wiki/components/install-update.md`: 진입점·install 표(절 7·11b·15·17), "update 의 보존 장치" 절 → "update = install 재실행", 원본↔사본 절(자기 동기화), 변경 이력, 반복·미결 1·2·3 처분, 기술 부채(Stop·Notification 해소, 31-02 틈 해소, uninstall `.gitignore` 신규)
- `docs/wiki/components/state-config.md`: 반복·미결 1(update 설정 초기화) 처분
- `docs/wiki/threads.md`, `docs/wiki/log.md`
- `README.md`: 명령 요약의 `update.sh` 설명, "사용자 보존" 절(키트 소유 파일은 교체됨, serena 블록 재생성)
- `docs/release-strategy.md`: 절차 2 의 `installed.json` 수동 갱신 → `./update.sh --yes .`

#### [MODIFY] 사본 동기화
`.harness-kit/bin/lib/extend.sh`

#### [MODIFY] `.harness-kit/installed.json`
자기 동기화(`./install.sh --yes .`) 결과 — 손으로 관리하던 커맨드 명단이 낡아 있던 것을 실제 명단으로 맞춤(수동 검증 3 에서 발견).

## 검증 계획

```bash
bash tests/test-update-inplace.sh
bash tests/run.sh
./.harness-kit/bin/sdd doctor
```

`test-update-inplace.sh` 케이스 (설치 fixture = `make_fixture`, 각 케이스 뒤 `update.sh --yes`):
1. **키트 hook 변경 전달 (①)**: 키트 Stop hook 명령을 `… --old` 로 바꿈 → 키트 명령 집합이 fragment 와 같고 각 1번, 바꾼 명령 없음
2. **사용자 hook 보존 (②)**: 사용자 Stop hook, 사용자 PreToolUse 그룹(matcher `Read`), 키트 Bash 그룹 안 사용자 hook → 각각 정확히 1번
3. **설정 보존 (③)**: 이미 옮겨진 `.claude/harness.json`(precheck·models)·`.claude/harness.local.json`(uxMode)이 바이트 단위로 같다
4. **0.22.0 설치 이전 (성공 기준 5)**: 준비 상태는 다음과 같다.
   - `installed.json`: uxMode text·directorMode true·precheck 2개·extensions.serena
   - .harness-kit/harness.config.json: hk- prefix·models
   - state: kitVersion·phase
   - 기대: 프로젝트 파일에 backlogDir·specsDir·precheck·models, 로컬 파일에 uxMode·directorMode·extensions, `installed.json` 은 메타 키만, state 의 phase 유지·kitVersion 없음, `backlog/` 가 새로 생기지 않음, serena 블록 있음
5. **키트에서 뺀 파일 제거 (④)**: `installedCommands` 에 `hk-retired-x` 추가 + 파일 생성, `.harness-kit/hooks/old-hook.sh`·`bin/lib/old.sh`·`agent/old.md` 생성, 사용자 커맨드 `my-cmd.md` → 뒤의 넷은 없고 `my-cmd.md` 는 있으며 현재 키트 커맨드는 모두 있음. `install.sh --yes` 재실행으로도 같은 결과
6. **serena 블록 (⑤)**: 로컬 설정에 serena 기록 + 블록 → 블록 정확히 1번, 블록을 뺀 나머지 = 키트 원본. 기록 없으면 fragment = 키트 원본
7. **멱등 (⑥)**: 케이스 1·2·6 상태로 update 2회 → `.git` 을 뺀 전 파일의 경로·권한·cksum 스냅샷이 같다
8. **권한**: `settings.json`·`CLAUDE.md` 644 → 644, pre-commit 실행 권한 유지
9. **pre-commit 블록 교체**: 블록 안을 옛 명령으로 바꾸고 블록 밖에 사용자 줄 → 블록 1개, 안은 현재 내용, 사용자 줄 있음
10. **복원 단계 없음**: update 뒤 `.harness-*backup-*` 디렉토리 0개, state(임의 키 포함) 바이트 단위로 같음

수동 검증 시나리오 (phase 통합 시나리오 1·2):
1. scratch 에 `git archive v0.22.0` 키트로 설치한다.
   - 준비: uxMode text, precheck 1개, models, serena 기록과 블록, 사용자 Stop·PreToolUse hook, 키트 Stop hook 명령 변경
   - 새 키트로 `update.sh --yes` 실행
   - 기대: 사용자 설정·hook·serena 블록이 남고, 키트 Stop hook 은 새 값이며, 설정은 범위에 맞는 파일에, `installed.json` 은 메타만 있다
2. 1 직후 update 를 한 번 더 → 변경 0. 이어서 uninstall → 키트 소유만 제거되고 사용자 hook·설정·state·산출물이 남는다.
3. 이 저장소에 `./install.sh --yes .` → `git status` 추적 변경 0, `sdd doctor` 원본↔사본 일치.

## 롤백 계획

- 코드: `git revert`. 되돌린 키트는 다시 uninstall → install → 복원 update 로 돌아간다. 사용자 데이터는 install 이 쓰지 않는 파일에 있으므로 영향 없음.
- 이미 지워진 낡은 키트 파일은 키트 소유라 복구 대상이 아니다. 필요하면 옛 키트로 install 한다.

## ADR 후보

- [x] ADR 가치 있는 결정 있음 → ADR-010 Status·Decision·Alternatives 갱신 (새 ADR 아님 — 파생 내용 처리 확정, `.claude/rules/` 비채택)
- [ ] 없음

## ✅ Definition of Done

- [ ] 모든 테스트 PASS
- [ ] `walkthrough.md` 와 `pr_description.md` 작성 및 ship commit
- [ ] `spec-31-04-update-inplace` 브랜치 push 완료
