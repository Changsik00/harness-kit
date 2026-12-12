# spec-30-03: 컴포넌트 페이지와 이슈 스레드 확장

## 📋 메타

| 항목 | 값 |
|---|---|
| **Spec ID** | `spec-30-03` |
| **Phase** | `phase-30` |
| **Branch** | `spec-30-03-wiki-component-pages` |
| **Base 브랜치** | `phase-30-wiki-as-knowledge` |
| **상태** | Planning |
| **타입** | Feature (문서 + 검증 키 코드) |
| **작성일** | 2026-10-23 |
| **소유자** | changsik |

## 배경 및 문제 정의

### 현재 상황
- spec-30-01 이 3층 구조·템플릿·갱신 규약을, spec-30-02 가 사실 검증(`verify` 마커, `path-exists`, 크기 상한)과 `/hk-wiki-lint` 를 만들었다.
- 구현 층은 시범 `components/hooks.md` 한 장뿐이고, 이슈 스레드 층(`threads.md`)은 아직 없다. 방향 층(`direction.md`)은 구현 층 페이지가 하나뿐이라 대부분의 원칙 판단에서 근거 페이지를 가리키지 못한다.
- 지원하는 `verify` 키는 `hooks-defaults` 하나. 30-02 수동 lint 에서 `hooks.md` 의 분류표(`hooks-classification`)가 마커 없는 기계 검증 가능 주장으로 지적됐다.

### 문제점
- 새 세션이 "sdd CLI 는 지금 무엇을 하나 / 설치·업데이트는 어떻게 도나 / 상태는 어디에 저장되나" 에 답하려면 여전히 raw(`archive/specs/` 150여 개)를 뒤져야 한다.
- 번복·반복·미결이 `direction.md`·`hooks.md` 에 흩어져 있어 "프로젝트 전체에서 무엇이 되풀이되고 미결인가" 를 한 곳에서 볼 수 없다.
- 새 페이지를 쓰는 중에도 LLM 이 사실을 틀릴 수 있다 (시범에서 2번 확인). 코드와 대조 가능한 주장은 마커로 보호해야 한다.

### 해결 방안
남은 구현 층 페이지 5개(sdd CLI / 거버넌스·커맨드 / 설치·업데이트·원본↔사본 / 상태·설정 / 문서·wiki 계층)와 `threads.md` 를 쓴다. **모든 사실 주장은 현재 파일에서 직접 확인**하고(요약·기억 금지), 기계 확인 가능한 표에는 마커를 달아 필요한 `verify` 키를 함께 추가한다.

## 요구사항

1. **컴포넌트 페이지 5개** (`docs/wiki/components/`, 템플릿 `wiki-component.md` 준수, 각 200줄 이내):
   - `sdd-cli.md` — covers: `sources/bin/` · 서브커맨드 표, 구조(`lib/`), 설계 규칙(bash 3.2, 단일 명령 원칙 등), 변경 이력, 부채
   - `governance-commands.md` — covers: `sources/governance/`, `sources/commands/`, `sources/templates/` · 두 단계 로딩, 단어 예산(7,000 soft / 8,000 hard)과 상한 상향 이력(F7), 슬래시 커맨드 표
   - `install-update.md` — covers: `install.sh`, `update.sh`, `uninstall.sh`, `doctor.sh` · 설치 부산물, 원본(`sources/`) ↔ 사본(`.harness-kit/`·`.claude/`) 모델과 drift 검사(phase-28), 멱등성·업데이트 안전성 이력(phase-09~15)
   - `state-config.md` — covers: `.harness-kit/` 상태/설정 파일 · 각 파일의 소유자(SSOT), 쓰는 주체, 읽는 주체
   - `docs-wiki.md` — covers: `docs/`, `backlog/`, `archive/` · ADR/RCA 체계, 인덱스, wiki 3층, 검사기(doctor W-*), archive 정책
