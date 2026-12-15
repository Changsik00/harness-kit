# refactor(spec-31-02): 설정을 범위별 사용자 소유 두 파일로 분리하고 state 를 사용자 소유로

## 📋 Summary

### 배경 및 목적
update 가 사용자 설정을 지운다(2026-12-13 재현: uxMode `text` → `interactive`, precheck 소실). 원인은 사용자가 정한 값(uxMode·precheck·models 등)이 키트가 덮어쓰는 파일(`installed.json`, 옛 `.harness-kit/harness.config.json`)에 섞여 있기 때문이다. 게다가 대상 프로젝트 기본 모드에선 `.harness-kit/` 가 gitignore 라 프로젝트 설정이 새 clone·팀원에게 없다. ADR-010 의 소유권 경계 중 첫 구현으로, 설정과 state 를 사용자 소유로 옮겨 install 이 덮어쓰지 않게 한다. update·uninstall 은 손대지 않는다(spec-31-04).

### 주요 변경 사항
- [x] **설정을 범위별 두 파일로** — 프로젝트 `.claude/harness.json`(git 추적: backlogDir·specsDir·gitignore·precheck·models), 개인·기기 `.claude/harness.local.json`(gitignore: uxMode·directorMode·extensions). `installed.json` 은 설치 메타만
- [x] **파일엔 기본값과 다른 값만** — 기본값은 `lib/config.sh` `hk_cfg_default` 한 곳. 기본값으로 되돌리면 키 삭제, 빈 파일은 삭제. 기본값뿐인 설치엔 설정 파일이 생기지 않음
- [x] **install 이 사용자 소유 파일을 쓰지 않음** — 프로젝트 설정이 있으면 그 값으로 prefix·gitignore 를 정함(인자가 다르면 경고, 파일이 이김). `.gitignore` 에 `.claude/harness.local.json` 줄 추가
- [x] **기존 설치 이전** (`hk_cfg_migrate`, install 절 4b — 확인 뒤, 어떤 파일도 쓰기 전) — 대상 키 보존·기본값 버림·멱등. 옛 config 파일 삭제
- [x] **state 사용자 소유** — install 은 없을 때만 생성, kitVersion·installedAt 사본 제거(SSOT = installed.json), `state_set` 이 파일 부재 시 기본 state 생성 (Icebox "state 부재 시 exit 1" 흡수)
- [x] **프롬프트는 sdd 로 읽기** — hk-ship(`sdd config precheck list --raw` 신설)·hk-extend·agent.md(`sdd config ux-mode effective`)가 파일 경로를 모름
- [x] **ADR-010 Accepted**, wiki 6페이지·README 설정 저장 위치 갱신

### Phase 컨텍스트
- **Phase**: `phase-31`
- **본 SPEC 의 역할**: 성공 기준 2(사용자 설정이 사용자 소유 파일에 있고 install 이 쓰지 않음)의 install 쪽 달성. 31-03(`settings.json` 키트 항목 식별)·31-04(update = install 재실행)가 이 소유권 경계 위에서 복원 단계를 없앤다

## 🎯 Key Review Points

1. **`sources/bin/lib/config.sh` 의 이전 규칙** (`hk_cfg_migrate`·`_hk_cfg_move`): 대상 파일에 이미 있는 키는 덮지 않고, 원천에선 항상 지운다. 기본값은 옮기지 않는다. 사용자 소유 파일을 다루므로 임시 파일 + mv, 권한 644
2. **install.sh 절 4b·5·17 의 순서**: 이전이 prefix·gitignore 결정보다 먼저 와야 이전된 값을 본다. 프로젝트 설정이 있으면 prompt·인자보다 파일이 이긴다(경고만)
3. **0.22.0 → 이 키트 `update.sh` 의 틈**: uninstall 이 `installed.json` 을 먼저 지워 개인 설정(uxMode 등)을 잃는다. 요구사항 7 로 의도적으로 남김 — base 브랜치라 배포되지 않고 spec-31-04 에서 해소. install 재실행 경로는 이전됨(테스트 케이스 5)
4. **루트 탐지 표지 축소** (`sdd_find_root`): 옛 config 를 표지에서 뺐다 — `installed.json` 또는 state 만

