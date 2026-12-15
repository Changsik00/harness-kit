# fix(spec-31-03): settings.json 키트 항목을 명령으로 식별하고 키트가 뺀 권한을 은퇴 목록으로 제거

## 📋 Summary

### 배경 및 목적
`.claude/settings.json` 은 키트 항목과 사용자 항목이 섞인 파일인데, 키트는 자기 몫을 식별하지 못했다.
- install 은 hook 을 **이벤트 이름 단위**로 덮어써, 사용자가 PreToolUse 같은 키트 이벤트에 넣은 hook 이 사라졌다(audit Pattern B).
- uninstall 은 `del(.hooks)` 로 사용자 hook 까지 지웠다.
- 권한은 **합집합**이라 키트가 고쳐서 뺀 규칙이 기존 설치에 영원히 남았다. 재현: 0.6.3 설치를 지금 키트로 update 해도 #96 이 "오버브로드" 로 고친 `Edit(~/**)`·`Write(~/**)` deny 와, spec-25-04 가 `check-irreversible` 모드 차등(auto 차단·attended 경고)으로 바꾼 `git reset --hard` deny 가 남는다.

ADR-010 소유권 표의 `settings.json` 행을 구현해, 키트 항목만 교체·제거한다.

### 주요 변경 사항
- [x] **키트 hook 을 명령으로 식별** — 명령에 `.harness-kit/hooks/`(옛 `scripts/harness/hooks/`) 경로가 있거나, fragment·은퇴 목록 명령과 정확히 같으면 키트 항목. 그것만 교체하고 사용자 hook 은 어느 이벤트·matcher 그룹에 있든 보존
- [x] **은퇴 목록** `sources/claude-fragments/settings.retired.json` — 키트 fragment 이력상 넣었다 뺀 권한 34개(allow 27·ask 2·deny 5)와 옛 hook 명령. install 이 사용자 파일에서 지우고 지운 규칙을 출력
- [x] **누락 방지 테스트** — fragment 의 git 이력을 모두 읽어, 과거 hook 명령 24종이 전부 식별되고 과거에만 있던 권한이 은퇴 목록에 있는지 대조
- [x] **uninstall 은 키트 hook 만 제거** (권한·그 밖의 키는 지금처럼 보존)
- [x] **파일 모드 보존** — `mktemp` + `mv` 로 600 이 되던 것을 내용만 덮어쓰기로
- [x] ADR-010(permissions 행·열린 질문 해소), phase 결정 기록, wiki install-update, README 갱신

### Phase 컨텍스트
- **Phase**: `phase-31`
- **본 SPEC 의 역할**: 섞인 파일 `settings.json` 의 소유권 경계 구현. 31-04(update = install 재실행)가 update.sh 의 hook 백업·복원 단계를 지울 수 있는 전제 — install·uninstall 이 이미 사용자 hook 을 보존한다

## 🎯 Key Review Points

1. **`sources/bin/lib/settings.sh` 의 식별 규칙** (`is_kit_cmd`): 경로 규칙은 hook 디렉토리만 본다. `.harness-kit/bin/` 을 넣지 않은 이유 — `sdd` 를 부르는 사용자 hook 이 지워지지 않게. `.harness-kit/hooks/` 를 부르는 hook 은 키트 항목으로 본다(키트 소유 디렉토리)
2. **은퇴 권한 제거의 부작용**: 사용자가 같은 규칙을 일부러 둔 경우도 지운다(구분 불가). install 이 지운 목록을 출력한다. 기존 설치의 `settings.json` 이 install·update 한 번에 바뀐다(추적 파일 → git diff)
3. **uninstall 수정은 phase 결정의 예외**: "update·uninstall 은 31-04 까지 손대지 않음" 의 취지(지울 임시 장치 금지)에 어긋나지 않아 고쳤고 phase 결정 기록에 남겼다. 덤으로 update 경로에서도 PreToolUse 사용자 hook 이 보존된다
4. **update 경로에 남는 것** (update.sh 미수정, 31-04): 4b 복원이 Stop·Notification 을 옛 배열로 되돌리고 파일 모드를 600 으로 만든다

## 🧪 Verification

### 자동 테스트
```bash
bash tests/test-settings-kit-entries.sh
bash tests/run.sh
```

**결과 요약**:
- ✅ `test-settings-kit-entries` (신규): 25/25 — 새 설치, 사용자 항목 보존(Pattern B), 고친 키트 명령 교체, 옛 경로 제거, 은퇴 권한 제거·출력, 멱등(바이트 동일), 파일 모드, uninstall, git 이력 대조
- ✅ settings·uninstall·update 관련 기존 테스트 변경 없이 통과 (install-settings-hook, update-stateful, update, uninstall-cmd-list, fixture-lib, e2e-auto-mode, plan-accept-parity, settings-ssot 등)
- ✅ 전체 `tests/run.sh`: PASS 91 / FAIL 0 / SKIP 0

### 수동 검증 시나리오
1. **0.6.3 설치 → 기존 키트 update**: 은퇴 deny 4개 잔존 (재현) → **새 키트 update**: 4개 제거, 지운 규칙 출력
2. **새 키트 설치에 사용자 hook 2개(PreToolUse 키트 그룹 안·Stop) → update**: 둘 다 남음, 키트 16 + 사용자 2, 중복 없음
3. **이 저장소 settings.json 에 머지**: 바이트 동일

## 📦 Files Changed

### 🆕 New Files
- `sources/bin/lib/settings.sh` (+112): 식별 jq def, `hk_settings_merge`·`hk_settings_strip`·`hk_settings_retired_in`
- `sources/claude-fragments/settings.retired.json` (+48): 은퇴 권한 34개·은퇴 hook 명령
- `tests/test-settings-kit-entries.sh` (+295): 9 케이스 25 단언
- `specs/spec-31-03-settings-hook-identify/`: spec·task·walkthrough·pr_description

### 🛠 Modified Files
- `install.sh` (+18, -29): 절 13 인라인 jq → `hk_settings_merge` + 지운 권한 출력, 절 3.5·4 문구
- `uninstall.sh` (+15, -5): `KIT_DIR`, `del(.hooks)` → `hk_settings_strip`
- `docs/decisions/ADR-010-*.md` (+4, -2): permissions 행, 열린 질문 해소, Status
- `backlog/phase-31.md`: 권한 결정 확정, uninstall 예외
- `docs/wiki/` 3파일, `README.md`: 머지 설명 현재판
- `.harness-kit/bin/lib/settings.sh`: 사본

**Total**: 17 files changed

## ✅ Definition of Done

- [x] 모든 단위 테스트 통과
- [x] 통합 테스트 통과 (test-phase16·17-integration)
- [x] `walkthrough.md` ship commit 완료
- [x] `pr_description.md` ship commit 완료
- [x] lint / type check 통과 (shellcheck 미설치 — `bash -n` 구문 검사)
- [x] 사용자 검토 요청 알림 완료

## 🔗 관련 자료

- Phase: `backlog/phase-31.md`
- Walkthrough: `specs/spec-31-03-settings-hook-identify/walkthrough.md`
- 관련 ADR: `docs/decisions/ADR-010-update-by-ownership-overwrite.md`

🤖 Generated with [Claude Code](https://claude.com/claude-code)
