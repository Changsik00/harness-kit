---
id: RCA-003
type: failure-pattern
date: 2026-12-16
severity: medium
status: resolved
sources:
  - archive/specs/spec-32-01-hk-rca/walkthrough.md
linked:
  - "[[wiki/components/hooks]]"
  - "[[wiki/components/install-update]]"
updated: 2026-12-16
---

# RCA-003: 키트를 설치한 직후의 커밋을 check-secrets 가 막음

## 🔍 Symptom

키트를 설치하고 설치된 파일을 그대로 커밋하면 시크릿이 있다며 커밋이 차단된다. 걸린 것은 사용자의 파일이 아니라 키트가 만든 파일이다.

**발생 이력**

| 날짜 | 근거 | 당시 처리 |
|---|---|---|
| 2026-06-01 | 커밋 `1480bf1` — 설치가 만든 `.env.*.example` 이 걸림 | 그 확장자만 예외 처리. 설치 결과 전체를 커밋해 보는 테스트는 만들지 않음 |
| 2026-10-28 | GitHub #241 — hook 파일 자신이 걸림 (0.22.0) | 보고자가 문구를 고쳐 우회. 키트는 미수정 |

## 🔁 Reproduction

```bash
git init 새저장소
./install.sh --yes --no-gitignore 새저장소
cd 새저장소 && git add -A && git commit -m "chore: bootstrap"
```

기대: 커밋됨. 실제: exit 1, "시크릿 할당 패턴 발견". 매번 재현된다(0.22.0, 0.23.1).

`--no-gitignore`(설치 파일을 git 으로 추적)일 때만 난다. 기본 설치는 `.harness-kit/` 를 git 에서 제외해 나지 않는다. 이 조건은 #241 에 빠져 있었다.

## 🎯 Root Cause

`check-secrets.sh` 12번째 줄의 주석이 검사하는 이름들을 `=` 까지 붙여 쉼표로 나열하는데, hook 은 `=` 바로 뒤의 쉼표를 값으로 읽는다. 주석에서 `=` 만 빼면 커밋된다(키트 복사본에서 확인). #241 은 75번째 줄도 걸린다고 했지만, 그 줄은 예외 조건에 해당해 걸리지 않는다.

왜 두 번이나 났나: **설치 결과를 모두 추적해 커밋하는 테스트가 없다.** 첫 번째 때 걸린 파일만 예외로 두었고, 같은 유형이 다시 나는지 볼 방법을 남기지 않았다.

## 🛡 Invariant Violated

> 키트를 막 설치한 저장소는 어떤 설치 옵션에서도 `git add -A && git commit` 이 키트 파일 때문에 막히지 않는다.

## 🚧 Prevention

- **막는 장치** (2026-12-16): 테스트 `tests/test-install-first-commit.sh`. 기본 설치와 `--no-gitignore` 설치 각각에서 설치된 파일을 모두 스테이징하고, Claude Code hook 과 git pre-commit 두 길로 커밋해 본다. 두 번의 버그를 일부러 되돌려 넣어 모두 실패하는 것을 확인했다.
- **고침**: `check-secrets.sh` 의 주석과 안내 문구에서 이름 뒤의 등호를 뺐다.
- **남은 한계**: 사용자의 파일을 잘못 잡는 오탐은 이 테스트의 범위가 아니다.
- **고르지 않은 것**: 검사에서 `.harness-kit/` 를 빼는 구조 변경. #241 은 막지만 `1480bf1`(저장소 루트의 파일)은 막지 못하고, 그 폴더에 들어간 진짜 시크릿을 놓친다.

## 🔗 Related

- #241, `1480bf1`
- #158 (`be857c1`) — 사용자 파일의 변수 표기를 오탐한 건. 원인이 달라 이력에 넣지 않는다
