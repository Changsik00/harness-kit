---
id: RCA-002
type: failure-pattern
date: 2026-12-16
severity: high
status: resolved
sources:
  - archive/specs/spec-x-hook-input-delivery/walkthrough.md
  - archive/specs/spec-x-check-secrets-dual-mode/walkthrough.md
linked:
  - "[[wiki/components/hooks]]"
  - "[[ADR-009]]"
updated: 2026-12-16
---

# RCA-002: Claude Code hook 이 입력을 받지 못해 조용히 통과함

## 🔍 Symptom

`block` 으로 설정된 hook 이 있는데도 Claude Code 세션에서 main 커밋과 auto 모드의 비가역 명령이 그대로 실행됐다. 오류나 경고는 없었고 테스트는 모두 통과했다.

**발생 이력**

| 날짜 | 근거 | 당시 처리 |
|---|---|---|
| 2026-05-23 | spec-x-check-secrets-dual-mode(#149) 발견 사항: "환경변수를 미제공해 cmd=empty" | `check-secrets` 만 우회. 다른 hook 은 확인하지 않음 |
| 2026-12-15 | spec-32-01 설계 검토 중 실제 세션에서 hook 이 받은 값을 기록해 확인 | 이 RCA |

시작 시점은 첫 버전(2026-04-09, `8d90fcc`)이다.

## 🔁 Reproduction

0.23.0 이하를 설치한 프로젝트의 main 브랜치에서 Claude Code 에게 `git commit --allow-empty -m "chore: x"` 를 시킨다. 기대: 차단. 실제: 커밋된다.

## 🎯 Root Cause

Claude Code 는 도구 입력을 **stdin JSON** 으로 주는데 `_lib.sh` 는 존재하지 않는 환경변수(`CLAUDE_TOOL_INPUT_*`)를 읽었다. 입력이 비면 "검사할 것 없음" 으로 보고 exit 0 이라 겉으로 드러나지 않았다.

왜 8개월 동안 몰랐나: 테스트 8개가 hook 을 직접 부르며 **같은 잘못된 환경변수로** 입력을 넣었다. 코드의 가정을 테스트가 그대로 되풀이해, 실제와 맞는지는 아무도 확인하지 않았다.

같은 이유로 숨어 있던 문제가 셋 더 있었다.
- 상대 경로로 등록돼 세션이 하위 폴더로 가면 실행되지 않음
- warn 의 stderr 는 모델에 보이지 않음
- `git commit` 으로 시작하는 명령만 봐서 실제 커밋의 절반 가까이를 놓침

## 🛡 Invariant Violated

> 키트가 "강제한다" 고 안내하는 hook 은 **등록된 명령 그대로, Claude Code 와 같은 입력으로** 실행했을 때 동작해야 한다.

## 🚧 Prevention

- **구조**: 입력 방식을 stdin JSON 하나로 줄였다. 테스트가 쓸 다른 길이 없다 (`sources/hooks/_lib.sh` `hook_tool_input`).
- **테스트**: `tests/test-hook-live-input.sh` 가 설치된 `settings.json` 에서 명령을 꺼내, 하위 폴더와 공백이 든 경로에서, 실제와 같은 JSON 으로 실행한다. 환경변수 입력과 상대 경로 등록이 다시 들어오면 실패한다(케이스 11).
- **남은 한계**: 이 테스트는 우리가 아는 입력 형식을 흉내 낸다. Claude Code 가 형식을 바꾸면 잡지 못하므로, hook 을 크게 바꿀 때는 실제 세션(`claude -p`)으로 한 번 확인한다.

## 🔗 Related

- spec-x-hook-input-delivery, #149, [[ADR-009]] (auto 모드의 비가역 차단이 이 hook 에 의존)
