---
kind: synthesis
sources:
  - docs/wiki/direction.md
  - docs/wiki/components/
  - archive/backlog/phase-30.md
  - archive/backlog/phase-31.md
  - archive/backlog/phase-32.md
  - backlog/queue.md
  - archive/backlog/phase-03.md
  - archive/backlog/phase-05.md
  - archive/backlog/phase-15.md
  - archive/specs/spec-05-01-spec-kit-benchmark/walkthrough.md
  - archive/specs/spec-15-01-upgrade-danger-audit/spec.md
  - archive/specs/spec-30-01-wiki-three-layer-schema/walkthrough.md
  - docs/decisions/
  - CHANGELOG.md
linked:
  - "[[wiki/direction]]"
  - "[[wiki/components/hooks]]"
  - "[[wiki/components/sdd-cli]]"
  - "[[wiki/components/governance-commands]]"
  - "[[wiki/components/install-update]]"
  - "[[wiki/components/state-config]]"
  - "[[wiki/components/docs-wiki]]"
updated: 2026-12-17
---

# 이슈 스레드 — 무엇이 번복·반복·미결인가

> 이슈 스레드 층. 여러 컴포넌트에 걸친 번복·반복·미결을 한곳에 모은다. 각 스레드의 상세 근거는 "관련 페이지" 에 있고, 여기에는 상태와 경과만 둔다.
> **상태 어휘**: `해소`(고쳐졌고 재발 기록 없음) / `수용`(알고 받아들임 — 이유 기록) / `미결`(결정·조치가 남음) / `⚠ 충돌 대기`(사용자 확인 필요). 상태 판정은 증거에 근거한 해석이며 "판단" 표시는 사람이 검토할 대상이다.
> 갱신: 스레드의 상태가 바뀌면 덮어쓰지 말고 "경과" 끝에 날짜와 함께 덧붙인다(schema.md 규약 1 — 이력 보존). 기존 판정과 모순되는 근거면 규약 2 대로 사용자 확인을 먼저 받는다.

## 미결

### 거버넌스 단어 상한 상향 반복 (F7)
- **상태**: 미결
- **경과**: 테스트 상한 5,000w(2026-04-16) → 6,000w(2026-05-10, "무절제 상향 금지 — 6500+ 은 별도 정당화") → `sdd doctor` soft 경고 7,000w(2026-05-28) → 테스트 hard 8,000w(2026-06-01). 2026-12-13 현재 constitution+agent 7,902w, hard 까지 98w. constitution §13 은 "8,000w 초과 시 doctor 경고" 라고 쓰지만 doctor 실제 임계는 7,000w. Rule Prune(§13)은 후보 조건만 있고 실행 기록이 없다. phase-30 triage 처분: 보류(rule prune 은 큰 결정).
- **관련 페이지**: [[wiki/components/governance-commands]], [[wiki/direction]] (원칙 2, 열린 질문)

### hook 단계론 — 경고에서 차단으로의 승격 미이행
- **상태**: 미결
- **경과**: CLAUDE.md 원칙 5 "휴리스틱은 1주 경고 후 차단 승격" 아래 대부분의 hook 이 2026-04~05 에 warn 으로 도입됨 → 0.20.0 에서 "결정론적·fail-safe 는 즉시/모드 차등" 으로 정제 → 2026-10-22 각 hook 이 왜 warn 인지 분류표로 문서화(phase-30 F2 처분). 그 사이 승격이 실제로 일어난 기록은 0건. 남은 승격 후보 2개(check-commit-msg 는 첫 줄 검사로 엄격화가 선행, check-task-checkbox)에 이행 계획이 없다. 판단: 분류표가 미승격을 *설명*하지만 원칙 5 의 문구와 운영이 다르다는 점은 남아 있다.
- **관련 페이지**: [[wiki/components/hooks]] (반복·미결 3·5), [[wiki/direction]] (원칙 5)

### 검사기가 이름과 다른 것을 잰다
- **상태**: 미결
- **경과**: phase-28 의 wiki 신선도 검사는 "인제스트했나" 만 재서 지식의 정확성을 재지 못한다는 지적(2026-10-22) → phase-30 에서 보조 신호로 격하하고 사실 검증(W-5)을 주 신호로. 2026-12-13 W-3 "stale 문서 (90일+ 미참조)" 가 실제로는 마지막 git 커밋 시각을 재 `docs/decisions/`·`docs/rca/` 문서 11개(ADR 9 · RCA 1 · README) 전부를 경고하는 잡음이 됐음을 확인. 같은 날 W-2(고아 링크)가 `components/` 를 보지 않던 것도 발견해 spec-30-03 에서 수정.
- **관련 페이지**: [[wiki/components/docs-wiki]]

