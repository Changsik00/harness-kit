# fix(spec-x-hook-input-delivery): Claude Code hook 이 실제로 동작하게 고치기

## 📋 Summary

### 배경 및 목적

키트의 Claude Code hook 9개가 **첫 버전부터 입력을 받지 못해 조용히 통과**하고 있었습니다. 그래서 문서가 "차단" 이라고 말하는 main 직접 커밋과 auto 모드의 비가역 명령이 실제로는 막히지 않았습니다. 시크릿과 Plan Accept 는 git pre-commit 에서도 검사해 커밋 시점에는 동작했습니다.

테스트 8개가 실제와 다른 방식(환경변수)으로 입력을 넣어 왔기 때문에 드러나지 않았습니다.

### 주요 변경 사항

| | 이전 | 이후 |
|---|---|---|
| 입력 | 환경변수 (Claude Code 가 주지 않음) | stdin JSON |
| 등록 경로 | 상대 경로 — 하위 폴더에서 실행 안 됨 | `"$CLAUDE_PROJECT_DIR"/…` |
| 경고 | stderr — 모델에 안 보임 | `additionalContext` (항목당 300자) |
| 감지 | `git commit` 으로 시작하는 명령만 | `&&`·`;`·줄바꿈 뒤도 |
| main 에서 push | 전부 차단 | 태그·다른 브랜치 push, 저장소 첫 커밋은 통과 |

- [x] 커밋 메시지 판정 수정: macOS 에서 제목을 `x`·`2`·`7` 에서 자르던 오류, scope 없는 형식, 본문 `-m`
- [x] 체크박스 0개일 때 오류 출력, 프로젝트 밖 파일 오경고 수정
- [x] 설치된 설정을 실제 입력으로 실행하는 테스트 추가, `RCA-002` 기록

### Phase 컨텍스트

- **Phase**: 없음 (Solo Spec). phase-32 의 spec-32-01 설계 중 발견했고, spec-32-01 의 커밋 안내 기능이 이 수정에 의존합니다.

## 🎯 Key Review Points

1. **main 차단이 실제로 켜집니다.** Claude 가 실행하는 커밋·push 만 막고, 터미널에서 직접 하는 커밋은 막지 않습니다. 프로젝트별로 `.claude/settings.json` 의 `env` 에 `HARNESS_HOOK_MODE_BRANCH=warn` 을 넣어 경고로 바꿀 수 있습니다.
2. **`sources/hooks/check-branch.sh`**: `cd` 로 옮긴 위치를 따라가 그 저장소 기준으로 판정합니다. 위치를 알 수 없거나 키트가 없는 저장소면 통과합니다.
3. **설치된 프로젝트는 update 해야 고쳐집니다.** 옛 상대 경로 명령은 update 가 교체하고 사용자 hook 은 남깁니다(테스트 케이스 12).

## 🧪 Verification

### 자동 테스트
```bash
bash tests/test-hook-live-input.sh
bash tests/run.sh
```

**결과 요약**:
- ✅ `test-hook-live-input`: 65개 통과
- ✅ 전체 94개 통과, 실패 0

### 수동 검증 시나리오
1. **실제 Claude Code 세션, 하위 폴더, auto**: `git reset --hard` 와 main 커밋 → 차단, 사유가 모델에 보임
2. **실제 세션, governed**: 같은 명령 → 실행되고 경고가 모델에 보임
3. **지난 세션 명령 2,840개 재생**: 글자만 보고 막은 main 차단 0건, 메시지 오경고 32건 → 3건
4. **Linux 컨테이너**: 커밋 메시지 판정 11개가 macOS 와 같음 (다른 hook 은 Linux 에서 확인하지 않음)

## 📦 Files Changed

### 🆕 New Files
- `tests/test-hook-live-input.sh`, `tests/lib/hook-input.sh`: 등록된 명령을 실제 입력으로 실행
- `docs/rca/RCA-002-hook-input-never-delivered.md`: 원인과 막는 장치

### 🛠 Modified Files
- `sources/hooks/_lib.sh`: 입력, 프로젝트 위치, 경고 전달, git 명령 감지
- `sources/hooks/check-*.sh` 8개: 공통 감지 사용과 위 오류 수정
- `sources/claude-fragments/`: 등록 경로, 은퇴 목록
- `tests/` 기존 11개: 실제 입력 방식으로 교체, 옛 경로 조건 정정
- `README.md`, `docs/wiki/`, `backlog/queue.md`
- `.harness-kit/`, `.claude/settings.json`: 설치본 동기화

**Total**: 43 files changed

## ✅ Definition of Done

- [x] 모든 테스트 통과
- [x] 실제 Claude Code 세션에서 차단·경고 확인
- [x] `walkthrough.md`·`pr_description.md` ship commit 완료
- [ ] lint — shellcheck 미설치로 실행하지 않음

## 🔗 관련 자료

- Walkthrough: `specs/spec-x-hook-input-delivery/walkthrough.md`
- RCA: `docs/rca/RCA-002-hook-input-never-delivered.md`
- 관련 ADR: `docs/decisions/ADR-009-governance-by-reliability-and-blast-radius.md`

🤖 Generated with [Claude Code](https://claude.com/claude-code)
