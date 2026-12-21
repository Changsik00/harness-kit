---
kind: catalog
sources: []
linked:
  - "[[wiki/index]]"
updated: 2026-12-21
---

# Wiki Ingest Log

> 인제스트 이벤트 이력. `/hk-wiki-ingest` 실행 시 자동 추가.

## 형식

```
### YYYY-MM-DD — <이벤트 제목>
- **대상**: <처리한 spec 목록>
- **갱신된 wiki 페이지**: components/<name>.md, direction.md, threads.md (갱신 없으면 생략)
- **변경 요약**: <1~3줄 — 바뀐 입장은 "이전 → 현재" 로>
- **충돌 대기**: <있으면 목록, 없으면 생략>
```

> 2026-10-20 이전 항목은 append-only 시절 형식(`추가된 내용 요약`, decisions·patterns 대상)이다. spec-30-01 부터 위 형식.

---

### 2026-12-21 — 알림 채널 opt-in 반영 (인제스트 아님)
- **대상**: spec-x-notify-opt-in
- **갱신된 wiki 페이지**: components/install-update.md, components/hooks.md
- **변경 요약**: 알림 채널 "항상 설치" → "`sdd extend` 로 켠 것만"

### 2026-12-17 — stale ADR 판정 수정 반영 (인제스트 아님)
- **대상**: RCA-008
- **갱신된 wiki 페이지**: components/sdd-cli.md, components/docs-wiki.md(개수), index.md
- **변경 요약**: stale ADR 의 기준 "지금 없는 경로" → "git 에 있었는데 지금 없는 경로"

### 2026-12-17 — 마커 함수·specx 수정 반영 (인제스트 아님)
- **대상**: RCA-007, `specx new`·`done` 수정
- **갱신된 wiki 페이지**: components/sdd-cli.md, components/docs-wiki.md(개수), index.md
- **변경 요약**: 마커 함수가 글을 넘기는 방법 "`awk -v`" → "환경변수". `specx done` 이 지우는 줄 "slug 가 든 줄" → "ID 가 같은 줄"

### 2026-12-17 — README·ADR·RCA 문서 점검 (인제스트 아님)
- **대상**: README, ADR-012(검사를 두는 자리), ADR-013(wiki 갱신 규칙), `docs/rca/README.md`
- **갱신된 wiki 페이지**: components/hooks.md, components/governance-commands.md, components/docs-wiki.md, threads.md, schema.md, index.md
- **변경 요약**: 새 입장은 없다. 이미 시행 중이던 두 결정을 ADR 로 적고 연결했다. RCA "올리기" 의 기계 신호 "없음" → "2번째인 경우만 커밋 hook 이 안내"(0.24.0 코드에 맞춤)

### 2026-12-17 — spec-x-check-accuracy 반영 (인제스트 아님)
- **대상**: `specs/spec-x-check-accuracy/spec.md`, RCA-005, RCA-006
- **갱신된 wiki 페이지**: components/hooks.md, components/sdd-cli.md, threads.md, index.md
- **변경 요약**: 시크릿 판정 "줄의 모양" → "대입된 값". 크기 검사 "PreToolUse" → "git pre-commit". `phase done` "queue·state 만" → "phase 파일의 상태까지". threads "phase 파일 상태" 의 충돌 대기를 명령 수정으로 끝냄(`해소` 유지)

