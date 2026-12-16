# spec-x-hook-input-delivery: Claude Code hook 이 실제로 동작하게 고치기

## 📋 메타

| 항목 | 값 |
|---|---|
| **Spec ID** | `spec-x-hook-input-delivery` |
| **Phase** | 없음 (Solo Spec). phase-32 의 spec-32-01 은 그동안 멈춘다 |
| **Branch** | `spec-x-hook-input-delivery` |
| **Base 브랜치** | `main` |
| **상태** | Planning |
| **타입** | Fix |
| **작성일** | 2026-12-16 |
| **소유자** | changsik |

## 배경 및 문제 정의

### 현재 상황

키트는 Claude Code 의 PreToolUse hook 으로 규약을 강제한다고 안내한다(README "자동 강제", constitution §10.1). hook 은 `.claude/settings.json` 에 등록되고 `_lib.sh` 의 `hook_tool_input` 으로 실행할 명령이나 파일 경로를 읽는다.

### 문제점

2026-12-15~16 에 실제 Claude Code 2.1.347 세션과 지난 세션 기록으로 확인했다.

| # | 원인 | 확인한 방법 | 결과 |
|---|---|---|---|
| 1 | **입력을 못 받는다.** hook 은 환경변수 `CLAUDE_TOOL_INPUT_*` 를 읽는데 Claude Code 는 stdin JSON 으로 준다 | 실제 세션에서 hook 이 받은 환경변수와 stdin 을 기록 | hook 9개가 빈 입력으로 조용히 통과 |
| 2 | **하위 폴더로 가면 실행되지 않는다.** 등록된 명령이 상대 경로다 | 실제 세션에서 `cd sub` 뒤 명령 실행 | 상대 경로 hook 은 기록 없음, `$CLAUDE_PROJECT_DIR` 로 등록한 hook 은 정상 |
| 3 | **경고가 모델에 안 보인다.** warn 은 stderr + 종료 코드 0 이다 | 실제 세션에서 표식 문자열을 출력 | stderr 는 안 보임, `additionalContext` 는 보임, 차단(exit 2) 사유는 보임 |
| 4 | **커밋의 절반을 놓친다.** `git commit` 으로 *시작하는* 명령만 본다 | 지난 세션 명령 2,840개(중복 포함) 재생 | 커밋이 든 144개 중 77개만 해당. 나머지는 `cd … && git commit` 등 |

그 결과 문서가 "차단" 이라고 말하는 것 중 **main 직접 커밋 차단**과 **auto 모드의 비가역 명령 차단**(ADR-009)이 동작하지 않는다. 시크릿·Plan Accept 검사는 git pre-commit 에서도 돌아 커밋 시점에는 동작한다. settings 의 `deny` 목록은 이 문제와 무관하다.

