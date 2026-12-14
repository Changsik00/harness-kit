# spec-31-01: 배포 모델·설정 범위 리서치

## 📋 메타

| 항목 | 값 |
|---|---|
| **Spec ID** | `spec-31-01` |
| **Phase** | `phase-31` |
| **Branch** | `spec-31-01-delivery-model-research` |
| **Base 브랜치** | `phase-31-update-by-overwrite` |
| **상태** | Planning |
| **타입** | Research |
| **작성일** | 2026-12-14 |
| **소유자** | changsik |

## 배경 및 문제 정의

### 현재 상황

phase-31 은 update 의 복원 단계를 없애려고 ADR-010(proposed)을 세웠다. 착수 직후 전제를 다시 점검하자(2026-12-14, 사용자 요청) 설계가 기대던 사실 일부가 틀렸다 — 상세는 ADR-010 Context "2026-12-14 전제 재검토", `backlog/phase-31.md` 결정 기록 "update 설계의 전제".

- 대상 프로젝트는 기본적으로 `.harness-kit/` 를 gitignore 한다(install 절 5b). 이 저장소만 self-host 라 추적한다.
- 그래서 `.harness-kit/` 안의 설정은 새 clone·팀원에게 없고, 추적되는 키트 파일(`.claude/commands/`, `settings.json` hook 등록, `CLAUDE.md` 블록)과 무시되는 키트 파일(`.harness-kit/` 의 스크립트·거버넌스)이 머신 간 버전 분열을 만든다.
- 설정은 범위가 다르다(프로젝트·개인·기기). 범위 분리는 결정됐고(사용자, 2026-12-14) 위치만 잠정이다.
- 키트 코드를 프로젝트 안에 복사하는 배포 방식 자체는 검토된 적이 없다. Claude Code plugin 배포 검토 기록이 archive·ADR 에 0건이다.

### 문제점

1. 배포 방식이 정해지지 않으면 31-03(settings.json 키트 항목 식별)·31-04(update = install 재실행)가 버릴 코드가 될 수 있다. plugin 으로 가면 덮어쓸 키트 파일 대부분이 프로젝트 밖으로 나간다.
2. 버전 분열은 소유권 표만으로 풀리지 않는다. 추적 방식 또는 배포 방식 결정이 필요하다.
3. 설정 파일 위치(잠정 .claude/harness.json·.claude/harness.local.json)가 Claude Code 가 쓰는 이름과 충돌하지 않는지 확인되지 않았다.

### 해결 방안

코드를 바꾸기 전에 네 질문에 근거 있는 답을 낸다. 공식 문서를 1차 근거로, 문서로 판단이 안 서는 항목만 scratch 디렉토리의 최소 시제품으로 확인한다. 결론으로 ADR-010 을 개정하고 phase-31 의 spec 목록을 사용자 승인으로 재배치한다.

## 요구사항

연구 질문 (각 답에 근거 — 문서 URL·시제품 출력·코드 위치 — 를 붙인다. 근거 없는 답은 "미확인" 으로 남긴다):

1. **Q1 — Claude Code plugin 으로 배포할 수 있는가.** 지금 키트가 프로젝트 안에서 하는 일을 plugin 이 하나씩 감당하는지:
   - 1a. 슬래시 커맨드 23개 — 이름이 그대로인가(plugin 네임스페이스가 붙는가), 사용자 UX 영향
   - 1b. hook 16개 — 등록 방식, 공유 헬퍼(`_lib.sh`) 참조, 프로젝트 루트 탐지(`HARNESS_ROOT`)와의 호환
   - 1c. `sdd` CLI — 에이전트·커맨드·hook 이 호출할 경로(지금 `./.harness-kit/bin/sdd`)
   - 1d. 거버넌스 상시 로드 — 지금 `CLAUDE.md` 의 `@.harness-kit/CLAUDE.fragment.md`. plugin 이 항상 켜진 지시를 넣을 수 있는가, 없다면 프로젝트에 남겨야 할 최소 파일
   - 1e. 거버넌스 문서·템플릿 — 에이전트가 Read 하는 안정적 경로
   - 1f. 버전 고정·팀 배포 — 추적되는 프로젝트 설정으로 plugin 과 버전을 지정해 clone 한 팀원이 같은 버전을 받는가, 갱신 UX
   - 1g. 자기 저장소 개발 루프 — 이 저장소에서 원본을 고치면 곧바로 반영되는가
   - 1h. 비용 — 상시 컨텍스트 증가, 오프라인·비-GitHub 원격, `--export-format`(Cursor·Copilot) 영향
   - 1i. 기존 설치(복사 방식) → plugin 이전 경로
