# docs(spec-31-01): 배포 모델 리서치 — plugin 조건부 Go, 복사 방식 유지

## 📋 Summary

### 배경 및 목적
phase-31(update 재설계) 착수 직후 전제를 다시 점검하니 ADR-010 이 놓친 것이 있었다 — 대상 프로젝트는 기본적으로 `.harness-kit/` 를 gitignore 하고, 설정 범위가 섞여 있으며, 추적되는 등록과 무시되는 스크립트가 버전 분열을 만든다. 배포 방식(프로젝트 안 복사 vs Claude Code plugin)은 한 번도 검토된 적이 없었다. 제자리 update 를 구현하기 전에 배포 방식·설정 범위·실사용 근거를 확정하는 리서치 spec 이다. 키트 코드 변경은 없다.

### 주요 변경 사항
- [x] **Q1 plugin 배포 조사** — 공식 문서 + scratch 시제품(`claude -p --plugin-dir`, 설치 없음)으로 9개 항목 판정. SessionStart 주입·Bash 도구 `bin/` PATH·접두 없는 커맨드는 동작 확인
- [x] **판정: 조건부 Go** — 권한은 plugin 으로 넣을 수 없어 `settings.json` 에 남고, git pre-commit 은 Claude 밖이라 안정 경로가 없고, 커맨드가 `/<plugin>:<name>` 이 됨
- [x] **결정(사용자): 복사 유지 + plugin 후속** — 31-02~04 원안 유지(셋 다 plugin 전환 때도 재사용). plugin 전환은 `backlog/queue.md` 대기 Phase 후보
- [x] **Q2·Q3·Q4** — 버전 분열 대책 3안 비교, 설정 키 범위 분류, 설정 위치 확정(.claude/harness.json·.claude/harness.local.json), nextmarket-api 실사용(gitignore 모드·혼자·머신 1대)
- [x] **ADR-010 2차 개정**, `backlog/phase-31.md` 재확정(성공 기준·시나리오 3·결정 기록·위험), wiki 4페이지 제자리 갱신

### Phase 컨텍스트
- **Phase**: `phase-31`
- **본 SPEC 의 역할**: 성공 기준 1(배포 모델에 근거 있는 Go/No-Go) 달성. 31-02~04 의 전제(복사 방식, 설정 위치)를 확정

## 🎯 Key Review Points

1. **판정 근거 (spec.md § 결과 Q1·Task 2 표)**: "권한은 plugin 으로 못 넣는다" 는 구성 요소 목록에 없다는 데서 나온 결론(문서 미기재 = 근거 없음이 아니라 지원 없음으로 해석). 이 해석이 판정을 조건부로 만든 핵심
2. **"복사 유지" 의 비용**: 머신 간 버전 분열이 남는다. 실사용(혼자·머신 1대)에서 잠재 문제라고 본 판단이 맞는지
3. **`.claude/rules/` 선택지 (31-04 검토 항목)**: 복사 방식에서도 `CLAUDE.md` 마커 블록을 없앨 수 있음 — 31-04 범위에 넣은 것이 적절한지

## 🧪 Verification

### 자동 테스트
```bash
bash tests/run.sh
```

**결과 요약**:
- ✅ `tests/run.sh`: PASS 89 / FAIL 0 / SKIP 0 (문서 변경만 — 회귀 확인)

### 수동 검증 시나리오
1. **`sdd doctor`** → wiki 사실 검증·고아 링크·ADR 무결성 OK (기존 경고 2건만)
2. **`sdd status`** → stale ADR 0 (새 문구의 `bin/` 토큰을 산문으로 바꿔 해소)
3. **plugin 시제품** → SessionStart 컨텍스트 주입 됨 / Bash 도구 맨이름 `sdd-proto` 됨 / hook 프로세스 PATH 엔 없음 / `/ping`·`/hkproto:ping` 둘 다 동작

## 📦 Files Changed

### 🆕 New Files
- `specs/spec-31-01-delivery-model-research/spec.md`: 리서치 spec + § 결과(Q1~Q4, 시제품, 판정, 반영)
- `specs/spec-31-01-delivery-model-research/task.md`: 작업 목록
- `specs/spec-31-01-delivery-model-research/walkthrough.md`: 결정·협의·발견
- `specs/spec-31-01-delivery-model-research/pr_description.md`: 이 문서

### 🛠 Modified Files
- `docs/decisions/ADR-010-update-by-ownership-overwrite.md`: 배포 방식 "보류" → "복사 유지", 설정 위치 확정, plugin 대안 조건부 Go
- `backlog/phase-31.md`: 리서치 결과 머리말, 목표·성공 기준 1~4 확정, 31-02~04 메모, 결정 기록 "배포 방식" 행, 시나리오 3·위험 표
- `backlog/queue.md`: 활성 spec 줄, 대기 Phase 에 plugin 전환 후보
- `docs/wiki/components/install-update.md`, `state-config.md`, `direction.md`, `threads.md`: 리서치 결과 제자리 반영
- `docs/wiki/log.md`: 반영 기록

## ✅ Definition of Done

- [x] 모든 단위 테스트 통과
- [x] `walkthrough.md` ship commit 완료
- [x] `pr_description.md` ship commit 완료
- [x] `sdd doctor` wiki 사실 검증·ADR 무결성 OK
- [x] 사용자 검토 요청 알림 완료

## 🔗 관련 자료

- Phase: `backlog/phase-31.md`
- Walkthrough: `specs/spec-31-01-delivery-model-research/walkthrough.md`
- 관련 ADR: `docs/decisions/ADR-010-update-by-ownership-overwrite.md`

🤖 Generated with [Claude Code](https://claude.com/claude-code)
