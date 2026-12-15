# fix(spec-31-04): update 를 install 재실행으로 — 키트 파일 제자리 교체, 백업·복원 단계 제거

## 📋 Summary

### 배경 및 목적
update 는 `uninstall --keep-state` → install → 복원 순서였다. 31-02·31-03 으로 install 은 이미 사용자 영역을 지키는데, update 가 여전히 uninstall 을 먼저 부르고 복원 목록으로 일부를 되살리면서 아래 문제가 남아 있었다.
- 키트 Stop·Notification hook 변경이 복원 단계(1a·4b) 때문에 옛 값으로 되돌아간다(2026-12-13 재현).
- 0.22.0 설치를 update 하면 uninstall 이 `installed.json` 을 설정 이전 전에 지워 uxMode·directorMode·precheck·extensions 를 잃는다.
- serena 블록이 사라지고, `settings.json` 권한이 600 이 된다.

install 만 다시 실행해서는 갱신이 끝나지 않았다. 키트에서 뺀 파일이 남고, pre-commit 블록이 있으면 건너뛰고, `installedAt` 이 매번 바뀌었다. 그래서 install 이 키트 소유 파일을 **제자리에서 교체**하게 만들고, update 는 그 위에서 migration → install → doctor 만 하게 했다(ADR-010 "update = install 재실행").

### 주요 변경 사항
- [x] **install 절 7 "낡은 키트 파일 제거"** — 이전 설치가 있으면 `.harness-kit/agent·bin·hooks` 를 비우고 다시 복사한다. 커맨드는 이전 `installedCommands` 에 있었는데 새 키트에 없는 것을 지운다(명단 밖 사용자 커맨드는 보존).
- [x] **serena 블록 재생성** — fragment 를 복사한 뒤 개인·기기 설정에 기록된 확장의 블록을 넣는다(`lib/extend.sh` `hk_ext_fragment_sync`). 블록 문구는 한 곳에만 있다.
- [x] **마커 블록 교체·권한 보존**
  - pre-commit 블록이 이미 있으면 건너뛰지 않고 안을 교체한다.
  - `CLAUDE.md`·pre-commit 은 내용만 덮어써 권한을 유지한다.
  - 같은 버전을 다시 설치하면 `installedAt` 을 유지한다.
- [x] **update.sh**
  - 지운 것: uninstall 호출, hook 백업·복원(1a·4b), state 백업·복원, 백업 디렉토리 삭제, 옛 설정에서 prefix·gitignore 읽기.
  - 바꾼 것: migration(`cleanup.sh`)을 install **전**으로 옮겼다. 순서 계약은 `cleanup.sh` 머리 주석에 적었다.
- [x] **(발견) install `--dry-run` 이 31-02 부터 항상 실패** — UTF-8 로캘 bash 가 `$VAR·` 의 `·` 첫 바이트를 변수 이름으로 읽었다. `${VAR}·` 로 고치고 테스트를 추가했다.
- [x] **자기 동기화**
  - 릴리스 절차의 `installed.json` 수동 갱신을 `./update.sh --yes .` 로 바꿨다.
  - 이 저장소의 낡은 커맨드 명단을 실제 명단으로 맞췄다.
- [x] ADR-010(파생 내용 확정, `.claude/rules/` 비채택), phase 결정 기록 5행, wiki install-update·state-config·threads(해소), README, queue 를 갱신했다.

### Phase 컨텍스트
- **Phase**: `phase-31`
- **본 SPEC 의 역할**: phase 의 마지막 spec. ADR-010 소유권 표의 남은 행(키트 소유 파일 교체, 파생 내용)을 구현해 성공 기준 3(update 경로 백업·복원 0)·4(회귀 6 케이스)·5(0.22.0 이전 손실 0)·7(자기 동기화)을 채운다.

## 🎯 Key Review Points

1. **`install.sh` 절 7 의 삭제 범위**
   - `rm -rf` 는 `.harness-kit/{agent,bin,hooks}` 로 한정했고, `installed.json` 이 있을 때만 돈다. `--no-hooks` 면 hooks 는 남긴다.
   - 사용자가 그 디렉토리에 둔 파일은 지워진다. 예전 update 도 uninstall 로 같았다. README 에 명시했다.
   - 명단 없는 옛 설치는 `hk-*.md` 중 새 키트에 없는 것만 지운다. 예전 uninstall 의 대체 경로와 같은 범위다.
2. **update.sh 가 아무것도 복원하지 않는다**
   - 사용자 영역을 install 이 쓰지 않는다는 전제가 31-02·31-03 에서 테스트로 고정돼 있다.
   - 이번에 기존 설치 fixture 로 다시 확인했다: 설정 두 파일·state 바이트 동일, 사용자 hook 보존.