2. **Q2 — plugin 이 No-Go 이거나 일부만 될 때 버전 분열을 어떻게 막는가.** 후보: (가) 기본 모드를 키트 파일 추적으로 전환 (나) 무시 모드 유지 + 추적되는 등록이 스크립트 부재를 견디게 함 (다) 섞음. 각 안의 새 clone 절차와 비용.
3. **Q3 — 설정 범위와 위치.** 설정 키 전수(`backlogDir`·`specsDir`·`gitignore`·`precheck`·`models`·`uxMode`·`directorMode`·`extensions`)와 state 를 프로젝트/개인/기기로 분류하고, 잠정 위치가 Claude Code 의 `.claude/` 사용과 충돌하지 않는지, 로컬 파일의 gitignore 를 누가 넣는지 정한다.
4. **Q4 — 실사용 근거.** nextmarket-api 가 `.harness-kit/` 를 추적하는지, 함께 쓰는 사람이 있는지 (사용자 확인).
5. **결론**: Q1 에 Go / 조건부 Go / No-Go 판정. 판정 기준 — Go: 1a~1f 를 프로젝트 쪽 키트 파일 없이(사용자 소유 파일 + 최소 포인터 1개 이하) 감당. 조건부 Go: 작은 프로젝트 쪽 보조 파일이 필요. No-Go: 1c(sdd 경로) 또는 1d(상시 로드)를 감당 못 함.
6. **반영**: ADR-010 개정(배포 방식 결정, 설정 위치 확정), `backlog/phase-31.md` spec 목록·성공 기준 재배치안 — 사용자 승인 후 반영. wiki install-update·state-config·threads 갱신.

## Out of Scope

- 키트 코드(`install.sh`·`update.sh`·`sources/`) 변경 — 시제품은 저장소 밖 scratch 에서만, 커밋하지 않는다
- plugin 전환 구현 (Go 면 후속 spec 으로)
- `get.sh`·`/hk-update` 가 릴리스가 아닌 `main` 을 받는 문제 — ADR-010 Context 에 기록만, 별도 판단
- permissions 관리 방식 (spec-31-03 착수 시)

## 🛑 사용자 검토 필요

> [!IMPORTANT]
> - [ ] **Q4 는 사용자만 답할 수 있다** — nextmarket-api 의 `.harness-kit/` 추적 여부와 사용 인원. 리서치 도중 한 번 묻는다
> - [ ] **판정 기준** (요구사항 5) — "프로젝트 쪽 키트 파일 0~1개" 를 Go 의 선으로 둔다. 더 느슨하게(예: 포인터 파일 몇 개 허용) 둘지
> - [ ] **결론 반영은 승인 후** — 리서치가 plugin Go 를 내면 phase-31 의 제목·31-03·31-04·성공 기준 3·4 가 바뀐다. 재배치안을 보여 드리고 승인받은 뒤 문서에 반영한다

> [!WARNING]
> - [ ] 공식 문서가 기능 여부를 명확히 하지 않으면 시제품이 필요하다. 시제품은 이 머신의 Claude Code 사용자 설정(plugin 설치 목록)을 건드릴 수 있어, 실행 전에 무엇을 설치·제거하는지 알리고 확인받는다

## 핵심 전략

