# spec-x-check-accuracy: 검사와 기록이 사실과 다르게 말하는 문제 고치기

## 📋 메타

| 항목 | 값 |
|---|---|
| **Spec ID** | `spec-x-check-accuracy` |
| **Phase** | 없음 (Solo Spec) |
| **Branch** | `spec-x-check-accuracy` |
| **Base 브랜치** | `main` |
| **상태** | Planning |
| **타입** | Fix |
| **작성일** | 2026-12-17 |
| **소유자** | changsik |

## 배경 및 문제 정의

### 현재 상황

0.24.0 을 정리하면서 찾은 작은 버그 3개를 묶는다. 셋 다 **조용히 틀린다** — 검사는 통과했다고 하고, 기록은 진행 중이라고 한다.

### 문제점

**1. `check-secrets` 가 시크릿을 놓치고, 시크릿이 아닌 코드는 막는다.**

지어낸 값으로 24가지 줄을 넣어 보았다(2026-12-17). 13가지가 틀렸다.

| | 예 (값은 지어낸 것) | 현재 |
|---|---|---|
| 놓침 (7) | JSON 의 `"password": "<값>"` · 같은 줄의 앞이나 뒤에 다른 변수 대입(`HOST=$DB_HOST`)이나 예시 값(`mode=example`)이 있는 줄 | 통과 |
| 잘못 막음 (6) | TypeScript 타입 선언, `process.env` 읽기, 다른 객체의 값(`dto.…`) 넘기기, 설정 조회(`config.get(…)`), 빈 문자열, `null` 비교 | 차단 |

이 머신의 저장소 이력에 대입하면(개수만 셈) 큰 저장소 두 곳에서 커밋의 4%(111/2,535)와 11%(96/834)가 걸리고, 걸리는 줄의 40% 안팎이 코드의 따옴표 없는 값이다. 잘못 막히면 사람은 `--no-verify` 를 쓰게 되고, 그러면 다른 검사까지 꺼진다.

**2. `check-diff-size` 가 `git add … && git commit` 을 한 명령으로 쓰면 경고하지 않는다.** 901줄 커밋이 통과했다. 같은 이유로 `check-test-passed` 는 `sdd test passed && git commit` 에 "테스트 기록이 오래됨" 이라고 잘못 경고한다.

**3. `sdd phase done` 이 phase 파일의 상태 칸을 바꾸지 않는다.** archive 된 phase 32개 중 20개가 `Planning`·`In Progress` 로 남아 있었다(phase-32 는 손으로 고쳐 지금 19개). 완료 날짜도 UTC 로 적어, 한국 시각 오전 9시 전에 끝내면 하루 전 날짜가 된다(phase-32 가 그랬다).

### 원인과 과거 기록 (agent.md §10)

