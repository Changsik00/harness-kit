# Walkthrough: spec-31-01

> 결정 과정, 사용자 협의, 검증 결과를 미래의 자신과 리뷰어에게 남깁니다.
> 리서치 spec — 키트 코드 변경 없음. 조사 근거·표는 `spec.md` § 결과에 있고, 여기엔 과정과 결정만 남긴다.

## 📌 결정 기록

| 이슈 | 선택지 | 결정 | 이유 |
|---|---|---|---|
| plugin 배포 판정 | Go / 조건부 Go / No-Go (요구사항 5) | **조건부 Go** | No-Go 조건(sdd 경로·상시 로드 불가)은 시제품으로 해소. 그러나 권한(allow 67·deny 55·ask 4)은 plugin 구성 요소에 없어 `settings.json` 에 남고, git pre-commit 은 Claude 밖이라 안정 경로가 없어 "프로젝트 쪽 키트 파일 0~1개" 를 넘음 |
| phase-31 재배치 | 복사 유지 + plugin 후속 / plugin 전환으로 재정의 / 복사 유지 + 키트 파일 추적 기본화 | **복사 유지 + plugin 후속** (사용자) | 31-02~04 는 plugin 전환 때도 재사용됨. 실사용(혼자·머신 1대)에선 머신 간 분열이 잠재, 실제 통증은 같은 머신 update. plugin 을 먼저 하면 그 통증을 전환 비용 전체 뒤에야 고침 |
| 기본 gitignore 모드 | 유지 / 키트 파일 추적 기본화 (Q2 가) | 유지 | 대상 저장소에 키트 파일 ~65개·~500K 를 커밋하고 update 마다 큰 diff — 혼자·머신 1대 사용에서 이득이 작음 |
| 설정 위치 | 잠정 이름 확정 / 다른 이름 | .claude/harness.json·.claude/harness.local.json 확정 | Claude Code 문서가 `.claude/` 에 정의한 이름과 겹치지 않음 |
| 로컬 설정 gitignore 주체 | Claude Code 에 맡김 / 키트가 추가 | 키트가 추가 (31-02) | Claude Code 는 자기가 만든 `settings.local.json` 만 자동 gitignore |
| 상시 fragment 위치 (새 선택지) | `CLAUDE.md` 마커 블록 유지 / 키트 소유 `.claude/rules/` 파일 | 31-04 에서 검토 | `paths` 없는 rule 은 `CLAUDE.md` 와 같은 우선순위로 시작 시 로드 — 섞인 파일이 하나 줄어듦 |

## 💬 사용자 협의

- **주제**: 시제품 실행 여부 (사용자 Claude Code 설정에 영향 가능)
  - **합의**: 실행. `claude -p --plugin-dir` (세션 한정 로드, 설치 없음)로 scratch 에서 3회. 사용자 plugin 목록·설정 변경 없음
- **주제**: Q4 실사용 근거
  - **합의**: nextmarket-api 는 gitignore 모드(기본값), 혼자·머신 1대
- **주제**: phase-31 재배치
  - **합의**: 복사 유지 + plugin 후속 (추천안). plugin 전환은 `backlog/queue.md` 대기 Phase 에 후보로 — 착수 계기: 여러 머신·팀 사용, 또는 phase-31 뒤 update 통증 재발

## 🧪 검증 결과

### 자동화 테스트
- **명령**: `bash tests/run.sh`
- **결과**: ✅ Passed (문서만 바뀌어 회귀 확인 목적)
```text
=== 결과 ===
  PASS: 89  FAIL: 0  SKIP: 0
```

### 수동 검증
1. **Action**: `sdd doctor`
   - **Result**: wikilinks·wiki 사실 검증·원본↔사본·ADR 무결성 OK. 기존 경고 2건(stale 문서 10개, governance 7902w)만 남음
2. **Action**: `sdd status` stale ADR 검사
   - **Result**: 처음엔 ADR-010 에서 1건 — 새로 쓴 문구의 backtick `bin/` (끝 슬래시 토큰을 경로로 검사). 산문으로 바꿔 0건
3. **Action**: 시제품 — 최소 plugin(`hkproto`) + 빈 git 프로젝트, `claude -p --plugin-dir … --no-session-persistence --max-budget-usd 0.5` (Claude Code 2.1.346)
   - **Result**: SessionStart 주입 됨, Bash 도구에서 `bin/` 맨이름 실행 됨, hook 프로세스 PATH 엔 `bin/` 없음, `/ping`·`/hkproto:ping` 둘 다 동작. 상세 표는 spec.md § 결과 Task 2

## 🔍 발견 사항

- **plugin 루트 `CLAUDE.md` 는 로드되지 않는다** — 상시 거버넌스는 SessionStart hook 주입(상한 10,000자, `compact` 매처로 압축 뒤 재주입)으로 대체해야 한다. 지금 fragment 는 1,155자라 여유.
- **plugin 은 권한을 넣을 수 없다** — 어느 배포 방식이든 `settings.json` 은 섞인 파일로 남는다. 31-03(키트 항목 식별)의 가치가 배포 방식과 무관함을 확인.
- **plugin `bin/` 은 Bash 도구 PATH 에만** — hook 프로세스에도 없었다(시제품). 문서에도 Claude 밖(터미널·git hook) PATH 는 없음.
- **프로젝트 settings 에만 켜진 plugin 은 팀원 머신에서 자동으로 로드되지 않는다** — 팀원마다 `claude plugin install … --scope project` 1회 + 폴더 신뢰. 자동 clone·다운로드를 말하는 다른 문단과 문서 안에서 어긋남(미해결).
- **`.claude/rules/`** 가 복사 방식에서도 `CLAUDE.md` 마커 블록을 없앨 수 있는 선택지 — 이 리서치 전엔 검토된 적 없음.
- 문서 조사 서브에이전트의 첫 요약이 hooks SessionStart 절을 "읽지 못함" 이라 했다가 후속 질문에서 원문에 있음을 확인 — 요약만 믿지 말고 원문 인용을 요구해야 함.

## 🚧 이월 항목 (Optional)

- Claude Code plugin 배포 전환 (조건 5개) → `backlog/queue.md` 대기 Phase 후보에 추가됨
- 압축 뒤 SessionStart 재주입·늦은 plugin 로드 실측 → plugin 전환 phase 의 입력 (조건 5)
- git pre-commit 의 plugin 경로 안정화 방식 → plugin 전환 phase 의 입력 (조건 2)
- 릴리스 전 nextmarket-api 수동 update 확인을 Phase Done 조건으로 할지 → phase-31 위험 표, phase-ship 전 결정