| 컴포넌트 | 전략 | 이유 |
|:---:|:---|:---|
| **근거** | 공식 문서 1차, 시제품은 문서로 안 풀리는 항목만 | 시제품은 사용자 환경을 건드리고 비싸다 |
| **기록 위치** | 결과를 이 spec.md 의 "§ 결과" 절에 (spec-15-01 audit 선례) | constitution 의 report.md 규약은 템플릿·도구가 없는 미운영 규약(audit P2 기록) |
| **판정** | 질문별 표(지원 / 부분 / 불가 / 미확인 + 근거) → 요구사항 5 기준으로 판정 | 결론이 표에서 기계적으로 따라 나오게 |
| **반영 순서** | 결과 → 사용자 승인 → ADR-010·phase-31·wiki | 결론이 phase 범위를 바꿀 수 있어 승인이 먼저 |

## Proposed Changes

#### [MODIFY] `specs/spec-31-01-delivery-model-research/spec.md`
"§ 결과" 절 추가 — Q1~Q4 답과 근거, 판정.

#### [MODIFY] `docs/decisions/ADR-010-update-by-ownership-overwrite.md`
배포 방식 결정, 설정 위치 확정 (승인 후).

#### [MODIFY] `backlog/phase-31.md`
spec 목록·성공 기준·통합 시나리오 3 의 새 clone 절차 재배치 (승인 후).

#### [MODIFY] `docs/wiki/components/install-update.md`, `docs/wiki/components/state-config.md`, `docs/wiki/threads.md`, `docs/wiki/direction.md`
반복·미결 4 등 처분.

## 검증 계획

```bash
./.harness-kit/bin/sdd doctor        # wiki 사실 검증·ADR 인덱스·stale ADR
bash tests/run.sh                    # 문서 변경 회귀 (ADR 검사·wiki 스키마 테스트)
```

수동 검증:
1. § 결과 의 모든 답에 근거(URL·출력·코드 위치)가 있다 — 없으면 "미확인" 표기
2. 판정이 요구사항 5 기준과 표에서 따라 나온다

## 롤백 계획

- 문서만 바뀐다 — `git revert`. 시제품은 저장소 밖 scratch 라 되돌릴 것이 없고, 설치했던 plugin 이 있으면 제거 명령을 결과에 기록한다.

## ADR 후보

- [x] ADR 가치 있는 결정 있음 → ADR-010 개정 (배포 방식). plugin 전환이 Go 면 별도 ADR 후보 `kit-delivery-as-plugin` (type: decision)
- [ ] 없음

## ✅ Definition of Done

- [ ] 모든 테스트 PASS
- [ ] `walkthrough.md` 와 `pr_description.md` 작성 및 ship commit
- [ ] `spec-31-01-delivery-model-research` 브랜치 push 완료

---

## § 결과

> 근거 표기: 문서 인용은 URL, 이 저장소 사실은 파일 위치. "판단" 은 근거에서 끌어낸 해석, "미확인" 은 문서에 없고 시제품도 안 한 것.
> 문서 열람 2026-12-14 (code.claude.com/docs/en — plugins, plugins-reference, plugins/components, plugins/loading, plugins/cli-reference, plugin-marketplaces, discover-plugins, hooks, memory, settings, settings-reference, skills).

### Q1 — Claude Code plugin 으로 배포할 수 있는가 (문서 조사)