### Linux CI 부재
- **상태**: 미결
- **경과**: phase-03 이 spec-03-03(Linux CI)을 계획했으나 만들어지지 않았다. install.sh 머리 주석은 "Linux (best-effort, 미검증)", README 지원 표는 Linux △. `.github/workflows` 없음(2026-12-13 확인). macOS 전용 선언인지 미결인지가 정해지지 않았다.
- **관련 페이지**: [[wiki/direction]] (열린 질문), [[wiki/components/install-update]]

### 외부 검증(nextmarket-api) 미확인 (F8)
- **상태**: 미결
- **경과**: CLAUDE.md 원칙 1 은 모든 변경이 결국 nextmarket-api 에 설치돼 검증돼야 한다고 하나, 그 결과는 이 저장소 밖에 있다. 2026-10-22 phase-30 triage 에서 "사용자 입력 대기" 로 처분. 2026-12-13 현재 입력 없음. 2026-12-14 사용자 확인: nextmarket-api 는 키트를 쓰고 있다(gitignore 모드, 혼자·머신 1대 — spec-31-01 Q4). 2026-12-15 결정(phase-31 ship): install·update·uninstall 경로를 바꾼 릴리스는 내기 전에 nextmarket-api 에 update 해 확인한다(`docs/release-strategy.md` 절차 2). 2026-12-17 정정: 첫 적용이던 0.23.0 에서는 작업 머신에 프로젝트가 없어 실행하지 못했고, 실제 설치본 8개의 복사본에 update 해 대신 확인했다(#251). nextmarket-api 자체에서 확인한 기록은 아직 없다.
- **관련 페이지**: [[wiki/direction]] (원칙 1, 열린 질문)

### ADR supersedes 필요성
- **상태**: 미결
- **경과**: phase-30 계획에서 ADR `supersedes`/`superseded_by` frontmatter 도입을 검토 → spec-30-01 이 "ADR 템플릿·doctor 검사까지 건드려 문서 spec 범위 밖" 으로 제외하고 필요성 판단을 spec-30-03 으로 이월. 판단(2026-12-13): ADR 9개 모두 `accepted` 이고 ADR 이 다른 ADR 을 뒤집은 사례가 없다(ADR-009 는 Addendum 으로 자기 보강). 지금은 번복을 이 페이지와 각 컴포넌트의 변경 이력으로 추적하는 것으로 충분하다. **재검토 트리거**: ADR 이 처음으로 다른 ADR 을 번복할 때.
- **관련 페이지**: [[wiki/components/docs-wiki]], [[ADR-009]]

## 수용

### "경량화" 의 반복
- **상태**: 수용 (판단 — 일회성이 아니라 반복 부채로 인정하고 추적)
- **경과**: phase-02(토큰 최적화·거버넌스 경량화) → phase-21(ceremony 경량화, turbo) → [[ADR-004]](right-size, phase-FF)·[[ADR-009]](사전 게이트 → 사후 검증). 그 사이 거버넌스·의식이 다시 늘어 재경량화가 필요했다. 분량 측면의 추적은 위 "단어 상한" 스레드가 맡는다.
- **관련 페이지**: [[wiki/direction]], [[wiki/components/governance-commands]]

### 셸 정책 3단계 번복 (zsh → bash 4.0+ → bash 3.2+)
- **상태**: 수용 (3.2+ 로 수렴)
- **경과**: spec-03-01 이 `--shell=zsh` 네이티브 모드 구현(#7) → spec-x-remove-zsh-compat(#59, 0.5.0)이 "zsh 호환 제거, bash 4.0+ 전용" 으로 철회 → spec-14-02(#77)가 "정책과 코드가 모순(코드는 실제로 3.2+ 호환)" 이라며 CLAUDE.md 를 bash 3.2+ 로 갱신. 3.2 호환을 자동 검증하는 lint 는 없다(shellcheck 미설치). Linux CI 는 별도 스레드.
- **관련 페이지**: [[wiki/direction]] (원칙 3), [[wiki/components/sdd-cli]]

### 크로스 에이전트 호환 No-Go
- **상태**: 수용 (No-Go 결정 — 재검토 조건 미기록)
- **경과**: phase-05 spec-05-01(spec-kit 벤치마크)이 병렬 태스크 표시 Go, 다중 산출물 Conditional Go, 멀티 에이전트 지원 등은 No-Go(현재)로 결론. spec-05-02(AGENTS.md 호환)는 만들어지지 않았다. 2026-10-22 phase-05 파일 상태를 "Done (리서치)" 로 정정. 재검토 조건은 기록되지 않았다. 2026-12-13 벤치마킹 phase 초안(현 phase-32, 작성 당시 phase-31)이 외부 하네스(deepklarity/harness-kit) 벤치마킹을 다시 시작했다 — 05-01 과 같은 "선별 도입" 형식의 후속 사례.
- **관련 페이지**: [[wiki/direction]] (열린 질문)

### 규약 변경이 다른 자산으로 전파되지 않음
- **상태**: 수용 (판단 — 사례마다 테스트로 봉인, 일반 대응은 drift·사실 검증)
- **경과**: plan→spec 통합(0.17.0)이 커맨드·가이드·훅 메시지에 미전파 → 0.19.0 #199 정리. 루트 `doctor.sh` 가 폐기된 `plan.md` 검사 → 0.20.1 #204 목록 정합 테스트. pre-push gate 하드코딩 역류 → 0.15.0 #171. 일반 대응으로 phase-28 원본↔사본 drift, phase-30 사실 검증이 생겼다. 2026-12-13 에도 같은 유형 확인: 문서의 옛 hook 경로, `docs/README.md` 의 wiki 설명, `log.md` 형식 블록(append-only 시절 그대로 — 인제스트 중 정정). 같은 날 phase-30 종료 후 문서 정리에서 옛 hook 경로(`sources/CLAUDE.md`·`docs/project-guide.md`), wiki 설명, 루트 README 의 커맨드·서브커맨드 표 누락(`/hk-wiki-*`, `sdd intent`·`extend`), `/hk-wiki-ingest` 의 마지막 인제스트 날짜 명령(최신순 로그에 `tail -1` → 가장 오래된 날짜)을 정정. 판단: README 표는 `verify` 대상이 아니라 다음에도 같은 누락이 생길 수 있다. 2026-12-15 phase-31 인제스트에서 재확인: 설정 위치(31-02)·복원 단계 제거(31-04)가 spec 중 갱신한 페이지에는 반영됐지만 sdd-cli 의 서브커맨드 표(`config`·`extend` 가 쓰는 파일), hooks 부채, state-config 표의 "update(복원)", index 의 ADR-010 상태에는 남아 있었다. `sdd-subcommands` 검증은 이름만 대조하고 "쓰는 것" 열은 보지 않는다. 2026-12-17 README 점검: precheck 자동 실행을 "예정" 이라고 적고 있었고(실제로는 `/hk-ship` 이 실행한다), phase-FF([[ADR-004]])와 git pre-commit 설치가 빠져 있었다. 정정.
- **관련 페이지**: [[wiki/components/governance-commands]], [[wiki/components/install-update]], [[wiki/components/docs-wiki]]

### hook 우회 경로가 계속 발견됨
- **상태**: 수용 (의도적 — 좁게 감지 + 경계를 테스트로 고정)
- **경과**: Bash 경유 편집(0.7.0) → MCP/Serena 편집(spec-24-02, 커밋 시점 scope 가드) → refspec `+` force push(0.20.0) → `git -C` 변형(의도적 미감지로 테스트 고정, phase-26).
- **관련 페이지**: [[wiki/components/hooks]] (반복·미결 2)

### 규약 문장만으로는 지켜지지 않음
- **상태**: 수용 (판단 — 규약을 더할 때 기계 신호를 함께 두는 것으로 대응)
- **경과**: "같은 실패가 2번이면 RCA(MUST)" 가 2026-05 부터 7개월 동안 거의 지켜지지 않았고, 조치가 문서에만 적힌 RCA 3건은 닫히지 않았다 → phase-32([[ADR-011]]) 가 막는 장치를 닫기 조건으로, `sdd status` 와 커밋 hook 을 신호로 둠. 그러고도 "고치기 전에 과거를 찾는다" 는 agent.md 의 문장으로만 남아 있었고, 시험하니 커맨드 없이 2번째를 알아챈 세션은 5개 중 1개였다. hook 이 알려 주는 `원인:` 기록은 같은 시험에서 모두 지켰다. 요약 한 줄과 hook 안내를 넣은 뒤 13/13 (2026-12-16, 작은 임시 프로젝트). 같은 관찰: phase-30 의 사실 검증(W-5), hook 단계론 미이행.
- **관련 페이지**: [[wiki/components/governance-commands]] (반복 버그 흐름), [[wiki/components/hooks]]

## 해소

### 게이트 간 정책 불일치 (3회)
- **상태**: 해소
- **경과**: 0.8.0 pre-commit vs Edit 훅 → spec-24-01 turbo 에서 Edit 통과·pre-commit 차단 → spec-24-02 edit vs commit 모드 scope. 남아 있던 Plan Accept 이중 구현을 phase-30 F3(2026-10-22)이 `_plan_accept_paths.sh` 로 통합하고 `test-plan-accept-parity.sh` 로 고정.
- **관련 페이지**: [[wiki/components/hooks]] (반복·미결 1)

### phase 파일 상태가 현실과 어긋남
- **상태**: 해소
- **경과**: phase-03~06 이 `Planning` 으로 archive 됐으나 실제로는 spec 6개가 실행됐다(시범 초안의 "실행 기록 없음" 판단은 틀렸음). 2026-10-22 phase-30 F5 로 각 archive phase 파일 상태를 정정. 관련 미결: `sdd ship` 없이 머지하면 phase 표가 `Active` 로 남는 문제는 sdd-cli 페이지에서 별도 추적. 2026-12-17 재확인: 그때 정정은 phase-03~06 뿐이었고, archive 된 32개 중 20개가 여전히 `Planning`·`In Progress` 였다. `sdd phase done` 이 이 칸을 바꾸지 않아 phase 를 끝낼 때마다 생겼다 — 즉 2026-10-22 의 `해소` 는 파일만 고친 것이었다. 같은 날 spec-x-check-accuracy 가 명령을 고치고 남은 파일을 모두 정정해 `해소` 를 유지한다(`tests/test-sdd-phase-done-status.sh`).
- **관련 페이지**: [[wiki/direction]], [[wiki/components/sdd-cli]] (반복·미결 3)

### sdd 마커 갱신 버그 반복
- **상태**: 해소 (판단 — spec-17-01 이후 재발 기록 없음)
- **경과**: spec-14-01(queued 마커 미구현) → spec-17-01 이 spec new·ship·phase done 마커 3건을 한 번에 수정. 2026-12-16 정정: 이 스레드에 [[RCA-001]](ship 이 산출물을 커밋하지 않음)을 함께 묶어 해소로 적었으나 원인이 달랐다. 그 건은 RCA-001 로 따로 추적해 같은 날 해소했다(phase-32 FF).
- **관련 페이지**: [[wiki/components/sdd-cli]] (반복·미결 1)

### wiki 구조 개편 (append-only 출처별 로그 → 3층)
- **상태**: 해소 (phase-30 — 구조·도구·페이지 완료, 2026-12-13 main 머지 #243 · archive · 새 규약 인제스트 2회)
- **경과**: phase-19(2026-05-28) wiki 레이어를 append-only 출처별 로그로 시작 → phase-28 신선도 검사 → 2026-10-22 "요약 색인에 머문다" 는 지적 → spec-30-01 3층 구조·제자리 갱신 규약, spec-30-02 사실 검증·의미 lint, spec-30-03 컴포넌트 페이지 6개와 이 페이지. `decisions.md`·`patterns.md` 는 삭제하지 않고 격하 보존. 2026-12-13 phase-28 인제스트가 새 규약 첫 실사용 — 이력 보존·매핑 불가 질문은 동작, `covers:` 매핑이 내용 소관 페이지를 놓치는 공백 발견([[wiki/components/docs-wiki]] 기술 부채).
- **관련 페이지**: [[wiki/components/docs-wiki]], [[wiki/schema]]

### update 가 사용자 영역을 덮어쓴다 (반복)
- **상태**: 해소 (phase-31, 2026-12-15 — main 머지 #249)
- **경과**: 2026-04 update 후 기존 사용자 환경이 조용히 깨지는 버그 4건(#82~#84, `.gitignore` 중복) → phase-15(2026-04-29~30)가 stateful fixture·회귀 테스트로 대응. 근본 원인으로 지목된 "사용자/키트 영역 경계 정책" 문서는 작성되지 않았고, in-place upgrade 리팩토링(P2)은 어디에도 등록되지 않았다. 2026-12-13 같은 유형 2건 재현: ① update 가 키트의 Stop·Notification hook 변경을 되돌림, ② `installed.json` 사용자 설정(uxMode·precheck 등) 초기화. spec-30-03 후 spec-x 로 처리하기로 결정(2026-12-13 사용자), P2 는 Icebox 등록. 같은 날 **방향 번복**: spec-x(복원 목록 보완) → "update = 키트 소유 영역 덮어쓰기" (사용자 확인 — 키트 소유만 덮어쓰고 사용자 소유는 쓰지 않음, 전부 덮어쓰기 아님). 복원 목록 보완은 다음 새 키에서 재발하는 방식이라 기각. [[ADR-010]](당시 proposed), `archive/backlog/phase-31.md` 초안이 spec-x 2건과 P2 를 흡수. 확정되면 spec-09-05·15-05·15-06 의 복원 방식이 대체된다. 2026-12-14 순서 결정: 이 작업을 벤치마킹보다 먼저 하고, 번호도 실행 순서대로 맞바꿈(update 재설계 = phase-31, 벤치마킹 = phase-32 — 2026-12-13 커밋·PR #244 에는 옛 번호). phase-31 활성화. 2026-12-14 **전제 재검토**: 착수 직후 사용자 요청으로 ADR-010 의 전제를 다시 점검 — 대상 프로젝트는 기본적으로 `.harness-kit/` 를 gitignore 해(이 저장소만 self-host 추적) 그 안의 설정이 새 clone·팀원에게 없고, 설정 범위(프로젝트·개인·기기)가 섞였으며, 추적되는 등록과 무시되는 스크립트가 머신 간 버전 분열을 만든다는 것을 놓쳤다. ADR-010 개정(설정 범위 분리 — 사용자 결정), 배포 방식(Claude Code plugin 포함)은 리서치 spec-31-01 을 먼저 하고 기존 spec 을 31-02~04 로 밀었다. 2026-12-14 **리서치 결과**(spec-31-01): plugin 배포는 조건부 Go — 권한은 plugin 으로 넣을 수 없어 `settings.json` 에 남고, git pre-commit 은 Claude 밖이라 안정 경로가 없고, 커맨드가 네임스페이스를 얻는다. 실사용(nextmarket-api: gitignore 모드·혼자·머신 1대)에선 머신 간 분열이 잠재 문제라 **복사 유지 + plugin 후속 후보**로 결정(사용자). 31-02~04 는 원안 유지 — plugin 전환 때도 재사용. 2026-12-14 **spec-31-02**: 설정을 범위별 사용자 소유 두 파일(프로젝트 .claude/harness.json 추적·개인 .claude/harness.local.json 무시)로, `installed.json` 은 설치 메타만, state 도 사용자 소유 — install 이 더는 덮지 않는다. ADR-010 Accepted. 남은 것: `settings.json` 키트 항목(31-03), update = install 재실행(31-04). **spec-31-03**: install·uninstall 이 `settings.json` 키트 hook 을 명령으로 식별해 그것만 교체·제거(같은 이벤트 사용자 hook 보존). 조사 중 같은 유형 3건째 확인 — 권한 머지가 합집합이라 키트가 고쳐 뺀 deny(#96 `Edit(~/**)`, spec-25-04 `git reset --hard`)가 기존 설치에 남음(0.6.3 → 현재 update 재현) → 은퇴 목록으로 제거(사용자 결정). Stop·Notification 되돌림은 update.sh 복원 단계 탓이라 31-04 로. 2026-12-15 **spec-31-04**: update = install 재실행 — uninstall·백업·복원 단계를 지우고, install 이 키트 디렉토리를 통째 교체·키트에서 뺀 커맨드를 명단으로 삭제·serena 블록을 설정에서 재생성. 성공 기준 4 의 6 케이스(키트 hook 전달·사용자 hook·설정 보존·뺀 커맨드 제거·serena·멱등)를 기존 설치 fixture 로 고정, 실제 v0.22.0 설치에서 update 로 확인. 같은 날 **phase-FF**: uninstall 도 소유권 표를 따르게 함 — state 기본 보존(`--purge-state` 로 삭제), `.gitignore` 는 지운 것의 줄만 삭제(사용자 결정). 남은 것은 이 스레드 밖: 머신 간 키트 버전 분열(plugin 후속 후보).
- **관련 페이지**: [[wiki/components/install-update]], [[wiki/components/state-config]], [[ADR-010]]
