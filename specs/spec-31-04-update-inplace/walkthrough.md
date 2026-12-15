# Walkthrough: spec-31-04

> 결정 과정, 사용자 협의, 검증 결과를 미래의 자신과 리뷰어에게 남깁니다.

## 📌 결정 기록

| 이슈 | 선택지 | 결정 | 이유 |
|---|---|---|---|
| 낡은 키트 파일을 어디서 지우나 | update.sh / install.sh | install.sh 절 7 (비어 있던 "백업 제거됨" 자리) | update = install 재실행이 문자 그대로 되도록. install 만 다시 실행해도 갱신이 끝난다. 이전 명단은 절 17 이 `installed.json` 을 덮기 전에만 읽을 수 있어 설정 이전(4b) 뒤·복사 전 |
| 키트 디렉토리 교체 방식 | 통째 교체 / 명단 비교 삭제 | 통째 교체 (Plan Accept) | 단순·확실, ADR-010 이 이미 키트 소유로 정한 영역. 커맨드만 `installedCommands` 명단 기준 |
| 명단 없는 옛 설치의 커맨드 | 건드리지 않음 / `hk-*.md` 중 새 키트에 없는 것 삭제 | 후자 | 예전 uninstall 의 대체 경로와 같은 범위라 회귀 없음 |
| serena 블록 | install 재생성 / 별도 파일 | install 재생성 (Plan Accept) | 별도 파일은 `@import` 가 없는 파일을 가리키게 되고 gitignore 위치가 따로 필요. 블록 문구는 `lib/extend.sh` 한 곳 — install 이 그 파일을 source |
| `.claude/rules/` 로 옮기기 | 옮김 / 안 옮김 | 안 옮김 (Plan Accept) | 이득 작음, 기본 모드에서 추적 키트 파일 증가, 기존 설치 이전 필요. plugin 전환 시 재검토 |
| migration 순서 | install 뒤 / install 전 | install 전 (Plan Accept) | 데이터 이전 migration 은 옛 파일이 있을 때 돌아야 함. 계약을 `cleanup.sh` 머리 주석에 |
| `installedAt` | 매번 새 시각 / 같은 버전이면 유지 | 같은 버전이면 유지 | 재실행 결과가 같아야 멱등 검사(케이스 7)와 자기 동기화의 diff 0 이 성립. 코드에서 읽는 곳 없음 |
| pre-commit 중복 블록 | 그대로 / 하나로 | 첫 블록 자리에 하나로 | 블록 교체를 awk 한 번으로 하며 자연스럽게 정리됨 |
| 자기 저장소 동기화 | 릴리스 때 update / 매 task install | 릴리스 때만 update (Plan Accept) | task 중엔 바꾼 파일만 `cp` 가 빠르고 drift 검사가 누락을 잡음 |

## 💬 사용자 협의

- **주제**: spec 초안의 🛑 5건 (키트 디렉토리 통째 교체, serena 재생성, `.claude/rules/` 안 옮김, migration install 전, 자기 동기화 범위)
  - **합의**: `/hk-plan-accept` 로 제안대로 전부 승인
- **주제**: 초안 작성 중 재현한 uninstall `.gitignore` 잔존 줄 (31-02 에서 생김)
  - **합의**: 이 spec 범위 밖 — update 는 더 이상 uninstall 을 부르지 않음. 고칠 방향(지우면 토큰 파일 노출)이 결정 사항이라 Icebox 등록 (spec Out of Scope, Plan Accept 로 승인)

## 🧪 검증 결과

### 자동화 테스트
- **명령**: `bash tests/test-update-inplace.sh`
- **결과**: ✅ Passed (42/42)
```text
Red (Task 1, 39 단언): 12 실패 — 1-1·1-2(Stop hook 되돌림), 4-1·4-2·4-6(0.22.0 설정 손실·serena),
  5-4·5-7(install 재실행이 낡은 파일 못 지움), 6-1(serena), 7-1(installedAt 매번 바뀜),
  8-1(update 경로 settings.json 600), 8-4(install 재실행 CLAUDE.md 600), 9 install(블록 건너뜀)
  나머지 27 은 예전 update 로도 통과 — 회귀 고정용 (사용자 hook·설정 보존·state·백업 디렉토리)
Task 2 후 8 실패 → Task 3 후 7 → Task 4 후 0 (케이스 11 추가로 42 단언)
```
- **명령**: install·update·uninstall·cleanup·fixture 를 쓰는 기존 테스트 45개, 문서 테스트 8개
- **결과**: ✅ 전부 Passed
- **명령**: `bash tests/run.sh`
- **결과**: ✅ Passed — `PASS: 92  FAIL: 0  SKIP: 0` (신규 `test-update-inplace` 포함)