| # | 키트가 지금 하는 일 | plugin 에서 | 판정 | 근거 |
|---|---|---|:---:|---|
| 1a | 커맨드 23개 `/hk-*` (`.claude/commands/`) | `commands/<file>.md` → `/<plugin>:<file>` 로 **네임스페이스가 붙는다**. 접두 없는 호출은 문서에 없음. commands 는 "older format", 새 작업은 skills 권장(둘 다 동작) | 부분 | plugins/components ("becomes `/<plugin>:<file>`", "skills supersede them"), skills ("plugin skills are namespaced as `/plugin-name:skill-name`") |
| 1b | hook 16개 + 공유 헬퍼, 루트 탐지 `HARNESS_ROOT=$(pwd)` (`sources/hooks/_lib.sh`) | `hooks/hooks.json`(settings 와 같은 모양). hook 프로세스에 `CLAUDE_PLUGIN_ROOT`·`CLAUDE_PROJECT_DIR` 환경 변수. 루트 탐지는 `CLAUDE_PROJECT_DIR` 로 바꿔야 함 | 지원 | plugins/components ("`hooks/hooks.json` at the plugin root"), hooks ("export them as the environment variables `CLAUDE_PROJECT_DIR`, `CLAUDE_PLUGIN_ROOT`…") |
| 1c | 에이전트가 `./.harness-kit/bin/sdd` 실행 | plugin `bin/` 은 **Bash 도구의 PATH** 에 들어가 `sdd` 로 실행. hook 프로세스의 PATH 는 미기재(→ `${CLAUDE_PLUGIN_ROOT}/bin/sdd` 로 호출). **Claude Code 밖(터미널·git hook)은 미기재** | 부분 | plugins-reference ("Files here are on the Bash tool's `PATH` while the plugin is enabled"), ("The variables aren't present in the environment of commands Claude runs through the Bash tool") |
| 1d | `CLAUDE.md` 의 `@.harness-kit/CLAUDE.fragment.md` 상시 로드 (1,155자) | plugin 루트 `CLAUDE.md` 는 **로드되지 않음**. 대신 SessionStart hook 의 stdout·`additionalContext` 가 컨텍스트에 들어가고, `compact` 매처로 압축 뒤 재주입. 상한 10,000자. 단 "plugin 이 세션 시작 뒤 늦게 로드되면 첫 프롬프트에 그 hook 의 컨텍스트가 빠질 수 있음". plugin hook 의 SessionStart 주입 자체는 문서에 명시 없음(같은 메커니즘) | 부분 (시제품 필요) | plugins-reference ("A `CLAUDE.md` at the plugin root isn't loaded as context"), hooks ("adds a SessionStart hook's plain-text stdout to Claude's context", 상한 "capped at 10,000 characters", "If a plugin finishes loading after the session starts…") |
| 1e | 거버넌스 문서·템플릿을 `.harness-kit/agent/…` 경로로 Read | 스킬·커맨드·에이전트 본문의 `${CLAUDE_PLUGIN_ROOT}` 는 절대 경로로 치환됨. **거버넌스 문서 본문은 치환 대상이 아님**(에이전트가 Read 하는 일반 파일) — agent.md 13곳·constitution 2곳·align.md 3곳의 `.harness-kit/…` 참조를 sdd 가 경로를 알려 주는 방식 등으로 바꿔야 함 | 부분 | plugins-reference ("Skill, command, and agent content — Anywhere in the Markdown body"), 이 저장소 `grep` (sources/governance) |
| 1f | 팀 배포 = 각자 install (기본 모드 `.harness-kit/` gitignore) | 프로젝트 범위 = 커밋된 `.claude/settings.json` 의 `enabledPlugins`·`extraKnownMarketplaces`. 그러나 "프로젝트 settings 에만 켜진 plugin 은 자기 머신에 설치하기 전까지 로드되지 않음" — 팀원마다 `claude plugin install <name>@<mkt> --scope project` 1회 + 폴더 신뢰. 버전 고정은 plugin.json `version`·마켓플레이스 `#ref`/`sha`, **프로젝트 settings 로 버전 고정은 미기재**. 자동 갱신은 비공식 마켓플레이스 기본 꺼짐 | 부분 | plugins/loading ("doesn't load at session start until you install it on your machine"), settings ("apply only after each teammate trusts the folder"), discover-plugins ("Add `#ref` to pin", "Off by default") |
| 1g | 이 저장소: 원본 수정 → 사본 `cp` | `--plugin-dir` 는 디렉토리를 제자리 로드(세션 한정, 설치 안 함). 로컬 마켓플레이스는 다음 세션 또는 `/reload-plugins` 로 반영. plugin 구조(`.claude-plugin/plugin.json`, `commands/`, `hooks/hooks.json`, `bin/`)에 맞게 `sources/` 재배치 필요 | 지원 (구조 변경) | plugins/loading ("the directory loads in place"), plugin-marketplaces ("Your edits take effect at the next session start or when you run `/reload-plugins`") |
| 1h | 비용·호스팅 | 커맨드·스킬 이름·설명은 매 턴 컨텍스트(지금과 같음). 아무 git 호스트·비공개 저장소 가능, 로컬 캐시(`~/.claude/plugins/cache/<mkt>/<plugin>/<version>/`, 옛 버전 14일 후 정리). `--export-format`(Cursor·Copilot)은 plugin 과 무관 — install 쪽 기능으로 남음(판단) | 지원 | discover-plugins ("Git repository on any host"), plugin-marketplaces ("The repository can be private"), plugins/loading (캐시 경로·14일) |
| 1i | 기존 설치 → plugin 이전 | 문서 범위 밖. 판단: 키트 코드(`.harness-kit/` 의 agent·hooks·bin, `.claude/commands/hk-*`, settings hook 등록, `CLAUDE.md` 블록)를 지우고 사용자 파일(설정·state·backlog·specs)은 남긴 뒤 `enabledPlugins` 등록 — ADR-010 소유권 표가 그대로 이전 규칙이 됨 | (판단) | ADR-010 Decision |