3. **migration 순서가 바뀌었다** — 지금 있는 0.4.0(옛 커맨드 파일 삭제)은 순서와 무관하다. 앞으로 데이터를 옮기는 migration 은 install 전에 도는 것을 전제로 쓴다.
4. **이월: uninstall 의 사용자 소유 경계** (이 PR 범위 밖, Icebox)
   - `.gitignore` 키트 줄 3개가 남는다(31-02 에서 생김).
   - 기본 uninstall 이 state 를 지운다. phase 통합 시나리오 2 의 "state 를 남김" 과 다르다.
   - phase ship 전에 방향 결정이 필요하다.

## 🧪 Verification

### 자동 테스트
```bash
bash tests/test-update-inplace.sh
bash tests/run.sh
```

**결과 요약**:
- ✅ `test-update-inplace` (신규 42/42)
  - 키트 hook 전달, 사용자 hook 보존, 설정 보존, 0.22.0 이전
  - 뺀 파일 제거(update·install 재실행·명단 없는 옛 설치)
  - serena 재생성, update 2회 멱등(경로·권한·내용), 권한 보존
  - pre-commit 블록 교체, 복원 단계 없음, `--dry-run`
- ✅ install·update·uninstall·cleanup·fixture 를 쓰는 기존 테스트 45개, 문서 테스트 8개
- ✅ 전체 `tests/run.sh`: 92/92 PASS
- ✅ `sdd doctor`: 원본↔사본 일치, wiki 사실 검증 OK. 기존 WARN 2건만 있다(stale 문서 10, governance 단어 수)

### 수동 검증 시나리오
1. **v0.22.0 실제 설치 → 새 키트 update** (phase 통합 시나리오 1)
   - 준비: uxMode text·precheck·models·serena·사용자 Stop/PreToolUse hook, 키트 Stop 명령 변경
   - 결과: 설정이 범위별 두 파일로 옮겨졌다. serena 블록·사용자 hook·state 가 남았고, 키트 Stop 은 새 값이다. `installed.json` 은 메타만 있고, 권한 644/755 가 유지됐다.
2. **다시 update → uninstall** (시나리오 2)
   - 결과: 두 번째 update 의 `diff -rq` 차이는 0 이다. uninstall 뒤 사용자 hook·설정 두 파일·`CLAUDE.md` 사용자 내용이 남았다(state 는 기본 uninstall 이 지움 — 이월).
3. **이 저장소에 `./install.sh --yes .` 두 번**
   - 결과: 첫 실행은 낡은 `installed.json` 명단만 바뀌었고, 두 번째는 변경 0 이다. doctor 원본↔사본 일치.

## 📦 Files Changed

### 🆕 New Files
- `tests/test-update-inplace.sh`: 제자리 update 회귀 11 케이스 (phase 성공 기준 4·5)
- `specs/spec-31-04-update-inplace/{spec,task,walkthrough,pr_description}.md`: SDD 산출물

### 🛠 Modified Files
- `install.sh` (+74, -10): 절 7 낡은 키트 파일 제거, pre-commit 블록 교체, `CLAUDE.md` 내용만 덮어쓰기, serena 재생성, `installedAt` 유지, `--dry-run` 변수 수정, 안내 문구
- `update.sh` (+30, -99): uninstall·백업·복원 제거, migration → install → doctor
- `sources/bin/lib/extend.sh` (+14, -1): `hk_ext_fragment_sync`, `_extend_fragment_inject` 경로 인자 (+ 사본)
- `cleanup.sh` (+5), `sources/migrations/0.4.0.sh` (+2, -2): 순서 계약 주석
- `tests/test-update.sh` (+10, -13): 시나리오 B 가 없는 옛 설정 파일 대신 `.claude/harness.json` 검사
- `.harness-kit/installed.json` (+1, -20): 자기 동기화 결과
- `docs/decisions/ADR-010-update-by-ownership-overwrite.md`, `backlog/phase-31.md`, `backlog/queue.md`, `docs/wiki/components/install-update.md`·`state-config.md`, `docs/wiki/threads.md`·`log.md`, `README.md`, `docs/release-strategy.md`: 결정·문서

**Total**: 22 files changed

## ✅ Definition of Done

- [x] 모든 단위 테스트 통과
- [x] 통합 테스트 통과 (`tests/run.sh`)
- [x] `walkthrough.md` ship commit 완료
- [x] `pr_description.md` ship commit 완료
- [x] lint / type check 통과 (shellcheck 미설치 — `bash -n` 확인)
- [x] 사용자 검토 요청 알림 완료

## 🔗 관련 자료

- Phase: `backlog/phase-31.md`
- Walkthrough: `specs/spec-31-04-update-inplace/walkthrough.md`
- 관련 ADR: `docs/decisions/ADR-010-update-by-ownership-overwrite.md`

🤖 Generated with [Claude Code](https://claude.com/claude-code)
