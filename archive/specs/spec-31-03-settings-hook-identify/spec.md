# spec-31-03: settings.json 키트 항목 식별 — hook 은 명령 경로로, 뺀 권한은 은퇴 목록으로

## 📋 메타

| 항목 | 값 |
|---|---|
| **Spec ID** | `spec-31-03` |
| **Phase** | `phase-31` |
| **Branch** | `spec-31-03-settings-hook-identify` |
| **Base 브랜치** | `phase-31-update-by-overwrite` |
| **상태** | Planning |
| **타입** | Fix |
| **작성일** | 2026-12-14 |
| **소유자** | changsik |

## 배경 및 문제 정의

### 현재 상황

`.claude/settings.json` 은 키트 항목과 사용자 항목이 섞인 파일이다 (ADR-010 소유권 표 "섞인 파일").

| 처리 | 지금 동작 | 위치 |
|---|---|---|
| install 머지 — hooks | **이벤트 이름 단위**로 키트가 권위: 키트 fragment 가 쓰는 이벤트(PreToolUse·Notification·Stop·SessionStart)는 통째로 키트 값, 나머지 이벤트만 사용자 값 보존 | `install.sh` 절 13 |
| install 머지 — permissions | allow·ask·deny 각각 합집합(`unique`) | `install.sh` 절 13 |
| uninstall | `del(.hooks)` — 사용자 hook 까지 전부 삭제, permissions 는 전부 보존 | `uninstall.sh` 절 3 |
| update | 1a 에서 PreToolUse·SessionStart 를 뺀 이벤트를 백업 → uninstall → install → 4b 에서 `.hooks + $saved` 로 덮음 | `update.sh` 1a·4b |

키트 fragment 가 지금까지 등록한 hook 명령은 git 이력상 24종이다. 하나(`echo 'IMPORTANT: … /hk-align …' >&2`)를 빼면 모두 키트 디렉토리 경로(`.harness-kit/hooks/`·`.harness-kit/bin/`, phase-09 이전 `scripts/harness/hooks/`·`scripts/harness/bin/`)로 시작한다.

### 문제점