2. **`threads.md`** — schema.md 가 정한 형식(스레드마다 상태 · 경과 · 관련 페이지). 최소 포함: 경량화 ×3, 셸 정책 3단계 번복, hook 단계론 미이행(승격 0건), 게이트 간 정책 불일치 ×3, 거버넌스 단어 상한 상향(F7), wiki 구조 개편(append-only → 3층), 크로스 에이전트 No-Go(재검토 조건 미기록), 외부 검증 미확인(F8), Linux CI 미결, phase 파일 상태 어긋남(해소), ADR supersedes 필요성(미결). 상태 어휘: `해소` / `수용` / `미결` / `⚠ 충돌 대기`. `direction.md` 의 해당 절은 threads.md 로 링크하고 요약만 남긴다.
3. **`verify` 키 3개 추가**: 모두 기존 `_wiki_verify_page` 레지스트리에 `_wiki_verify_<key>` 로 등록, 경고 전용.
   - `sdd-subcommands` — 표의 서브커맨드 열 ↔ `sources/bin/sdd` `main()` 의 dispatch case 라벨 (양방향: 표에 없는 서브커맨드 / 코드에 없는 항목). 별칭·플래그(`-h` 등)는 제외 규칙을 테스트로 고정.
   - `commands-list` — 표의 `/hk-*` 열 ↔ `sources/commands/*.md` 파일명
   - `hooks-classification` — `hooks.md` §강제 수준 분류의 "차단 (block)" 행 hook 집합 ↔ 선언 기본값이 `block` 이거나 변수(모드별)인 hook 집합
4. **`hooks.md` 보강**: 분류표에 `hooks-classification` 마커 부착, §기술 부채 항목에 출처 표기(30-02 lint 지적 ③).
5. **연결**: `index.md` 페이지 표 갱신(새 페이지 5 + threads), `direction.md` 의 "반복되는 방향 이슈" 는 요약 + `[[wiki/threads]]` 링크, 각 페이지 `linked:` 상호 참조. 고아 wikilink 0 유지.
6. **사실 확인 절차 (페이지마다)**: 주장 → 현재 파일에서 직접 확인(grep/read) → 출처 병기. 확인 못한 것은 `(미확인)`, 해석은 "판단" 표시. 요약/기억에 의존한 서술 금지(시범에서 2건 오류 원인). 변경 이력은 CHANGELOG/ADR/archive walkthrough 에서 확인되는 *입장이 바뀐 지점*만(페이지당 5~10행).
7. **수치는 기준일을 병기**하거나 검증 키로 보호한다 (30-02 lint 지적 ①).
8. **고아 wikilink 검사(W-2) 범위 확장** (Task 2 중 발견, 2026-12-13 사용자 승인으로 추가): 현재 `docs/wiki/*.md` 최상위만 검사해 `components/` 하위 링크는 한 번도 검사되지 않았다. wiki 하위 전체를 재귀 검사하도록 고쳐 요구사항 5 의 "고아 wikilink 0" 이 새 페이지에도 의미를 갖게 한다.

## Out of Scope

- `/hk-wiki-ingest` 규약 추가 개정 (30-01 로 확정)
- 경고의 차단 승격, `counts` 같은 일반 수치 검증기 (수치는 기준일 병기로 대응)
- ADR `supersedes`/`superseded_by` 도입 — 본 spec 은 필요성만 threads.md 에 `미결` 로 기록
- 신규 컴포넌트 발굴(hooks 포함 6개 외): 매핑되지 않는 영역은 threads.md 열린 질문으로
- 기존 `decisions.md`/`patterns.md` 재작성

## 🛑 사용자 검토 필요

> [!IMPORTANT]
> - [ ] **컴포넌트 구분 5개**: 위 경계(특히 `state-config` 와 `docs-wiki` 의 분리, `governance-commands` 에 templates 포함)가 적절한지. 다르게 나누면 `covers:` 가 달라진다.
> - [ ] **threads.md 의 상태 판정**: `해소`/`수용`/`미결` 은 증거에 근거한 *제 해석*이다. 특히 "수용" 으로 분류한 항목(우회 경로 지속 발견 등)은 사용자 판단이 필요하다 — 페이지에 "판단" 표시를 붙이고 PR 에서 검토받는다.

> [!WARNING]
> - [ ] 페이지 5개 + threads + 키 3개로 규모가 크다. 컴포넌트당 1 task 로 쪼개 진행하며, 막히면 완료한 페이지까지 ship 하고 나머지는 후속 phase 로 이월(성공 기준 1 은 미충족으로 기록).
> - [ ] 새 `verify` 키는 표 서식에 민감한 휴리스틱이다. 경고로 시작하고, 표 서식이 안 맞으면 "검증 불가" 로 보고한다(30-02 FF 로 동작).

## 핵심 전략