### 수동 검증
1. **Action**: `git archive v0.22.0` 키트로 scratch 설치.
   - 준비: 0.22.0 `sdd config` 로 uxMode text·precheck 추가, models 를 `harness.config.json` 에, serena 기록과 블록, 사용자 Stop·PreToolUse(Read) hook, 키트 Stop 명령을 `--old` 로 변경
   - 실행: 새 키트로 `update.sh --yes`
   - **Result**: 기대대로 나왔다.
     - `.claude/harness.json` = precheck·models, `.claude/harness.local.json` = uxMode·extensions
     - `installed.json` = 메타 4키, 옛 `harness.config.json`·빈 `lib/` 없음
     - serena 블록 1개, state 의 phase·spec 유지(kitVersion 없음)
     - Stop = 키트 2개 + 사용자 1개(`--old` 없음), 사용자 Read hook 유지
     - `settings.json`·`CLAUDE.md` 644, pre-commit 755
     - `CLAUDE.md` 변경 없음, 새 커맨드 `hk-wiki-lint` 추가
2. **Action**: 1 직후 update 한 번 더 → `diff -rq`
   - **Result**: 차이 0, 백업 디렉토리 0
3. **Action**: 이어서 `uninstall.sh --yes`
   - **Result**: `.harness-kit/`·커맨드 제거, 사용자 hook 2개·설정 두 파일·`CLAUDE.md` 사용자 내용 남음. **state 는 지워짐**(기본 uninstall — `--keep-state` 때만 보존, 아래 발견 사항)
4. **Action**: 이 저장소에 `./install.sh --yes .` 두 번
   - **Result**: 첫 실행은 `.harness-kit/installed.json` 만 바뀜(아래 발견 사항). 두 번째는 변경 0, `sdd doctor` 원본↔사본 일치. serena 블록 있는 fragment 그대로
5. **Action**: 기존 설치에 `install.sh --dry-run`
   - **Result**: 종료 0, 파일 변경 0, 지울 디렉토리를 `[dry-run] rm -rf …` 로 출력

## 🔍 발견 사항

- **install `--dry-run` 이 31-02 부터 항상 실패했다.**
  - 절 4b 출력 문자열 `$HK_CFG_PROJECT_REL·$HK_CFG_LOCAL_REL` 에서 UTF-8 로캘의 macOS bash 가 `·`(C2 B7)의 첫 바이트를 변수 이름 문자로 읽는다. 그래서 `HK_CFG_PROJECT_REL\xC2: unbound variable` 로 죽는다.
  - install `--dry-run` 을 돌리는 테스트가 없어 못 잡았다. `${…}` 로 고치고 케이스 11 을 추가했다.
  - 같은 모양(변수 바로 뒤 비ASCII 문자)을 install·update·uninstall·cleanup·doctor·get·sdd·lib·hooks 에서 찾았는데, 그 두 줄뿐이었다.
- **install 을 다시 실행하면 `CLAUDE.md` 가 600 이 됐다**(절 15 `mktemp` + `mv`). 31-03 의 `settings.json` 과 같은 원인이다. 예전 update 경로에서는 uninstall 이 블록을 지운 뒤 install 이 append 해서 우연히 드러나지 않았다.
- **이 저장소의 `installed.json` 커맨드 명단이 낡아 있었다.** 손으로 관리해 와서 hk-director·hk-extend·hk-refute·hk-turbo·hk-wiki-lint 가 빠져 있었다. 이 상태로 uninstall 하면 그 5개가 남았을 것이다. 자기 동기화로 실제 명단을 맞췄고, 릴리스 절차도 손 갱신 대신 `./update.sh --yes .` 로 바꿨다.
- **기본 uninstall 이 state 를 지운다.** phase-31 통합 시나리오 2 는 "uninstall 은 state 를 남김" 이라고 적었지만, 실제로는 `--keep-state` 를 줄 때만 남는다. ADR-010 은 state 를 사용자 소유로 정했다.
  - 위 `.gitignore` 잔존 줄과 같은 "uninstall 의 사용자 소유 경계" 문제라 Icebox 한 항목으로 묶었다.
  - phase ship 전에 사용자 확인이 필요하다. 시나리오 2 를 고칠지, uninstall 기본값을 바꿀지 정해야 한다.
- **`check-scope` hook 은 Proposed Changes 제목 하나에 경로가 둘이면 두 번째를 읽지 못한다**(`cleanup.sh`, `sources/migrations/0.4.0.sh` → 경고). spec 제목을 둘로 나눴다. hook 쪽은 고치지 않았다(경고 모드).
- **scratch 프로젝트에서 0.22.0 이 깐 pre-commit hook 이 fixture 커밋을 막았다**(Plan Accept 전 production 코드 차단). 비교는 디렉토리 복사본 `diff -rq` 로 했다. 키트 hook 이 설치 직후의 빈 저장소에서도 동작한다는 확인이기도 하다.

## 🚧 이월 항목

- uninstall 의 사용자 소유 경계 — `.gitignore` 잔존 줄 3개, 기본 uninstall 의 state 삭제 → `backlog/queue.md` Icebox 에 추가됨 (phase ship 전 사용자 확인 권장)
- phase ship 의 CHANGELOG: update 가 uninstall 을 부르지 않음, 기존 설치의 키트 Stop·Notification hook 이 새 값으로, 0.22.0 설정 이전이 update 에서도 동작, `--dry-run` 수정
