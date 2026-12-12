# docs(spec-30-03): ship walkthrough and pr description

## 📋 Summary

### 배경 및 목적

spec-30-01·30-02 가 wiki 3층 구조(방향 / 구현 / 이슈 스레드)와 사실 검증을 만들었지만, 구현 층은 시범 `hooks.md` 한 장뿐이었고 이슈 스레드 층은 비어 있었다. 그래서 "sdd 는 지금 무엇을 하나 / 설치·업데이트는 어떻게 도나 / 무엇이 미결인가" 에 답하려면 여전히 `archive/specs/` 를 뒤져야 했다.

이 PR 은 남은 컴포넌트 페이지 5개와 `threads.md` 를 쓰고, 기계로 확인 가능한 표에는 `verify` 키를 새로 붙여 페이지가 코드와 어긋나면 `sdd doctor` 가 알리게 한다.

### 주요 변경 사항

- [x] **컴포넌트 페이지 5개** (`docs/wiki/components/`): `sdd-cli`, `governance-commands`, `install-update`, `state-config`, `docs-wiki`. 모든 사실 주장은 현재 파일에서 직접 확인하고 출처를 달았다. 해석에는 "판단" 표시.
- [x] **`threads.md`**: 스레드 16개(미결 7 · 수용 5 · 해소 4). 스레드마다 상태 · 경과 · 관련 페이지. `direction.md` 의 반복 이슈 절은 요약 + 링크로 바꿨다.
- [x] **`verify` 키 3개** (경고 전용): `sdd-subcommands`(sdd `main()` dispatch ↔ 표), `commands-list`(설치본 `/hk*` 커맨드 ↔ 표), `hooks-classification`(분류표 '차단' 행 ↔ 선언 block·모드별).
- [x] **W-2 고아 wikilink 검사 범위 수정**: `docs/wiki/*.md` 최상위만 보던 것을 wiki 하위 전체로. 작업 중 발견해 사용자 승인으로 Task 8 을 추가했다.
- [x] **연결**: `index.md` 에 6페이지 등록, `schema.md` 지원 키·W-2 범위 갱신, `hooks.md` 분류표 마커·부채 출처.

### Phase 컨텍스트
- **Phase**: `phase-30` (wiki as knowledge)
- **본 SPEC 의 역할**: 3층 구조를 실제 내용으로 채우는 마지막 spec. 이후 새 세션은 `archive/` 대신 direction → components → threads 순으로 현재 입장을 읽을 수 있다.

## 🎯 Key Review Points

1. **threads.md 의 상태 판정 (사람 검토 필요)**: `해소`/`수용`/`미결` 은 증거에 근거한 제 해석이다. 특히 `수용` 5건(경량화 반복, 셸 정책, 크로스 에이전트 No-Go, 규약 전파 누락, hook 우회 경로)이 맞는지 봐 주세요. 다르게 판단하면 그 스레드의 상태와 경과만 고치면 된다.
2. **컴포넌트 경계**: `state-config` 와 `docs-wiki` 를 나눈 것, `governance-commands` 에 templates 를 넣은 것이 적절한지. 경계가 바뀌면 각 페이지의 `covers:` 가 달라진다.
3. **검증 키의 대조 대상 = 설치본** (spec 문구와 다름): `sources/` 가 아니라 `.harness-kit/bin/sdd`·`.claude/commands/` 를 읽는다. 대상 프로젝트에는 `sources/` 가 없어서다. 키트 저장소에서는 원본↔사본 drift 검사가 두 쪽 일치를 따로 보증한다.
4. **`_wiki_verify_sdd_subcommands` 의 파싱 규칙** (`sources/bin/sdd`): `main()` 의 case 라벨에서 `|` 로 나눈 뒤 `-` 로 시작하지 않는 첫 토큰을 이름으로 쓴다(`help|-h|--help` → `help`). 표 쪽은 "첫 단어" 라 행당 한 이름이어야 한다. 서식이 맞지 않으면 "검증 불가" 로 보고한다.

## 🧪 Verification

### 자동 테스트
```bash
bash tests/test-wiki-verify.sh
bash tests/test-wiki-schema-v2.sh
bash tests/test-doctor-wikilink-adr.sh
bash tests/run.sh
bash .harness-kit/bin/sdd doctor
```

