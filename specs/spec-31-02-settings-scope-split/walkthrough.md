# Walkthrough: spec-31-02

> 결정 과정, 사용자 협의, 검증 결과를 미래의 자신과 리뷰어에게 남깁니다.

## 📌 결정 기록

| 이슈 | 선택지 | 결정 | 이유 |
|---|---|---|---|
| 키 분류 | spec-31-01 Q3 그대로 / 재분류 | 그대로 — 프로젝트: backlogDir·specsDir·gitignore·precheck·models, 개인·기기: uxMode·directorMode·extensions | `models` 는 팀 관례, `directorMode` 는 작업 방식·비용 선택이라 개인 (Plan Accept 로 승인) |
| 기본값만 있을 때 파일 | 항상 `.claude/harness.json` 생성 / 기본값과 다른 값이 있을 때만 | 다를 때만 | 대상 저장소에 `{}` 빈 파일을 남기지 않는다. 기본값은 `hk_cfg_default` 한 곳 |
| 기본값으로 되돌릴 때 | 값 그대로 기록 / 키 삭제 | 키 삭제, 빈 파일은 파일 삭제 | "파일엔 기본값과 다른 값만" 을 쓰기 경로에서도 유지 — 나중에 기본값이 바뀌면 따라감 |
| install 인자 ≠ 기존 프로젝트 파일 | 인자가 덮음 / 파일을 따르고 경고 | 파일을 따르고 경고 | 키트는 사용자 소유 파일을 쓰지 않는다. prefix 를 바꾸려면 파일을 고친다(디렉토리 이동은 원래 수동) |
| 이전 시점 | 절 5 전 (spec) / 확인 뒤·절 5 전 | 확인 뒤·절 5 전 (절 4b) | spec 대로 prefix·gitignore 결정 전이되, 사용자가 설치를 취소하면 아무것도 바뀌지 않게 확인 질문 뒤로 둠 |
| `hk_cfg_set` 시그니처 | `<file> <key> <json> <default-json>` (spec) / 기본값을 함수 안에서 조회 | `hk_cfg_set <file> <key> <json>` + `hk_cfg_default <key>` | 호출부마다 기본값을 넘기면 기본값이 흩어진다. 키 → 기본값 표를 한 곳에 둠 |
| 프롬프트의 설정 읽기 | 경로만 교체 / sdd 경유 | sdd 경유 (`sdd config ux-mode effective`, `sdd config precheck list --raw`) | 프롬프트는 테스트로 지키기 어려워 파일 경로를 빼 둠. bash(hook)는 sdd 호출 비용 대신 jq 한 줄로 파일 직접 |
| install 의 기본 state | `state.sh` 를 source / heredoc 유지 | heredoc 유지 + 같은 모양 주석 | `state.sh` 는 `SDD_STATE`·`die`(common.sh) 에 의존해 install 에서 부작용 없이 source 하기 어렵다. 판단: 두 곳 중복은 주석으로 묶어 둠 |
| 루트 탐지 표지 | 옛 config 포함 / 제거 | `installed.json`·state 만 | 옛 config 는 이전 뒤 사라지고, 새 설정 파일은 없을 수 있어 표지가 될 수 없다 |

## 💬 사용자 협의

- **주제**: update·uninstall 을 이 spec 에서 손댈지 (spec 작성 중, 2026-12-14)
  - **합의**: 손대지 않는다 — update 경로는 spec-31-04 에서 install 재실행으로 바뀐다. 그 사이 0.22.0 → 새 키트 update 는 개인 설정을 잃지만 base 브랜치라 배포되지 않는다 (요구사항 7)
- **주제**: Plan Accept (2026-12-14)
  - **합의**: 사용자가 "1" 로 승인. 🛑 4개 항목은 spec 의 제안대로 진행

## 🧪 검증 결과

