---
id: ADR-012
type: invariant
date: 2026-12-17
status: accepted
sources:
  - archive/specs/spec-x-hook-bypass-fix/walkthrough.md
  - archive/specs/spec-x-hook-input-delivery/walkthrough.md
  - specs/spec-x-check-accuracy/walkthrough.md
linked:
  - "[[RCA-002]]"
  - "[[RCA-006]]"
  - "[[ADR-009]]"
  - "[[wiki/components/hooks]]"
updated: 2026-12-17
---

# ADR-012: 검사는 판정할 사실이 있는 자리에서 돈다

## 📚 Context

키트의 검사는 두 곳에서 돈다. Claude Code 의 PreToolUse hook 은 명령이 **실행되기 전**에, git pre-commit 은 **스테이징이 끝난 뒤** 커밋 직전에 돈다. 어느 검사를 어디에 둘지 정한 규칙이 없어, 명령이 바꿀 상태를 명령 실행 전에 물어보는 hook 이 생겼다.

- 같은 원인으로 세 번 틀렸다([[RCA-006]]): 브랜치(#253), 과거 버그 안내(#256), 커밋 크기·테스트 기록·시크릿(#259). 앞의 두 번은 걸린 hook 하나만 고쳤다.
- 그 전에는 hook 9개가 입력을 전혀 받지 못한 채 8개월 동안 통과했다([[RCA-002]]). 테스트가 실제와 다른 방식으로 입력을 넣어 알 수 없었다.

## 🎯 Decision

| 판정할 것 | 두는 자리 | 지금의 예 |
|---|---|---|
| 커밋될 **내용** (스테이징) | git pre-commit | 시크릿, 크기, 범위, 테스트 동반, Plan Accept, lint |
| **명령이나 도구 호출 자체** | PreToolUse | 비가역 명령, 커밋 메시지, 편집하려는 파일의 경로, auto 모드의 질문 |
| 명령이 바꿀 수 있는 **상태** (브랜치, 기록) | PreToolUse — 명령을 읽어 따라간다 | main 커밋, 테스트 기록 |

1. PreToolUse hook 은 스테이징을 커밋될 내용으로 보지 않는다. 꼭 읽어야 하면 이어 쓴 명령을 어떻게 판정할지 정하고 테스트로 고정한다.
2. 커밋할 때 두 자리에서 모두 보는 것은 빠지면 위험한 검사뿐이다. 지금은 시크릿 하나다. 명령이 스테이징을 바꾸면 pre-commit 에 맡기고, pre-commit 이 없거나 `--no-verify` 면 PreToolUse 가 막는다.
3. PreToolUse 의 입력은 stdin JSON 하나뿐이다. 테스트용으로 다른 길을 두지 않는다.
4. hook 테스트는 `settings.json` 에 등록된 명령을 실제와 같은 입력으로 부르고, 명령을 이어서 실행해 결과까지 본다.

## 📊 Consequences

- **긍정**: 명령을 어떻게 이어 써도 판정이 같다.
- **긍정**: 새 hook 이 규칙을 어기면 테스트가 실패한다 — 자리는 `tests/test-hook-before-run.sh`(6-1, 6-1b), 입력은 `tests/test-hook-live-input.sh`.
- **부정**: pre-commit 의 검사는 사람이 터미널에서 하는 커밋에도 나온다. 그래서 크기처럼 애매한 검사는 경고로 두고 끌 수 있게 한다.
- **부정**: git pre-commit 이 없는 프로젝트(`core.hooksPath` 를 쓰는 husky·lefthook 등)에서는 시크릿을 뺀 내용 검사가 돌지 않는다. `sdd doctor` 가 그 상태를 알린다.
- **부정**: 위의 테스트는 스테이징을 읽는 hook 만 찾는다. 다른 상태를 읽는 새 hook 은 사람이 이 표로 걸러야 한다.

## 🔀 Alternatives

- **명령을 해석해 실행 뒤의 내용을 짐작하기** — 비채택 이유: 명령을 쓰는 방식이 너무 많아 유지할 수 없다. 2026-05 에 Bash 우회를 막을 때(spec-x-hook-bypass-fix)와 2026-12 에 크기 검사를 고칠 때(spec-x-check-accuracy) 두 번 같은 판단을 했다. 브랜치처럼 다른 방법이 없을 때만 쓴다.
- **모든 검사를 git pre-commit 으로 옮기기** — 비채택 이유: main 차단을 옮기면 사람의 커밋까지 막는다(spec-x-hook-input-delivery). 커밋 메시지는 pre-commit 에서 볼 수 없고, 비가역 명령은 커밋과 상관없다.
- **시크릿 검사도 git pre-commit 에만 두기** — 비채택 이유: `--no-verify` 를 쓰거나 pre-commit 이 없는 프로젝트에서 막을 곳이 없어진다(spec-x-check-accuracy).

## 📌 Status

Accepted (2026-12-17). 결정은 #252 와 #259 에서 이미 시행됐고, hook 을 새로 만드는 사람이 볼 수 있게 한곳에 적었다. spec-x-check-accuracy 는 "기존 구조 안의 정리" 라며 ADR 을 쓰지 않았으나, 세 spec 에 걸쳐 앞으로의 모든 hook 에 적용되는 규칙이라 다시 판단했다.

## 🔗 Related

- [[ADR-009]] — 얼마나 세게 막을지(차단·경고)를 정한다. 이 문서는 어디서 검사할지를 정한다
- [[wiki/components/hooks]] — hook 별 현재 자리와 모드
