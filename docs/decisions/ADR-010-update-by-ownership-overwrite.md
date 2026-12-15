---
id: ADR-010
type: decision
date: 2026-12-13
status: accepted
sources:
  - archive/specs/spec-09-05-update-rewrite/spec.md
  - archive/specs/spec-15-01-upgrade-danger-audit/spec.md
  - archive/specs/spec-15-05-dedupe-hardcoded-lists/walkthrough.md
  - archive/specs/spec-15-06-user-hook-preserve/walkthrough.md
  - install.sh
  - get.sh
  - CHANGELOG.md
linked:
  - "[[wiki/components/install-update]]"
  - "[[wiki/components/state-config]]"
  - "[[wiki/threads]]"
updated: 2026-12-15
---
<!-- type: decision | invariant | convention | tradeoff · status: proposed | accepted | superseded | deprecated -->

# ADR-010: update 는 키트 소유 영역 덮어쓰기 — 소유권 경계로 복원 단계를 없앤다

> **Note — 경로 표기와 stale ADR 검사 대상**: 본 ADR 의 inline backtick 경로(예: src/foo.ts 를 backtick 으로 감싼 것)는 `sdd status` 의 stale ADR 검사 대상입니다.
> 검사 패턴은 *inline backtick + 슬래시 + 확장자* 만. ` ``` ` code fence 안 경로, 슬래시 없는 토큰, URL 은 무시됩니다.
> 코드 경로가 이동/삭제되면 stale 라인이 떠 ADR 갱신 신호가 됩니다. 아직 없는 파일(새 설정 파일 이름 등)은 backtick 없이 적는다.

## 📚 Context

update 는 `uninstall --keep-state` → install → 복원 순서다(spec-09-05). install 은 사용자 값이 섞인 파일(`.harness-kit/installed.json`, .harness-kit/harness.config.json, `.claude/settings.json` 의 hooks)까지 덮어쓰고, update 가 그 뒤에 *복원 목록*으로 일부를 되살린다. 목록에 없는 값은 조용히 사라진다.

- spec-09-05 는 "state 는 `--keep-state` 로 자동 보존" 을 전제로 uninstall 을 재사용했지만 install 이 state 를 덮어써 10일 뒤 state 소실(#82)이 터졌다. 같은 spec 이 처음부터 prefix 를 install 인자로 다시 넘기는 땜질을 갖고 태어났다(`harness.config.json` 이 `.harness-kit/` 와 함께 지워짐).
- 이후 state 복원(spec-15-05), 사용자 hook 복원(spec-15-06)이 차례로 추가됐다.
- 2026-12-13 재현: update 후 `uxMode`·`precheck` 초기화, 키트의 Stop·Notification hook 변경이 *복원 단계 때문에* 옛 값으로 되돌아감(install 머지 자체는 키트 이벤트를 새 값으로 바꾼다 — 되돌린 것은 update 의 hook 복원이다). 코드상 `directorMode`·`extensions`·`models`, PreToolUse 안의 사용자 hook, serena 의 fragment 블록도 같은 경로로 사라진다. uninstall 은 `del(.hooks)` 로 사용자 hook 까지 지운다.
- spec-15-01 audit 이 근본 원인을 "사용자 영역과 키트 영역의 명시적 경계 정책 부재" 로, update 모델 자체를 "OVERWRITE-then-restore 가 모든 보존 로직의 부담 원천"(P2)으로 지목했으나 정책 문서는 작성되지 않았다.

**2026-12-14 전제 재검토** — 초안(2026-12-13)이 놓친 사실:

- **대상 프로젝트에서 `.harness-kit/` 는 기본적으로 gitignore 된다.** install 절 5b 의 기본값("권장")이자 `--yes` 동작이다. 이 저장소는 self-host 라 `.harness-kit/` 를 추적해 드러나지 않았다. 따라서 `.harness-kit/` 안에 둔 설정은 새 clone·다른 머신·팀원에게 없다. 기존 결정 일부도 추적 모드를 가정했다 — 0.9.0 "kitVersion 기준은 `installed.json`(state 는 gitignore 라)", 0.13.1 "rootDir 절대경로가 커밋됨", spec-17-03 "추적 파일이라 매 세션 drift".
- **설정은 범위가 다르다.** 프로젝트 설정(`backlogDir`·`specsDir` prefix, `precheck`, `models` — 팀이 같은 값이어야 함), 개인 설정(`uxMode`·`directorMode`), 기기 설정(serena 확장 — local 스코프로 등록). 한 파일에 모으면 추적 모드에선 개인 설정이 팀에 커밋되고, 무시 모드에선 프로젝트 설정이 공유되지 않는다.
- **키트 파일이 버전 분열을 일으킨다.** 기본 모드에서 키트가 쓰는 파일 중 `.claude/commands/`, `.claude/settings.json` 의 hook 등록, `CLAUDE.md` 블록은 추적되고 `.harness-kit/` 는 무시된다. 한 머신에서 update 후 커밋하면 다른 머신은 새 등록 + 옛 스크립트(또는 스크립트 없음) 조합이 된다. 새 clone 의 `settings.json` 은 없는 hook 스크립트를 가리킨다(명령이 상대 경로 `.harness-kit/hooks/…`).
- **`.harness-kit/` 는 통째 키트 소유가 아니다.** 사용자 설정(`harness.config.json`), 버전 확인 캐시(cache.json, 따로 gitignore), 사용자 설정에서 파생된 serena 블록(`CLAUDE.fragment.md` 안)이 섞여 있다.
- **데이터 이전 시점.** 버전별 migration(`cleanup.sh` → `sources/migrations/`)은 install 뒤에 돈다. 지금까지는 파일 정리용(0.4.0 하나)이라 문제가 없었지만, 설정 이전은 `installed.json` 이 덮이기 전에만 가능하다.
- **update 가 받는 코드.** `get.sh`·`/hk-update` 는 버전 지정 없이 `main` 압축본을 받는다. 릴리스 절차상 phase 머지 뒤 릴리스 전의 `main` 은 미출시 코드에 옛 `version.json` 이다 — 같은 버전 번호에 다른 내용 (부수적, 이 ADR 범위 밖으로 기록만).
- **배포 방식 자체는 검토된 적이 없다.** 키트 코드를 프로젝트 안에 복사(vendoring)하는 방식이 모든 설계의 전제인데, Claude Code plugin 배포를 검토한 기록이 archive·ADR 에 없다.

## 🎯 Decision

설치 산출물마다 **소유자**와 **git 추적 여부**를 정한다. **키트 소유는 update 때 통째로 덮어쓰고, 사용자 소유는 키트가 쓰지 않는다.** 섞인 파일은 키트 몫을 표식으로 찾아 그 부분만 교체한다. 그러면 복원 단계가 필요 없다.

| 구분 | 대상 | update 동작 |
|---|---|---|
| 키트 소유 | `.harness-kit/` 의 agent·hooks·bin·`CLAUDE.fragment.md`, `installed.json`(설치 메타: kitVersion·kitOrigin·installedAt·설치 명단만), 버전 확인 캐시, `.claude/commands/` 중 설치 명단에 있는 파일 | 통째 덮어쓰기. 이전 명단에 있었는데 새 키트에 없는 파일은 삭제 — install 이 agent·bin·hooks 를 비우고 다시 복사, 커맨드는 이전 `installedCommands` 와 비교해 삭제 (spec-31-04) |
| 사용자 소유 — 프로젝트 설정 (git 추적) | prefix·gitignore 선택·`precheck`·`models` — 위치: .claude/harness.json | 쓰지 않음. 없을 때만 생성. 기본값은 파일이 아니라 코드에 |
| 사용자 소유 — 개인·기기 설정 (gitignore) | `uxMode`·`directorMode`·확장 설치 기록 — 위치: .claude/harness.local.json (gitignore 줄은 키트가 추가) | 쓰지 않음. 없을 때만 생성 |
| 사용자 소유 — 작업 상태·산출물 | `.claude/state/`(gitignore), backlog·specs·docs·archive | 쓰지 않음. state 는 없으면 sdd 가 기본값으로 생성. uninstall 도 지우지 않음(`--purge-state` 때만, 2026-12-15 phase-FF) |
| 섞인 파일 | `.claude/settings.json` hooks | 이벤트 이름이 아니라 **명령 경로(`.harness-kit/hooks/`)** 로 키트 항목을 식별해 그 항목만 교체. 다른 항목은 어느 이벤트에 있든 보존 (경로 밖 키트 명령은 fragment·은퇴 목록과 정확히 같을 때 — spec-31-03) |
| | `.claude/settings.json` permissions | **은퇴 목록**(키트가 넣었다 뺀 규칙, `sources/claude-fragments/settings.retired.json`)을 지우고 fragment 와 합집합. uninstall 은 권한을 건드리지 않음 (2026-12-14 결정, spec-31-03) |
| | `CLAUDE.md`, `.gitignore`, git `pre-commit` | 마커 블록 안만 교체 (pre-commit 은 spec-31-04 부터 — 그전엔 블록이 있으면 건너뜀). 내용만 덮어써 권한 유지 |

- **파생 내용**: 사용자 설정에서 만들어지는 키트 쪽 내용(예: serena 블록)은 덮어쓴 뒤 설정에서 다시 생성한다 — install 이 `CLAUDE.fragment.md` 를 키트 원본으로 복사한 뒤 개인·기기 설정에 기록된 확장의 블록을 넣는다(spec-31-04, 블록 문구는 `sources/bin/lib/extend.sh` 한 곳). fragment 는 "키트 원본 + 설정 파생 블록" 으로 설정만으로 정해지는 키트 소유 파일이다. 별도 파일 분리는 비채택(Alternatives).
- **데이터 이전 시점**: 기존 설치의 값을 옮기는 이전은 키트 소유 파일을 덮어쓰기 *전* 에 돈다 — 사용자 설정은 install 절 4b, 버전별 migration(`cleanup.sh`)은 update 가 install 전에 부른다(spec-31-04).
- **규칙**: 키트 소유 파일은 손으로 고치지 않는다. 바꾸고 싶은 값은 설정 파일 또는 sdd 명령으로.
- **배포 방식 — 복사 유지** (2026-12-14, spec-31-01 판정 + 사용자 결정): 키트 코드를 프로젝트 안에 두고, 위 표가 update 를 정의한다(update = install 재실행). 기본 gitignore 모드도 유지한다. Claude Code plugin 배포는 **조건부 Go** 로 판정돼 후속 phase 후보로 둔다(아래 Alternatives) — 사용자 소유 행(설정 범위 분리)과 섞인 파일 처리는 그 전환에서도 그대로 쓰인다.

## 📊 Consequences

- **긍정**:
  - "복원 목록에서 빠진 값이 사라진다" 는 버그 유형이 사라진다. 새 설정 키를 추가해도 update 를 고칠 필요가 없다.
  - 프로젝트 설정이 git 으로 공유되어 새 clone·팀원도 같은 prefix·precheck·models 를 쓴다. 개인 설정은 커밋되지 않는다.
  - update 의 백업·복원 블록과 uninstall 단계, 백업 디렉토리 정리가 없어진다.
  - 키트의 hook 변경이 어느 이벤트든 기존 사용자에게 전달되고, 사용자 hook 은 어느 이벤트든 보존된다.
  - state 의 kitVersion 사본이 없어져 `sdd status --json` 과 `installed.json` 이 어긋나지 않는다.
- **부정**:
  - 기존 설치는 1회 이전이 필요하다. 값이 `installed.json`·`harness.config.json` 두 곳에서 두 파일로 흩어져 옮겨진다.
  - 설정 파일이 `.claude/` 로 옮겨간다 — Claude Code 문서상 `harness.*` 와 겹치는 이름은 없다(spec-31-01 Q3). Claude Code 는 자기가 만든 `settings.local.json` 만 자동 gitignore 하므로 로컬 설정 파일의 gitignore 는 키트가 넣는다.
  - 버전 분열(추적되는 등록 + 무시되는 스크립트)은 남는다. 실사용(혼자·머신 1대, 2026-12-14)에선 잠재 문제라 plugin 전환(후속)에서 다룬다.
  - ~~permissions 는 지금 합집합이라 키트가 뺀 권한이 남는다. 설치 명단으로 관리할지 별도 결정이 필요하다.~~ → 은퇴 목록으로 결정(2026-12-14, spec-31-03). 대가: 사용자가 같은 규칙을 일부러 둔 경우도 지운다(구분 불가) — install 이 지운 권한을 출력한다. 설치 명단(`installedPermissions`)은 기존 설치에 명단이 없어 은퇴 목록이 어차피 필요해 비채택.
  - 설정을 읽는 곳(sdd config·extend·status, post-commit-verify, `/hk-ship`·`/hk-extend`, agent.md uxMode 안내)이 함께 바뀐다. 거버넌스 문구 변경은 단어 예산 안에서.
- **중립**:
  - 키트 파일을 손으로 고친 사용자가 update 때 수정을 잃는 것은 지금도 같다(uninstall 이 `.harness-kit/` 를 통째 삭제). 바뀌는 것은 이를 규칙으로 명시하는 것.

## 🔀 Alternatives

- **복원 목록 보완** (Icebox spec-x 의 원래 방향): 이번 버그는 고친다 — 비채택 이유: 목록을 또 늘리는 방식이라 다음 새 키·새 이벤트에서 같은 버그가 재발한다. spec-09-05 이후 네 번째 땜질이 된다.
- **전부 덮어쓰기** (사용자 설정 손실을 설계로 수용): 가장 단순하다 — 비채택 이유: `sdd config`·`/hk-extend` 가 저장하는 값이 update 마다 무효가 되어 기능과 모순되고, README "사용자 보존" 약속과 phase-15 목표에 어긋난다.
- **사용자 설정을 .harness-kit/harness.config.json 하나에 모으기** (2026-12-13 초안): 이전이 가장 작다 — 비채택 이유(2026-12-14): 기본 모드에서 그 파일은 git 에 없어 새 clone·팀원에게 설정이 없고, 개인·프로젝트 설정이 섞인다.
- **사용자 설정을 프로젝트 루트 새 파일로**: 초안에서 "phase-09 충돌 방어 방향과 반대" 로 기각. 2026-12-14 재평가 — 루트가 아니라 `.claude/` 아래에 두면 그 이유가 해당하지 않으므로, 범위 분리와 함께 `.claude/` 위치로 채택.
- **Claude Code plugin 배포**: 키트 코드가 프로젝트 밖에 있어 덮어쓸 키트 파일·머신 안 버전 분열·자기 저장소 복사가 원리적으로 사라진다 — **조건부 Go, 지금은 비채택** (spec-31-01). 시제품으로 SessionStart 주입(상시 로드 대체)·Bash 도구의 plugin bin 디렉토리 PATH(sdd)는 확인했으나, 권한은 plugin 으로 넣을 수 없어 `settings.json` 에 남고, git pre-commit 은 Claude 밖이라 안정 경로가 없으며, 커맨드가 `/<plugin>:<name>` 이 되고, 전환 비용(구조 재배치·이전·테스트 재작성)이 크다. 실사용이 혼자·머신 1대라 이득이 잠재적이다. 재검토 계기: 여러 머신·팀 사용, 또는 phase-31 뒤 update 통증 재발.
- **파생 블록을 키트 fragment 와 분리된 별도 파일로** (spec-31-04 검토): `CLAUDE.fragment.md` 가 원본↔사본 drift 검사 대상으로 돌아온다 — 비채택 이유(2026-12-15): 그 파일을 부를 `@import` 줄이 키트 fragment 에 있어야 해 확장을 안 켠 프로젝트에서 없는 파일을 가리키고, 기기 설정이라 gitignore 위치가 따로 필요하다. install 재생성으로 fragment 가 설정만으로 정해지므로 예외가 실질적으로 없다.
- **상시 fragment 를 .claude/rules/ 의 키트 소유 rule 파일로** (spec-31-01 이 찾은 선택지 — `paths` 없는 rule 은 시작 시 `CLAUDE.md` 와 같은 우선순위로 로드): `CLAUDE.md` 라는 섞인 파일이 하나 준다 — 비채택 이유(2026-12-15, spec-31-04): `CLAUDE.md` 의 키트 몫은 마커 안 `@import` 한 줄이고 교체는 이미 멱등·테스트 고정이라 이득이 작다. 기본 모드에서 .claude/rules/ 파일은 추적되어 버전 분열 면적이 늘고, 기존 설치 전부의 블록 이전이 필요하다. plugin 전환 때 SessionStart 주입이 이 역할을 대신한다.

## 📌 Status

Accepted (2026-12-14, spec-31-02 — 첫 구현: 설정·state 행). Proposed 2026-12-13 (사용자 방향 확인: "update = 키트 소유 영역 덮어쓰기").

- 2026-12-14 개정 (proposed 상태 제자리 수정): 전제 재검토 결과 반영 — git 추적 축, 설정 범위 분리(사용자 결정), 데이터 이전 시점, 배포 방식 보류. 초안의 "설정을 .harness-kit/harness.config.json 하나에" 는 대안으로 내렸다.
- 2026-12-14 2차 개정: spec-31-01 리서치 반영 — 배포 방식 "보류" → "복사 유지"(plugin 조건부 Go·후속), 설정 위치 확정.
- 2026-12-14 spec-31-03: `settings.json` 행 구현 + permissions 결정(은퇴 목록) — 결정 표에 permissions 행 추가, Consequences 의 열린 질문 해소. 재현 근거: 0.6.3 설치를 update 해도 #96·spec-25-04 가 뺀 deny 4개가 남았다.
- 2026-12-15 phase-31 phase-FF (phase-ship 때 사용자 결정): uninstall 도 소유권 표를 따름 — 기본으로 state 보존(`--purge-state` 로 삭제), `.gitignore` 는 지운 것의 줄만 지우고 남는 사용자 파일을 지키는 줄은 남김.
- 2026-12-15 spec-31-04: 키트 소유 행·update 구현 — update = install 재실행(uninstall·백업·복원 단계 제거), install 이 키트 디렉토리를 비우고 다시 복사·커맨드 명단 차이 삭제·pre-commit 블록 교체·serena 블록 재생성, migration 은 install 전. 파생 내용 처리 확정(재생성), .claude/rules/ 비채택(Alternatives). 소유권 표의 모든 행 구현 완료.
- 2026-12-14 Accepted: spec-31-02 가 소유권 표의 설정·state 행을 구현 — 프로젝트 설정 .claude/harness.json·개인·기기 설정 .claude/harness.local.json(둘 다 사용자 소유, 기본값과 다른 값만), `installed.json` 은 설치 메타만, state 는 없을 때만 생성. 나머지 행(`settings.json` 키트 항목 식별, update = install 재실행)은 spec-31-03·31-04.

번복되는 기존 결정 (ADR 아님, spec 수준): spec-09-05 "update = uninstall + install" (근거가 원칙이 아니라 uninstall 의 보존 로직 재사용이었고, 그 보존 로직이 불완전했음), spec-15-05 state 복원, spec-15-06 사용자 hook 보존(이벤트 키 기준) — 셋 다 복원 단계가 사라져 대체된다(2026-12-15 spec-31-04 에서 실제로 제거).

## 🔗 Related

- spec-09-05-update-rewrite, spec-15-01-upgrade-danger-audit (§5 4분류, P2), spec-15-05, spec-15-06
- `archive/backlog/phase-31.md` — 결정 기록 "update 설계의 전제"·"설정 위치·범위"·"배포 모델·버전 분열"
- `backlog/queue.md` Icebox: update 의 Stop·Notification 되돌림 / 사용자 설정 초기화, in-place 리팩토링(P2) → phase-31 로 흡수
- [[wiki/components/install-update]], [[wiki/components/state-config]], [[wiki/threads]] "update 가 사용자 영역을 덮어쓴다"
