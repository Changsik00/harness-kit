---
id: RCA-004
type: failure-pattern
date: 2026-12-16
severity: medium
status: resolved
sources:
  - archive/specs/spec-31-04-update-inplace/walkthrough.md
  - archive/specs/spec-32-01-hk-rca/walkthrough.md
linked:
  - "[[wiki/components/install-update]]"
updated: 2026-12-16
---

# RCA-004: 변수 바로 뒤에 한글이 오면 macOS bash 가 변수 이름으로 읽어 죽음

## 🔍 Symptom

스크립트가 한국어 메시지를 출력하다 `unbound variable` 로 종료한다. 변수 이름 끝에 깨진 글자가 붙어 나온다.

**발생 이력**

| 날짜 | 근거 | 당시 처리 |
|---|---|---|
| 2026-12-15 | spec-31-04 — `install.sh --dry-run` 이 spec-31-02 부터 항상 실패. 변수 뒤에 가운뎃점(`·`)이 붙어 있었음 | 두 줄을 중괄호로 고치고 키트 스크립트를 눈으로 훑음. 검사는 남기지 않음 |
| 2026-12-16 | spec-32-01 — `tests/test-rca-flow.sh` 의 메시지에서 변수 뒤에 "줄" 이 붙음 | 바로 발견해 중괄호로 고침 |

## 🔁 Reproduction

macOS 기본 bash 3.2 에서:

```bash
LC_ALL=ko_KR.UTF-8 /bin/bash -c 'set -u; n=3; echo "$n줄"'
```

기대: `3줄`. 실제: `unbound variable`. `en_US.UTF-8` 도 같다. `LC_ALL=C` 와 Linux 의 bash 5.2 에서는 나지 않는다.

## 🎯 Root Cause

bash 3.2 는 UTF-8 로캘에서 한글의 첫 바이트를 변수 이름에 쓸 수 있는 글자로 본다. `set -u` 가 켜져 있어 없는 변수로 종료한다.

왜 다시 났나: 이 저장소는 메시지를 모두 한국어로 쓰고 macOS bash 3.2 를 지원하므로 같은 실수를 할 자리가 계속 생긴다. 첫 번째 때 고친 것은 그 두 줄뿐이고, 다음에 같은 모양을 쓰는 것을 알려 줄 장치가 없었다. 실행되지 않는 분기(`--dry-run`)에 있으면 테스트도 지나친다.

## 🛡 Invariant Violated

> 키트의 셸 스크립트에서 ASCII 가 아닌 글자 앞의 변수는 중괄호로 감싼다(`${n}줄`).

## 🚧 Prevention

- **막는 장치** (2026-12-16): 테스트 `tests/test-shell-var-nonascii.sh`. 저장소의 셸 스크립트를 모두 훑어(archive 제외), 중괄호 없는 변수 바로 뒤에 비ASCII 글자가 오는 줄이 있으면 실패한다. 실행되지 않는 분기도 잡는다. 두 번의 버그를 일부러 되돌려 넣어 모두 실패하는 것을 확인했다.
- **남은 한계**: 문자열 검사라 `eval` 로 만든 코드는 보지 못한다.

## 🔗 Related

- spec-31-04, [[RCA-003]]