| 버그 | 원인 | 몇 번째 |
|---|---|---|
| 1 | 대입된 **값**을 보지 않고 **줄 전체**의 모양으로 판정한다. 예외 조건(변수·예시 값)이 줄 안의 아무 대입에나 맞으면 줄 전체를 넘기고, 값이 코드 표현식인지 문자열인지는 보지 않는다 | **2번째** — 2026-05-30 #158 이 변수 표기 오탐을 고치며 지금의 예외 조건을 넣었다 |
| 2 | Claude Code 의 PreToolUse hook 은 명령이 **실행되기 전**에 도는데, 그 명령이 끝난 뒤의 상태(스테이징, 테스트 기록)를 본다 | **3번째** — 2026-12-16 브랜치 이동(#253), 과거 버그 안내(dc2dee4) |
| 3 | `phase done` 이 `queue.md` 와 state 만 쓴다 | **2번째** — 2026-10-22 에 파일 4개를 손으로 고치고 명령은 고치지 않았다 |

### 해결 방안

시크릿은 이름 바로 뒤의 **값**으로 판정하고, 스테이징을 보는 크기 검사는 스테이징이 끝난 뒤 도는 git pre-commit 으로 옮기고, `phase done` 이 상태 칸까지 쓰게 한다. 각각 같은 유형이 다시 나면 실패하는 테스트를 둔다.

## 요구사항

1. `check-secrets` 가 위 24가지를 모두 기대대로 판정한다. 시크릿 이름의 목록과 다른 검사(AWS 키, Private Key, 토큰, `.env`)의 조건은 바꾸지 않는다. 단 사용자 git 설정(색, 한글 경로 표기)이 모든 검사를 조용히 끄는 것은 막는다 — 한글 폴더의 `.env` 가 통과하던 것을 구현 중에 찾았다.
2. 이력 비교에서 새 판정이 풀어 준 줄은 모두 이유(코드 표현식, 변수, 예시 값, 문장, 빈 값)로 분류되고, 분류되지 않는 줄이 0이다.
3. 커밋이 임계치를 넘으면 명령을 어떻게 이어 쓰든 크기 경고가 나온다. 한 커밋에 한 번만 나온다.
4. `sdd test passed` 나 `sdd run-test` 뒤에 이어 쓴 커밋에는 테스트 기록 경고가 나오지 않는다.
5. `sdd phase done` 이 상태 칸을 `Done (YYYY-MM-DD)` 로 바꾼다. 날짜는 현지 날짜이고 `queue.md` 와 같다.
6. 0.24.0 을 설치한 프로젝트를 update 하면 옛 크기 검사 등록이 사라지고 사용자 hook 은 남는다.
7. bash 3.2 와 macOS·Linux 의 awk 에서 같게 동작한다.

## Out of Scope

- 시크릿 이름 목록 늘리기(`token`, `passwd` 등)와 전용 도구(gitleaks 등) 도입
- 테스트 파일의 가짜 비밀번호 예외 처리 — 진짜가 섞일 수 있어 지금처럼 막는다
- `check-task-checkbox` 의 같은 유형(체크박스 수정과 push 를 한 명령으로) — 경고가 한 번 더 나올 뿐이라 한계로 적어 둔다
- 나머지 Icebox 항목

## 🛑 사용자 검토 필요

> [!IMPORTANT]
> - [ ] **잘못 막는 것도 함께 고친다.** 요청한 것은 "놓치는 것" 이지만, 그것만 고치면 타입 선언 같은 평범한 코드의 오차단이 더 늘어난다. 둘은 원인이 같다
> - [ ] **RCA 초안 2건을 쓴다** — RCA-005(시크릿 판정), RCA-006(실행 전 상태를 보는 hook). 앞의 것은 2번째, 뒤의 것은 3번째다(#253 의 브랜치 이동도 같은 원인 — 구현 중 커밋 안내로 확인). 막는 장치가 같은 PR 에 들어가므로 `resolved` 로 닫는다. 3번도 2번째지만 wiki 의 "phase 파일 상태" 스레드가 이미 기록을 맡고 있어 RCA 는 따로 쓰지 않는다

> [!WARNING]
> - [ ] **크기 경고가 터미널에서 직접 하는 커밋에도 나온다.** 지금은 Claude 의 커밋에만 나온다. 막지는 않는다
> - [ ] **git pre-commit 이 없는 프로젝트에서는 크기 경고가 나오지 않는다** (`core.hooksPath` 를 쓰는 husky·lefthook 등). `sdd doctor` 가 이미 그 상태를 알려 준다
> - [ ] **코드 파일에서 따옴표 없는 값은 시크릿으로 보지 않는다.** 코드에서는 따옴표 없이 문자열을 적을 수 없기 때문이다. `.env`·YAML·셸·문서 등 나머지 파일은 지금처럼 막는다 구현하면서 예외 둘을 더했다: 코드라도 문자열·주석 안에 붙여 쓴 것(접속 문자열)과 식에 적은 기본값(`|| '…'`, `.default('…')`)은 막는다. 이것 없이는 지금 막던 것을 새로 놓친다

## 핵심 전략

| 컴포넌트 | 전략 | 이유 |
|:---:|:---|:---|
| **시크릿** | 추가된 줄에서 이름을 모두 찾아 바로 뒤의 값을 하나씩 판정. 하나라도 시크릿이면 막음. 파일 확장자로 코드와 설정을 구분 | 줄 단위 예외가 원인이다. 예외 조건을 더하면 같은 일이 되풀이된다 |
| **크기 경고** | PreToolUse 등록을 빼고 git `pre-commit.sh` 에서 실행. 병합 커밋은 제외 | 스테이징이 끝난 뒤에 도는 유일한 자리다. 명령을 해석해 짐작하는 방식은 또 빠뜨린다 |
| **테스트 기록** | 커밋 앞에 `sdd test passed`·`run-test` 가 이어져 있으면 침묵 | 커밋 종류(docs 등)를 메시지로 봐야 해서 pre-commit 으로 옮길 수 없다 |
| **같은 유형 막기** | PreToolUse 로 등록된 hook 이 스테이징을 읽으면 pre-commit 에도 있어야 한다는 것을 테스트로 고정 | 새 hook 을 만들 때 같은 실수를 막는다 |
| **phase 상태** | `phase done` 이 첫 번째 상태 칸을 바꿈. 칸이 없으면 건드리지 않음 | 사람이 따로 고칠 자리를 없앤다 |

시제품으로 같은 이력에 대입한 결과(개수만): 막히는 커밋 111 → 55, 96 → 72. 놓치던 줄 17개를 새로 잡는다.

## Proposed Changes

#### [MODIFY] `sources/hooks/check-secrets.sh`
"일반 시크릿" 판정을 줄 단위 `grep -v` 에서 값 단위 awk 로 바꾼다.

#### [MODIFY] `sources/hooks/check-diff-size.sh`, `sources/hooks/pre-commit.sh`
크기 검사를 git pre-commit 에서 실행한다.

#### [MODIFY] `sources/claude-fragments/settings.json.fragment`
크기 검사의 PreToolUse 등록을 뺀다. 기존 설치의 등록은 install 이 키트 hook 을 교체하면서 사라진다.

#### [MODIFY] `sources/hooks/check-test-passed.sh`
이어 쓴 `sdd test passed`·`run-test` 를 알아본다.

#### [MODIFY] `sources/bin/sdd`
`phase done` 이 상태 칸을 쓰고 완료 날짜를 현지 날짜로 적는다.

#### [NEW] `tests/test-check-secrets-values.sh`, `tests/test-hook-before-run.sh`, `tests/test-sdd-phase-done-status.sh`

#### [MODIFY] `archive/backlog/phase-*.md` (19개)
상태 칸만 `Done (완료일)` 로 고친다. 날짜는 `queue.md` 의 완료 목록에서 가져오고, 날짜 기록이 없는 01·02·07 은 `Done` 으로만 적는다.

#### [NEW] `docs/rca/RCA-005-*.md`, `docs/rca/RCA-006-*.md`

#### [MODIFY] `README.md`, `docs/wiki/`, `backlog/queue.md`, `.harness-kit/`·`.claude/` 사본

## 검증 계획

```bash
bash tests/test-check-secrets-values.sh
bash tests/test-hook-before-run.sh
bash tests/test-sdd-phase-done-status.sh
bash tests/run.sh
```

수동 검증 시나리오:
1. 이 머신의 저장소 이력에 옛 판정과 새 판정을 대입해 개수를 비교 (값은 출력하지 않음) — 기대: 풀린 줄이 모두 이유로 분류됨
2. 0.24.0 을 설치한 임시 프로젝트를 이 브랜치로 update 하고 `git add … && git commit` 으로 큰 커밋 — 기대: 크기 경고 한 번, 사용자 hook 유지
3. 실제 Claude 세션에서 같은 커밋 — 기대: 경고가 Claude 에게 보임
4. Linux 컨테이너에서 시크릿 판정 표 실행 — 기대: macOS 와 같음

## 롤백 계획

- `git revert`. state 와 사용자 파일 영향 없음. 이미 update 한 프로젝트는 되돌린 버전으로 다시 update 하면 등록이 돌아온다.

## ADR 후보

- [ ] ADR 가치 있는 결정 있음
- [x] 없음 — 새 구조 결정이 아니라 기존 2층 구조(Claude hook / git pre-commit) 안에서 자리를 바로잡는다

## ✅ Definition of Done

- [ ] 모든 테스트 PASS
- [ ] `walkthrough.md` 와 `pr_description.md` 작성 및 ship commit
- [ ] `spec-x-check-accuracy` 브랜치 push 완료
