# harness-kit

*Not an AI coding framework. A reliability layer for AI-assisted engineering.*

> Claude Code를 위한 SDD(Spec-Driven Development) 거버넌스 부트스트랩 툴킷
> 한 번 만들어두고, 다음 프로젝트에서는 한 줄로 같은 하네스를 깐다.

[![version](https://img.shields.io/badge/dynamic/json?url=https://raw.githubusercontent.com/Changsik00/harness-kit/main/version.json&query=$.version&label=version&color=blue)](./version.json)
[![target](https://img.shields.io/badge/target-macOS%20%2B%20Claude%20Code-green)](#-대상-환경-및-의존성)
[![status](https://img.shields.io/badge/status-alpha-orange)](#)

---

## 💡 이 키트는 무엇인가

Claude Code를 그냥 쓰면 강력한 일반 비서지만, **반복 가능한 절차**와 **위반 방지**는 약합니다. "테스트를 먼저 써야 한다", "Plan을 검토한 뒤에 코드를 짜야 한다", "main 브랜치에서는 직접 커밋하지 않는다" — 이런 규칙들은 말로 하면 금방 잊힙니다.

harness-kit은 그 격차를 메꿉니다. **의도를 문서로 적는 것**에서 끝나지 않고, **강제까지 코드로 박는다**가 핵심입니다. 거버넌스 문서를 설치하고, hook으로 위반을 차단·경고하고, 슬래시 커맨드로 자주 하는 절차를 한 단어로 줄입니다.

| | 기능 | 설명 |
|:---:|---|---|
| 1 | **거버넌스** | constitution / agent.md로 에이전트 행동 규약을 명문화 |
| 2 | **자동 강제** | hook으로 main 브랜치 작업·시크릿 커밋·Plan Accept 우회(git pre-commit)를 차단하고, 테스트 미실행 커밋 등 휴리스틱 항목은 경고(warn)로 알림 |
| 3 | **재현성** | 슬래시 커맨드와 `sdd` 메타 명령으로 자주 하는 절차를 한 단어로 |
| 4 | **재사용** | `install.sh` 한 번으로 다음 프로젝트에도 같은 환경 즉시 도입 |
| 5 | **모델 분배** | Opus로 기획·판단, Sonnet으로 태스크 실행, Opus sub-agent로 독립 코드 리뷰 |

### 🎯 왜 이 구조인가

에이전트가 빠르게 코드를 뽑는 시대에 가장 비싼 비용은 **나중에 그 코드를 설명하지 못하는 것** (이해 부채, understanding debt) 입니다. 잘못된 가정 위에 PR 다섯 개가 쌓인 뒤에야 깨닫는 사고, "사흘 뒤 자기 코드 동작을 설명 못 하는" 상태가 그 결과입니다. harness-kit은 그 부채가 쌓이지 않도록 세 가지를 구조로 강제합니다.

- **선언형 명세 우선** — `spec.md`가 배경·요구사항·실행 계획을 한 문서에 담고, 사람이 검토한 뒤에야 에이전트가 코드를 만집니다.
- **Plan Accept = 가정 검증 게이트** — 단순 "go" 신호가 아니라, 잘못된 전제 위에 코드가 쌓이는 것을 막는 마지막 검문소입니다.
- **walkthrough.md** — 구현 내용 나열이 아니라 *예상 못한 발견·디버깅·결정 이유*만 기록해, 6개월 뒤에도 자기 코드를 설명할 수 있게 합니다.

---

## 🖥 대상 환경 및 의존성

| 항목 | 지원 | 비고 |
|---|:---:|---|
| **macOS** | ✅ 1차 | Sonoma+, Apple Silicon / Intel — 기본 bash 3.2 로 동작 |
| **Linux** | △ | bash 3.2+, jq, git 이 있으면 동작 가능 (best-effort) |
| **Windows** | △ 미검증 | Git Bash + jq 환경에서 동작 가능성 있음. WSL2 권장 |
| **AI 호스트** | Claude Code 전용 | `.claude/` 구조 + hooks + settings.json에 의존 |

```bash
# 필수 의존성 설치 (macOS) — bash 는 기본 3.2 로 충분
brew install jq git
```

---

## 📦 설치

```bash
curl -fsSL https://raw.githubusercontent.com/Changsik00/harness-kit/main/get.sh | bash -s -- --yes ~/Project/my-app
```

| 옵션 | 설명 |
|---|---|
| `--yes` | 모든 프롬프트 자동 수락 |
| `--version 0.8.0` | 특정 버전 설치 (git tag 기준) |
| `--update` | 기존 설치 갱신 |
| `--uninstall` | 제거 (backlog/, specs/, archive/ 산출물 보존) |
| _(대상 생략)_ | 현재 디렉토리에 설치 |

### 개발자용 — 로컬 clone으로 설치

```bash
git clone https://github.com/Changsik00/harness-kit.git
cd harness-kit

# 설치
bash install.sh ~/Project/my-app

# Cursor IDE용 .cursorrules 함께 생성
bash install.sh --export-format=cursor ~/Project/my-app

# GitHub Copilot용 .github/copilot-instructions.md 함께 생성
bash install.sh --export-format=copilot ~/Project/my-app

# 미리 보기 (변경 없음)
bash install.sh --dry-run ~/Project/my-app
```

---

## 📖 핵심 개념

**SDD (Spec-Driven Development)** — 코드를 작성하기 전에 Spec(명세)과 Plan(실행 계획)을 문서로 먼저 작성하고, 사람이 검토·승인한 뒤에만 구현에 들어가는 개발 방식입니다. 에이전트의 "먼저 짜고 나중에 생각하는" 충동을 구조적으로 막습니다.

### 작업 유형

| 유형 | 역할 | PR? | 언제 쓰나 |
|---|---|:---:|---|
| 🏗 **Phase** | 연관 Spec 묶음 (Epic) | ✅ | 3개+ Spec이 묶이거나 통합 테스트가 필요할 때. `--base`로 Phase 전용 브랜치 생성 가능 |
| 📝 **Spec** | Phase 내 단일 PR 단위 | ✅ | 1 Spec = 1 PR. `spec.md` → `task.md` 작성 후 Plan Accept |
| 🔧 **spec-x** | Phase 없이 독립 단발 PR | ✅ | 버그 수정, 문서 정리 등. `sdd specx done <slug>`으로 마무리 |
| 🪶 **phase-FF** | Phase 안의 작은 항목 | ❌ | 되돌리기 쉬운 1~2 커밋. spec 없이 Phase 브랜치에 직접 커밋하고 Phase PR 에서 함께 검토 (`--base` 로 만든 Phase 에서만, [ADR-004](docs/decisions/ADR-004-phase-ff-first-class.md)) |
| ⚡ **FF** | PR 없이 직접 커밋 | ❌ | 오탈자, 설정 변경 등 사소한 수정. state.json 변경 없음 |
| 🧊 **Icebox** | 아이디어 보관소 | — | 실행 불가. `queue.md`에 기록 후 나중에 Phase나 spec-x로 승격 |

### 프로젝트 구조와 상태 관리

| 경로 | 역할 |
|---|---|
| `backlog/queue.md` | 📊 대시보드 — 진행 중/대기/완료 Phase + Icebox. `sdd`가 자동 갱신 |
| `backlog/phase-{NN}.md` | 📋 Phase별 작업 지도 — Spec 표 + 통합 테스트 시나리오 |
| `specs/spec-{NN}-{NN}-{slug}/` | 📁 작업 산출물 — spec.md, task.md, walkthrough.md, pr_description.md |
| `archive/` | 🗄 완료 항목 보관 — `sdd archive`로 정리. 조회 시 `(archived)` 표시 |
| `docs/decisions/` | 🧭 ADR — 여러 spec 에 걸쳐 오래 가는 결정과 그 이유 |
| `docs/rca/` | 🩹 RCA — 되풀이된 버그 카드. 막는 장치가 들어가야 닫힘 (→ [반복되는 버그 관리](#반복되는-버그-관리)) |
| `docs/wiki/` | 📚 지금의 설계·번복·미결을 모은 지식 (`/hk-wiki-ingest` 로 갱신) |
| `.claude/state/current.json` | ⚙️ 런타임 상태 — `phase`, `spec`, `planAccepted`, `lastTestPass` 등. hook이 읽어 Plan Accept·테스트 통과 여부를 판단. `.gitignore` 대상 |

### 🔒 핵심 규칙

| | 규칙 | 강제 수단 |
|---|---|---|
| 🛑 | **Plan Accept 전 코드 편집 금지** | `check-plan-accept.sh` hook |
| 1️⃣ | **One Task = One Commit** | task.md 체크박스 |
| 🚫 | **main 브랜치 직접 작업 금지** | `check-branch.sh` hook |
| 🧪 | **TDD: 테스트 → 구현 → 커밋** | `check-test-passed.sh` hook |
| 🤖 | **Auto 정지규칙 — 비가역 행동에서 멈춤** | `check-irreversible.sh` hook (auto=차단/attended=경고) |
| ✅ | **사후 검증 — 가짜 green·테스트 실패 방어** | `check-test-trust.sh`·`post-commit-verify.sh` hook |

### ⚡ 실행 모드

"사람이 얼마나 붙어 있는가"에 따라 **네 가지** 모드를 선택합니다. 핵심 원칙(ADR-009): 거버넌스를 *agent 신뢰도에 반비례·blast-radius 에 비례* 해 적용하고, 예산을 **사전 게이트 → 사후 검증** 으로 이동한다.

| 모드 | 사람 | 전환 | Plan Accept | 동작 |
|---|---|---|:---:|---|
| 🔵 **Governed** (기본) | 붙어 있음 | `sdd mode governed` | ✅ 필수 | 완전한 SDD 절차. spec.md → task.md → Plan Accept → Strict Loop |
| ⚡ **Turbo** | 붙어 있음 | `sdd mode turbo` | ⬜ 생략 | Plan Accept 없이 즉시 편집. 커밋 후 `post-commit-verify` 자동 — 테스트 실패 시 `git revert` 자동 |
| 🤖 **Auto** (자율·unattended) | **없음** | `sdd mode auto` | ⬜ 생략 | phase 전체를 fire-and-forget. 결정은 기본값+로그(논블로킹), `phase-ship` PR 1회 검토. 안전은 **정지규칙 + 사후 검증** 이 담당 (↓ Auto 모드) |
| 🏃 **FF** (Fast-Forward) | 붙어 있음 | 수동 | — | spec/PR 없이 직접 커밋. 오탈자·설정 등 극소 수정에만 |

> 전환: `/hk-turbo` (governed↔turbo 토글), `/hk-auto` (governed↔auto 토글), `sdd mode auto|turbo|governed`. 현재 모드는 `sdd status` 에 항상 표시됩니다.
>
> **turbo vs auto** — 둘 다 Plan Accept 를 생략하고 `post-commit-verify` 로 사후 검증한다(공유 엔진). 차이는 *사람이 붙어 있는가* 단 하나: **turbo = attended** (결정 때 질문하면 사람이 답하고, 비가역 행동은 경고), **auto = unattended** (그 위에 질문 차단·정지규칙 실제 block·결정 로그를 얹음). 즉 `auto ≈ turbo + 무인 안전망`. 사람이 붙어 빠르게 가려면 turbo, 걸어두고 떠나려면 auto.

#### 🤖 Auto 모드 — "걸어두고 딴 일"

`sdd mode auto` 는 phase 전체를 **사람 없이** 자율 수행하기 위한 모드입니다 (ADR-009 구현). turbo 가 *attended 빠른 모드* 라면 auto 는 *unattended* — 결정 지점에서 멈추지 않고, 안전은 사전 질문이 아니라 **사후 검증·정지규칙** 으로 지킵니다.

**동작 방식**
- **논블로킹 결정**: 결정이 필요한 순간(통상 `AskUserQuestion`) 합리적 기본값을 채택하고 그 근거를 결정 로그(`sdd decision add`)에 남긴 뒤 진행합니다. `AskUserQuestion` 호출은 PreToolUse hook(`check-askquestion-auto`)이 auto 에서 **기계적으로 차단**해, 습관적 질문으로 세션이 멈추는 일을 막습니다.
- **정지규칙 (hard stop)** — 이 세 가지에서만 멈추고 사람을 기다립니다:
  - ① 기본값을 정당화할 수 없는 **진짜 방향 모호** → `decision add "미해결"` + 턴 종료(알림 발송)
  - ② **비가역·파괴 행동** (force push·대량 삭제·외부 발행·`reset --hard` 등) → `check-irreversible` 가 정지. auto 에선 **실제 차단(block)**, attended 에선 경고만 (모드 차등)
  - ③ **스스로 못 푸는 반복 테스트 실패** (N회 후) → `post-commit-verify` 가 hard-stop
- **사후 검증이 안전망**: spec 사이 테스트 게이트 + `post-commit-verify`(실패 시 자동 revert) + 가짜 green 휴리스틱(`check-test-trust`, #212 검증 0단계)이 항상 작동. 누적된 결정 로그는 `phase-ship` PR 에 일괄 노출되어 사람이 한 번에 검토합니다(`sdd decision list --phase`).

```bash
sdd mode auto            # 자율 모드 진입
sdd decision list --phase  # auto 가 내린 결정 일괄 검토 (phase-ship 시 자동 노출)
sdd mode governed        # 복귀
```

> ⚠️ auto 는 unattended 라 *잘못된 기본값으로 멀리 진행* 할 위험이 있습니다. 안전이 정지규칙·사후 테스트 품질에 전적으로 의존하므로, **고위험·비가역 변경** 에는 `/hk-refute`(의도에 앵커한 적대적 반증, #212 검증 2단계)를 함께 권장합니다. 자세한 거버닝 원칙 → `docs/decisions/ADR-009-governance-by-reliability-and-blast-radius.md`.

---

### 🧩 확장 (extend) — 외부 도구 opt-in

"있으면 더 좋은" 외부 도구를 **opt-in(default-off)** 으로 붙입니다. `/hk-extend` 로 설치하며, 켠 사람만 비용을 부담합니다.

| 확장 | 무엇 | 설치 |
|---|---|---|
| **Serena** (LSP) | 심볼 rename / find-references 를 grep 다단계 대신 단일 호출로 — 리팩토링 토큰/정확도 개선 | `/hk-extend` → 스코프 선택 |
| **Telegram / Discord** | Claude Code 가 입력을 기다릴 때 알림 | `/hk-extend telegram` → [🔔 알림 채널](#-알림-채널-telegram--discord) |

```bash
# Claude Code 안에서
/hk-extend                       # 확장 안내 + 스코프 질문 후 설치

# 또는 직접
sdd extend serena --scope local  # 이 프로젝트, 나만 (기본·권장)
sdd extend serena --scope user   # 내 모든 프로젝트
sdd extend serena --dry-run      # 실행될 커맨드 미리보기
sdd extend serena --remove       # 제거
```

> 🆕 설치 시 "확장 우선" 사용 규칙이 설치본 `CLAUDE.fragment.md` 에 자동 주입됩니다 — `/hk-align` 없이도 매 세션 컨텍스트에 노출되어, LSP 언어에서 심볼 작업 시 grep 대신 serena 를 우선 쓰도록 유도합니다. 켠 프로젝트만 비용을 부담하며(원본 fragment 는 불변), `--remove` 시 함께 제거됩니다.

> ⚠️ Serena 는 MCP 서버라 **상시 컨텍스트 비용**이 듭니다. 그래서 default-off 이고, 등록은 Claude Code 네이티브 `claude mcp add` 에 위임합니다(키트가 설정 파일을 직접 편집하지 않음). 선행조건: `uv`, `claude` CLI. 규약 → `docs/decisions/ADR-007-extend-opt-in.md`.

---

## 🚀 시작하기: 첫 세션부터 첫 PR까지

### Step 1: Claude Code 시작 + `/hk-align`

프로젝트 디렉토리에서 Claude Code를 엽니다.

```bash
cd ~/Project/my-app
claude
```

Claude Code 안에서 `/hk-align`을 실행합니다. 이 커맨드가 자동으로:

1. constitution / agent / align 거버넌스 문서를 로딩합니다.
2. `sdd status`로 현재 상태(Active Phase, Active Spec, 다음 작업)를 확인합니다.
3. **단 하나의 질문**을 합니다: "어떤 컨텍스트로 진행할까요?"

이 질문에 지금 하려는 작업을 간단히 설명하면 에이전트가 적절한 작업 유형을 제안합니다.

#### 작업 중 다음 행동이 헷갈리면 — `/hk`

`/hk-align` 은 *세션 시작 시* 전체 컨텍스트 부트스트랩이고, **`/hk`** 는 *작업 중* 현재 상태에서 권장되는 다음 행동을 1 줄로 알려줍니다 (Plan Accept 가 필요한지, Ship 가능한지, phase 가 완료됐는지 등). 전체 슬래시 커맨드를 외울 필요 없이 `/hk` 한 번이면 *지금 무엇을 해야 하는지* 안내 받습니다.

```
/hk
```

### Step 2: Phase 생성 (큰 작업일 때)

여러 PR에 걸친 큰 작업이라면 Phase를 먼저 만듭니다.

```
사용자: "결제 안정성 관련 이슈를 phase로 묶고 싶어"

에이전트: sdd phase new payment-stability
```

`sdd phase new`가 실행되면 `backlog/phase-{N}.md`가 생성됩니다. 이 파일에 Phase의 목표, 성공 기준, Spec 목록, 통합 테스트 시나리오를 작성합니다. 작성은 에이전트가 초안을 만들고 사용자가 검토·수정합니다.

단독 PR이면 Phase 없이 바로 Step 3로 넘어갑니다.

### Step 3: Spec 생성 (1 PR 단위)

```
에이전트: sdd spec new retry-logic
```

`sdd spec new`가 실행되면 `specs/spec-{N}-{NN}-retry-logic/` 디렉토리가 생성되고 두 개의 파일이 만들어집니다:

- **`spec.md`** — 무엇을 왜 어떻게 만드는가. 배경·요구사항·범위·기술 결정·실행 계획을 한 문서에 담습니다.
- **`task.md`** — 단계별 체크리스트. 각 항목이 하나의 커밋이 됩니다.

이 시점에서는 **PLANNING 모드**입니다. 코드 편집은 허용되지 않습니다. 에이전트가 두 파일의 초안을 작성하고 사용자가 검토합니다.

### Step 4: Plan Accept (승인)

이 단계는 단순 승인이 아니라 **가정·범위·접근법을 명시적으로 검증하는 게이트**입니다 — 잘못된 전제 위에 코드가 쌓이는 것을 막습니다.

두 파일을 검토한 뒤 만족스러우면 승인합니다. 다음 중 어느 방법이든 됩니다:

- `1`, `Y`, `yes`, `ok`, `accept`를 입력
- `/hk-plan-accept` 커맨드 실행

승인되면 `sdd plan accept`가 실행되어 `planAccepted=true`가 기록되고, **Strict Loop**가 시작됩니다. 이후 `check-plan-accept.sh` hook이 해제되어 코드 편집이 가능해집니다.

> 💡 **Turbo 모드**(`sdd mode turbo`)에서는 Plan Accept 없이 즉시 편집이 가능합니다. 커밋 후 `post-commit-verify`가 자동으로 테스트를 실행하고, 실패 시 `git revert`를 수행합니다.

spec.md 또는 task.md에 아직 템플릿 placeholder가 남아있으면 accept가 거부됩니다.

### Step 5: Strict Loop (자동 실행)

Plan Accept 후 에이전트는 task.md의 각 항목을 순서대로 처리합니다:

```
For 각 task:
  1. 테스트 작성 (실패 확인)
  2. 구현 (테스트 통과)
  3. sdd test passed  ← 테스트 통과 시각 기록
  4. git commit       ← One Task = One Commit
  5. sdd task done N  ← task.md 체크박스 완료
  6. 이슈 없으면 자동으로 다음 task 진행
     이슈 발생 시 멈추고 사용자에게 보고
```

모든 task가 완료될 때까지 에이전트가 자동으로 진행합니다. 사용자가 개입할 필요 없습니다.

`sdd test passed`를 호출하지 않고 커밋하면 `check-test-passed.sh` hook이 경고(또는 차단)합니다. 기본 임계는 30분(`HARNESS_TEST_WINDOW_MIN`으로 조정).

### Step 6: Ship (`/hk-ship`)

모든 task가 완료되면 `/hk-ship`을 실행합니다. 이 커맨드가:

1. `walkthrough.md`를 작성합니다 — 예상 못한 발견, 디버깅 과정, 기술 결정 이유, 기존 이슈 등 의미 있는 내용만.
2. `pr_description.md`를 작성합니다 — PR 본문.
3. ship 커밋을 생성합니다.
4. origin에 push합니다.
5. PR을 생성합니다 (`/hk-pr-gh` 또는 `/hk-pr-bb`).

PR merge 후 에이전트는 `sdd status`로 NEXT Spec을 확인하고 다음 작업을 안내합니다.

### Step 7: Phase 완료 (`/hk-phase-ship`)

Phase의 모든 Spec이 merge되면 `/hk-phase-ship`을 실행합니다. 이 커맨드가:

1. Phase의 성공 기준을 검증합니다.
2. 통합 테스트를 실행합니다.
3. go/no-go 판단을 합니다.
4. Phase base branch → main PR을 생성합니다 (base branch 모드일 때).
5. `sdd phase done`으로 Phase를 완료 처리합니다.

### 워크플로 한눈에 보기

```mermaid
flowchart TD
    A["/hk-align"] --> B["Phase / Spec 생성"]
    B --> C["📝 PLANNING\nspec.md + task.md"]
    C --> D{"⚡ 실행 모드"}

    D -->|"🔵 Governed (기본)"| PA{"✅ Plan Accept?"}
    PA -->|Yes| SL["🔁 Strict Loop\nTest → Impl → Commit"]
    PA -->|No| C

    D -->|"⚡ Turbo"| TE["즉시 편집 → Commit"]
    TE --> PCV{"post-commit-verify"}
    PCV -->|"✅ PASS"| G
    PCV -->|"❌ FAIL"| RV["git revert"]
    RV --> TE

    D -->|"🤖 Auto"| AU["자율 실행\n결정=기본값+로그"]
    AU --> SR{"정지규칙 ①②③?"}
    SR -->|"No"| AU
    SR -->|"Yes"| STOP["멈춤 + 사람 대기"]
    AU --> PS["phase-ship: 일괄 검토"]

    SL --> G["/hk-ship: push + PR"]
    G --> H{"모든 Spec 완료?"}
    H -->|No| B
    H -->|Yes| I["/hk-phase-ship: Phase PR"]
```

---

## 🗄 디렉토리 아카이브

`specs/`에 Spec 디렉토리가 20개 이상 쌓이면 `sdd status`가 아카이브를 제안합니다. 아카이브는 완료된 Phase의 Spec과 backlog 파일을 `archive/` 디렉토리로 이동합니다.

```bash
# 미리 보기 (변경 없음)
sdd archive --dry-run

# 모든 완료 phase 아카이브
sdd archive

# 최근 N개 완료 phase는 남기고 아카이브
sdd archive --keep=2

# Claude Code 안에서
/hk-archive
```

아카이브된 항목도 `sdd phase list`, `sdd spec list`, `sdd phase show`, `sdd spec show`에서 `(archived)` 표시와 함께 조회됩니다. 데이터는 사라지지 않습니다.

---

## 📂 install.sh가 설치하는 것

```
<target>/
├── .harness-kit/                   # 키트 런타임
│   ├── agent/                      #   거버넌스
│   │   ├── constitution.md         #     헌법 (불변 규칙)
│   │   ├── agent.md                #     에이전트 작업 절차
│   │   ├── align.md                #     /hk-align 부트스트랩
│   │   └── templates/              #     산출물 양식 10개 (spec, task, walkthrough, phase, adr, wiki-component 등)
│   ├── bin/                        #   에이전트 전용 메타 명령
│   │   ├── sdd                     #     메인 메타 명령
│   │   └── lib/{common,config,settings,state,extend,extend-notify}.sh
│   ├── hooks/                      #   안전 가드 hook 15개 + 공유 헬퍼 (→ 🔒 Hook 모드)
│   │   ├── check-branch.sh         #     main 보호
│   │   ├── check-plan-accept.sh    #     PLANNING 모드 가드
│   │   ├── check-secrets.sh        #     시크릿 커밋 차단
│   │   └── ...                     #     check-*.sh, pre-commit.sh, post-commit-verify.sh 등
│   ├── extras/notify/              #   알림 채널 원본 (켜기 전에는 쓰이지 않음)
│   ├── installed.json              #   설치 메타 (버전·출처·커맨드 명단 — 키트 소유)
│   └── CLAUDE.fragment.md          #   CLAUDE.md @import 대상
│
├── .git/hooks/pre-commit           # 커밋 직전 검사 (키트 블록만 추가, git 저장소일 때)
│
├── .claude/                        # Claude Code 통합
│   ├── settings.json               #   permissions + hooks (jq 머지)
│   ├── commands/                   #   슬래시 커맨드 24개 (hk.md, hk-*.md → ⌨ 명령 요약)
│   ├── harness.json                #   프로젝트 설정 (git 추적, 기본값과 다를 때만 생김)
│   ├── harness.local.json          #   개인·기기 설정 (gitignore, sdd config 가 만듦)
│   └── state/current.json          #   런타임 state (gitignore, 없을 때만 생성)
│
├── backlog/                        # phase 정의 (평면 파일)
│   ├── queue.md                    #   대시보드 — 진행 중 Phase/Icebox
│   └── phase-{N}.md                #   phase별 spec 표 + 통합 테스트
│
├── specs/                          # 실제 작업 (work log)
│   └── spec-{N}-{NN}-{slug}/
│       ├── spec.md, task.md
│       └── walkthrough.md, pr_description.md
│
├── archive/                        # 완료 항목 보관
│   ├── specs/
│   └── backlog/
│
└── CLAUDE.md                       # @import 3줄 추가
```

### 설정 저장 위치

설정은 범위별로 두 파일에 나뉘고, 둘 다 사용자 소유라 install 이 덮어쓰지 않습니다. 기본값은 코드에 있어 파일에는 기본값과 다른 값만 남습니다(기본값으로 되돌리면 키가 지워짐).

| 파일 | 범위 | 키 | git |
|---|---|---|---|
| `.claude/harness.json` | 프로젝트 (팀·새 clone 공유) | `backlogDir`·`specsDir`(prefix), `gitignore`, `precheck`, `models` | 추적 — 커밋하세요 |
| `.claude/harness.local.json` | 개인·기기 | `uxMode`, `directorMode`, `extensions` | 무시 (install 이 `.gitignore` 줄 추가) |

변경은 `sdd config …` 로 합니다(`models`·prefix 는 직접 편집). 0.22.0 이하 설치의 설정(`installed.json` 의 사용자 키, 옛 `.harness-kit/harness.config.json`)은 install 이 쓰기 전에 이 두 파일로 옮깁니다.

### 사용자 보존 (멱등성)

- `.claude/settings.json`: 키트 hook 만 교체하고 사용자 hook 은 어느 이벤트에 있든 보존. 권한은 합쳐지되 키트가 예전에 넣었다 뺀 규칙(`sources/claude-fragments/settings.retired.json`)은 지움(지운 규칙은 install 이 출력). `env` 등 그 밖의 키는 보존. 사용자 hook 스크립트는 `.harness-kit/hooks/` 밖에 두세요 — 그 경로를 부르는 hook 은 키트 항목으로 봅니다
- 설정 두 파일과 `.claude/state/current.json` 은 있으면 쓰지 않음
- `CLAUDE.md` 사용자 내용 보존, @import 3줄만 추가 (`.harness-kit/CLAUDE.fragment.md` 참조). git `pre-commit` 도 키트 블록 안만 교체
- 키트 소유 파일은 update(= install 재실행) 때 통째 교체: `.harness-kit/` 의 `agent/`·`bin/`·`hooks/`·`extras/` 는 비우고 다시 복사하고, 키트에서 빠진 슬래시 커맨드는 지웁니다(설치 명단 기준 — 직접 만든 커맨드는 그대로). 이 파일들을 손으로 고치거나 그 디렉토리에 파일을 두지 마세요 — 바꾸고 싶은 값은 설정 파일이나 `sdd` 명령으로
- serena 를 켰다면(`/hk-extend`) 상시 규칙 블록은 update 때 개인 설정의 기록에서 다시 만들어집니다. 알림 채널도 켠 것만 다시 맞춥니다
- install·update 를 다시 실행해도 결과가 같음 (중복 없음, 두 번째 update 는 변경 0)

---

## ⌨ 명령 요약

### 키트 진입점

| 명령 | 설명 |
|---|---|
| `install.sh [TARGET]` | 설치 (`--dry-run`, `--force`, `--yes`, `--no-gitignore`, `--export-format=cursor\|copilot`) |
| `curl -fsSL ... get.sh \| bash -s -- --update` | **권장** — 원격에서 직접 갱신 (로컬 clone 불필요) |
| `update.sh [TARGET]` | 로컬 clone 보유 시 갱신 — 버전별 정리 + install 재실행(제자리). 사용자 설정·state·사용자 hook 은 건드리지 않음 |
| `uninstall.sh [TARGET]` | 키트 소유만 제거 — 작업 산출물·설정 두 파일·state·사용자 hook·권한은 보존 (`--purge-state` 면 state 도 삭제) |
| `doctor.sh [TARGET]` | 점검 (의존성, 구조, 권한, hook, state) |
| `cleanup.sh [TARGET]` | 버전별 deprecated 파일 정리 |

### 슬래시 커맨드 (Claude Code 안에서)

| 커맨드 | 설명 |
|---|---|
| `/hk` | **단일 진입점** — `sdd status` 기반 현 상태 1 줄 + 다음 행동 1 줄 (8 상태 분기). 전체 커맨드 암기 회피용 |
| `/hk-align` | 세션 부트스트랩 — 거버넌스 로드 + `sdd status`로 현재 상태 확인 |
| `/hk-update` | 키트 원격 갱신 (`curl -fsSL ... get.sh \| bash -s -- --update` 또는 로컬 `update.sh` fallback) |
| `/hk-report-issue` | 키트 자체 버그를 kit GitHub 저장소에 이슈로 리포팅 (gh CLI, 컨텍스트 수집 + 사용자 확인 후 게시) |
| `/hk-doctor` | 설치 환경 점검 — 필수 도구, 파일 구조, hook 상태 PASS/FAIL 출력 |
| `/hk-plan-accept` | spec.md 승인 → Strict Loop 시작 (Governed 모드) |
| `/hk-turbo` | Turbo ↔ Governed 모드 토글 (attended 빠른 모드) |
| `/hk-auto` | Auto ↔ Governed 모드 토글 (unattended 자율 — 정지규칙·사후검증이 안전 담당) |
| `/hk-ship` | Spec 완료 — walkthrough/pr_description 검증 후 ship + push + PR 생성 |
| `/hk-phase-ship` | Phase 완료 — 성공 기준 검증 + 통합 테스트 + go/no-go + main PR |
| `/hk-phase-review` | Phase 회고 — 독립 Opus sub-agent로 비판적 검증 (목표 달성도, 테스트 품질, 잔재 탐지) |
| `/hk-pr-gh` | GitHub PR 생성 (gh CLI, pr_description.md 기반) |
| `/hk-pr-bb` | Bitbucket PR 생성 (pr_description.md 기반) |
| `/hk-code-review` | 독립 Opus sub-agent 코드 리뷰 (spec 대비 구현 + 품질 + 커버리지) |
| `/hk-spec-critique` | spec.md 비평 — Opus sub-agent로 유사 기법 조사 + 대안 제안 |
| `/hk-refute` | 고위험 변경을 **spec 의도에 앵커해 적대적 반증** — "테스트 다 통과해도 의도가 깨지는 경우"를 찾음 (#212 검증 2단계) |
| `/hk-rca` | 원인을 모르는 버그 진단 — 과거 기록 확인 → 재현 → 위치 → 가설 뒤 **멈추고** 어떻게 고칠지 고르게 함. `/hk-rca <증상>` |
| `/hk-director` | 디렉터 모드 토글 — 구현을 worker sub-agent로 위임, 디렉터는 게이트·검증만 보유 |
| `/hk-cleanup` | 프로젝트 정리 — 동기화 불일치, 잔여 파일, stale 요소 감지 및 정리 |
| `/hk-archive` | 완료된 phase의 spec/backlog를 `archive/`로 정리 |
| `/hk-wiki-ingest` | archive 된 spec 이 바꾼 `docs/wiki/` 컴포넌트 페이지만 제자리 갱신 (변경 이력 보존, 충돌은 사용자 확인) |
| `/hk-wiki-lint` | wiki 의미 lint — 모순·대체됐는데 현재형인 주장·장기 미결·출처 없는 주장 보고 (수정하지 않음) |
| `/hk-ask-mode` | AskUserQuestion UX 모드 토글 — `interactive` ↔ `text` |
| `/hk-extend` | 선택 기능 켜기/끄기 — Serena(LSP), Telegram·Discord 알림 (default-off) |

### 반복되는 버그 관리

같은 버그가 되풀이되지 않게 하는 흐름입니다. 커맨드를 부르지 않아도 버그를 고칠 때 적용됩니다.

| 단계 | 무엇을 하나 | 잊었을 때 알려 주는 것 |
|---|---|---|
| **1. 기록** | `fix` 커밋 본문에 `원인:` 한 줄. `sdd ship` 이 `walkthrough.md` 에도 옮김 | 커밋할 때 hook 이 빠졌다고 알림 |
| **2. 알아채기** | 고치기 전에 과거 기록을 찾아 "처음" 인지 "N번째" 인지 알림 | 커밋할 때 hook 이 그 파일에서 전에 고친 버그를 최대 5줄 보여 줌 |
| **3. 올리기** | `docs/rca/` 에 RCA 카드 초안을 쓰고 사용자에게 확인 | 2의 안내에 함께 나옴 |
| **4. 닫기** | 같은 실수를 막는 장치가 저장소에 들어간 뒤에만 `resolved` | 닫히지 않은 카드는 `sdd status` 에 계속 표시 |

- **RCA 로 올리는 경우는 셋입니다** — 같은 원인이 2번째일 때, 데이터나 사용자 설정을 잃었을 때, "이거 자주 난다, 관리하자" 라고 했을 때. 처음 난 버그는 1번의 한 줄로 충분합니다.
- **막는 장치** 는 위에서부터 되는 것을 고릅니다: 실수할 수 없는 구조 → 실패하는 테스트나 hook → 안전한 기본값 → 항상 읽히는 규약 문장. 문서만 쓰고 닫을 수는 없습니다.
- **알리기만 하고 막지 않습니다.** 같은 원인인지는 Claude 가 판단해 제안하고 사용자가 확인합니다.
- **원인을 모르면 `/hk-rca <증상>`** — 재현부터 가설까지 진행한 뒤, 코드를 고치기 전에 멈추고 어떻게 고칠지 묻습니다.

실제 카드와 동작 방식 → [`docs/rca/`](docs/rca/README.md), 이렇게 정한 이유 → [ADR-011](docs/decisions/ADR-011-rca-closes-with-guard.md).

> **squash 머지를 쓴다면** — GitHub 저장소의 Settings → General → Pull Requests 에서 squash 기본 메시지를 커밋 본문이 들어가는 것(`Default message` 또는 `Pull request title and commit details`)으로 두세요. PR 제목만 넣는 설정이면, walkthrough 가 없는 작은 수정(FF)의 `원인:` 은 사라집니다.

`/hk-rca` 의 진단 단계는 [deepklarity/harness-kit](https://github.com/deepklarity/harness-kit)(MIT)을 참고해 새로 썼습니다. 이름이 비슷하지만 별개의 프로젝트입니다.

### sdd 서브커맨드 (에이전트 내부용)

에이전트가 내부적으로 사용하는 메타 명령입니다. 사용자가 직접 실행할 필요는 없지만, 상태를 직접 확인하거나 조작할 때 쓸 수 있습니다.

| 명령 | 설명 |
|---|---|
| `sdd status [--brief\|--verbose\|--json]` | 현재 상태 출력 |
| `sdd doctor` | 설치 환경 진단 — 필수 도구, 파일 구조, hook 실행 권한 + wiki 점검(고아 링크·신선도·사실 검증·원본↔사본 drift) + docs 무결성(ADR 번호 중복·frontmatter·인덱스 drift·backlog 잔존) PASS/WARN/FAIL 출력 |
| `sdd adr-index [--check]` | `docs/decisions/README.md` ADR 인덱스를 frontmatter 로부터 (재)생성. `--check`: drift 시 exit 1 (변경 없음, CI/doctor 게이트용) |
| `sdd queue` | `backlog/queue.md` 대시보드 출력 |
| `sdd phase new <slug> [--base]` | 새 Phase 생성 |
| `sdd phase list` | 모든 Phase와 Spec 카운트 |
| `sdd phase show [phase-N]` | Phase 상세 (생략 시 active) |
| `sdd phase done [phase-N]` | Phase를 완료 처리 |
| `sdd spec new <slug>` | active Phase 안에 새 Spec 생성 |
| `sdd spec list [--phase=N]` | Spec 목록 |
| `sdd spec show [spec-NN-NN-slug]` | Spec 상세 (생략 시 active) |
| `sdd plan accept` | 현재 Spec의 실행 계획(spec.md) 승인 → Strict Loop 진입 |
| `sdd mode [governed\|turbo\|auto\|status]` | 실행 모드 전환/조회 (governed↔turbo↔auto) |
| `sdd intent "<goal>" [--test <cmd>] [--files <list>]` | turbo 모드 의도 선언 (`.claude/state/intent.yaml`). `intent show` / `intent clear` |
| `sdd decision add "<이슈>" "<선택>" "<근거>"` | auto 논블로킹 결정을 결정 로그(walkthrough)에 기록 |
| `sdd decision list [--phase]` | 결정 로그 조회 (`--phase`: phase 전체 spec rollup — phase-ship 검토용) |
| `sdd config ux-mode [interactive\|text\|toggle\|effective]` | AskUserQuestion 모드 설정 (`effective`: auto→text 해석값) |
| `sdd config director-mode [on\|off\|toggle]` | 디렉터 모드 설정 조회/변경 |
| `sdd config models` | director / worker / scout 모델 매핑 조회 (`.claude/harness.json`) |
| `sdd config precheck list` | 등록된 precheck 명령 목록 출력 |
| `sdd config precheck add <command>` | precheck 명령 추가 (중복 시 warn + skip). 활성 spec task.md 마커 자동 동기화 |
| `sdd config precheck remove <index>` | precheck 명령 제거 (1-기반 인덱스). 마커 자동 동기화 |
| `sdd task done <num>` | task.md의 N번 항목을 완료 마킹 |
| `sdd test passed` | 테스트 통과 시각 기록 (`lastTestPass` 갱신) |
| `sdd ship [--check]` | walkthrough/pr_description 검증 후 `원인:` 을 walkthrough 에 옮기고 spec 디렉토리 전체를 ship 커밋으로 생성 |
| `sdd ship --causes` | ship 뒤에 더 고친 원인만 walkthrough 에 다시 옮김 (커밋하지 않음) |
| `sdd archive [--keep=N] [--dry-run]` | 완료 Phase의 파일을 `archive/`로 이동 |
| `sdd pr-watch <pr-number>` | PR merge 자동 감지 (30초 폴링, 60분 타임아웃) — merge 시 post-merge 절차 출력 |
| `sdd run-test <cmd...>` | 테스트 결과 자동 기록 wrapper — exit 0 시 `sdd test passed` 자동 호출 |
| `sdd search <keyword> [--scope=<s>] [--ignore-case]` | 마크다운 자산 통합 검색 (spec/task/walkthrough 등) |
| `sdd specx new <slug>` | spec-x-{slug} 디렉토리 생성 + 템플릿 복사 |
| `sdd specx done <slug>` | spec-x 작업을 queue.md done으로 이동 |
| `sdd phase activate <phase-NN> [--base]` | 비활성 Phase를 active로 전환 |
| `sdd hooks [status]` | hook 모드 현황 출력 |
| `sdd hooks block\|warn\|off <name>` | 특정 hook 모드 전환 안내 |
| `sdd extend serena [--scope local\|user] [--dry-run] \| --remove` | 외부 도구 opt-in 통합 (Serena/LSP, default-off) |
| `sdd extend telegram\|discord [--dry-run] \| --remove` | 입력 대기 알림 채널 켜기/끄기 (default-off) |
| `sdd help` | 도움말 |
| `sdd version` | 키트 버전 |

---

## 🧠 모델 분배 전략

메인 세션은 **Opus**로 운영하고, 역할별로 sub-agent 모델을 분배합니다:

| 역할 | 모델 | 이유 |
|---|---|---|
| Spec / Plan / Task 작성 | Opus (메인) | 아키텍처 판단에 깊은 추론 필요 |
| Task 실행 | Sonnet (sub-agent) | 상대적으로 기계적, 빠르고 저렴 |
| 코드 리뷰 / 비평 | Opus (sub-agent) | 미묘한 문제를 잡으려면 별도 컨텍스트의 깊은 분석 필요 |
| 코드 분석 | Opus (sub-agent) | 구조 파악, 영향 범위 판단 |

**예외 — docs-only 태스크**: 모든 task가 마크다운 파일 생성·편집만인 Spec (코드·스크립트·테스트 없음) 은 메인 스레드에서 직접 실행합니다. sub-agent 스핀업 오버헤드가 작업 자체보다 크기 때문입니다.

---

## 🔒 Hook 모드

아래 hook 은 각각 독립적으로 모드를 가집니다. 현재값은 `sdd hooks` 로 확인합니다.

| Hook | 걸리는 곳 | 기본 모드 | 역할 |
|---|---|:---:|---|
| `check-branch.sh` | Bash | `block` | main 브랜치에서 Claude 의 `git commit` / `git push` 차단 (태그·다른 브랜치 push 와 저장소 첫 커밋은 통과) |
| `check-secrets.sh` | Bash + git pre-commit | `block` | staged 추가 라인의 시크릿 차단. 이름에 대입된 값으로 판정하고 걸린 곳을 `파일:줄` 로 알림 |
| `check-askquestion-auto.sh` | AskUserQuestion | `block` | auto 모드에서 차단형 질문을 막음 (기본값 + 결정 로그로 유도) |
| `check-irreversible.sh` | Bash | auto `block` / attended `warn` | force push · history rewrite · 광범위 삭제 · 외부 발행 같은 비가역 행동 |
| `check-plan-accept.sh` | Edit · Write | `warn` | Plan Accept 전 편집 경고 (turbo·auto 는 통과) |
| `check-scope.sh` | Edit · Write + git pre-commit | `warn` | spec.md Proposed Changes 범위 밖 파일 경고 |
| `check-test-passed.sh` | Bash | `warn` | 최근 테스트 통과 기록 없이 커밋 |
| `check-commit-msg.sh` · `check-task-checkbox.sh` | Bash | `warn` | 커밋 메시지 형식·`fix` 커밋의 `원인:` 줄과 그 파일의 과거 버그 · push 전 미완 체크박스 |
| `check-diff-size.sh` | git pre-commit | `warn` | 커밋이 500줄을 넘음 (`HARNESS_DIFF_MAX_LINES` 로 조정, 병합 커밋 제외) |
| `check-staged-lint.sh` | git pre-commit | `warn` | staged 파일 선택적 lint |

모드 설정이 없는 hook 도 있습니다: `pre-commit.sh`(Plan Accept 전 whitelist 밖 staged 파일 차단), `check-test-trust.sh`(구현만 바꾸고 테스트 무변경·단언 없는 테스트 경고, 항상 경고), `post-commit-verify.sh`(turbo — 커밋 후 테스트 실패 시 revert), `check-kit-version.sh`(세션 시작 시 새 버전 알림). 각 hook 을 왜 차단/경고로 두는지 → [`docs/wiki/components/hooks.md`](docs/wiki/components/hooks.md) §강제 수준 분류. 검사를 Claude hook 과 git pre-commit 중 어디에 두는지 → [ADR-012](docs/decisions/ADR-012-check-where-the-fact-exists.md).

| 모드 | 동작 | 사용 시점 |
|:---:|---|---|
| `warn` (기본) | Claude 에게 메시지를 보이고 통과 | 첫 1주 — 관찰 |
| `block` | 메시지를 보이고 차단 (exit 2) | 익숙해진 후 — 강제 |
| `off` | 검사 비활성 | 일회성 우회 |

```bash
# 글로벌 모드 변경
export HARNESS_HOOK_MODE=block

# 특정 hook만 변경
export HARNESS_HOOK_MODE_PLAN_ACCEPT=block
export HARNESS_HOOK_MODE_TEST_PASSED=block

# 일회성 우회
HARNESS_HOOK_MODE=off git commit -m "..."
```

`export` 는 Claude Code 를 시작하기 전에 해야 적용됩니다. 프로젝트에 계속 적용하려면 `.claude/settings.json` 의 `env` 에 넣습니다 (update 해도 남습니다).

```json
{ "env": { "HARNESS_HOOK_MODE_BRANCH": "warn" } }
```

---

## ⚙️ Precheck 설정

PR 전 lint, type-check 등을 **`hk-ship` 전 자동 실행**하도록 프로젝트 설정(`.claude/harness.json`)의 `precheck` 배열에 명령을 등록합니다. 팀원·새 clone 도 같은 목록을 씁니다.

```bash
# 명령 추가
sdd config precheck add "npm run lint"
sdd config precheck add "npm run typecheck"

# 목록 확인
sdd config precheck list
# 1. npm run lint
# 2. npm run typecheck
sdd config precheck list --raw   # 한 줄에 명령 하나 (스크립트용)

# 제거 (1-기반 인덱스)
sdd config precheck remove 1
```

`/hk-ship` 은 등록된 명령을 순서대로 실행하고, 하나라도 실패하면 push 하기 전에 멈춥니다.

> `task.md` 에도 체크리스트로 보이게 하려면 원하는 자리에 `<!-- sdd:precheck:start -->` 와 `<!-- sdd:precheck:end -->` 를 한 줄씩 직접 넣으세요. 템플릿에는 들어 있지 않습니다. 마커가 있으면 `add`·`remove` 때 목록이 갱신되고, 없으면 경고만 나옵니다.

---

## 🔗 Bitbucket PR 설정

`/hk-pr-bb` 사용 시 Bitbucket Cloud API 토큰이 필요합니다.

1. **Bitbucket 설정** → Personal Settings → API Key (또는 App Password)
2. 필요 권한: **Pull Request — Read + Write** (`pullrequest:read`, `pullrequest:write` 스코프)
3. 토큰을 파일로 저장:

```bash
mkdir -p ~/.config/bitbucket
echo "YOUR_API_TOKEN" > ~/.config/bitbucket/token
chmod 600 ~/.config/bitbucket/token
```

> 다른 경로를 사용하려면 `BITBUCKET_TOKEN_FILE` 환경변수로 지정할 수 있습니다.

> GitHub 사용자는 `gh auth login`만 하면 `/hk-pr-gh`가 바로 동작합니다.

---

## 🔔 알림 채널 (Telegram / Discord)

Claude Code가 **입력을 기다리며 멈춘 순간**(예: 권한 확인, Plan Accept 대기)을 Telegram·Discord로 알려줍니다. 자리를 비운 사이에도 에이전트가 멈춘 걸 놓치지 않습니다.

**기본으로는 설치하지 않습니다.** 쓰려는 채널만 켜세요.

```bash
# 1. 켜기 (Claude Code 안에서는 /hk-extend telegram)
bash .harness-kit/bin/sdd extend telegram

# 2. 템플릿을 복사해 토큰을 채운다 (커밋 금지 — gitignore 처리됨)
cp .env.telegram.example .env.telegram
#   TELEGRAM_BOT_TOKEN=...   (BotFather 발급)
#   TELEGRAM_CHAT_ID=...     (수신 chat_id)

# 3. 런처로 Claude Code 실행 — 입력 대기 시 Telegram 알림
./telegram.sh

# 끄기 (토큰 파일은 남습니다)
bash .harness-kit/bin/sdd extend telegram --remove
```

Discord 도 `sdd extend discord` 로 켜고 `.env.discord`(`DISCORD_BOT_TOKEN` / `DISCORD_CHANNEL_ID`)를 채운 뒤 `./discord.sh` 로 실행합니다.

켜면 생기는 것:

| 파일 | 역할 |
|---|---|
| `telegram.sh` / `discord.sh` | 채널을 켠 채 Claude Code 를 실행하는 런처 (`NM_NOTIFY_CHANNEL` export) |
| `.env.telegram.example` / `.env.discord.example` | 토큰 템플릿. 실제 토큰 파일은 키트가 만들지도 고치지도 지우지도 않습니다 |
| `.claude/settings.local.json` | 입력 대기 알림 hook 등록 (gitignore) |
| `.claude/harness.local.json` | 켠 기록 (gitignore) — update 해도 유지됩니다 |

- **사람마다 켭니다.** 토큰이 사람마다 다르므로 켠 기록과 hook 은 git 에 올라가지 않습니다.
- **0.24.1 이하에서 업데이트**하면 토큰 파일이 있는 채널은 켜진 채로 옮기고, 없는 채널의 루트 파일은 지웁니다. 직접 고친 파일은 남기고 알려 줍니다.

| 환경변수 | 기본 | 설명 |
|---|:---:|---|
| `HARNESS_SKIP_PERMISSIONS` | `0` | `1`이면 런처가 `--dangerously-skip-permissions`로 실행. 기본은 비활성 |

> 토큰 파일(`.env.telegram` / `.env.discord`)이 없으면 알림은 조용히 건너뜁니다(silent skip) — 런처는 토큰이 있을 때만 동작합니다.

---

## ❓ FAQ

**Q. Plan Accept 전에 코드를 못 만지는 이유는?**

`check-plan-accept.sh` hook이 `Edit/Write/MultiEdit` 도구 호출을 검사합니다. `.harness-kit/`, `backlog/`, `specs/` 등 산출물 경로는 통과하고, 소스 코드 편집은 기본값(`warn`)에서 경고를 보낸 뒤 커밋할 때 git pre-commit 이 차단합니다. constitution의 "Premature Execution = Critical Violation" 원칙을 코드로 강제하는 장치입니다.

**Q. 테스트 통과했는데 커밋할 때 경고가 나옵니다.**

`sdd test passed`를 호출해 통과 시각을 기록하세요. 기본 임계는 30분입니다. `HARNESS_TEST_WINDOW_MIN` 환경변수로 조정할 수 있습니다.

**Q. main에서 정말 커밋해야 하면?**

막히는 것은 Claude 가 실행하는 커밋뿐이고, 터미널에서 직접 하는 커밋은 막지 않습니다. Claude 에게 시키려면 `HARNESS_HOOK_MODE=off git commit ...`으로 일회성 우회하거나, 프로젝트의 `.claude/settings.json` `env` 에 `HARNESS_HOOK_MODE_BRANCH=warn` 을 넣습니다.

**Q. settings.json에 추가한 권한이 update 시 사라지나요?**

아닙니다. 권한은 합집합으로 병합됩니다. 예외는 키트가 예전 버전에서 넣었다가 뺀 규칙(은퇴 목록)뿐이고, 지운 규칙은 install 출력에 나옵니다. hook 도 키트 항목만 교체되고 사용자가 추가한 hook 은 남습니다. uninstall 은 키트 hook 만 지우고 권한은 그대로 둡니다. 설정 두 파일과 state, 그리고 `.gitignore` 에서 그 파일들과 토큰 파일(`.env.telegram`·`.env.discord`)을 지키는 줄도 남깁니다(state 까지 지우려면 `--purge-state`).

**Q. Phase base branch 모드는 언제 쓰나요?**

Spec 간 의존성이 있거나, main merge 전에 Phase 전체 통합 테스트를 돌리고 싶을 때 씁니다. `sdd phase new <slug> --base`로 선언하면 Phase 전용 브랜치가 생성되고 각 Spec PR이 main이 아닌 그 브랜치로 병합됩니다. 모든 Spec이 완료된 뒤 `/hk-phase-ship`이 Phase 브랜치 → main PR을 생성합니다.

**Q. archive 후에도 이전 Spec을 조회할 수 있나요?**

네. `sdd spec list`, `sdd spec show`, `sdd phase list`, `sdd phase show` 모두 `archive/` 디렉토리도 함께 조회합니다. 아카이브된 항목에는 `(archived)` 표시가 붙습니다.

**Q. spec-x와 FF의 차이는?**

spec-x는 PR을 만들고 리뷰를 받는 독립 작업입니다. FF는 PR 없이 main에 직접 커밋하는 사소한 수정입니다. FF는 `HARNESS_HOOK_MODE=off`로 hook을 우회하거나, 사용자가 명시적으로 승인한 뒤 진행합니다.

**Q. walkthrough.md에는 무엇을 써야 하나요?**

구현 내용 나열은 피합니다. 예상 못한 발견, 디버깅 과정, 기술 결정의 이유, 해결한 기존 이슈처럼 나중에 다시 봤을 때 의미 있는 내용을 씁니다.

