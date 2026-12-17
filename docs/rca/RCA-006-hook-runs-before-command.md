---
id: RCA-006
type: failure-pattern
date: 2026-12-17
severity: medium
status: resolved
sources:
  - specs/spec-x-check-accuracy/spec.md
linked:
  - "[[wiki/components/hooks]]"
updated: 2026-12-17
---

# RCA-006: hook 이 명령을 실행하기 전의 상태로 판정함

## 🔍 Symptom

명령을 `&&` 로 이어 쓰면 hook 의 판정이 달라진다. 알려야 할 때 조용하거나, 문제가 없는데 막거나 경고한다. 명령을 하나씩 따로 실행하면 정상이다.

**발생 이력**

| 날짜 | 근거 | 당시 처리 |
|---|---|---|
| 2026-12-16 | #253 — `git checkout -b x && git commit` 을 main 커밋으로 보고 막음 | check-branch 가 명령 안의 브랜치 이동을 따라가게 함 |
| 2026-12-16 | `dc2dee4` (#256) — `git add … && git commit` 에서 과거 버그 안내가 나오지 않음 | check-commit-msg 가 명령에 적힌 파일 이름을 읽게 함 |
| 2026-12-17 | 같은 명령의 901줄 커밋에 크기 경고가 없음 (재현). `sdd test passed && git commit` 에는 기록이 오래됐다고 잘못 경고. 시크릿을 지우고 `git add … && git commit` 해도 옛 스테이징을 보고 계속 막음 | 이 문서 |

## 🔁 Reproduction

```bash
seq 1 901 > a.txt
git add a.txt && git commit -m "test: a"     # Claude Code 에서 한 명령으로. 0.24.0: 크기 경고 없음
```

`git add` 를 먼저 따로 실행하면 경고가 나온다.

## 🎯 Root Cause

Claude Code 의 PreToolUse hook 은 명령이 **실행되기 전**에 한 번 돈다. 그런데 hook 은 그 명령이 **끝난 뒤의** 상태(브랜치, 스테이징, 테스트 기록)를 물었다. 명령의 앞부분이 그 상태를 바꾸면 답이 틀린다.

왜 세 번 났나: 앞의 두 번은 걸린 hook 하나만 고치고 **같은 방식으로 상태를 읽는 다른 hook 을 찾아보지 않았다.** hook 테스트도 hook 만 실행하고 명령은 이어서 실행하지 않아 드러나지 않았다.

## 🛡 Invariant Violated

> 커밋될 내용을 보는 검사는 커밋되는 순간의 내용을 본다. PreToolUse hook 은 명령이 바꿀 상태를 지금의 상태로 판정하지 않는다.

## 🚧 Prevention

- **막는 장치** (2026-12-17): 구조 — 크기 검사를 스테이징이 끝난 뒤 도는 git pre-commit 으로 옮겼다(`sources/hooks/pre-commit.sh`). 테스트 — `tests/test-hook-before-run.sh` 가 hook 을 돌린 뒤 명령을 실제로 실행해 확인하고, **스테이징을 읽는 hook 이 pre-commit 에 없으면 실패한다**(6-1). 명령 실행 전에 스테이징을 읽는 hook 을 새로 등록할 때도, 이어 쓴 명령의 판정 방법을 정하지 않았으면 실패한다(6-1b).
- **두 곳에서 도는 check-secrets**: 명령이 스테이징을 바꾸면 pre-commit 에 맡긴다. pre-commit 이 없거나 `--no-verify` 로 건너뛰면 Claude hook 이 그대로 막는다.
- **옮길 수 없는 것**: 커밋 메시지나 브랜치를 보는 hook 은 명령을 읽어 메운다. check-branch(이동 추적), check-commit-msg(파일 이름), check-test-passed(앞에서 기록하는지).
- **남은 한계**: 정적 검사는 스테이징만 본다. 다른 상태를 읽는 새 hook 은 걸러 내지 못한다. `check-task-checkbox` 는 체크박스 수정과 push 를 한 명령으로 쓰면 이미 고친 항목을 남았다고 경고한다(경고만 하므로 둔다). git pre-commit 이 없는 프로젝트에서는 크기 경고가 나오지 않는다 — `sdd doctor` 가 그 상태를 알린다.

## 🔗 Related

- #253 (`dc1e264`), #256 (`dc2dee4`), `4dcbae3`
- [[RCA-002]] — hook 이 입력을 받지 못한 문제. 호출 방식을 확인하지 않은 점은 닮았지만 장치가 다르다