**결과 요약**:
- ✅ `test-wiki-verify`: Case 12~14 (키 3개 × 일치 침묵 / 코드에만 있음 / 표에만 있음 / 검증 불가)
- ✅ `test-wiki-schema-v2`: Case 11 (페이지 5개·`covers`·index 링크, threads 형식·상태 어휘·필수 키워드 11개)
- ✅ `test-doctor-wikilink-adr`: case 8 (`components/` 하위 링크 검사)
- ✅ `tests/run.sh`: PASS 89 / FAIL 0
- ✅ `sdd doctor`: 고아 링크 없음 · wiki 사실 검증 OK · 원본↔사본 일치

### 수동 검증 시나리오
1. **키 3개 임시 어긋남**: 실제 페이지에서 `queue` 행 · `/hk-doctor` 행 · 차단 행의 `check-secrets` 를 지움 → doctor 가 3건을 정확히 보고 → 원복 후 OK, 변경 없음.
2. **`/hk-wiki-lint` 절차**: 사실 불일치 0, 의미 지적 6건 → 3건 수정(페이지 간 상태 모순 1, 대체됐는데 현재형 1, 판단 표시 누락 1). 나머지 3건은 장기 보류(hook 승격 0건, Linux CI, Rule Prune 미실행)로 threads.md 미결에서 추적.
3. **질의 3개를 wiki 만으로 답하기**: "상태를 바꾸는 서브커맨드" 와 "지금 미결인 것" 은 답 가능. "원본 수정 후 사본 반영" 은 처음엔 반영 방법이 없어 답이 불완전했다 → install-update 에 `cp`/`update.sh` 방법과 사본 낙후 위험을 보강.

## 📦 Files Changed

### 🆕 New Files
- `docs/wiki/components/sdd-cli.md`: 서브커맨드 23개와 각자 쓰는 파일(`sdd-subcommands` 보호), 구조·설계 규칙·이력·부채
- `docs/wiki/components/governance-commands.md`: 두 단계 로딩, 단어 예산과 상한 상향 이력, 커맨드 23개(`commands-list` 보호)
- `docs/wiki/components/install-update.md`: 절별 쓰기 정책, update 보존 장치, 원본↔사본 drift·반영 방법
- `docs/wiki/components/state-config.md`: 상태·설정 파일별 SSOT · 쓰는 주체 · 읽는 주체
- `docs/wiki/components/docs-wiki.md`: 문서 위치 규칙, 지식 유형 어휘, wiki 3층, doctor 검사기
- `docs/wiki/threads.md`: 이슈 스레드 16개
- `specs/spec-30-03-wiki-component-pages/{spec,task,walkthrough,pr_description}.md`

### 🛠 Modified Files
- `sources/bin/sdd` (+101, -5) · `.harness-kit/bin/sdd` (사본, 동일): 검증 키 3개, W-2 재귀 검사
- `tests/test-wiki-verify.sh` (+150): Case 12~14
- `tests/test-wiki-schema-v2.sh` (+57): Case 11
- `tests/test-doctor-wikilink-adr.sh` (+13): case 8
- `docs/wiki/components/hooks.md` (+9, -5): 분류표 마커, 부채 출처, 링크
- `docs/wiki/direction.md` (+9, -6): 반복 이슈 → 요약 + `[[wiki/threads]]`
- `docs/wiki/index.md` (+11, -2): 6페이지 등록
- `docs/wiki/schema.md` (+2, -2): 지원 키 4개, W-2 범위
- `backlog/queue.md` (+4, -1): Icebox 2건(update 사용자 영역 덮어쓰기 spec-x 예정, uninstall+install in-place 리팩토링)
- `backlog/phase-30.md` (+1): spec-30-03 행

**Total**: 21 files changed

## ✅ Definition of Done

- [x] 모든 단위 테스트 통과
- [x] (해당 시) 통합 테스트 통과 — `tests/run.sh` 전체
- [x] `walkthrough.md` ship commit 완료
- [x] `pr_description.md` ship commit 완료
- [x] lint / type check 통과 — `sdd doctor` 사실 검증 OK · 고아 링크 0
- [x] 사용자 검토 요청 알림 완료

## 🔗 관련 자료

- Phase: `backlog/phase-30.md`
- Walkthrough: `specs/spec-30-03-wiki-component-pages/walkthrough.md`
- 선행 spec: spec-30-01 (3층 구조), spec-30-02 (사실 검증·`/hk-wiki-lint`)
- 이월: update.sh 사용자 영역 덮어쓰기 → `backlog/queue.md` Icebox (spec-x 예정)

🤖 Generated with [Claude Code](https://claude.com/claude-code)