### 자동화 테스트
- **명령**: `bash tests/test-settings-scope.sh`
- **결과**: ✅ Passed (40/40 — Task 1 에서 실패 확인, Task 2 후 34/40, Task 3 후 40/40)
```text
▶ 1) 새 설치 --yes
▶ 2) 새 설치 --prefix hk- --no-gitignore
▶ 3) sdd config 쓰기 위치
▶ 4) precheck list --raw
▶ 5) 0.22.0 형태 설치 → install 재실행
▶ 6) 이전 멱등 + 기본값은 옮기지 않음
▶ 7) 대상 파일에 이미 있는 키는 덮지 않음
▶ 8) install 인자 ≠ 기존 project 파일
▶ 9) state 파일 없이 sdd 가 state 에 쓰기

결과: 40/40 통과
```

- **명령**: `bash tests/run.sh` (전체)
- **결과**: ✅ Passed — ship 전 최종 PASS 90 / FAIL 0 / SKIP 0. (Task 3 시점 89/90 — test-wiki-verify 1건, 원인은 아래 발견 사항, wiki 수정 후 PASS)

### 수동 검증
1. **Action**: 이 저장소에서 `hk_cfg_migrate` 1회 실행 (self-host, 사본은 `cp`)
   - **Result**: `.harness-kit/harness.config.json` 삭제, `installed.json` 은 메타 4키만, `.claude/harness.local.json` 에 serena extension, models 는 기본값과 같아 `.claude/harness.json` 은 생기지 않음(spec 의 판단과 일치). state 에서 kitVersion·installedAt 제거
2. **Action**: 이전 후 `sdd config ux-mode`, `sdd config models`, `sdd status`, `sdd doctor`
   - **Result**: interactive / opus·sonnet·haiku / 정상 / 원본↔사본 일치, 새 경고 없음 (기존 WARN 2건: stale 문서, governance 단어 수)
3. **Action**: scratch 설치에서 `sdd config ux-mode text`
   - **Result**: `.claude/harness.local.json` 에 `{"uxMode":"text"}`. 기본값 복귀 시 키·파일 삭제는 수동이 아니라 test-settings-scope 3-6~3-8 이 확인

## 🔍 발견 사항

- **mktemp 권한**: 임시 파일 + mv 로 쓰면 설정 파일이 600 이 된다. `_hk_cfg_apply`·`_hk_cfg_move` 에서 mv 전에 `chmod 644`.
- **bash 3.2 `local a=x b=$a`**: 같은 `local` 문 안의 앞 변수는 아직 설정되지 않아 `set -u` 에서 unbound. 테스트 헬퍼를 두 줄로 나눔.
- **지운 파일을 가리키는 문서가 테스트를 깨뜨림**: ADR-010 의 옛 설정 경로 코드 표기가 stale ADR 검사에 걸려 test-phase17-integration(→ phase16 하위 검사)이, wiki state-config 의 표가 test-wiki-verify 가 실패. 없는 경로는 산문 표기로 바꾸고 표를 현재판으로 갱신. 판단: 파일을 지우는 spec 은 `grep -rn '<경로>' docs` 를 같은 커밋에서 해야 한다.
- **update.sh 는 옛 위치에서만 prefix·gitignore 를 읽는다**: 이전된 설치에선 넘기는 인자가 없고 install 이 프로젝트 설정을 읽어 결과는 맞다. 0.22.0 설치를 이 키트로 `update.sh` 하면 uninstall 이 `installed.json` 을 먼저 지워 개인 설정을 잃는 틈은 요구사항 7 대로 남김 → spec-31-04.
- **governance 단어 수**: agent.md 의 uxMode 안내를 sdd 경유로 바꾸며 7902w → 7894w (hard 8000w).

## 🚧 이월 항목 (Optional)

- update 경로의 설정 보존 검증(phase 성공 기준 5), update.sh 의 옛 위치 읽기 제거 → spec-31-04 (`backlog/phase-31.md`)
- `installed.json` 의 설정 키를 직접 읽던 외부 스크립트 안내 → phase ship 의 CHANGELOG