1. **같은 이벤트 안 사용자 hook 소실** (audit Pattern B): 사용자가 PreToolUse 등 키트 이벤트에 넣은 hook 은 install 이 이벤트를 통째로 바꾸며 사라진다.
2. **uninstall 이 사용자 hook 을 지운다**: `del(.hooks)`.
3. **키트가 뺀 권한이 기존 설치에 영원히 남는다** — 2026-12-14 재현: 0.6.3 키트로 설치 → 지금 키트로 `update.sh --yes` → `deny` 에 `Edit(~/**)`·`Write(~/**)`(#96 이 "오버브로드 deny" 로 고친 규칙), `Bash(git reset --hard:*)`·`Bash(git rebase --onto:*)`(spec-25-04 가 deny 대신 `check-irreversible` 의 모드 차등 — auto 차단·attended 경고 — 으로 바꾼 규칙)가 그대로 남음. 고친 내용이 기존 사용자에게 가지 않는다. 키트 fragment 이력상 빠진 권한은 34개(allow 27·ask 2·deny 5).
4. **install 머지 뒤 `settings.json` 권한이 600 이 된다**: `mktemp` 임시 파일을 `mv` 로 옮겨서(재현: 위 update 후 `-rw-------`). git 추적 파일의 모드가 바뀐다.

(키트 Stop·Notification hook 변경이 update 로 되돌아가는 문제는 update.sh 4b 때문이라 이 spec 으로 고쳐지지 않는다 — 31-04 에서 4b 자체를 지운다.)

### 해결 방안

ADR-010 소유권 표의 `settings.json` 행을 구현한다. **키트 항목을 이벤트 이름이 아니라 명령으로 식별**해 그 항목만 교체·제거하고, 다른 항목은 어느 이벤트·어느 matcher 그룹에 있든 보존한다. 권한은 **은퇴 목록**(키트가 과거에 넣었다 뺀 권한)으로 기존 설치에서 걷어낸다. 식별·머지 로직은 공통 함수 하나로 install·uninstall 이 같이 쓴다.

## 요구사항

1. **키트 hook 식별 규칙** — 다음 중 하나면 키트 항목:
   - (a) 명령에 키트 hook 디렉토리 경로가 들어 있음: `.harness-kit/hooks/` 또는 옛 `scripts/harness/hooks/` (앞에 `$CLAUDE_PROJECT_DIR`·절대경로·`bash ` 가 붙어도 인식)
   - (b) 명령이 현재 fragment 의 명령과 정확히 같음 (예: `.harness-kit/bin/sdd status --brief 2>/dev/null || true`, `/hk-align` 안내 echo)
   - (c) 명령이 은퇴 목록의 hook 명령과 정확히 같음 (예: `scripts/harness/bin/sdd status --brief 2>/dev/null || true`)
2. **install 머지 — hooks**: 모든 이벤트의 모든 matcher 그룹에서 키트 항목을 지운다(빈 그룹·빈 이벤트는 제거). 그 뒤 fragment 의 각 이벤트에 키트 그룹을 앞에, 남은 사용자 그룹을 뒤에 둔다. 그룹의 다른 필드(`matcher`·`timeout` 등)는 그대로.
3. **install 머지 — permissions**: 은퇴 목록의 권한을 사용자 파일에서 지운 뒤, fragment 권한과 합집합 (지금처럼 `unique`). 은퇴 목록에 없는 사용자 권한은 그대로.
4. **그 밖의 키**(`env`·`model`·`statusLine` 등)는 손대지 않는다.
5. **uninstall**: `del(.hooks)` → 요구사항 1 로 키트 hook 만 제거(빈 그룹·이벤트 제거, `.hooks` 가 비면 키 삭제). permissions 는 지금처럼 보존.
6. **멱등**: install 을 두 번 연속 실행하면 `settings.json` 이 바이트 단위로 같다.
7. **파일 모드 보존**: 머지·제거 뒤 `settings.json` 의 모드가 원래대로 (임시 파일 내용을 기존 파일에 써 넣는 방식).
8. **은퇴 목록 누락 방지**: 키트 저장소 테스트가 fragment 의 git 이력과 대조한다 — 과거 fragment 의 모든 hook 명령은 요구사항 1 로 식별되고, 과거에 있었고 지금 없는 모든 권한은 은퇴 목록에 있어야 한다. 현재 fragment 의 모든 명령도 식별돼야 한다. git 이력이 없으면(얕은 clone) 그 검사만 건너뛴다.
9. **`update.sh` 는 손대지 않는다** (phase 결정 — 1a·4b 는 31-04 에서 지울 코드). 결과적으로 update 경로에서도 PreToolUse·SessionStart 의 사용자 hook 은 보존된다(uninstall 이 남기고 install 이 보존, 4b 는 이 두 이벤트를 건드리지 않음). Stop·Notification 되돌림은 31-04 까지 남는다.
10. **회귀 0**: 전체 테스트 PASS.

## Out of Scope

- `update.sh` 1a·4b 제거, Stop·Notification 되돌림 해소 → spec-31-04
- uninstall 의 권한 제거 — 키트 권한과 사용자가 같은 값을 둔 권한을 구분할 수 없어, 지우면 사용자 것까지 지운다. 지금 정책("사용자 권한은 보존")을 유지
- 설치 명단(`installedPermissions`)으로 권한 관리 — 아래 🛑 대안
- `.claude/settings.local.json` — 키트가 쓰지 않음
- 사용자가 고친 키트 hook 명령 보존 — 키트 항목은 키트 소유라 교체된다 (hook 동작은 hook 모드 설정으로 바꾼다)

## 🛑 사용자 검토 필요

> [!IMPORTANT]
> - [ ] **권한 관리 방식** (phase 결정 기록의 "미정" 행) — **은퇴 목록** 제안: 키트가 넣었다 뺀 권한을 키트 안 목록으로 두고 install 이 지운다. 상태가 없어 기존 설치(전부 명단 없음)에 바로 효과가 있고, 누락은 git 이력 대조 테스트가 잡는다. 대안 ① 설치 명단(`installedPermissions` — 키트가 실제로 더한 것만 기록): 정확하지만 기존 설치엔 명단이 없어 은퇴 목록이 어차피 필요하고 코드가 두 배. 대안 ② 합집합 유지: 문제 3 이 계속됨
> - [ ] **은퇴 권한 제거의 부작용 수용** — 사용자가 같은 규칙을 일부러 둔 경우(예: `deny Bash(git reset --hard:*)` 를 직접 원함)도 지운다. 구분할 방법이 없다. 대신 install 이 지운 권한을 출력해 사용자가 볼 수 있게 한다
> - [ ] **식별 범위: hook 디렉토리 경로 + 정확 일치** (요구사항 1) — `.harness-kit/bin/` 까지 경로 규칙에 넣지 않는다: 사용자가 직접 만든 hook 이 `sdd` 를 부르면 지워지기 때문. 대가로 사용자가 키트의 `sdd status --brief` 명령을 고치면 식별되지 않아 두 번 실행된다(무해). `.harness-kit/hooks/` 에 사용자 스크립트를 두면 키트 항목으로 본다 — 키트 소유 디렉토리라서(31-04 에서 통째 교체)
> - [ ] **uninstall 수정** — phase 결정 기록은 "update·uninstall 은 31-04 까지 손대지 않음" 이지만 phase 의 31-03 방향성은 "uninstall `del(.hooks)` → 키트 항목만" 이다. 제안: 고친다. 그 결정의 취지는 31-04 에서 지울 임시 보존 장치를 만들지 않는 것인데, 이 변경은 31-04 뒤에도 남는 uninstall 의 최종 동작이다. update 경로 결과는 같거나 나아진다(요구사항 9)

> [!WARNING]
> - [ ] **기존 설치의 `settings.json` 이 install·update 한 번에 바뀐다** — 은퇴 권한 삭제, 키트 그룹 순서. 추적 파일이라 git diff 로 보인다(커밋 대상). phase ship 의 CHANGELOG 에 명시
> - [ ] **이 저장소**: `.claude/settings.json` 은 지금 fragment 와 같고 은퇴 권한 0개(2026-12-14 확인)라 바뀌는 것이 없어야 한다 — 실행 결과로 확인

## 핵심 전략

```mermaid
flowchart LR
  U["사용자 settings.json"] --> S["키트 항목 제거<br/>(hook: 식별 규칙 a·b·c<br/>권한: 은퇴 목록)"]
  F["fragment"] --> S
  R["settings.retired.json"] --> S
  S -->|install| M["키트 그룹 + 남은 사용자 그룹<br/>권한 합집합"]
  S -->|uninstall| X["남은 사용자 항목만"]
```

| 컴포넌트 | 전략 | 이유 |
|:---:|:---|:---|
| **공통 함수** | `sources/bin/lib/settings.sh` 신설 — `hk_settings_merge <settings> <fragment> <retired>`, `hk_settings_strip <settings> <fragment> <retired>`. 식별은 jq `def` 하나 | install·uninstall 이 같은 식별을 써야 install 이 남긴 것을 uninstall 이 정확히 지운다 |
| **은퇴 목록** | `sources/claude-fragments/settings.retired.json` — `permissions`(allow·ask·deny) + `hookCommands`. fragment 옆에 둬 함께 고친다 | 키트 데이터라 코드에 박지 않음. 권한을 뺄 때 같은 디렉토리에서 보임 |
| **누락 방지** | 테스트가 `git log` 로 과거 fragment 를 모두 읽어 대조 | 사람이 목록 추가를 잊어도 테스트가 실패 |
| **쓰기** | 임시 파일에 jq 결과 → 기존 파일에 내용만 덮어씀(`cat tmp > file`) | 모드·소유자 보존 (문제 4) |
| **uninstall 경로** | `uninstall.sh` 가 자기 위치에서 `KIT_DIR` 을 구해 `sources/bin/lib/settings.sh` 를 source | uninstall 은 항상 키트 루트에서 실행됨(get.sh·안내 문구 확인) |

## Proposed Changes

#### [NEW] `sources/bin/lib/settings.sh`
`hk_settings_merge`·`hk_settings_strip`. source 만으로 부작용 없음. jq 필요 — install 은 이미 jq 를 필수로 검사(절 3), uninstall 은 지금처럼 jq 가 없으면 이 단계를 건너뜀. bash 3.2.

#### [NEW] `sources/claude-fragments/settings.retired.json`
은퇴 권한 34개(git 이력 대조 결과), 은퇴 hook 명령(`scripts/harness/bin/sdd status --brief 2>/dev/null || true` 등 — hook 디렉토리 경로가 아닌 옛 명령).

#### [MODIFY] `install.sh`
- `sources/bin/lib/settings.sh` source
- 절 13: jq 인라인 머지 → `hk_settings_merge`. 지운 은퇴 권한을 출력
- Preflight(절 3.5) 문구 "기존 hooks 설정 있음 (키트가 덮어씀)" → "키트 항목만 교체, 사용자 hook 보존"
- 설치 계획(절 4) `settings.json` 줄 문구

#### [MODIFY] `uninstall.sh`
- `KIT_DIR` 계산, settings.sh source
- 절 3: `del(.hooks)` → `hk_settings_strip`(hooks 만). 머리 주석·출력 문구

#### [MODIFY] 테스트
- [NEW] `tests/test-settings-kit-entries.sh` — 아래 검증 계획 1~9
- `tests/test-install-settings-hook.sh`(spec-15-06): 이벤트 단위 가정 문구·단언 중 깨지는 것만
- 그 밖에 settings 를 가정한 테스트(`test-update-stateful`·`test-fixture-lib`·`test-e2e-auto-mode`·`test-plan-accept-parity`) — 깨지는 것만

#### [MODIFY] 문서
- `docs/decisions/ADR-010-*.md`: Status 에 권한 결정(은퇴 목록) 기록, 열린 질문 해소
- `backlog/phase-31.md`: 결정 기록 "permissions 관리" 행 확정, "update·uninstall 손대지 않음" 행에 31-03 uninstall 예외 기록
- `docs/wiki/components/install-update.md`: install 표 `settings.json` 행·기술 부채(같은 이벤트 사용자 hook) 처분, 변경 이력
- `README.md`: "사용자 보존" 절 — hook 은 키트 항목만 교체, 사용자 hook 스크립트는 `.harness-kit/hooks/` 밖에

#### [MODIFY] 사본 동기화
`.harness-kit/bin/lib/settings.sh` (`sources/bin` 은 install 이 통째 복사하므로 원본↔사본 검사 대상).

## 검증 계획

```bash
bash tests/test-settings-kit-entries.sh
bash tests/run.sh
./.harness-kit/bin/sdd doctor
```

`test-settings-kit-entries.sh` 케이스:
1. 새 설치: `settings.json` 의 hooks = fragment 의 hooks, permissions = fragment 의 permissions
2. 사용자 항목 보존: PreToolUse `Bash` 키트 그룹 안에 사용자 hook 1개(Pattern B), 사용자 PreToolUse 그룹(matcher `Read`), 사용자 Stop hook, 사용자 PostToolUse 이벤트, `env`·`model` 키 → install → 전부 남고, 키트 명령은 각각 정확히 1번
3. 고친 키트 명령: Stop 의 `.harness-kit/hooks/post-commit-verify.sh` 를 `"$CLAUDE_PROJECT_DIR"/.harness-kit/hooks/post-commit-verify.sh --x` 로 바꿈 → install → 바꾼 명령 없음, fragment 명령 1번
4. 옛 경로: `scripts/harness/hooks/check-branch.sh`, `scripts/harness/bin/sdd status --brief 2>/dev/null || true` → install → 없음
5. 은퇴 권한: `deny Edit(~/**)`·`deny Bash(git reset --hard:*)`·`allow Bash(zsh:*)` + 사용자 권한 `allow Bash(make:*)` → install → 은퇴 3개 없음, `Bash(make:*)` 있음, 출력에 지운 권한 표시
6. 멱등: 케이스 2 설정으로 install 2회 → `settings.json` cksum 같음
7. 모드: `settings.json` 644 → install 후 644
8. uninstall: 케이스 2 설정으로 install 뒤 uninstall → 키트 명령 0개, 사용자 hook(Pattern B 포함)·`env` 남음, permissions 불변. 사용자 hook 이 없으면 `.hooks` 키 없음
9. 이력 대조(요구사항 8): 현재·과거 fragment 의 모든 hook 명령이 식별됨, 과거에만 있던 권한 ⊆ 은퇴 목록. git 이력 없으면 건너뜀(표시)

수동 검증:
1. 0.6.3 키트 설치 scratch 프로젝트(2026-12-14 재현본)에 새 키트로 `update.sh --yes` → 은퇴 권한 4개(deny) 없음, 파일 모드 유지
2. 이 저장소 `.claude/settings.json` 에 머지 함수를 적용 → 변경 없음

## 롤백 계획

- 코드: `git revert`. 되돌린 키트는 다시 이벤트 단위 머지로 돌아간다(데이터 손실 없음).
- 이미 지운 은퇴 권한: 다시 필요하면 사용자가 `settings.json` 에 직접 추가(지운 목록은 install 출력에 있음).

## ADR 후보

- [x] ADR 가치 있는 결정 있음 → ADR-010 의 열린 질문(권한 관리)을 Status 에 결정으로 기록 (새 ADR 아님)
- [ ] 없음

## ✅ Definition of Done

- [ ] 모든 테스트 PASS
- [ ] `walkthrough.md` 와 `pr_description.md` 작성 및 ship commit
- [ ] `spec-31-03-settings-hook-identify` 브랜치 push 완료
