# feat(spec-32-01): 반복되는 버그를 막는 흐름과 `/hk-rca`

## 📋 Summary

### 배경 및 목적

`agent.md` 는 "같은 실패가 2번 이상이면 RCA 를 쓴다" 고 정했지만 7개월 동안 거의 지켜지지 않았습니다. 쓴 RCA 도 조치가 문서에만 적힌 3개는 닫히지 않았습니다. RCA 를 분석 보고서가 아니라 **막는 장치가 저장소에 들어갈 때까지 닫히지 않는 카드**로 다시 정의하고, 잊기 쉬운 자리에 기계 신호를 둡니다.

### 주요 변경 사항

| 단계 | 규칙 | 기계 신호 |
|---|---|---|
| 기록 | `fix` 커밋 본문에 `원인:` 한 줄 | 빠지면 hook 이 안내 (막지 않음) |
| 알아채기 | 고치기 전에 과거 기록 검색, "처음 / N번째" 알림 | — |
| 올리기 | 같은 원인 2번째 · 사용자 요청 · 데이터나 설정 손실 | — |
| 닫기 | 막는 장치가 들어간 뒤에만 `resolved` | `sdd status` 가 미해결 RCA 표시 |

- [x] `/hk-rca`: 원인을 모르는 버그의 진단 절차. 가설까지 확인한 뒤 멈추고, 어떻게 고칠지 사용자가 고름
- [x] `RCA-003`(설치 직후 커밋을 check-secrets 가 막음, #241), `RCA-004`(변수 뒤 한글에서 macOS bash 가 죽음) 등록
- [x] `RCA-001` 을 "해결" 로 잘못 적은 3곳 정정 (실제로는 4회 발생, 미해결)
- [x] `ADR-011`: RCA 는 막는 장치가 들어가야 닫는다
- [x] 과거 검색이 squash 로 합쳐진 커밋 속의 `fix` 줄도 찾음 (리뷰 중 추가, main 기준 50개 → 76개)
- [x] 커밋 메시지 검사가 `git commit -F - <<EOF` 형태도 읽음

### Phase 컨텍스트
- **Phase**: `phase-32` (외부 하네스 벤치마킹 도입)
- **본 SPEC 의 역할**: 성공 기준 1. 기준 2(반복 버그를 장치로 닫기)는 머지 뒤 phase-FF 로 이어집니다

## 🎯 Key Review Points

1. **`sources/governance/agent.md` §10**: 설치된 모든 프로젝트에 적용되는 규칙입니다. 단어 수를 맞추려고 §11.5 문장을 줄였고 규칙은 그대로입니다.
2. **`sources/hooks/check-commit-msg.sh`**: 원인 안내는 이 hook 을 `block` 으로 쓰는 프로젝트에서도 막지 않습니다.
3. **이 PR 은 버그를 고치지 않습니다.** RCA 3건은 열린 채로 들어가며 `sdd status` 에 보입니다.

## 🧪 Verification

### 자동 테스트
```bash
bash tests/test-rca-flow.sh
bash tests/run.sh
```

**결과 요약**:
- ✅ `test-rca-flow`: 68개 통과
- ✅ 전체 테스트: 95개 통과, 실패 0

### 수동 검증 시나리오
1. **`/hk-rca` 로 #241 진단** → 과거 기록에서 2번째임을 찾고, 이슈에 빠진 재현 조건을 확인
2. **실제 Claude 세션에서 `fix` 커밋** → 안내가 보임. opus 는 바로 `원인:` 을 보탰고 haiku 는 보탤지 물음
3. **Linux 컨테이너** → 커밋 메시지 판정 7개가 macOS 와 같음

## 📦 Files Changed

### 🆕 New Files
- `sources/commands/hk-rca.md`, `tests/test-rca-flow.sh`
- `docs/rca/RCA-003-*.md`, `docs/rca/RCA-004-*.md`, `docs/decisions/ADR-011-rca-closes-with-guard.md`

### 🛠 Modified Files
- `sources/governance/agent.md`, `sources/templates/rca.md`, `sources/hooks/check-commit-msg.sh`, `sources/bin/sdd`
- `README.md`, `docs/`, `backlog/queue.md`
- `.harness-kit/`, `.claude/commands/`: 설치본 동기화

**Total**: 32 files changed

## ✅ Definition of Done

- [x] 모든 테스트 통과
- [x] 도그푸딩과 실제 세션 확인
- [x] `walkthrough.md`·`pr_description.md` ship commit 완료
- [ ] lint — shellcheck 미설치로 실행하지 않음

## 🔗 관련 자료

- Phase: `backlog/phase-32.md`
- Walkthrough: `specs/spec-32-01-hk-rca/walkthrough.md`
- ADR: `docs/decisions/ADR-011-rca-closes-with-guard.md`
- 진단 단계 참고: [deepklarity/harness-kit](https://github.com/deepklarity/harness-kit) (MIT)

🤖 Generated with [Claude Code](https://claude.com/claude-code)
