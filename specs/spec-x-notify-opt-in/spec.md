# spec-x-notify-opt-in: 알림 채널(Telegram / Discord)을 옵션으로

## 📋 메타

| 항목 | 값 |
|---|---|
| **Spec ID** | `spec-x-notify-opt-in` |
| **Phase** | 없음 (spec-x) |
| **Branch** | `spec-x-notify-opt-in` |
| **Base 브랜치** | `main` |
| **상태** | Planning |
| **타입** | Refactor (이미 있는 기능의 기본값을 끔) |
| **작성일** | 2026-12-21 |
| **소유자** | changsik |

## 배경 및 문제 정의

### 현재 상황

`install.sh` 는 알림을 쓰는지 묻지 않고 다음을 모두 설치한다.

| 위치 | 파일 |
|---|---|
| 프로젝트 루트 | `telegram.sh`, `discord.sh`, `.env.telegram.example`, `.env.discord.example` |
| `.harness-kit/bin/` | `notify.sh`, `notify-telegram.sh`, `notify-discord.sh` |
| `.harness-kit/hooks/` | `notify-on-input-wait.sh` |
| `.claude/settings.json` | `Notification`·`Stop` hook 등록, `notify-telegram.sh` 실행 권한 |

### 문제점

1. 알림을 쓰지 않는 프로젝트에도 루트에 파일 4개가 생긴다.
2. 지워도 `update.sh` 가 install 을 다시 실행하므로 업데이트할 때마다 되살아난다.
3. 토큰이 없어도 응답이 끝나거나 입력을 기다릴 때마다 hook 이 실행되어 대화 기록을 읽는다.

### 해결 방안

기본으로는 설치하지 않고 `sdd extend telegram` / `sdd extend discord` 로 켠다. 켠 채널은 개인·기기 설정에 기록해 업데이트해도 유지한다. 옛 설치본은 첫 업데이트 때 한 번 정리한다.

## 요구사항

1. **기본 설치**: 루트의 4개 파일, 알림 hook 등록, 알림 권한이 생기지 않는다. `.harness-kit/bin`·`hooks` 에도 알림 스크립트가 없다.
2. **켜기** `sdd extend <telegram|discord>`: 그 채널의 런처와 `.env.<채널>.example` 만 루트에 만들고, hook 을 등록하고, 켠 것을 기록한다. 두 번 실행해도 결과가 같다. `--dry-run` 은 아무것도 쓰지 않는다.
3. **끄기** `sdd extend <채널> --remove`: 그 채널의 파일과 기록을 지운다. 남은 채널이 없으면 hook 등록도 지운다.
4. **유지**: install·update 를 다시 실행해도 켠 채널은 켜져 있고, 끈 채널은 `.env.<채널>` 이 남아 있어도 다시 켜지지 않는다.
5. **옛 설치본의 첫 업데이트** (`.harness-kit/bin/notify.sh` 가 있으면 옛 설치본으로 판단, 한 번만 적용):
   - `.env.<채널>` 이 있으면 그 채널을 켠다.
   - 없으면 루트의 런처와 `.example` 을 지우고 무엇을 지웠는지 알린다.
   - `settings.json` 의 옛 hook 과 권한을 지운다.
6. **지우기의 안전**: 런처와 `.example` 은 키트가 만든 내용과 똑같을 때만 지운다. 다르면 남기고 알린다. 업데이트·끄기·uninstall 에 모두 적용한다.
7. **토큰의 안전**: `.env.telegram` / `.env.discord` 는 만들거나 고치거나 지우지 않는다. `.gitignore` 의 보호 줄은 켜지 않아도 계속 넣는다.
8. **uninstall**: 루트 파일과 hook 등록을 지운다. 켠 기록은 다른 개인 설정처럼 남는다.
9. `--no-hooks` 로 설치하면 hook 을 등록하지 않는다. `--dry-run` 설치는 아무것도 쓰지 않는다.
10. bash 3.2 호환.

## Out of Scope

- `bb-pr` / `/hk-pr-bb` 의 옵션화
- 알림 본문, 중복 차단, 채널 선택 규칙 변경
- 런처 없이 채널을 고르는 방식 (루트에 `.sh` 를 아예 두지 않는 방법. 필요하면 후속으로)
- Slack 등 새 채널

## 🛑 사용자 검토 필요

> [!IMPORTANT]
> - [ ] **켠 기록과 hook 등록은 개인 설정에 둔다.** 토큰이 사람마다 다르기 때문이다. 기록은 `.claude/harness.local.json`, hook 은 `.claude/settings.local.json` 에 넣는다. 둘 다 git 에 올라가지 않으므로 팀원은 각자 켠다.

> [!WARNING]
> - [ ] **스크립트 위치가 바뀐다.** `.harness-kit/bin/notify*.sh` 를 직접 부르는 자동화는 `.harness-kit/extras/notify/` 로 고쳐야 한다. CHANGELOG 에 적는다.
> - [ ] **런처를 git 에 커밋한 팀**: 토큰이 없는 사람이 업데이트하면 `telegram.sh` 삭제가 git 변경으로 보인다. 팀에서 계속 쓰려면 그 삭제를 커밋하지 않아야 한다.