## 🧪 Verification

### 자동 테스트
```bash
bash tests/test-settings-scope.sh
bash tests/run.sh
```

**결과 요약**:
- ✅ `test-settings-scope` (신규): 40/40 — 새 설치·prefix·config 쓰기 위치·`list --raw`·0.22.0 이전·멱등·대상 키 보존·인자 충돌·state 부재
- ✅ 설정 위치를 가정한 기존 테스트 13개 갱신 후 통과 (path-config, gitignore-config, director-mode, sdd-config, sdd-precheck-config, extend, drift-extension-recommend, turbo-hooks, ask-mode-auto, stop-rules, sdd-root-detection, update, update-stateful)
- ✅ 전체 `tests/run.sh`: PASS 90 / FAIL 0 / SKIP 0

### 수동 검증 시나리오
1. **이 저장소 이전 1회**: `.harness-kit/harness.config.json` 삭제, `installed.json` 메타 4키, `.claude/harness.local.json` 에 serena, models 는 기본값이라 `.claude/harness.json` 없음 → `sdd config ux-mode`·`models`·`status`·`doctor` 정상, 원본↔사본 일치
2. **scratch 설치에서 `sdd config ux-mode text`** → `.claude/harness.local.json` 에 `{"uxMode":"text"}`, `installed.json` 불변

## 📦 Files Changed

### 🆕 New Files
- `sources/bin/lib/config.sh` (+154): 설정 접근 공통 함수(기본값·조회·쓰기·삭제·이전)
- `tests/test-settings-scope.sh` (+200): 9 케이스 40 단언
- `specs/spec-31-02-settings-scope-split/`: spec·task·walkthrough·pr_description

### 🛠 Modified Files
- `install.sh` (+79, -26): config.sh source, 절 4b 이전, 프로젝트 설정 우선, 절 16 local 줄, 절 17 메타만·설정 파일 조건부·state 없을 때만, 설치 계획 출력
- `sources/bin/sdd` (+58, -77): config·status·doctor·drift 가 새 파일 사용, `precheck list --raw`
- `sources/bin/lib/common.sh` (+17, -11): `SDD_CFG_PROJECT`·`SDD_CFG_LOCAL`, prefix 읽기 위치, no-jq 공백 허용, 루트 표지
- `sources/bin/lib/state.sh` (+24, -1): `state_default_json`·`state_ensure`
- `sources/bin/lib/extend.sh` (+15, -20): extensions → local 파일
- `sources/hooks/post-commit-verify.sh` (+7, -6): precheck → 프로젝트 파일
- `sources/commands/hk-ship.md`·`hk-extend.md`, `sources/governance/agent.md`: sdd 경유 읽기
- `tests/*.sh` 13개: 설정·state 위치 갱신
- `README.md` (+20, -6): 설치 트리, 설정 저장 위치 절
- `docs/decisions/ADR-010-*.md`·`README.md`: Accepted, 인덱스
- `docs/wiki/` 7파일: 현재 설계·미결·부채·로그
- `backlog/queue.md`: Icebox state 부재 항목 흡수 표시
- `.gitignore`, 사본(`.harness-kit/bin`·`hooks`·`agent`, `.claude/commands`), `.harness-kit/installed.json`(이전 결과)

### 🗑 Deleted Files
- `.harness-kit/harness.config.json`: 이 저장소 설정 이전 결과 (models 기본값이라 옮길 값 없음)

**Total**: 52 files changed

## ✅ Definition of Done

- [x] 모든 단위 테스트 통과
- [x] 통합 테스트 통과 (test-phase16·17-integration)
- [x] `walkthrough.md` ship commit 완료
- [x] `pr_description.md` ship commit 완료
- [x] lint / type check 통과 (shellcheck 미설치 — `bash -n` 구문 검사)
- [x] 사용자 검토 요청 알림 완료

## 🔗 관련 자료

- Phase: `backlog/phase-31.md`
- Walkthrough: `specs/spec-31-02-settings-scope-split/walkthrough.md`
- 관련 ADR: `docs/decisions/ADR-010-update-by-ownership-overwrite.md`

🤖 Generated with [Claude Code](https://claude.com/claude-code)
