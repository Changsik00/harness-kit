---
id: RCA-007
type: failure-pattern
date: 2026-12-17
severity: low
status: resolved
sources:
  - archive/specs/spec-27-01-adr-index-gen/walkthrough.md
linked:
  - "[[wiki/components/sdd-cli]]"
updated: 2026-12-17
---

# RCA-007: `awk -v` 로 넘긴 글이 바뀌거나 실패함

## 🔍 Symptom

`sdd` 가 문서의 마커 구간을 고칠 때 사람이 쓴 글이 다르게 적히거나, `awk: newline in string` 으로 실패한다. 실패하면 대상 파일 옆에 `.tmp` 파일이 남는다.

**발생 이력**

| 날짜 | 근거 | 당시 처리 |
|---|---|---|
| 2026-07 | spec-27-01 — `adr-index` 를 만들다 여러 줄이 실패하는 것을 확인 (GitHub #168 도 같은 함정을 지적) | 새 기능은 bash 로 우회. 기존 `sdd_marker_replace` 는 "범위 밖" 으로 남김 |
| 2026-12-17 | README 의 설명을 실행해 보다 발견 — precheck 명령이 2개면 `task.md` 체크리스트가 갱신되지 않음 | 이 문서 |

## 🔁 Reproduction

macOS 에서 활성 spec 의 `task.md` 에 `<!-- sdd:precheck:start -->` 와 `<!-- sdd:precheck:end -->` 를 한 줄씩 넣고:

```bash
sdd config precheck add 'grep -E "\d+\t" a.txt'   # 체크리스트에 \d 가 d 로, \t 가 탭으로 적힘
sdd config precheck add "npm test"                # awk: newline in string, exit 2, task.md.tmp 가 남음
```

## 🎯 Root Cause

`awk -v 이름=값` 은 값을 그대로 넘기지 않는다. 프로그램에 적은 문자열처럼 역슬래시를 해석하고, macOS awk 는 값에 줄바꿈이 있으면 실패한다. 마커 함수 4개가 모두 이 방법으로 글을 넘겼다.

같은 줄인지 비교하는 값도 바뀌므로, 역슬래시가 든 줄은 "이미 있음" 을 알아보지 못해 또 쌓였다.

왜 몰랐나: 함수의 주석은 "멀티라인 가능" 이라고 했지만 테스트는 명령 1개와 평범한 글만 썼다. 2026-07 에 원인을 알고도 이 함수를 고치거나 할 일로 남기지 않았다.

## 🛡 Invariant Violated

> 사람이 쓴 글은 적은 그대로 파일에 들어간다.

## 🚧 Prevention

- **막는 장치** (2026-12-17): 구조 + 테스트.
  - 구조: `sources/bin/lib/common.sh` 의 마커 함수가 글을 환경변수로 넘기고 `ENVIRON` 으로 읽는다. 고쳐 쓰는 부분을 하나(`_marker_rewrite`)로 모아, 실패하면 원래 파일을 두고 임시 파일을 지운다.
  - 테스트: `tests/test-marker-text-verbatim.sh` 가 역슬래시·여러 줄·실패한 경우를 확인한다. 키트의 셸 스크립트를 훑어 글을 `awk -v` 로 넘기는 곳이 새로 생기면 실패한다(4-6).
- **남은 한계**: 숫자·날짜·이름표를 담는 변수는 `-v` 로 넘겨도 되므로 테스트에 이름을 적어 두었다. 그 이름의 변수에 글을 담으면 잡지 못한다. `sed` 치환에 글을 넣는 것도 보지 않는다(2026-12-17 확인: 지금은 slug 와 브랜치 이름만 들어간다).

## 🔗 Related

- spec-27-01, GitHub #168
- [[RCA-004]] — macOS 기본 도구가 다르게 동작해 생긴 다른 문제. 장치가 달라 따로 다룬다