**문서에서 새로 드러난 제약** (질문 목록 밖):

- **권한(permissions)을 plugin 이 넣을 방법이 없다** — 구성 요소 목록에 settings·permissions 가 없음(미기재). 키트는 지금 allow 67·deny 55·ask 4 개를 `settings.json` 에 합집합으로 넣는다(`sources/claude-fragments/settings.json.fragment`). deny 는 안전장치라 plugin 으로 가도 **프로젝트 `settings.json` 에 키트 몫이 남는다** — 섞인 파일 처리(spec-31-03)는 어느 길이든 필요. 근거: plugins-reference·plugins/components 구성 요소 표.
- **git pre-commit 은 Claude Code 밖에서 돈다** — 시크릿 차단(`check-secrets.sh`, 차단 모드)·lint·scope 검사(`sources/hooks/pre-commit.sh`)가 `.harness-kit/hooks/` 경로에 기댄다. plugin 경로는 버전마다 바뀌고(`${CLAUDE_PLUGIN_ROOT}` "changes when the plugin updates") Claude 밖 PATH 는 미기재 → 안정 경로가 없다. 후보: SessionStart hook 이 매 세션 pre-commit 블록을 현재 경로로 갱신(옛 버전 디렉토리는 14일 유지되어 그 사이 안전) — 미확인.
- **사람이 터미널에서 `sdd` 를 쓰는 경로가 없다** — `bin/` PATH 는 Bash 도구 한정(미기재 = 보장 없음). README 의 `sdd …` 안내는 슬래시 커맨드나 별칭으로 바꿔야 함.
- **버전 분열의 성격이 바뀐다** (판단) — 머신 *안에서는* 커맨드·hook·sdd 가 한 plugin 버전에서 오므로 "새 등록 + 옛 스크립트" 조합이 사라진다. 머신 *사이에서는* 팀원마다 plugin 버전이 다를 수 있고, 프로젝트 settings 로 고정할 수 있는지는 미기재.

**Q1 중간 판정** (요구사항 5 기준, 시제품 전): 1b·1g·1h 지원, 1a·1c·1e·1f 부분, 1d 시제품 필요. No-Go 조건(1c sdd 경로·1d 상시 로드 불가)에는 해당하지 않는다 — 1c 는 Claude 안에서 지원, 1d 는 SessionStart 주입으로 가능성이 문서에 있다. 다만 **권한·git pre-commit 때문에 프로젝트 쪽 키트 몫(settings.json 키트 항목, `.git/hooks/pre-commit` 블록)이 남으므로** Go 기준("프로젝트 쪽 키트 파일 0~1개")은 이미 넘는다 → 현재 기울기는 **조건부 Go**. Task 2 시제품으로 1d(plugin SessionStart 주입·compact 재주입·늦은 로드), 1a(접두 없는 호출), 1c(hook 프로세스 PATH)를 확인한다.