### 2026-12-17 — phase-32 아카이브 인제스트
- **대상**: archive/specs/spec-32-01-hk-rca, archive/specs/spec-x-hook-input-delivery + phase-FF 5건 (phase-32 머지 #256 직후)
- **갱신된 wiki 페이지**: direction.md, threads.md, components/hooks.md, components/sdd-cli.md, components/governance-commands.md, index.md
- **변경 요약**: 과거 버그 검색 "agent.md 문장" → "요약 한 줄 + 커밋 hook 안내". `ship` "파일 두 개만 커밋" → "spec 디렉토리 전체, 막히면 실패". hooks 에 "명령이 실행되기 전에 돈다" 는 한계를 적고 `covers: sources/hooks/` 를 추가(그동안 빠져 있어 매핑되지 않음). 외부 검증 "첫 적용은 다음 릴리스" → "0.23.0 때 복사본으로 대신함". 새 스레드 "규약 문장만으로는 지켜지지 않음". archive 로 바뀐 경로 정정(RCA-002·003·004, ADR-011).
- **충돌 대기**: threads "phase 파일 상태가 현실과 어긋남" — `해소` → `미결` 제안

### 2026-12-15 — phase-31 아카이브 인제스트
- **대상**: archive/specs/spec-31-01-delivery-model-research, spec-31-02-settings-scope-split, spec-31-03-settings-hook-identify, spec-31-04-update-inplace + phase-FF(uninstall 경계) (phase-31 머지 #249 직후)
- **갱신된 wiki 페이지**: direction.md, threads.md, components/install-update.md, components/state-config.md, components/sdd-cli.md, components/hooks.md, components/governance-commands.md(분량 수치), components/docs-wiki.md(개수), index.md
- **변경 요약**: 주요 주장은 spec 중에 이미 반영돼 있어 *놓친 페이지 정정*이 중심 — sdd-cli `config`·`extend` 가 쓰는 파일 "installed.json" → "범위별 설정 두 파일", state-config 의 "update(복원)" 제거·빈 lib 부채 해소, hooks 의 Stop·Notification 되돌림 부채 해소, index 의 ADR-010 "proposed" → "accepted". 방향 층: update 덮어쓰기 "미결" → "해소", 연혁에 phase-31. 외부 검증 스레드에 "설치 경로를 바꾼 릴리스 전 nextmarket-api 확인" 결정 추가(미결 유지). archive 로 바뀐 경로 정정. `covers:` 매핑 불가 1건: `sources/migrations/` → install-update 담당으로 추가(사용자 결정 — 실행하는 `cleanup.sh` 를 이미 이 페이지가 맡음. 이번엔 주석만 바뀌어 반영할 내용 없음). 사본·`tests/` 는 phase-28 인제스트의 사용자 결정(버림)을 따름.

### 2026-12-15 — spec-31-04 update = install 재실행 반영 (인제스트 아님)
- **대상**: `specs/spec-31-04-update-inplace/spec.md`, ADR-010 Status·Decision(파생 내용)·Alternatives(`.claude/rules/`·별도 파일)
- **갱신된 wiki 페이지**: components/install-update.md(진입점·install 표 절 7·11b·15·17·"update 의 보존 장치" → "update = install 재실행"·원본↔사본 자기 동기화·반복·미결 1·2·3 처분·부채 3건), components/state-config.md(반복·미결 1 처분), threads.md("update 가 사용자 영역을 덮어쓴다" → 해소 절로)
- **변경 요약**: update "uninstall → install → state·hook 복원" → "migration → install 재실행(제자리)". install 재실행 "키트에서 뺀 파일 잔존·pre-commit 블록 건너뜀·serena 블록 소실" → "키트 디렉토리 통째 교체·커맨드 명단 차이 삭제·블록 교체·serena 재생성". 새 미결: uninstall 의 사용자 소유 경계(Icebox).

### 2026-12-15 — spec-31-03 settings.json 키트 항목 식별 반영 (인제스트 아님)
- **대상**: `specs/spec-31-03-settings-hook-identify/spec.md`, ADR-010 Status(permissions 결정)
- **갱신된 wiki 페이지**: components/install-update.md(install 표 `settings.json` 행·update 보존 표·반복·미결 1·2·기술 부채 4건), threads.md("update 가 사용자 영역을 덮어쓴다")
- **변경 요약**: settings.json hooks "이벤트 이름 단위 키트 권위, uninstall 은 `del(.hooks)`" → "키트 항목을 명령으로 식별해 그것만 교체·제거". 권한 "합집합(키트가 뺀 규칙 잔존)" → "은퇴 목록 제거 후 합집합". Stop·Notification 되돌림은 update 경로만 남음(31-04).

### 2026-12-14 — spec-31-02 설정 범위 분리 구현 반영 (인제스트 아님)
- **대상**: `specs/spec-31-02-settings-scope-split/spec.md`, ADR-010 Accepted
- **갱신된 wiki 페이지**: components/state-config.md(파일 표·설계 규칙·반복·미결 1·부채 3건 해소), components/install-update.md(install 표·update 보존 표·반복·미결 1~3·부채), components/sdd-cli.md(반복·미결 3 해소), components/governance-commands.md(models 위치), direction.md(5번), threads.md("update 가 사용자 영역을 덮어쓴다")
- **변경 요약**: 사용자 설정 "installed.json·harness.config.json 에 섞여 install 이 덮어씀" → "범위별 사용자 소유 두 파일(.claude/harness.json·.claude/harness.local.json), installed.json 은 설치 메타만". state "install 이 덮어씀 + kitVersion 사본" → "없을 때만 생성, sdd 가 쓸 때 없으면 생성". update 경로 검증은 spec-31-04 로 남음.

### 2026-12-14 — spec-31-01 배포 모델 리서치 결과 반영 (인제스트 아님)
- **대상**: `specs/spec-31-01-delivery-model-research/spec.md` § 결과, ADR-010 2차 개정, `backlog/phase-31.md`
- **갱신된 wiki 페이지**: direction.md(5번), threads.md("update 가 사용자 영역을 덮어쓴다"), components/install-update.md(반복·미결 4, 부채 설정 위치), components/state-config.md(반복·미결 1)
- **변경 요약**: 배포 방식 "리서치로 보류" → "프로젝트 안 복사 유지, Claude Code plugin 은 조건부 Go 후속 후보"(사용자 결정). 설정 위치 "잠정" → 확정(.claude/harness.json·.claude/harness.local.json). 머신 간 버전 분열은 미결로 남음.

### 2026-12-14 — phase-31 전제 재검토 반영 (인제스트 아님)
- **대상**: ADR-010 개정, `backlog/phase-31.md` 재구성 (사용자 요청 "가설·제약 전면 검토")
- **갱신된 wiki 페이지**: direction.md(5번), threads.md("update 가 사용자 영역을 덮어쓴다"), components/install-update.md(설치 표 `.gitignore` 기본값, 반복·미결 4 신설), components/state-config.md(설계 규칙 판단, 반복·미결 1·부채)
- **변경 요약**: 사용자 설정 위치 "`.harness-kit/harness.config.json` 하나" → "범위 분리(프로젝트 = 추적 파일, 개인 = 로컬 파일, 이름 잠정)". 근거: 대상 프로젝트 기본 모드에서 `.harness-kit/` 는 gitignore. 버전 분열·배포 방식은 리서치 spec-31-01 로 보류. phase-31 spec 번호 31-01~03 → 31-02~04 (위키 참조 갱신).

### 2026-12-13 — phase-30 아카이브 인제스트 + 문서 정리
- **대상**: archive/specs/spec-30-01-wiki-three-layer-schema, spec-30-02-wiki-knowledge-lint, spec-30-03-wiki-component-pages (phase-30 머지 #243 직후)
- **갱신된 wiki 페이지**: direction.md, threads.md, components/governance-commands.md, components/docs-wiki.md, components/sdd-cli.md, components/hooks.md(머리말), components/install-update.md(부채 해소)
- **변경 요약**: phase-30 산출물은 이미 페이지에 직접 작성돼 있어 새 주장보다 *시점 정리*가 중심 — 연혁에 phase-30 행, "시범 페이지" 표기 제거, 쏠림 점검을 "지적 해소 → 순서 균형(판단)" 으로 제자리 갱신(이전 진단은 본문에 보존). governance-commands·docs-wiki 변경 이력에 fragment 조회 순서·컴포넌트 6개·W-2 범위 행 추가. `covers:` 매핑: docs/wiki → docs-wiki, sources/commands·templates·fragment → governance-commands, sources/bin → sdd-cli, doctor.sh 템플릿 목록 1줄(install-update)은 일회성이라 버림. 사본(`.harness-kit/`·`.claude/`)·`tests/` 는 phase-28 인제스트의 사용자 결정(버림)을 따름.
- **같은 날 문서 정리**: archive 로 깨진 `threads.md` `sources:` 2개(W-5 가 검출), 옛 hook 경로(`sources/CLAUDE.md`·`docs/project-guide.md`), `docs/README.md` wiki 설명, 루트 README 의 Hook 모드 표(3개 → 모드 있는 11개, check-branch 역할 오기 정정)·커맨드 표(`/hk-wiki-*`)·sdd 표(`intent`·`extend`·`config director-mode`·`config models`), `/hk-wiki-ingest` 의 마지막 인제스트 날짜 명령(최신순 로그에 `tail -1` → 날짜 정렬).

### 2026-12-13 — phase-28 아카이브 인제스트 (3층 규약 첫 실사용)
- **대상**: archive/specs/spec-28-01-wiki-freshness-check, spec-28-02-source-sync-drift (phase-29 는 phase-FF 만이라 walkthrough 없음)
- **갱신된 wiki 페이지**: components/docs-wiki.md, components/install-update.md, components/hooks.md, components/sdd-cli.md(출처만)
- **변경 요약**: W-4 신호 A 대상 "decisions·patterns → wiki 전체(index·log·schema 제외)" 번복을 docs-wiki 변경 이력에 보존. drift 검사 결정(원본 기준·제외 목록 없음·sync 테스트와 역할 분리)을 install-update 에, test-trust 의 TDD green 커밋 경고 반복(4회)을 hooks 반복·미결(수용)에. `covers:` 매핑은 sdd-cli 만 잡아 내용 소관 3페이지는 사용자 확인으로 추가, 매핑 불가 3경로(tests 2·사본 sdd)는 버림(사용자 선택) → 매핑 공백을 docs-wiki 기술 부채로.
- **충돌 후보 1건 → 충돌 아님**: spec-28-02 walkthrough "매핑 5개" ↔ install-update "6쌍" — 현재 코드 확인 결과 6쌍(`bin`·`bin/lib` 을 spec 은 1종으로 셈, #235 부터 6쌍). 페이지 유지.

### 2026-10-20 — ADR-004 보강 + spec-x 중복 검증 증분 인제스트
- **대상**: ADR-004, spec-x walkthrough 27건 검토 (5월 일괄 인제스트가 인용한 7건 제외, 이름 미인용 33건 중 발견 사항이 있는 것)
- **갱신된 wiki 페이지**: decisions.md, patterns.md
- **추가된 내용 요약**: ADR-004 결정 요약 1건(freshness 검사가 적발한 누락). 패턴 2건(pin-list-to-source-directory, fix-the-check-location-not-the-data), 안티패턴 2건(test-passes-for-the-wrong-reason, implicit-invariant-in-callers). 나머지 spec-x 는 일회성 수정·문구 정리라 증류 가치 낮아 제외.

### 2026-10-19 — phase 20~27 아카이브 인제스트 (25 walkthrough)

- **대상**: archive/specs/spec-20-01~04, spec-21-01~06, spec-22-01, spec-23-01, spec-24-01~05, spec-25-01~04, spec-26-01, spec-27-01~03
- **갱신된 wiki 페이지**: decisions.md, patterns.md, index.md
- **추가된 내용 요약**:
  - decisions.md: 신규 결정 12건 — ADR-005~009 요약 + spec-20-04·24-03·25-01·25-02·26-01·27-01
  - patterns.md good 6건, anti 2건 — `worker-brief-includes-planning-artifacts`, `exact-match-over-substring-for-markers`, `dogfood-copy-sync-guard`, `gate-consistency-across-modes`, `premise-from-prose-not-verified` 등
  - index.md: ADR-003~009 인벤토리 보강
  - spec-x 약 30개는 2026-05-28 일괄 인제스트와 이름이 다르게 인용됐을 가능성이 있어 이번 범위에서 제외 (중복 검증 후 별도 처리)

---

### 2026-06-03 — spec-x 7개 아카이브 인제스트 (0.15.1 정리)

- **대상**: archive/specs/spec-x-check-secrets-dual-mode, -claude-md-nested, -claude-md-slim, -doctor-hookspath-lefthook, -harness-footguns, -kit-update-notify, -sdd-search (7개 walkthrough)
- **갱신된 wiki 페이지**: decisions.md, patterns.md
- **추가된 내용 요약**:
  - decisions.md: 신규 결정 4건 — [[spec-x-check-secrets-dual-mode]](git hook 모드 = 명시 env var / 시크릿 가드 다단계 grep -v + `+` 라인 필터), [[spec-x-kit-update-notify]](업데이트 알림 = `sdd --brief` suffix), [[spec-x-doctor-hookspath-lefthook]](lefthook×hooksPath 충돌 warn-only)
  - patterns.md good 4건 — `test-self-trigger-secret-split`, `nested-claude-md-scoped`, `grep-wrapper-over-index`, `bash-data-table-over-nested-closure`
  - patterns.md anti 1건 — `always-on-context-stale-state`(CLAUDE.md 에 stale 상태 정보 금지)
  - phase-19 spec 3개는 2026-05-28 에 이미 인제스트됨 (제외). install drift "detect→act" 보강은 기존 패턴과 중복으로 제외
  - 추출은 Opus 서브에이전트 오프로드 → 메인은 dedup·합성·배치만 담당

---

### 2026-05-28 — phase 01~17 아카이브 일괄 인제스트 (105 walkthrough)

- **대상**: archive/specs/ 전체 (spec-01-01 ~ spec-17-05 + spec-x 다수) — 105개 walkthrough 추출 결정/발견
- **갱신된 wiki 페이지**: decisions.md, patterns.md
- **추가된 내용 요약**:
  - decisions.md: 신규 결정 4건 — [[spec-15-05]](state.json exclusion 보존), [[spec-x-sdd-version-source-fix]](kitVersion SSOT=installed.json), [[spec-13-02]](선택 도구 graceful degradation), [[spec-08-02]](fixture lib `bin/lib/` 심링크)
  - patterns.md good 4건 — `dogfooding-as-regression-detector`, `install-directory-glob`, `grep-fixed-string-verification`, `dual-binary-dogfood-sync`
  - patterns.md anti 5건 — `sdd-marker-append-not-idempotent`(phase 10~17 최다 반복 버그), `install-overwrite-then-restore`, `defensive-git-add-A`, `regex-grep-c-over-awk-exact`, `install-resets-state`
  - 단일 컨텍스트 한정 발견(특정 fixture slug, 특정 awk 필드 번호 등)과 기존 wiki 중복분(SIGPIPE, frontmatter-range, phase-FF, ceremony-over-work 등)은 제외

---

### 2026-05-28 — phase-19 spec-19-01/02/03 인제스트

- **대상**: specs/spec-19-01-wiki-layer-bootstrap, specs/spec-19-02-hk-wiki-ingest, specs/spec-19-03-doctor-wiki-slim
- **갱신된 wiki 페이지**: decisions.md, patterns.md
- **추가된 내용 요약**:
  - decisions.md: [[ADR-003]] wiki `kind:` vs ADR `type:` 네임스페이스 분리 결정 추가
  - patterns.md: `bash-pipeline-sigpipe-trap` (SIGPIPE 오탐) + `frontmatter-range-grep` (frontmatter 범위 파싱) 신규 패턴 2개 추가
  - spec-19-02/03의 기술적 발견 (install 경로, SDD_ROOT 재정의 불가)은 spec 수준 메모로 보존, wiki 보편화 불필요

---

### 2026-05-27 — 초기 부트스트랩

- **대상**: ADR-001, ADR-002, RCA-001 (기존 문서 합성)
- **갱신된 wiki 페이지**: decisions.md, patterns.md, index.md
- **추가된 내용 요약**:
  - decisions.md: ADR-001(5어휘 closure), ADR-002(Planning Economy), RCA-001(sdd ship 버그) 초기 증류
  - patterns.md: phase-08~18에서 확인된 good pattern 5개 + anti-pattern 3개 초기 기록
  - spec-19-01 wiki-layer-bootstrap 작업의 일환으로 수동 생성