| 컴포넌트 | 전략 | 이유 |
|:---:|:---|:---|
| **작성 순서** | 키가 필요한 페이지는 키(테스트 red → 구현)와 페이지를 한 task 에 | 페이지가 거짓이 되는 것이 최대 위험 — 쓰자마자 보호 |
| **사실 확인** | 모든 주장을 현재 파일에서 재확인, 출처 병기 | 요약 기반 서술이 시범에서 2번 틀렸음 |
| **테스트 방식** | `test-wiki-schema-v2` 에 "페이지 존재·섹션·크기·doctor 사실 검증 OK" 계약 + 키별 fixture 테스트 | 내용의 진위는 키가, 구조는 계약이 보증. 서술의 의미 진위는 `/hk-wiki-lint` 로 사후 점검 |
| **threads 우선순위** | 증거 있는 스레드만 (추측 금지) | 빈 슬롯 채우기가 목적 아님 |

## Proposed Changes

#### [NEW] `docs/wiki/components/{sdd-cli,governance-commands,install-update,state-config,docs-wiki}.md`
요구사항 1.

#### [NEW] `docs/wiki/threads.md`
요구사항 2.

#### [MODIFY] `sources/bin/sdd` (+ 사본 `.harness-kit/bin/sdd`)
`_wiki_verify_sdd_subcommands`, `_wiki_verify_commands_list`, `_wiki_verify_hooks_classification` 와 `_wiki_verify_page` 레지스트리 등록.

#### [MODIFY] `docs/wiki/components/hooks.md`, `docs/wiki/direction.md`, `docs/wiki/index.md`
요구사항 4·5.

#### [MODIFY] `docs/wiki/schema.md`
Lint 절의 지원 키 목록 갱신.

#### [MODIFY] `tests/test-wiki-verify.sh`, `tests/test-wiki-schema-v2.sh`
키별 fixture 케이스, 페이지 존재·계약 케이스.

#### [MODIFY] `sources/bin/sdd` `_check_wiki_layer` (W-2), `tests/test-doctor-wikilink-adr.sh`
요구사항 8 — `components/` 하위 고아 링크 감지 케이스.

## 검증 계획

```bash
bash tests/test-wiki-verify.sh
bash tests/test-wiki-schema-v2.sh
bash tests/test-doctor-wikilink-adr.sh
bash tests/run.sh
bash .harness-kit/bin/sdd doctor   # wiki 사실 검증 OK, 고아 링크 없음
```

`test-wiki-verify.sh` 추가 케이스: (12) `sdd-subcommands` 일치 침묵 / 코드에 서브커맨드 추가 시 보고 / 표에만 있는 항목 보고, (13) `commands-list` 일치·불일치, (14) `hooks-classification` 일치·불일치.
`test-wiki-schema-v2.sh` 추가 케이스: 신규 페이지 6개 존재 + 섹션·크기·frontmatter(`covers`), threads.md 형식(스레드마다 상태·경과·관련 페이지, 상태 어휘 이내), 필수 스레드 11개 키워드 존재.

수동 검증 시나리오:
1. 새 키 3개를 각각 임시로 어긋나게 해 `sdd doctor` 가 보고하는지 (본 저장소에서 변경 후 원복).
2. 완성된 페이지에 `/hk-wiki-lint` 절차를 수행해 지적 건수와 수정 결과를 walkthrough 에 기록.
3. 신규 세션 가정 질의 3개("sdd 서브커맨드 중 상태를 바꾸는 것은?", "원본 수정 후 사본은 어떻게 반영?", "지금 미결인 것은?")를 wiki 만으로 답할 수 있는지 확인.

## 롤백 계획

- `git revert`. 문서 추가 + 경고 전용 검사 키라 의존 동작 없음.

## ADR 후보

- [ ] ADR 가치 있는 결정 있음
- [x] 없음 (30-01 에서 보류한 `wiki-update-in-place-with-history` 는 그대로. 필요 시 phase 종료 시점에 일괄 판단)

## ✅ Definition of Done

- [ ] 모든 테스트 PASS (전체 회귀 0)
- [ ] 신규 페이지 6개 존재, `sdd doctor` 사실 검증 OK · 고아 링크 0
- [ ] 수동 검증 1~3 결과를 walkthrough 에 기록
- [ ] `walkthrough.md` 와 `pr_description.md` 작성 및 ship commit
- [ ] `spec-30-03-wiki-component-pages` 브랜치 push 완료