#### Task 2 시제품 결과 (2026-12-14, Claude Code 2.1.346)

저장소 밖 scratch 에 최소 plugin(`hkproto`: `.claude-plugin/plugin.json`, `commands/ping.md`, `bin/sdd-proto`, `hooks/hooks.json` 의 SessionStart·PreToolUse(Bash))과 빈 git 프로젝트를 만들고 `claude -p --plugin-dir <plugin> --no-session-persistence --max-budget-usd 0.5` 로 3회 실행. `--plugin-dir` 는 세션 한정 로드라 사용자 plugin 설치 목록·설정은 바뀌지 않았다(제거할 것 없음).

| 확인 항목 | 결과 | 관찰 |
|---|---|---|
| 1d plugin SessionStart hook 의 컨텍스트 주입 | **된다** | 모델이 컨텍스트에서 `SessionStart:startup hook success: HKPROTO-GOVERNANCE-MARKER-9182: …` 를 그대로 인용 |
| 1c 에이전트 Bash 도구에서 `bin/` 맨이름 실행 | **된다** | `sdd-proto` → `SDD-PROTO-OK from <plugin>/bin/sdd-proto` |
| 1c hook 프로세스 PATH 에 `bin/` | **없다** | SessionStart·PreToolUse hook 모두 `command -v sdd-proto` → NO. hook 은 `"${CLAUDE_PLUGIN_ROOT}/bin/sdd"` 로 불러야 함 |
| 1b hook 환경 | 문서와 같음 | `CLAUDE_PLUGIN_ROOT`=plugin 디렉토리, `CLAUDE_PROJECT_DIR`=프로젝트, hook 의 `pwd`=프로젝트 |
| 1a 접두 없는 커맨드 호출 | **된다 (충돌 없을 때, `-p` 모드)** | `/ping` 과 `/hkproto:ping` 모두 `PING-OK-4471`. 대화형 모드·같은 이름 충돌 시 동작은 미확인 |
| 1d 압축 뒤 재주입·늦은 로드 | 미확인 (문서 근거만) | 비대화로 재현 어려움. 문서: `compact` 매처 존재, 늦게 로드된 plugin 의 hook 컨텍스트는 첫 프롬프트에 빠질 수 있음 |

**Q1 판정 갱신**: 1d·1c(Claude 안)·1a(충돌 없을 때)가 시제품으로 확인돼 No-Go 조건에 해당하지 않는다. 남는 프로젝트 쪽 키트 몫은 ① `settings.json` 의 권한(allow·deny·ask)과 plugin 활성화 항목 ② `.git/hooks/pre-commit` 블록(경로 안정화 방식 미확인) — 요구사항 5 의 Go 기준(0~1개)을 넘으므로 **조건부 Go**. 조건은 Q2·결론에서 정리한다.

### Q2 — 버전 분열을 어떻게 막는가

기본 모드(`.harness-kit/` gitignore)에서 추적되는 키트 몫: `.claude/commands/` 23개, `settings.json` hook 등록·권한, `CLAUDE.md` 블록. 무시되는 키트 몫: `.harness-kit/` 의 agent(108K)·hooks(88K)·bin(180K) (이 저장소 실측 `du`, 커맨드 132K, 추적 파일 65개).

