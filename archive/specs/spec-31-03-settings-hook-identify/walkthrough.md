# Walkthrough: spec-31-03

> 결정 과정, 사용자 협의, 검증 결과를 미래의 자신과 리뷰어에게 남깁니다.

## 📌 결정 기록

| 이슈 | 선택지 | 결정 | 이유 |
|---|---|---|---|
| 권한 관리 (phase 결정 기록 "미정" 행) | 설치 명단(`installedPermissions`) / 합집합 유지 / 은퇴 목록 | 은퇴 목록 (`sources/claude-fragments/settings.retired.json`) | 기존 설치는 전부 명단이 없어 설치 명단으로 가도 은퇴 목록이 필요하고 코드가 두 배. 합집합은 고친 규칙이 기존 설치에 가지 않음(재현). 누락은 git 이력 대조 테스트가 잡음 |
| 은퇴 권한 제거의 부작용 | 지움 / 경고만 | 지우고 출력 | 사용자가 같은 규칙을 일부러 둔 경우와 구분할 수 없다. 지운 규칙을 install 이 보여 줘 사용자가 되살릴 수 있게 함 |
| 키트 hook 식별 범위 | `.harness-kit/` 전체 경로 / hook 디렉토리 경로 + 정확 일치 | hook 디렉토리 경로(`.harness-kit/hooks/`·옛 `scripts/harness/hooks/`) + fragment·은퇴 목록 명령 정확 일치 | `bin/` 까지 넣으면 `sdd` 를 부르는 사용자 hook 이 지워진다. 대가: 사용자가 키트의 `sdd status --brief` 명령을 고치면 두 번 실행(무해) |
| uninstall 수정 여부 | phase 결정대로 31-04 까지 미수정 / 이번에 수정 | 이번에 수정 | phase 결정의 취지는 31-04 에서 지울 임시 보존 장치를 만들지 않는 것. 키트 hook 만 지우는 것은 31-04 뒤에도 남는 uninstall 의 최종 동작. phase 결정 기록에 예외로 남김 |
| 머지 결과의 이벤트·그룹 순서 | 사용자 파일 순서 유지 / fragment 이벤트 먼저 | fragment 이벤트(fragment 순) → 사용자 전용 이벤트. 각 이벤트 안은 키트 그룹 → 사용자 그룹 | 결정적이라 install 2회 결과가 바이트 동일. Claude Code 는 매칭 hook 을 함께 실행하므로 순서는 동작에 영향 없음(판단) |
| 식별·머지 코드 위치 | install·uninstall 에 각각 jq / 공통 lib | `sources/bin/lib/settings.sh` (jq def 하나) | install 이 넣은 것을 uninstall 이 같은 규칙으로 정확히 지워야 함. 테스트(9-1)도 같은 함수를 부름 |
| 파일 쓰기 | `mktemp` + `mv` / 내용만 덮어쓰기 | 내용만 덮어쓰기 (`cat tmp > file`) | `mv` 는 임시 파일의 600 을 가져온다. 추적 파일의 모드가 바뀌면 git diff 가 생김 |

## 💬 사용자 협의

- **주제**: spec 의 🛑 4개 항목 (권한 관리 방식, 은퇴 권한 제거 부작용, 식별 범위, uninstall 수정)
  - **합의**: `/hk-plan-accept` 로 제안대로 승인 (2026-12-14)

## 🧪 검증 결과

### 자동화 테스트
- **명령**: `bash tests/test-settings-kit-entries.sh`
- **결과**: ✅ Passed — 25/25 (Task 1 에서 14/25 로 Red 확인, Task 2 후 24/25, Task 3 후 25/25)
```text
▶ 1) 새 설치
▶ 2) 사용자 항목 보존 (Pattern B 포함)
▶ 3) 고친 키트 명령 → 교체
▶ 4) 옛 경로 키트 명령 → 제거
▶ 5) 은퇴 권한 제거
▶ 6) install 2회 → 바이트 동일
▶ 7) 파일 모드 보존
▶ 8) uninstall → 키트 hook 만 제거
▶ 9) 식별·은퇴 목록 대조 (현재 fragment + git 이력)
  ✅ 9-1 fragment hook 명령 24종 전부 키트로 식별
  ✅ 9-2 과거에만 있던 권한 34개 ⊆ 은퇴 목록
결과: 25/25 통과
```

- **명령**: `bash tests/run.sh` (전체)
- **결과**: ✅ Passed — PASS 91 / FAIL 0 / SKIP 0

### 수동 검증
1. **Action**: 0.6.3 키트(#96 직전 커밋)를 scratch 프로젝트에 설치 → 기존 키트(0.22.0)로 `update.sh --yes`
   - **Result**: deny 에 `Edit(~/**)`·`Write(~/**)`·`Bash(git reset --hard:*)`·`Bash(git rebase --onto:*)` 잔존 — 문제 3 재현 (Plan 전)
2. **Action**: 같은 프로젝트에 새 키트로 `update.sh --yes`
   - **Result**: 위 4개 제거, install 출력에 "키트가 더 쓰지 않는 권한을 지웠습니다" + 4줄. 파일 모드는 600 (아래 발견 사항 — update.sh 4b)
3. **Action**: 새 키트 설치 scratch 에 사용자 hook 2개(PreToolUse `Bash` 키트 그룹 안, Stop) 추가 → `update.sh --yes`
   - **Result**: 둘 다 남음, hook 명령 18개 = 키트 16 + 사용자 2 (중복 없음) — 요구사항 9
4. **Action**: 이 저장소 `.claude/settings.json` 사본에 `hk_settings_merge`
   - **Result**: 바이트 동일 (은퇴 권한 0개, 사용자 항목 없음)

## 🔍 발견 사항

- **update 경로의 파일 모드**: install·uninstall 은 이제 모드를 지키지만, update.sh 4b(사용자 hook 복원)가 아직 `mktemp` + `mv` 로 써서 update 뒤엔 600 이 된다. update.sh 는 이 spec 에서 손대지 않기로 했고 4b 는 31-04 에서 통째로 없어진다.
- **Stop·Notification 되돌림은 update 경로에만 남는다**: install 은 키트 항목을 명령으로 교체하지만, update.sh 4b 가 업데이트 전 Stop·Notification 배열(옛 키트 명령 포함)로 다시 덮는다 → 31-04.
- **키트가 뺀 권한이 기존 설치에 남는 것은 같은 유형 3건째**: phase-31 의 "update 가 사용자 영역을 덮어쓴다" 와 반대 방향(키트가 지워야 할 것을 못 지움)이지만 뿌리는 같다 — 섞인 파일에서 키트 몫을 식별하지 못함.
- **zsh 의 `$h:s` 수식어**: 이력 조회 중 `git show "$h:sources/..."` 가 zsh 에서 `:s` 치환 수식어로 해석돼 엉뚱한 출력. `"${h}:..."` 로 감쌈 (테스트는 bash 라 해당 없음).
- **키트 fragment 의 hook 명령 24종 중 23종이 키트 경로로 시작**: 예외는 `/hk-align` 안내 echo 하나뿐 — 경로 규칙 + 정확 일치로 전부 식별된다(테스트 9-1).

## 🚧 이월 항목 (Optional)

- update.sh 4b 제거(Stop·Notification 되돌림, update 경로 파일 모드) → spec-31-04 (`backlog/phase-31.md`)
- 은퇴 권한 제거로 기존 설치의 `settings.json` 이 바뀜 → phase ship 의 CHANGELOG 에 명시
