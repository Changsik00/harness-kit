# refactor(spec-x-notify-opt-in): install notify channels only on request

## 📋 Summary

### 배경 및 목적

알림을 쓰지 않는 프로젝트에도 루트에 `telegram.sh`, `discord.sh`, `.env.*.example` 이 생기고, 지워도 update 할 때마다 되살아났습니다. 이제 필요한 채널만 켭니다.

```bash
sdd extend telegram            # 켜기
sdd extend telegram --remove   # 끄기
```

### 주요 변경 사항
- [x] 기본 설치에서 루트 알림 파일 4개, 알림 hook, 알림 권한을 뺌
- [x] 켠 채널은 update 해도 유지되고, 끈 채널은 되살아나지 않음
- [x] 옛 설치본은 첫 update 때 한 번 정리: 토큰 파일이 있는 채널은 켜진 채로 옮기고, 없으면 루트 파일을 지움
- [x] 루트 파일은 키트가 만든 내용과 같을 때만 덮거나 지움. 토큰 파일은 건드리지 않음

### Phase 컨텍스트
- **Phase**: 없음 (spec-x)

## ⚠️ 업데이트할 때 알아둘 것

- **스크립트 경로 변경**: `.harness-kit/bin/notify*.sh` → `.harness-kit/extras/notify/`
- **런처를 커밋해 둔 팀**: 토큰이 없는 사람이 update 하면 `telegram.sh` 삭제가 git 변경으로 보입니다.
- **`.harness-kit/` 을 커밋하는 팀**: 새 키트 파일을 pull 로 받은 사람은 자동으로 켜지지 않으므로 각자 `sdd extend` 로 켜야 합니다.

## 🎯 Key Review Points

1. **파일 삭제 조건** (`sources/bin/lib/extend-notify.sh`): 내용이 다르면 남기고 알립니다.
2. **옛 설치본 판정** (`install.sh` 절 7·12b): `bin/` 을 비우기 전에 확인합니다. 한 번만 적용되어야 끈 채널이 다시 켜지지 않습니다.
3. **로컬 설정 편집**: `.claude/settings.local.json` 에서 키트 명령과 정확히 같은 항목만 더하고 뺍니다. JSON 이 깨져 있으면 고치지 않습니다.

## 🧪 Verification

```bash
bash tests/test-extend-notify.sh
bash tests/run.sh
```

- ✅ 전체 테스트 105개 통과 (새 테스트의 확인 항목 48개 포함)
- ✅ 실제 v0.24.1 설치본 update: 토큰이 없으면 정리, 있으면 유지
- ✅ 이 저장소에 update 적용
- 실제 Telegram·Discord 발송은 확인하지 않았고, 가짜 `curl` 로 호출 주소까지 확인했습니다.

## 📦 Files Changed

- 🆕 `sources/bin/lib/extend-notify.sh`, `tests/test-extend-notify.sh`
- 🚚 알림 스크립트 6개 → `sources/extras/notify/`
- 🛠 `install.sh`, `uninstall.sh`, `sources/bin/sdd`, `sources/bin/lib/extend.sh`, settings 조각 2개, 문서
- 🗑 이 저장소 루트의 `telegram.sh`, `discord.sh`, `.env.*.example`

## ✅ Definition of Done

- [x] 모든 테스트 통과
- [x] `walkthrough.md`, `pr_description.md` 작성

## 🔗 관련 자료

- Walkthrough: `specs/spec-x-notify-opt-in/walkthrough.md`
- 관련 ADR: ADR-007 (extend opt-in), ADR-010 (파일 소유권)

🤖 Generated with [Claude Code](https://claude.com/claude-code)