| 안 | 새 clone 절차 | 머신 안 일관성 | 머신 사이 일관성 | 비용 |
|---|---|---|---|---|
| (가) 기본 모드를 키트 파일 추적으로 | clone 만으로 끝 | 보장 (git 이 한 덩어리로 옮김) | 보장 (커밋된 버전) | 대상 저장소에 키트 파일 ~65개·~500K 커밋, update 마다 큰 diff(PR 잡음). 이미 `--no-gitignore` 로 가능한 모드라 기본값만 바뀜 |
| (나) 무시 모드 유지 + 추적되는 등록이 스크립트 부재를 견딤 | clone 후 install | 보장 안 됨 (새 등록 + 옛 스크립트 조합 그대로) | 보장 안 됨 | hook 명령마다 부재 검사 래퍼. 증상(오류)만 숨기고 분열은 남음 |
| (다) plugin | clone 후 `claude plugin install … --scope project` 1회 + 폴더 신뢰 (Q1 1f) | 보장 (커맨드·hook·sdd 가 한 plugin 버전) | 프로젝트 settings 로 버전 고정 미기재 — 대신 프로젝트 설정에 기대 키트 버전을 적고 SessionStart 가 비교해 경고하는 방식이 가능(판단) | Q1 의 부분 항목들 — 커맨드 네임스페이스, 거버넌스 본문 경로 재작성, 권한·pre-commit 은 프로젝트에 남음, `sources/` 재배치, 기존 설치 이전, install.sh 기반 테스트 재작성 |

판단: (나)는 분열을 해결하지 않아 제외. (가)는 가장 단순하고 확실하지만 대상 저장소를 키트 파일로 채운다. (다)는 머신 안 분열을 원리적으로 없애지만 전환 비용이 가장 크다.

### Q3 — 설정 범위와 위치

| 설정 | 지금 위치 | 범위 | 이유 |
|---|---|---|---|
| `backlogDir`·`specsDir` (prefix) | `harness.config.json` | 프로젝트 | sdd 가 작업 디렉토리를 찾는 키 — 사람마다 다르면 다른 디렉토리를 봄 |
| `gitignore` (설치 방식 선택) | `harness.config.json` | 프로젝트 | 설치 모드 자체. plugin 이면 의미가 사라짐 |
| `precheck` | `installed.json` | 프로젝트 | 프로젝트 빌드 도구의 명령(`npm run lint` 등) |
| `models` (director·worker·scout) | `harness.config.json` | 프로젝트 (판단) | 팀 관례. 개인 비용 선호로 덮어쓸 여지 — 로컬 파일 덮어쓰기는 수요가 생기면 |
| `uxMode` | `installed.json` | 개인 | 질문 패널 선호 |
| `directorMode` | `installed.json` | 개인 (판단) | 작업 방식·비용 선택 |
| `extensions` (serena 설치 기록) | `installed.json` | 기기 | `claude mcp add --scope local\|user` 등록이 머신 단위 (ADR-007) |
| state (`.claude/state/`) | 그대로 | 개인·기기 | 이미 gitignore |
| kitVersion·kitOrigin·installedAt·installedCommands | `installed.json` | 키트 소유 (설치 메타) | plugin 이면 plugin 버전이 대신함 |

위치: 잠정 이름 .claude/harness.json(추적)·.claude/harness.local.json(gitignore) 은 문서상 충돌 없음 — Claude Code 가 `.claude/` 에 정의한 이름은 `settings.json`·`settings.local.json`·`CLAUDE.md`·`AGENTS.md`·`rules/`·`skills/`·`commands/`·`agents/`·`worktrees/` 이고 `harness.*` 는 없다(memory·settings·skills 문서). Claude Code 의 자동 gitignore 는 자기가 만든 `settings.local.json` 에만 적용되므로, **로컬 설정 파일의 gitignore 는 키트가 넣어야 한다**(install, 또는 sdd 가 그 파일을 처음 만들 때). 근거: settings ("Claude Code keeps it out of git when it creates the file; if you create it by hand, add it to `.gitignore` yourself").

**새로 찾은 선택지 — `.claude/rules/`**: rule 파일 중 `paths` frontmatter 가 없는 것은 "loaded at launch with the same priority as `.claude/CLAUDE.md`"(memory). 복사 방식을 유지하더라도 상시 fragment 를 사용자 `CLAUDE.md` 에 마커 블록으로 끼우는 대신 키트 소유 rule 파일 하나로 둘 수 있다 → 섞인 파일 하나(`CLAUDE.md`)가 키트 소유 파일로 바뀐다. plugin 이면 SessionStart 주입이 이 역할.

### Q4 — 실사용 근거 (2026-12-14 사용자 답)

