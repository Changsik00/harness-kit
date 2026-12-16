# spec-32-01: 반복되는 버그를 막는 흐름 (`/hk-rca`)

## 📋 메타

| 항목 | 값 |
|---|---|
| **Spec ID** | `spec-32-01` |
| **Phase** | `phase-32` |
| **Branch** | `spec-32-01-hk-rca` |
| **Base 브랜치** | `phase-32-benchmark-adoption` |
| **상태** | Planning |
| **타입** | Feature |
| **작성일** | 2026-12-15 (같은 날 전면 개정 — 쓰임 정의가 빠져 있다는 사용자 지적). 2026-12-16 hook 수정 머지 반영 |
| **소유자** | changsik |

## 배경 및 문제 정의

### 현재 상황

`agent.md` §10 은 "같은 실패가 2번 이상이면 RCA 를 써야 한다(MUST)" 고 정한다. `/hk-rca` 커맨드는 2026-05-15 spec-16-01 에서 만들었다가 "상태도 규약도 바꾸지 않는 양식 생성기라 에이전트가 알아서 하면 된다" 는 사용자 결정으로 같은 PR(#116) 에서 뺐다.

### 문제점 — 7개월 운영 실측 (2026-12-15)

| 확인한 것 | 결과 |
|---|---|
| 이 저장소의 `fix` 커밋 47개 중 본문에 원인을 적은 것 | 3개. 두 번째인지 찾아볼 색인이 사실상 없다 |
| 이 저장소에서 2번 이상 반복된 실패 유형 | 최소 5개 (산출물 미커밋, update 가 사용자 환경 손상, 게이트 정책 불일치, sdd 마커 갱신, `check-secrets` 오탐). RCA 문서는 1개 |
| `RCA-001` (ship 이 spec·task 를 커밋하지 않음) | 문서의 조치가 코드에 들어가지 않았다. 이후 spec-20-01·20-04 에서 같은 실패가 2번 더 났고, RCA-001 과 연결되지 않았다. backlog 와 wiki 에는 해결로 잘못 적혀 있다 |
| 실사용 프로젝트 2곳의 RCA 4개 + 이 저장소 1개 | 조치가 **테스트·설정으로 들어간 2개는 `resolved`**, 조치가 **문서에 "할 일" 로 적힌 3개는 6개월 넘게 `active`** |
| Claude Code 쪽 hook 9개 | 첫 버전부터 **입력이 비어 조용히 통과**했다(2026-12-15 확인). 2026-05-23 spec-x-check-secrets-dual-mode 가 같은 증상을 보고 우회만 했다. 0.23.1 에서 고치고 `RCA-002` 로 닫았다 |

1. **쓰임이 정의되지 않았다.** 누가 두 번째임을 알아채는지, 무엇을 뒤져 보는지, 언제 끝나는지가 없다.
2. **문서가 끝이 되어 버린다.** 분석은 남았지만 막는 장치가 생기지 않았다.
3. **미해결 문서를 보여 주는 곳이 없다.**

마지막 줄의 hook 건이 이 문제를 그대로 보여 준다. 5월에 증상은 발견했지만 원인을 쫓지 않고 넘어갔고, 다시 꺼내 볼 자리가 없어 7개월 뒤 우연히 드러났다.

### 외부 사례

| 사례 | 배울 점 |
|---|---|
| [Google SRE](https://sre.google/sre-book/postmortem-culture/) | 쓰는 기준을 미리 정한다(데이터 손실 등). 관계자는 누구나 요청할 수 있다. 검토하지 않은 문서는 없는 것과 같다. 후속 조치는 문서가 아니라 버그 추적기에 둔다 ([workbook](https://sre.google/workbook/postmortem-culture/)) |
| [PagerDuty](https://docs.pagerduty.com/ops-guides/postmortem-best-practices/accountability) | 조치 목록이 문서에만 있으면 안 된다. 기한을 둔다 |
| [Emory IT (ITIL)](https://it.emory.edu/smcc/itsm_process/problem/process-guidelines.html) | 개별 장애와 "문제" 를 나누고, 큰 장애이거나 *반복 패턴* 일 때만 문제로 올린다 |
| [compound-engineering](https://github.com/EveryInc/compound-engineering-plugin/blob/HEAD/docs/guides/ce-compound.md) | 반복을 막는 **가장 싼 형태**를 고른다: 구조 → 테스트·lint → 규칙 → 문서. 문서가 있는데 또 나면 문서가 통하지 않았다는 증거이므로 더 강한 형태로 올린다 |
| [deepklarity/harness-kit](https://github.com/deepklarity/harness-kit) (MIT, `2501141`) | "두 번째 마찰은 구조를 고치라는 뜻이다." 진단 7단계(`/hk-rca`) |

### 해결 방안

RCA 를 "분석 보고서" 가 아니라 **막는 장치가 생길 때까지 닫히지 않는 카드**로 정의하고, 기록 → 알아채기 → 올리기 → 닫기 네 단계를 잇는다. 사람이 기억해야 하는 자리에는 기계 신호(커밋 hook, `sdd status`)를 둔다.

## 쓰임 정의

### 한눈에

| 단계 | 언제 | 누가 | 어디에 남나 |
|---|---|---|---|
| **① 기록** | 버그를 고칠 때마다 | 에이전트 자동. 빠뜨리면 hook 이 알림 | `fix` 커밋 본문의 `원인:` 한 줄. git 이 색인이므로 장부를 따로 두지 않는다 |
| **② 알아채기** | 버그를 고치기 시작할 때마다 | 에이전트 자동 | 같은 파일의 과거 `fix` 커밋, `원인:` 줄, `docs/rca/` 를 찾아 "처음" 또는 "N번째" 로 알린다 |
| **③ 올리기** | 아래 기준 중 하나 | 에이전트가 초안, **사용자가 확인** | `docs/rca/RCA-NNN` (`status: active`) |
| **④ 닫기** | 막는 장치가 저장소에 들어갔을 때 | 에이전트 작업, 사용자 머지 | `status: resolved` + 장치의 경로 |

### ③ RCA 로 올리는 기준

1. **같은 원인이 2번째** — 에이전트가 ②에서 찾아 제안한다
2. **사용자가 요청** — "자주 난다, 관리하자" 면 기록을 못 찾아도 올린다
3. **데이터나 사용자 설정이 사라짐** — 처음이어도 올린다

처음 난 평범한 버그는 ①만 남기고 문서를 만들지 않는다.

### "같은 버그" 의 기준

증상이 아니라 **"장치 하나로 둘 다 막을 수 있는가"** 로 판단한다. 예: `settings.json` 과 `CLAUDE.md` 의 권한이 600 으로 바뀐 두 건은 증상이 난 파일이 달라도 원인(`mktemp` + `mv`)이 같으므로 같은 버그다. 애매하면 사용자에게 묻는다.

### ④ 막는 장치 — 위에서부터 고른다

1. 실수할 수 없게 구조를 바꾼다
2. 실패하는 테스트나 hook 을 둔다
3. 기본값·설정을 바꾼다
4. 규약 문장을 쓴다 (앞의 셋이 안 될 때만, 이유를 적는다)

- RCA 문서를 쓴 것만으로는 닫을 수 없다. 4번도 `agent.md` 처럼 매번 읽히는 곳에 들어가야 장치로 친다. 장치가 나중 일이면 `active` 로 두고 `backlog/queue.md` 에 작업으로 올린다.
- `resolved` 뒤에 또 나면 `active` 로 되돌리고, 전보다 **위 단계**의 장치를 고른다.
- 원인이 다른 저장소에 있으면 그쪽 이슈를 만들고 링크한다. 반영될 때까지 `active` 다.

### 관리

`sdd status` 가 미해결 RCA 를 보여 준다. `/hk-align` 이 이 명령을 쓰므로 세션을 시작할 때마다 보인다. 0건이면 아무것도 표시하지 않는다.

### 비슷한 기록과의 구분

| 기록 | 담는 것 |
|---|---|
| `fix` 커밋 `원인:` | 모든 버그의 원인 한 줄 |
| `docs/rca/` | 반복된 버그, 막을 때까지 |
| `backlog/queue.md` Icebox | 아직 고치지 않은 일 |
| wiki `threads.md` | 방향의 번복·미결. 버그 반복은 RCA 를 링크만 한다 |

### `/hk-rca` 는 언제 쓰나

①~④는 커맨드 없이도 적용되는 규약(§10)이다. `/hk-rca` 는 **원인을 모르는 버그를 추측으로 고치지 않도록 절차를 강제할 때** 부른다. 5월에 뺀 것은 양식 생성기였고, 이번 것은 진단 절차다.

| 호출 | 대상 |
|---|---|
| `/hk-rca <증상>` | 적은 증상 |
| `/hk-rca` + 대화에 실패가 하나 | 그 실패 (무엇으로 이해했는지 먼저 알림) |
| `/hk-rca` + 실패가 여럿 / 없음 | 고르게 하거나 증상을 묻는다. 버그를 찾아다니지 않는다 |

## 요구사항

1. **`agent.md` §10 개정**: 위 쓰임 정의를 §10 의 규칙으로 바꾼다. `constitution.md` + `agent.md` 단어 수는 늘지 않는다(현재 7,894 / 상한 8,000).
2. **RCA 템플릿 개정**: "발생 이력"(날짜 · 근거, 사용자 보고와 기록을 구분, 모르면 "모름")과 "막는 장치"(형태 · 경로) 항목을 넣고, `Prevention` 주석에 ④의 순서를 적는다. 기존 RCA 문서는 고치지 않아도 유효하다.
3. **커밋 hook 안내**: `check-commit-msg` 가 `fix` 커밋에 `원인:` 줄이 없으면 안내한다. 차단하지 않는다. 메시지를 읽을 수 없는 형태(`-F`)면 침묵한다.
   - 안내는 **에이전트가 실제로 볼 수 있는 경로**로 낸다. 종료 코드 0 의 stderr 는 모델에 보이지 않고 `hookSpecificOutput.additionalContext` 는 보인다(같은 세션에서 확인).
   - 전달은 `hook_violation` 이 이미 한다(0.23.1). `check-commit-msg` 는 지금 제목 한 줄만 읽으므로 본문에서 `원인:` 을 찾는 부분을 더한다.
4. **`sdd status` 표시**: `docs/rca/RCA-*.md` 중 frontmatter `status: active` 의 개수·ID·시작일. 0건·폴더 없음이면 침묵한다.
5. **`/hk-rca` 커맨드** (150줄 이하)
   - 순서: 과거 기록 확인(②) → 재현 → 위치 → 가설 → **멈춤** → 실패 테스트 → 수정 → 실제 확인 → 기록(①③④). 단계마다 결과를 채팅에 남긴다.
   - 재현되지 않으면 pass/fail 을 내는 명령부터 만든다. 못 만들면 시도한 것을 적고 멈춘다. 추정을 원인으로 적지 않는다.
   - 가설은 3~5개를 순위로, 틀릴 수 있는 문장으로 쓴다. 두 번 틀리면 전제를 다시 본다.
   - **멈춤**: 진단을 보고하고 FF / spec-x `fix` / phase-FF / 진단만 중에서 고르게 한다. Plan Accept 된 spec 범위 안이거나 turbo 면 그대로 진행하고, auto 면 `sdd decision add` 로 남기고 진행한다. 활성 spec 범위 밖이면 Icebox 에 먼저 적는다(constitution §5.5).
   - 멈춤 전에는 production 코드를 고치지 않는다. 임시 로그가 꼭 필요하면 먼저 묻고, 고유 접두를 붙이고, 멈춤 전에 지운다.
   - 비밀값은 가리고, 특정 프로젝트 경로를 적지 않고, 출처(deepklarity/harness-kit, MIT)를 적는다.

## 의존성

- 없음. 선행이던 hook 입력 버그 수정은 0.23.1 로 끝났다 (#252, #253).

### 그 수정에서 미리 해 본 것 (2026-12-16)

- `fix` 커밋 7개에 `원인:` 을 적었고, squash 머지 뒤 main 의 커밋 본문에 7개가 모두 남았다. git 을 색인으로 쓰는 전략이 성립한다.
- `RCA-002` 를 발생 이력 표와 막는 장치(구조·테스트·남은 한계)로 써 봤다. 템플릿 개정(요구사항 2)의 본보기로 쓴다.
- `sdd ship` 이 체크를 마친 `task.md` 를 빠뜨리는 것을 다시 봤다(`RCA-001` 과 같은 증상, 직접 커밋해 피함). 발생 이력에 더한다.

## Out of Scope

- 버그 장부 파일이나 DB, `sdd rca` 서브커맨드
- 과거 `fix` 커밋 47개에 원인을 소급해 적는 일
- 버그 자동 감지, 같은 버그인지 자동 판정(에이전트가 찾고 판단, 애매하면 사용자)
- 기한이나 알림 주기
- 아래 도그푸딩에서 다루는 버그 2건(`check-secrets` 오탐, `RCA-001`)의 *수정* — 이 spec 이 머지된 뒤 phase-FF 로 처리
- 600초 멈춤 건 — 반복 사례가 아니라 도그푸딩 대상에서 빼고 Icebox 에 적는다

## 🛑 사용자 검토 필요

> [!IMPORTANT]
> Plan Accept 하면 아래가 확정됩니다.
> - [ ] **RCA 의 정의**: 막는 장치가 들어가야 닫힌다. RCA 문서만으로는 닫지 못한다.
> - [ ] **색인은 커밋의 `원인:` 한 줄**: 앞으로의 `fix` 커밋마다 한 줄이 늘고, 빠지면 안내가 뜬다.
> - [ ] **5월에 뺀 `/hk-rca` 를 다시 넣는다**: 이유가 다르다(양식 생성기 → 진단 절차). 빼고 나머지만 해도 ①~④는 동작한다.
> - [ ] **`RCA-001` 정정**: backlog·wiki 의 "해결" 을 "미해결, 4회 발생" 으로 바로잡는다.

> [!WARNING]
> - [ ] 설치된 프로젝트에서도 `fix` 커밋 안내와 미해결 RCA 표시가 나타난다. 차단은 없다.

## 핵심 전략

```mermaid
flowchart LR
  B([버그]) --> C{② 전에도<br/>있었나}
  C -- 처음 --> F[고침]
  C -- 2번째·손실·요청 --> R[③ RCA active]
  R --> G[막는 장치]
  G --> D[④ resolved]
  F --> L[① 원인: 커밋]
  G --> L
  L -. 다음 버그 때 검색 .-> C
  R -. sdd status .-> S([세션마다 보임])
  D -- 또 남 --> R
```

| 컴포넌트 | 전략 | 이유 |
|:---:|:---|:---|
| **색인** | 커밋 본문 한 줄 | 따로 관리할 파일이 없고 빠뜨림을 hook 이 잡는다. squash 머지 뒤에도 본문이 남는다(#252·#253 에서 확인) |
| **알아채기** | 에이전트 검색 + 사용자 확인 | 같은 원인인지는 의미 판단이라 기계로 정하면 오탐이 난다 |
| **관리** | `sdd status` 한 줄 | 규약만 있던 7개월 동안 지켜지지 않았다. 이미 매 세션 보는 자리에 둔다 |
| **절차** | 슬래시 커맨드 | 호출할 때만 로드되어 상시 비용 0 |

## Proposed Changes

#### [MODIFY] `sources/governance/agent.md`
§10 을 쓰임 정의로 개정 (요구사항 1).

#### [MODIFY] `sources/templates/rca.md`
발생 이력·막는 장치 (요구사항 2).

#### [MODIFY] `sources/hooks/check-commit-msg.sh`
`fix` 커밋의 `원인:` 안내 (요구사항 3). 입력·출력 공통 처리는 `_lib.sh` 를 쓴다.

#### [MODIFY] `sources/bin/sdd`
`_open_rca_report` 추가, `_status_diagnose` 에 연결 (요구사항 4).

#### [NEW] `sources/commands/hk-rca.md`
진단 절차 (요구사항 5).

#### [NEW] `tests/test-rca-flow.sh`
요구사항 1~5 검증.

#### [MODIFY] `.harness-kit/`, `.claude/commands/`
위 원본들의 설치본 사본 (`./update.sh --yes .` 결과, `installed.json` 포함).

#### [MODIFY] `README.md`
커맨드 표·개수(24), 반복 버그 흐름 요약, 출처.

#### [MODIFY] `docs/wiki/components/governance-commands.md`
커맨드 표(`commands-list` 로 코드와 대조됨)·개수·변경 이력.

#### [MODIFY] `docs/wiki/threads.md`, `docs/wiki/components/sdd-cli.md`, `backlog/queue.md`
`RCA-001` 을 마커 버그와 묶어 해결로 적은 3곳 정정. 두 실패는 원인이 다르다.

#### [MODIFY] `docs/rca/RCA-001-sdd-ship-spec-add-missing.md`
발생 이력 3건(spec-20-01·20-04, 2026-12-16 spec-x-hook-input-delivery 에서 직접 커밋으로 회피) 추가, 조치 미이행 기록.

#### [NEW] `docs/rca/RCA-003-check-secrets-blocks-install-commit.md`
키트 설치 직후의 첫 커밋을 `check-secrets` 가 막은 2건 (`1480bf1`, #241).

#### [NEW] `docs/rca/RCA-004-bash-variable-followed-by-korean.md`
구현 중 2번째로 난 버그 (2026-12-16 사용자 확인).

#### [NEW] `docs/decisions/ADR-011-rca-closes-with-guard.md`
"막는 장치가 들어가야 닫는다" 는 결정 (2026-12-16 사용자 확인).

#### [MODIFY] `docs/decisions/README.md`
ADR 인덱스 (`sdd adr-index` 생성).

#### [MODIFY] `docs/wiki/index.md`, `docs/wiki/direction.md`
RCA·ADR 목록에 새 문서, 커맨드 개수.

#### [MODIFY] `docs/README.md`
RCA 를 쓰는 기준을 새 정의에 맞춤.

#### [MODIFY] `docs/assumption-registry.md`
`/hk-rca` 의 가정 한 줄, 옛 설정 경로 2곳 정정(phase-31 누락분).

## 검증 계획

```bash
bash tests/test-rca-flow.sh
bash tests/test-wiki-verify.sh
bash tests/test-governance-dedup.sh
bash tests/test-director-protocol.sh
bash tests/run.sh
```

`test-rca-flow.sh` 케이스 (임시 저장소 fixture):
1. `status: active` 2건·`resolved` 1건 → `sdd status` 가 2건과 ID 를 표시
2. RCA 없음, 모두 `resolved`, `docs/rca` 없음 → 침묵
3. 본문에만 `status: active` 글자가 있는 문서 → 세지 않음
4. `fix(...)` 커밋에 `원인:` 없음 → 안내, 종료 코드 0 / 있음 → 침묵 (한 줄 `-m`, 여러 `-m`, heredoc). 입력은 환경변수가 아니라 **실제와 같은 stdin JSON**, 안내는 stdout 의 `additionalContext` 로 확인
5. `feat`·`docs` 커밋, `-F` → 침묵
6. §10 이 올리는 기준 3개·닫는 조건·장치 순서를 담고, 옛 문장("no dedicated slash command")이 없음
7. 템플릿에 발생 이력·막는 장치가 있고, 기존 `type: failure-pattern` 어휘 검사를 통과
8. `/hk-rca` 의 단계 순서·멈춤 위치·대상 결정·비밀값·출처·150줄 이하, 특정 프로젝트 경로 없음
9. 임시 프로젝트 install → 커맨드 존재. 대상에서 고친 뒤 update → 원본으로 교체, 사용자 커맨드는 남음 (phase 시나리오 1)

수동 검증 (도그푸딩) — 실제로 반복된 버그로 ②③ 을 돌려 본다:
1. **`check-secrets` 오탐 (#241)**: `/hk-rca` 로 진단 — 기대 결과: 과거 기록 확인에서 `1480bf1` 을 찾아 "2번째" 로 알린다(둘 다 "설치 → 전체 add → 커밋" 테스트 하나로 막을 수 있다). #158 은 사용자 파일의 변수 보간 오탐이라 관련 사례로만 적는다. 멈춤에서 RCA 초안이 나온다.
2. **`RCA-001`**: 발생 이력을 보태고 `sdd status` 에 미해결로 보이는지 확인한다.
3. 지키기 어렵거나 헷갈린 문장은 고치고 `walkthrough.md` 에 적는다.

머지 뒤 phase-FF 로 두 버그에 막는 장치를 넣고 `resolved` 로 닫는다. 이것으로 phase 성공 기준 2 를 채운다.

## 롤백 계획

- `git revert`. 안내와 표시만 추가하므로 state·설정·마이그레이션 영향이 없다. 이미 쓴 `원인:` 줄과 RCA 문서는 그대로 유효하다.

## ADR 후보

- [x] ADR 가치 있는 결정 있음 → `ADR-011-rca-closes-with-guard` (type: convention) — 설치된 모든 프로젝트의 버그 처리에 오래 영향을 준다
- [ ] 없음

## ✅ Definition of Done

- [ ] 모든 테스트 PASS (`test-rca-flow.sh` 포함, 전체 회귀 0)
- [ ] `sdd doctor` 원본↔사본 일치, 새 경고 0건
- [ ] 도그푸딩 결과를 `walkthrough.md` 에 기록
- [ ] `walkthrough.md` 와 `pr_description.md` 작성 및 ship commit
- [ ] `spec-32-01-hk-rca` 브랜치 push 완료
