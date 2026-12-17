# fix(spec-x-check-accuracy): 검사와 기록이 사실과 다르게 말하던 문제 고치기

## 📋 Summary

### 배경 및 목적

0.24.0 을 정리하면서 찾은 작은 버그 3개입니다. 셋 다 **조용히 틀렸습니다** — 검사는 통과했다고 하고, 기록은 진행 중이라고 했습니다. 과거에 한 번 이상 손댄 버그들이라 다시 나면 실패하는 테스트를 함께 넣었습니다.

### 주요 변경 사항

- [x] **시크릿 검사**: 줄 전체의 모양이 아니라 **이름에 대입된 값**으로 판정합니다. JSON 이나 같은 줄에 다른 변수가 있어도 잡고, 타입 선언·환경변수 읽기 같은 평범한 코드는 막지 않습니다. 걸린 곳을 `파일:줄` 로 알립니다(값은 적지 않음)
- [x] **큰 커밋 경고**: `git add … && git commit` 을 한 명령으로 써도 나옵니다. Claude hook 에서 git pre-commit 으로 옮겼습니다
- [x] **시크릿을 지워도 다시 막히던 것**: 고친 파일을 `git add … && git commit` 하면 옛 스테이징을 보고 계속 막았습니다. 이제 커밋되는 내용으로 판정합니다
- [x] **테스트 기록 경고**: `sdd test passed && git commit` 에 "기록이 오래됨" 이라고 잘못 경고하지 않습니다
- [x] **`sdd phase done`**: phase 파일의 상태 칸도 `Done (날짜)` 로 바꿉니다. 지난 파일 19개를 정정했습니다
- [x] 작업 중 찾아 함께 고친 것: 한글 폴더의 `.env` 가 통과하던 것, git 색 출력을 항상 켜 두면 시크릿 패턴 검사가 모두 꺼지던 것, hook 하나만 끄는 설정(`HARNESS_HOOK_MODE_<이름>=off`)이 듣지 않던 것

### 이 머신의 저장소 이력에 대입한 결과

| | 전 | 후 |
|---|---|---|
| 큰 저장소 A — 막히는 커밋 (834개 중) | 96 | 67 |
| 큰 저장소 B — 막히는 커밋 (2,535개 중) | 111 | 48 |
| 놓치던 줄을 새로 잡음 | | 14 |

풀린 줄은 모두 이유(코드의 식, 빈 값, 변수 등)가 분류됐습니다. 지금 막는 줄의 대부분은 테스트 파일의 가짜 비밀번호입니다.

## 🎯 Key Review Points

1. **시크릿 판정 규칙** (`sources/hooks/check-secrets.sh` 의 `find_secrets`): 코드 파일에서 따옴표 없는 값은 시크릿으로 보지 않습니다. 단 문자열·주석 안에 붙여 쓴 것(접속 문자열)과 식에 적은 기본값(`|| '…'`, `.default('…')`)은 막습니다.
2. **알고 계실 변화**: 큰 커밋 경고가 터미널에서 직접 하는 커밋에도 나옵니다(막지는 않음). git pre-commit 이 없는 프로젝트(husky·lefthook 등)에서는 나오지 않습니다.
3. **RCA 2건**: [RCA-005](docs/rca/RCA-005-secret-judged-by-whole-line.md)(시크릿 판정, 2번째), [RCA-006](docs/rca/RCA-006-hook-runs-before-command.md)(명령 실행 전 상태로 판정, 3번째). 막는 장치가 이 PR 에 들어 있어 `resolved` 로 적었습니다. 내용을 확인해 주세요.

## 🧪 Verification

### 자동 테스트
```bash
bash tests/run.sh
```

**결과 요약**:
- ✅ 전체 테스트 102개 모두 통과
- ✅ 새 테스트 3개(`test-check-secrets-values` 107, `test-hook-before-run` 37, `test-sdd-phase-done-status` 19)는 고치기 전 코드에서 실패하는 것을 먼저 확인. Linux 에서도 통과

### 수동 검증 시나리오
1. **0.24.0 을 설치한 프로젝트를 update**: 옛 등록이 사라지고 사용자 hook 은 남음. 한 명령으로 쓴 900줄 커밋에 경고 한 번
2. **설치된 프로젝트 8개(0.6.2~0.22.0)의 복사본을 update**: 모두 통과
3. **실제 Claude 세션**: 같은 커밋의 경고가 Claude 에게 보임
4. **5만 줄 커밋**: 시크릿 검사 1.1초

## 📦 Files Changed

### 🆕 New Files
- `tests/test-check-secrets-values.sh`, `tests/test-hook-before-run.sh`, `tests/test-sdd-phase-done-status.sh`: 같은 버그를 막는 테스트
- `docs/rca/RCA-005-*.md`, `docs/rca/RCA-006-*.md`
- `specs/spec-x-check-accuracy/`

### 🛠 Modified Files
- `sources/hooks/`: `check-secrets.sh`, `check-diff-size.sh`, `check-test-passed.sh`, `pre-commit.sh`, `_lib.sh`
- `sources/claude-fragments/settings.json.fragment`: 크기 검사의 Claude hook 등록 제거
- `sources/bin/sdd`: `phase done`
- `archive/backlog/phase-*.md` 19개: 상태 칸만
- `README.md`, `docs/wiki/`, `backlog/queue.md`, 설치 사본(`.harness-kit/`, `.claude/`)

**Total**: 49 files changed

## ✅ Definition of Done

- [x] 모든 테스트 통과
- [x] `walkthrough.md` ship commit 완료
- [x] `pr_description.md` ship commit 완료
- [x] 사용자 검토 요청 알림 완료

## 🔗 관련 자료

- Walkthrough: `specs/spec-x-check-accuracy/walkthrough.md`
- 관련 과거 수정: #158, #253, #256

🤖 Generated with [Claude Code](https://claude.com/claude-code)