**왜 8개월 동안 몰랐나**: 입력 방식은 첫 버전(2026-04-09, `8d90fcc`)부터 같았다. 테스트 8개가 환경변수로 입력을 넣어 통과했다. 2026-05-23 spec-x-check-secrets-dual-mode(#149)가 "환경변수를 미제공" 하는 증상을 봤지만 우회하고 넘어갔다.

**실제로 켜면 드러나는 문제**: 한 번도 실행되지 않은 코드라 오류가 남아 있다.

| hook | 문제 | 켜졌을 때 |
|---|---|---|
| check-commit-msg | macOS `sed` 가 `\x27` 을 지원하지 않아 메시지를 `x`·`2`·`7` 에서 자름 | 정상 커밋에 오경고 |
| check-commit-msg | `chore: …` 처럼 scope 없는 형식을 위반으로 봄. 키트가 안내하는 update·release 커밋이 이 형식 | 키트 안내대로 해도 경고 |
| check-task-checkbox | 미완료가 0개면 값이 `0\n0` 이 되어 정수 비교 오류 | 오류 출력 |
| check-branch | main 에서 하는 `git push` 를 전부 막음 | 릴리스 절차의 `git push origin vX.Y.Z` 가 막힘 |
| check-branch | 커밋이 하나도 없는 새 저장소의 첫 커밋도 막음 | 새 프로젝트 시작 불가 |
| check-plan-accept, check-scope | 프로젝트 밖 파일(임시 파일 등)도 production 코드로 봄 (구현 중 발견) | 임시 파일을 쓸 때마다 오경고 |

### 해결 방안

입력·경로·출력 세 전달 경로를 실제 Claude Code 방식으로 고치고, 켜졌을 때 정상 작업을 막는 오류를 함께 고친다. 테스트는 **설치된 `settings.json` 에 등록된 명령 그대로, 실제와 같은 입력으로** 실행하게 바꿔 같은 종류의 문제가 다시 숨지 못하게 한다.

## 요구사항

1. **입력**: `hook_tool_input` 이 stdin JSON 의 `.tool_input` 에서 읽는다. 환경변수 입력은 없앤다 — 두 방식이 남으면 테스트가 다시 실제와 어긋난다. git hook 모드(`HARNESS_GIT_HOOK_MODE=1`)와 터미널 입력에서는 stdin 을 읽지 않아 멈추지 않는다.
2. **경로**: fragment 의 키트 명령을 모두 `"$CLAUDE_PROJECT_DIR"/.harness-kit/…` 로 등록한다. 공백이 든 경로에서도 동작한다. `_lib.sh` 의 `HARNESS_ROOT` 는 Claude Code 에서 부르면 `$CLAUDE_PROJECT_DIR`, git hook 이면 지금처럼 현재 폴더다. 기존 설치는 update 로 교체되고 옛 명령이 중복으로 남지 않는다.
3. **출력**: warn 은 종료 코드 0 과 함께 `hookSpecificOutput.additionalContext` 로 내용을 보낸다. git hook 모드는 지금처럼 stderr 다. 차단은 지금처럼 exit 2 + stderr 다. 긴 항목(실행한 명령 등)은 300자에서 자른다 — 경고가 대화를 차지하지 않게 (구현 중 발견).
4. **git 명령 감지**: `git commit`·`git push` 를 명령 시작뿐 아니라 `&&`·`||`·`;`·줄바꿈 뒤에서도 감지한다. 공통 헬퍼 하나로 만들어 hook 6개가 같이 쓴다.
   - 문서화된 우회 `HARNESS_HOOK_MODE=off git commit …` 와 의도적 미감지인 `git -C` 는 그대로 통과한다.
5. **check-branch**
   - push 는 대상이 명시되고 그것이 `main`·`master`·`HEAD` 가 아니면(태그, 다른 브랜치) 통과한다. `--tags` 만 있는 push 도 통과한다.
   - 커밋이 없는 저장소의 첫 커밋은 통과한다.
   - 브랜치는 명령이 실행될 폴더 기준으로 판정한다. 명령 앞에서 `cd` 로 옮기면 그 폴더 기준이고, 변수라서 알 수 없거나 키트가 없는 저장소면 통과한다.
6. **check-commit-msg**: macOS·Linux 에서 같은 결과를 낸다. scope 없는 `<type>: <설명>` 도 허용한다. 여러 줄 메시지와 heredoc 은 첫 줄로 판정한다.
7. **check-task-checkbox**: 미완료 0개를 정상 처리한다.
   - check-plan-accept·check-scope 는 프로젝트 밖 파일을 검사하지 않는다.
8. **기본 모드는 바꾸지 않는다**: block 은 block, warn 은 warn 그대로다.
9. **재발 방지**
   - 설치된 fixture 의 `settings.json` 에서 명령을 꺼내, 하위 폴더에서, 실제와 같은 JSON 으로 실행해 차단·경고를 확인하는 테스트를 둔다.
   - 어떤 hook·테스트도 `CLAUDE_TOOL_INPUT` 을 쓰지 않고, fragment 의 키트 명령이 모두 `$CLAUDE_PROJECT_DIR` 로 시작하는지 검사한다.
10. **RCA 기록**: 같은 원인의 2번째 발견이므로(agent.md §10) `docs/rca/RCA-002` 를 쓴다.

## Out of Scope

- 다른 hook 이벤트의 안 보이는 메시지: SessionStart 의 `/hk-align` 안내, `post-commit-verify` 의 되돌림 알림. 원인은 3번과 같지만 켜는 방식(압축 직후에도 안내할지 등)을 따로 정해야 한다 → Icebox
- 사람이 터미널에서 직접 하는 main 커밋 차단 (hook 은 Claude Code 의 명령만 본다)
- `check-irreversible` 감지 패턴 조정. 2,840개 중 5개만 걸렸고 그중 4개는 파일로 쓰는 글자에 걸린 오탐이다. auto 에서는 멈추는 쪽이 안전하다
- `check-secrets` 자기 파일 오탐(#241), phase-32 의 작업
- 릴리스(0.23.1) — 머지 뒤 별도 절차

## 🛑 사용자 검토 필요

> [!IMPORTANT]
> - [ ] **main 차단이 실제로 켜진다.** 설치된 프로젝트들의 main 에는 2026-06 이후 PR 번호 없는 커밋이 약 100개 있다(누가 했는지는 구분하지 못함). 문서의 규약대로 `block` 을 유지하는 것을 제안한다. Claude 가 main 에 커밋하려 하면 막히고, 사용자가 직접 하는 커밋은 막지 않는다.
> - [ ] 프로젝트에 따라 main 에 바로 커밋하고 싶으면 `.claude/settings.json` 의 `env` 에 `HARNESS_HOOK_MODE_BRANCH=warn` 을 넣는다.

> [!WARNING]
> - [ ] 설치된 프로젝트는 update 해야 고쳐진다. 그 전까지 auto 모드는 쓰지 않는 것이 안전하다.
> - [ ] update 뒤에는 경고 hook 의 내용이 Claude 의 대화에 들어간다(커밋·push·편집 때 몇 줄).

## 핵심 전략

```mermaid
flowchart LR
  CC[Claude Code] -- "stdin JSON" --> L[_lib.sh]
  CC -- "$CLAUDE_PROJECT_DIR" --> S[settings.json 명령]
  S --> H[hook]
  L --> H
  H -- "block: exit 2 + stderr" --> CC
  H -- "warn: additionalContext" --> CC
  G[git pre-commit] -- "HARNESS_GIT_HOOK_MODE=1" --> H
```

| 컴포넌트 | 전략 | 이유 |
|:---:|:---|:---|
| **입력** | stdin 만, 환경변수 제거 | 실제와 다른 길이 남아 있으면 테스트가 거짓으로 통과한다 |
| **경로** | `$CLAUDE_PROJECT_DIR` | 실제 세션에서 폴더 이동 뒤에도 동작을 확인했다. 기존 식별 규칙(`lib/settings.sh`)이 이 형태를 이미 인식한다 |
| **감지** | 구간 시작 패턴 | 재생 결과 143/144 감지, 글자만 보고 잡은 것은 1종 |
| **main 차단 위치** | PreToolUse 유지 | pre-commit 으로 옮기면 사람의 커밋까지 막는다 |
| **테스트** | 등록된 명령 + 실제 입력 | hook 파일을 직접 부르는 테스트는 원인 1·2 를 잡지 못한다 |

## Proposed Changes

#### [MODIFY] `sources/hooks/_lib.sh`
stdin JSON 입력, `HARNESS_ROOT` 결정, warn 출력, git 명령 감지 헬퍼, 실행 폴더 기준 브랜치.

#### [MODIFY] `sources/hooks/check-branch.sh`
요구사항 4·5.

#### [MODIFY] `sources/hooks/check-commit-msg.sh`
요구사항 4·6.

#### [MODIFY] `sources/hooks/check-task-checkbox.sh`
요구사항 4·7.

#### [MODIFY] `sources/hooks/check-test-passed.sh`, `sources/hooks/check-diff-size.sh`, `sources/hooks/check-secrets.sh`
공통 감지 헬퍼 사용, 옛 입력 방식을 설명하는 주석 정정.

#### [MODIFY] `sources/hooks/check-plan-accept.sh`, `sources/hooks/check-scope.sh`
프로젝트 밖 파일 통과.

#### [MODIFY] `sources/claude-fragments/settings.json.fragment`
키트 명령을 `"$CLAUDE_PROJECT_DIR"/…` 로.

#### [MODIFY] `sources/claude-fragments/settings.retired.json`
hook 폴더 밖의 옛 명령(`.harness-kit/bin/sdd status --brief …`) 등록 — update 가 지우도록.

#### [NEW] `tests/test-hook-live-input.sh`
요구사항 1~7·9.

#### [NEW] `tests/lib/hook-input.sh`
실제와 같은 JSON 을 만들어 hook 을 부르는 테스트 헬퍼.

#### [MODIFY] `tests/test-check-secrets-dual-mode.sh`, `tests/test-e2e-lifecycle.sh`, `tests/test-e2e-auto-mode.sh`, `tests/test-plan-accept-parity.sh`, `tests/test-mode-auto.sh`, `tests/test-turbo-mode.sh`, `tests/test-turbo-hooks.sh`, `tests/test-stop-rules.sh`
환경변수 입력을 헬퍼로 교체. 기대 결과는 바꾸지 않는다.

#### [MODIFY] `tests/test-settings-kit-entries.sh`, `tests/test-update-inplace.sh`
옛 상대 경로를 그대로 적은 조건을 새 등록 명령에 맞춤. 그대로 두면 검사 대상을 못 찾고 통과한다.

#### [MODIFY] `tests/run.sh`
세션 hook 에서 돌 때 `CLAUDE_PROJECT_DIR` 이 fixture 로 새지 않게 함.

#### [NEW] `docs/rca/RCA-002-hook-input-never-delivered.md`
원인, 발생 2건, 막는 장치.

#### [MODIFY] `docs/wiki/components/hooks.md`, `docs/wiki/index.md`
입력·출력·경로 방식, 반복·미결, RCA 목록.

#### [MODIFY] `README.md`
hook 설명과 FF 안내, main 차단 조정 방법.

#### [MODIFY] `backlog/queue.md`
Icebox: 안 보이는 다른 이벤트 메시지 2건.

#### [MODIFY] `.harness-kit/`, `.claude/settings.json`
설치본 동기화 (`./update.sh --yes .` 결과).

## 검증 계획

```bash
bash tests/test-hook-live-input.sh
bash tests/test-stop-rules.sh
bash tests/test-settings-kit-entries.sh
bash tests/run.sh
```

`test-hook-live-input.sh` — 설치한 fixture 의 `settings.json` 명령을 그대로 실행:
1. auto 에서 `git reset --hard` → exit 2, governed → exit 0 + `additionalContext`
2. main 에서 `git commit` → exit 2. 기능 브랜치 → 통과
3. 1·2 를 하위 폴더와 공백이 든 경로에서 반복
4. 복합 명령: `git add . && git commit`, `cd <프로젝트> && git commit`, 줄바꿈 → 감지 / `HARNESS_HOOK_MODE=off git commit`, `git -C … commit` → 통과
5. main 에서 `git push origin v1.0.0`·`--tags`·다른 브랜치 → 통과 / `git push`·`git push origin main`·`git push origin HEAD` → 차단
6. 첫 커밋 전 저장소 → 통과. 키트 없는 저장소로 `cd`, 변수 경로로 `cd` → 통과
7. 커밋 메시지: `feat(spec-x-foo): add 27`, 작은따옴표, heredoc, `chore: release 0.23.1` → 침묵 / `update stuff` → 경고
8. 미완료 체크박스 0개 → 침묵, 1개 → 경고
9. Plan Accept 전 `src/app.ts` 편집 → 경고, 문서 편집 → 침묵
10. stdin 이 없거나 깨진 JSON, git hook 모드 → 멈추지 않고 종료
11. 정적 검사: `CLAUDE_TOOL_INPUT` 0건, fragment 키트 명령 전부 `$CLAUDE_PROJECT_DIR`
12. 옛 설치 → update → 옛 상대 경로 명령 0개, 사용자 hook 유지

수동 검증:
1. 임시 프로젝트에 설치한 뒤 실제 Claude Code 세션(`claude -p`, 작은 모델)에서 — 하위 폴더로 이동 후 auto 의 비가역 명령(모의 실행)과 main 커밋이 막히고, 경고 문구가 모델에 보이는지 확인한다.
2. 지난 세션 명령을 고친 hook 에 다시 재생 — 정상 작업을 막는 건이 없는지 확인하고 수치를 `walkthrough.md` 에 적는다.

## 롤백 계획

- `git revert` 후 `./update.sh --yes .`. settings 의 키트 명령은 명령 경로로 식별해 교체하므로 되돌려도 중복되지 않는다. state·사용자 설정 영향 없음.
- 급하면 프로젝트별로 `HARNESS_HOOK_MODE_<이름>=warn|off`.

## ADR 후보

- [ ] ADR 가치 있는 결정 있음
- [x] 없음 — 원인과 막는 장치는 RCA-002 에 남긴다

## ✅ Definition of Done

- [ ] 모든 테스트 PASS (전체 회귀 0)
- [ ] 실제 Claude Code 세션에서 차단·경고 확인
- [ ] `sdd doctor` 원본↔사본 일치, 새 경고 0건
- [ ] `walkthrough.md` 와 `pr_description.md` 작성 및 ship commit
- [ ] `spec-x-hook-input-delivery` 브랜치 push 완료