- nextmarket-api 는 **gitignore 모드**(기본값)로 쓰고 있다.
- 사용 형태는 **혼자, 머신 1대**.

판단: 새 clone·팀원·머신 간 버전 분열은 **지금은 잠재 문제**다(실제로 겪지 않음). 실제로 겪는 문제는 같은 머신의 update 가 설정·hook 변경을 잃는 것(2026-12-13 재현 2건)이다. 설정 범위 분리는 비용이 작고 어느 길이든 필요해 그대로 가치가 있다.

### 판정

**Q1 plugin 배포: 조건부 Go.** No-Go 조건(sdd 경로·상시 로드 불가)은 시제품으로 해소됐다 — Bash 도구 `bin/` PATH, SessionStart 주입. Go 가 아닌 이유는 프로젝트 쪽에 키트 몫이 남기 때문이다. 조건:

1. **권한은 프로젝트 `settings.json` 에 남는다** (plugin 구성 요소에 없음) → 섞인 파일에서 키트 항목을 식별·교체하는 처리(spec-31-03 류)가 plugin 에서도 필요.
2. **git pre-commit 의 안정 경로** — Claude 밖에서 plugin 경로를 찾는 방식(SessionStart 가 매 세션 블록 갱신 등)을 시제품으로 확인해야 함.
3. **커맨드 이름** — `/hk-align` → `/<plugin>:<name>` (충돌 없으면 접두 없이도 동작, `-p` 모드 확인). 거버넌스·문서·테스트의 커맨드 참조 갱신.
4. **거버넌스 본문 경로** — agent.md 등의 `.harness-kit/…` 참조를 sdd 가 경로를 알려 주는 방식으로.
5. **전환 비용** — `sources/` 를 plugin 구조로 재배치, 기존 설치 이전, install.sh 기반 테스트 재작성, 압축 뒤 재주입·늦은 로드 실측.

**plugin 전환과 지금 phase 작업의 관계** (판단): 복사 방식을 유지하는 phase-31 작업은 plugin 전환 때 버려지지 않는다 — 설정 범위 분리(31-02)는 그대로, `settings.json` 키트 항목 식별(31-03)은 권한이 남고 옛 hook 등록을 지워야 해서 그대로, 명단 기준 키트 파일 제거(31-04)는 복사본을 걷어내는 이전 단계에 그대로 쓰인다. 반대로 plugin 을 먼저 하면 지금의 통증(같은 머신 update)을 전환 비용 전체를 치른 뒤에야 고친다.

**설정 위치 확정**: .claude/harness.json(프로젝트, 추적)·.claude/harness.local.json(개인·기기, gitignore — 키트가 gitignore 추가). 범위 분류는 Q3 표.

### 반영 (2026-12-14 사용자 결정: "복사 유지 + plugin 후속")

- **배포 방식**: 복사 방식 유지. plugin 전환은 조건부 Go 로 기록하고 대기 phase 후보로 둔다 — 재검토 계기: 여러 머신·팀 사용이 생기거나, phase-31 뒤에도 update 통증이 재발할 때. 조건 1~5 가 그 phase 의 입력.
- **기본 gitignore 모드 유지** — Q2 (가) 는 채택하지 않음 (실사용 혼자·머신 1대에서 대상 저장소에 키트 파일을 채울 이유가 약함).
- **phase-31**: 31-02 설정 범위 분리(위치 확정), 31-03 `settings.json` 키트 항목 식별, 31-04 update = install 재실행 — 원안 유지. 31-04 에 `.claude/rules/` 로 상시 fragment 를 옮겨 `CLAUDE.md` 마커 블록을 없애는 안을 검토 항목으로 추가. 성공 기준 2·통합 시나리오 3 은 "새 clone 후 install 에서 프로젝트 설정이 이어짐" 으로 좁히고, 머신 간 버전 일치는 plugin 후속으로 넘김.
- **ADR-010**: "보류 — 배포 방식" → "복사 방식 유지", 설정 위치 확정, plugin 대안을 조건부 Go 로.