## 핵심 전략

| 컴포넌트 | 전략 | 이유 |
|:---:|:---|:---|
| **원본 위치** | 알림 파일 6개를 `sources/extras/notify/` 로 모으고 `.harness-kit/extras/notify/` 에 복사 | 설치된 프로젝트에서 키트 저장소 없이 켤 수 있음. 쓰지 않으면 어디에도 연결되지 않은 보관 파일 |
| **실행** | hook 과 헬퍼는 보관 위치에서 바로 실행 | 켤 때 복사할 것이 루트 파일 2개뿐 |
| **기록** | `extensions.<채널>` | serena 와 같은 자리, 기존 설정 함수 재사용 |
| **hook 등록** | `.claude/settings.local.json` 에서 명령이 정확히 같은 항목만 추가·삭제 | 사용자의 다른 로컬 설정을 보존 |
| **재적용** | install 이 기록을 읽어 켜기와 같은 함수를 호출 | 켜기와 업데이트의 결과가 갈라지지 않음 |

## Proposed Changes

#### [MOVE] `sources/extras/notify/`
`sources/bin/notify*.sh` 3개, `sources/hooks/notify-on-input-wait.sh`, `sources/root/*.sh` 2개를 옮긴다. 깊이가 달라지므로 프로젝트 루트 계산과 헬퍼 경로를 고친다. `.env.*.example` 내용은 스크립트 안의 함수로 만든다. 저장소에 `.env*` 원본을 두지 않는 원칙을 유지한다.

#### [NEW] `sources/bin/lib/extend-notify.sh`
켜기, 끄기, 재적용, 옛 설치본 판정, 내용이 같은지 확인하고 지우는 함수. `sdd`, `install.sh`, `uninstall.sh` 가 함께 쓴다.

#### [MODIFY] `sources/bin/lib/extend.sh`, `sources/bin/sdd`
`telegram`·`discord` 대상과 도움말 추가. 원본↔사본 비교와 부산물 점검에 `extras` 추가.

#### [MODIFY] `install.sh`
절 12b 의 무조건 설치를 없애고 `extras` 복사와 재적용으로 바꾼다. 키트 디렉토리를 비우기 전에 옛 설치본인지 확인한다. `.gitignore` 에 `.claude/settings.local.json` 을 추가하고 설치 계획 출력을 고친다.

#### [MODIFY] `uninstall.sh`
루트 파일은 내용을 확인하고 지운다. 로컬 설정의 알림 hook 을 지우고, 새 `.gitignore` 줄은 남긴다.

#### [MODIFY] `sources/claude-fragments/settings.json.fragment`, `settings.retired.json`
알림 hook 과 권한을 빼고, 권한은 은퇴 목록에 넣는다.

#### [MODIFY] 문서
`README.md`, `sources/commands/hk-extend.md`, `sources/CLAUDE.md`, `docs/project-guide.md`, `docs/wiki/components/install-update.md`, `docs/wiki/components/hooks.md`, `CHANGELOG.md`

#### [NEW] `tests/test-extend-notify.sh`

#### 도그푸딩
이 저장소에 `update.sh` 를 실행한다. 토큰 파일이 없으므로 루트의 4개 파일이 지워져야 한다.

## 검증 계획

```bash
bash tests/test-extend-notify.sh
bash tests/run.sh
```

자동 테스트가 확인할 것:
1. 새로 설치 → 루트 파일, hook, 권한 없음
2. telegram 켜기 → telegram 파일만 생김, 두 번 실행해도 같음, 사용자의 로컬 설정 보존
3. 켠 뒤 update → 유지 / 끈 뒤 update → `.env.telegram` 이 있어도 꺼진 상태 유지
4. 0.24.1 모양의 설치본 update → 토큰 유무에 따라 유지 또는 정리
5. 사용자가 고친 `telegram.sh`, 토큰을 적어 둔 `.example` → 지우지 않음
6. `.env.*` 는 모든 과정에서 바이트까지 같음
7. uninstall, `--no-hooks`, `--dry-run`
8. 네트워크 호출을 가짜 `curl` 로 바꿔 hook 이 새 위치에서 메시지를 보내는지 확인

수동 검증: 이 저장소에서 `update.sh` 실행 → 루트에 알림 파일이 없고 `sdd doctor` 에 새 경고가 없음.

## 롤백 계획

- 키트: `git revert` 후 `update.sh` 를 실행하면 루트 파일과 `settings.json` 의 hook 이 다시 생긴다.
- 알림을 켠 프로젝트는 되돌리기 전에 `sdd extend <채널> --remove` 를 실행한다. 그러지 않으면 `settings.local.json` 에 없는 파일을 가리키는 hook 이 남는다.

## ADR 후보

- [ ] ADR 가치 있는 결정 있음
- [x] 없음 — 기존 opt-in 원칙(ADR-008)과 소유권 원칙(ADR-010)의 적용

## ✅ Definition of Done

- [ ] 모든 테스트 PASS
- [ ] `walkthrough.md` 와 `pr_description.md` 작성 및 ship commit
- [ ] `spec-x-notify-opt-in` 브랜치 push 완료
