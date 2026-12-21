# Walkthrough: spec-x-notify-opt-in

## 📌 결정 기록

| 이슈 | 선택지 | 결정 | 이유 |
|---|---|---|---|
| 켠 기록의 자리 | 프로젝트 설정 / 개인 설정 | 개인 설정 `extensions.<채널>` | 토큰이 사람마다 다름. serena 와 같은 자리 |
| hook 등록의 자리 | `settings.json` / `settings.local.json` | `settings.local.json` | 공유 파일에 넣으면 켠 사람 때문에 팀원에게도 hook 이 등록됨 |
| 알림 스크립트의 자리 | `bin`·`hooks` 유지 / `extras/notify` | `extras/notify` 로 모음 | 켜기 전에는 어디에도 연결되지 않은 보관 파일임이 드러남. 켤 때 복사할 것이 루트 파일 2개뿐 |
| 옛 설치본 처리 시점 | 매 update / 첫 update 한 번 | 한 번 (`bin/notify.sh` 가 있을 때) | 매번 토큰 유무로 판단하면 `--remove` 로 끈 채널이 되살아남 |
| 루트 파일 지우기 | 이름으로 / 내용이 같을 때만 | 내용이 같을 때만 | 직접 고친 런처나 `.example` 에 적어 둔 토큰을 잃지 않음. 덮어쓸 때도 같은 기준 |
| `.gitignore` | 켤 때만 / 항상 | `.claude/settings.local.json` 을 항상 추가 | Claude Code 는 자기가 만들 때만 무시 목록에 넣음 |

## 💬 사용자 협의

- **주제**: 설치할 때마다 생기는 쓰지 않는 `.sh` 파일을 매번 지우고 있음
  - **합의**: 알림 채널을 옵션으로 바꾸고 필요할 때 켠다. `bb-pr` 은 이번 범위에서 제외 (Plan Accept 2026-12-21)

## 🧪 검증 결과

### 자동화 테스트
- **명령**: `tests/test-*.sh` 전체를 저장소 사본 10개에 나눠 실행 (일부 테스트가 저장소 파일을 고쳤다 되돌리므로 한 폴더에서 동시에 돌리지 않음)
- **결과**: ✅ 105개 모두 통과. 새 테스트 `tests/test-extend-notify.sh` 는 구현 전 48개 중 31개 실패 → 구현 후 48개 통과

### 수동 검증
1. **Action**: 실제 v0.24.1 로 설치한 프로젝트를 update (토큰 파일 없음)
   - **Result**: 루트 알림 파일 4개 제거, `settings.json` 에 알림 항목 없음
2. **Action**: 같은 조건에서 `.env.telegram` 이 있는 프로젝트를 update
   - **Result**: telegram 파일만 남고 `settings.local.json` 에 hook 등록, discord 파일 제거
3. **Action**: 이 저장소에 `./update.sh --yes .`
   - **Result**: 루트 알림 파일 4개 제거, `sdd doctor` 원본↔사본 일치

실제 Telegram·Discord 로의 발송은 확인하지 않았다. 가짜 `curl` 로 각 채널 주소를 호출하는 것까지 확인했다.

## 🔍 발견 사항

- `sources/bin/sdd` 를 고친 커밋부터 도그푸딩 커밋 전까지는 원본↔사본 일치를 보는 테스트 3개가 실패한다. 마지막 커밋에서는 모두 통과한다.
