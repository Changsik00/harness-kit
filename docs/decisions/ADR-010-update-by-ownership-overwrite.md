---
id: ADR-010
type: decision
date: 2026-12-13
status: proposed
sources:
  - archive/specs/spec-09-05-update-rewrite/spec.md
  - archive/specs/spec-15-01-upgrade-danger-audit/spec.md
  - archive/specs/spec-15-05-dedupe-hardcoded-lists/walkthrough.md
  - archive/specs/spec-15-06-user-hook-preserve/walkthrough.md
linked:
  - "[[wiki/components/install-update]]"
  - "[[wiki/components/state-config]]"
  - "[[wiki/threads]]"
updated: 2026-12-13
---
<!-- type: decision | invariant | convention | tradeoff · status: proposed | accepted | superseded | deprecated -->

# ADR-010: update 는 키트 소유 영역 덮어쓰기 — 소유권 경계로 복원 단계를 없앤다

> **Note — 경로 표기와 stale ADR 검사 대상**: 본 ADR 의 inline backtick 경로(예: src/foo.ts 를 backtick 으로 감싼 것)는 `sdd status` 의 stale ADR 검사 대상입니다.
> 검사 패턴은 *inline backtick + 슬래시 + 확장자* 만. ` ``` ` code fence 안 경로, 슬래시 없는 토큰, URL 은 무시됩니다.
> 코드 경로가 이동/삭제되면 stale 라인이 떠 ADR 갱신 신호가 됩니다.

## 📚 Context

update 는 `uninstall --keep-state` → install → 복원 순서다(spec-09-05). install 은 사용자 값이 섞인 파일(`.harness-kit/installed.json`, `.harness-kit/harness.config.json`, `.claude/settings.json` 의 hooks)까지 덮어쓰고, update 가 그 뒤에 *복원 목록*으로 일부를 되살린다. 목록에 없는 값은 조용히 사라진다.

- spec-09-05 는 탄생 시점부터 땜질이 필요했다: `harness.config.json` 이 `.harness-kit/` 와 함께 지워져 prefix 를 install 인자로 다시 넘겼다.
- 이후 state 복원(spec-15-05), 사용자 hook 복원(spec-15-06)이 차례로 추가됐다.
- 2026-12-13 재현: update 후 `uxMode`·`precheck` 초기화, 키트의 Stop·Notification hook 변경이 *복원 단계 때문에* 옛 값으로 되돌아감. 코드상 `directorMode`·`extensions`·`models`, PreToolUse 안의 사용자 hook, serena 의 fragment 블록도 같은 경로로 사라진다. uninstall 은 `del(.hooks)` 로 사용자 hook 까지 지운다.
- spec-15-01 audit 이 근본 원인을 "사용자 영역과 키트 영역의 명시적 경계 정책 부재" 로, update 모델 자체를 "OVERWRITE-then-restore 가 모든 보존 로직의 부담 원천"(P2)으로 지목했으나 정책 문서는 작성되지 않았다.

## 🎯 Decision

설치 산출물마다 **소유자**를 정한다. **키트 소유는 update 때 통째로 덮어쓰고, 사용자 소유는 키트가 쓰지 않는다.** 섞인 파일은 키트 몫을 표식으로 찾아 그 부분만 교체한다. 그러면 복원 단계가 필요 없고, update 는 install 재실행과 같아진다.

| 구분 | 대상 | update 동작 |
|---|---|---|
| 키트 소유 | `.harness-kit/` 의 agent·hooks·bin·`CLAUDE.fragment.md`, `installed.json`(설치 메타: kitVersion·kitOrigin·installedAt·설치 명단만), `.claude/commands/` 중 설치 명단에 있는 파일 | 통째 덮어쓰기. 이전 명단에 있었는데 새 키트에 없는 파일은 삭제 |
| 사용자 소유 | `harness.config.json`(사용자 설정 전부 — 경로 prefix·gitignore·models + 지금 installed.json 에 있는 uxMode·directorMode·precheck·extensions), `.claude/state/`, backlog·specs·docs·archive | 쓰지 않음. 없을 때만 생성. 설정 기본값은 파일이 아니라 코드에 둔다 |
| 섞인 파일 | `.claude/settings.json` hooks | 이벤트 이름이 아니라 **명령 경로(`.harness-kit/hooks/`)** 로 키트 항목을 식별해 그 항목만 교체. 다른 항목은 어느 이벤트에 있든 보존 |
| | `CLAUDE.md`, `.gitignore`, git `pre-commit` | 지금처럼 마커 블록 안만 교체 |

**예외 1개**: 사용자 설정에서 *파생된* 키트 파일 내용(예: `/hk-extend` 가 `CLAUDE.fragment.md` 에 넣는 serena 블록)은 덮어쓴 뒤 사용자 설정(`extensions`)에서 다시 생성한다. 파생 내용을 키트 파일에 직접 보존하지 않는다.

**규칙**: 키트 소유 파일은 손으로 고치지 않는다. 바꾸고 싶은 값은 `harness.config.json` 또는 sdd 명령으로.

## 📊 Consequences

- **긍정**:
  - "복원 목록에서 빠진 값이 사라진다" 는 버그 유형이 사라진다. 새 설정 키를 추가해도 update 를 고칠 필요가 없다.
  - update 의 백업·복원 블록(사용자 hook 백업/복원, state 백업/복원, prefix 재전달)과 uninstall 단계가 없어진다.
  - 키트의 hook 변경이 어느 이벤트든 기존 사용자에게 전달되고, 사용자 hook 은 어느 이벤트든 보존된다.
  - state 의 kitVersion 사본이 없어져 `sdd status --json` 과 `installed.json` 이 어긋나지 않는다.
  - uninstall 이 사용자 설정을 기본 보존할 수 있다.
- **부정**:
  - 기존 설치는 1회 이전이 필요하다. `installed.json` 이 덮이기 *전에* 사용자 키를 `harness.config.json` 으로 옮겨야 해 순서가 중요하다.
  - `harness.config.json` 이 키트 디렉토리 안의 유일한 사용자 파일이 된다 (디렉토리 통째 소유 규칙의 예외).
  - permissions 는 지금 합집합이라 키트가 뺀 권한이 남는다. 설치 명단으로 관리할지 별도 결정이 필요하다.
  - 설정을 읽는 곳(sdd config·extend, post-commit-verify, `/hk-ship`·`/hk-extend`, agent.md uxMode 안내)이 함께 바뀐다. 거버넌스 문구 변경은 단어 예산(hard 까지 98w) 안에서.
- **중립**:
  - 키트 파일을 손으로 고친 사용자가 update 때 수정을 잃는 것은 지금도 같다(uninstall 이 `.harness-kit/` 를 통째 삭제). 바뀌는 것은 이를 규칙으로 명시하는 것.
  - 자기 설치(이 저장소)는 `.harness-kit/` 를 추적하므로 동작이 같다.

## 🔀 Alternatives

- **복원 목록 보완** (Icebox spec-x 의 원래 방향 — 키트 이벤트 키를 fragment 에서 읽어 판정 + installed.json 사용자 키 복원 추가): 이번 버그는 고친다 — 비채택 이유: 목록을 또 늘리는 방식이라 다음 새 키·새 이벤트에서 같은 버그가 재발한다. spec-09-05 이후 네 번째 땜질이 된다.
- **전부 덮어쓰기** (사용자 설정 손실을 설계로 수용): 가장 단순하다 — 비채택 이유: `sdd config`·`/hk-extend` 가 저장하는 값이 update 마다 무효가 되어 기능과 모순되고, README "사용자 보존" 약속과 phase-15 목표에 어긋난다.
- **사용자 설정을 `.harness-kit/` 밖 새 파일로 이동**: 디렉토리 통째 소유가 예외 없이 성립한다 — 비채택 이유(잠정): 대상 프로젝트 루트에 키트 파일을 하나 더 만드는 것은 phase-09 의 충돌 방어 방향과 반대이고, 이전 비용도 크다. 기존 `harness.config.json` 을 사용자 소유로 바꾸는 쪽이 작다.

## 📌 Status

Proposed (2026-12-13, 사용자 방향 확인: "update = 키트 소유 영역 덮어쓰기"). phase-32 첫 spec 머지 시 Accepted 로 갱신.

번복되는 기존 결정 (ADR 아님, spec 수준): spec-09-05 "update = uninstall + install" (근거가 원칙이 아니라 uninstall 의 보존 로직 재사용이었음), spec-15-05 state 복원, spec-15-06 사용자 hook 보존(이벤트 키 기준) — 셋 다 복원 단계가 사라져 대체된다.

## 🔗 Related

- spec-09-05-update-rewrite, spec-15-01-upgrade-danger-audit (§5 4분류, P2), spec-15-05, spec-15-06
- `backlog/queue.md` Icebox: update 의 Stop·Notification 되돌림 / 사용자 설정 초기화, in-place 리팩토링(P2) → phase-32 로 흡수
- [[wiki/components/install-update]], [[wiki/components/state-config]], [[wiki/threads]] "update 가 사용자 영역을 덮어쓴다"
