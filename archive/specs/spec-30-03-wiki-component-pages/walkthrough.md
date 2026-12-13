# Walkthrough: spec-30-03

> 결정 과정, 사용자 협의, 검증 결과를 미래의 자신과 리뷰어에게 남깁니다.

## 📌 결정 기록

| 이슈 | 선택지 | 결정 | 이유 |
|---|---|---|---|
| W-2(고아 wikilink)가 `components/` 를 검사하지 않음 (Task 2 중 발견) | 이 spec 에 task 추가 / 별도 spec-x | **이 spec 에 Task 8 추가** (요구사항 8) | 요구사항 5 "고아 wikilink 0" 이 새 페이지에 대해 아무것도 보증하지 않는 상태였다. 고치자 실제로 9건(아직 없던 `[[wiki/threads]]`)이 드러났고 Task 9 에서 0 이 됐다 |
| update.sh 가 키트의 Stop·Notification hook 변경을 되돌림 (Task 4 중 재현) | 지금 수정 / spec-30-03 후 spec-x | **spec-x 로 이월, Icebox 기록** | 문서 spec 에 update 로직 수정을 섞지 않는다. 같은 근본 원인의 `installed.json` 사용자 설정 초기화도 재현돼 함께 묶었고, 문서의 옛 hook 경로 2곳도 같은 spec-x 에 포함 |
| 검증 키의 대조 대상 | spec 대로 `sources/bin/sdd`·`sources/commands/` / 설치본 `.harness-kit/bin/sdd`·`.claude/commands/` | **설치본** (spec 문구와 다름) | doctor 는 대상 프로젝트에서도 돈다. 대상 프로젝트에는 `sources/` 가 없어 원본 기준이면 늘 "검증 불가" 가 된다. 키트 저장소에서는 원본↔사본 drift 검사(phase-28)가 두 쪽의 일치를 따로 보증한다 |
| `hooks-classification` 의 '모드별' hook | 차단 행에서 제외 / 포함 | **포함** (선언 기본값이 `block` 이거나 `$` 로 시작하는 변수) | 분류표가 askquestion·irreversible 을 "차단 (auto)" 로 차단 행에 두고 있다. 모드별을 빼면 실제 표와 계속 어긋난다 |
| `sdd-subcommands` 표 행 서식 | 한 행에 여러 이름(`help / version`) 허용 / 행당 한 이름 | **행당 한 이름** | 표 쪽 파싱이 "첫 단어" 규칙이라 두 번째 이름이 빠졌다. 규칙을 복잡하게 하는 대신 표를 나눴다 |
| ADR `supersedes`/`superseded_by` 도입 (30-01 에서 이월) | 지금 도입 / 미결 유지 | **미결 유지 + 재검토 트리거 기록** | ADR 9개 모두 `accepted`, ADR 이 다른 ADR 을 뒤집은 사례 0. 번복은 threads.md 와 변경 이력으로 충분. 트리거: 첫 ADR 간 번복 |
| threads.md 범위 | 필수 11개만 / 증거 있는 추가 스레드 포함 | **16개** (필수 11 + 이번 작업에서 증거가 나온 5) | 추가분(update 사용자 영역 덮어쓰기, 검사기 측정 불일치, 규약 전파 누락, hook 우회 경로, sdd 마커 버그)은 모두 컴포넌트 페이지에 근거가 있다. 추측 스레드는 넣지 않았다 |

<!-- ADR 승격 후보 없음: 위 결정은 이 spec 범위 안에서 닫히거나 threads.md 로 추적된다 -->

## 💬 사용자 협의

- **주제**: Plan Accept
  - **합의**: `/hk-plan-accept` 로 spec.md 승인, Strict Loop 진행.
- **주제**: W-2 검사 범위 공백 (2026-12-13)
  - **합의**: "이 spec 에 task 추가" — Task 8 신설, 기존 Task 8·9 → 9·10.
- **주제**: update.sh 의 Stop·Notification 되돌림 버그 (2026-12-13)
  - **합의**: "30-03 후 spec-x fix" — `backlog/queue.md` Icebox 에 재현 절차·묶음 범위와 함께 기록.
- **검토 요청 (PR 에서)**: spec.md §사용자 검토 필요의 두 항목 — ① 컴포넌트 경계 5개, ② threads.md 의 `해소`/`수용`/`미결` 판정. 특히 `수용` 5건(경량화 반복, 셸 정책, 크로스 에이전트 No-Go, 규약 전파, hook 우회)은 제 해석이며 "판단" 표시를 붙였다.

## 🧪 검증 결과

### 자동화 테스트
- **명령**: `bash tests/run.sh` (`sdd run-test` 로 기록)
- **결과**: ✅ Passed
```text
=== 결과 ===
  PASS: 89  FAIL: 0  SKIP: 0
```
- 이 spec 에서 추가·변경한 케이스:
  - `test-wiki-verify.sh` Case 12 (`sdd-subcommands`: 일치 침묵 / 코드에만 `extend` / 표에만 `ghost` / bin 없음 → 검증 불가)
  - Case 13 (`commands-list`: 일치 / `/hk-new` 추가 / `/hk-ghost` / 디렉토리 없음)
  - Case 14 (`hooks-classification`: 일치 / 새 block hook / 차단 행의 warn hook / 차단 행 없음)
  - `test-wiki-schema-v2.sh` Case 11 (컴포넌트 5개 존재·`covers`·index 링크, threads.md 형식·상태 어휘·스레드 ≥11·필수 키워드 11개, direction·index 의 threads 링크)
  - `test-doctor-wikilink-adr.sh` case 8 (`components/` 하위: 해소되는 링크는 침묵, `ghost` 는 1건 감지)
- `sdd doctor` (본 저장소): `✅ [[wikilinks]] 고아 링크 없음` · `✅ wiki 사실 검증 OK` · `✅ 원본↔사본 일치`

### 수동 검증
1. **Action**: 새 키 3개를 실제 페이지에서 임시로 어긋나게 함 — sdd-cli 표에서 `queue` 행 삭제, governance-commands 표에서 `/hk-doctor` 행 삭제, hooks 분류표 차단 행에서 `check-secrets` 제거 → `sdd doctor` → 사본에서 원복
   - **Result**: 3건 모두 정확히 보고. 원복 후 `wiki 사실 검증 OK`, `git status` 변경 없음.
   ```text
   ⚠️  wiki 사실 불일치 3건: docs/wiki/components/governance-commands.md: 표에 없는 커맨드: /hk-doctor
    docs/wiki/components/hooks.md: 차단 행에 없는 block hook: check-secrets
    docs/wiki/components/sdd-cli.md: 표에 없는 서브커맨드: queue — 코드가 사실의 출처, wiki 페이지를 정정
   ```
2. **Action**: 완성 페이지(direction, components 6, threads)에 `/hk-wiki-lint` 절차 수행
   - **Result**: 사실 검증 불일치 0건. 의미 점검 지적 6건 → 3건 수정, 3건은 이미 threads 미결로 등록된 장기 보류.
     - 모순 1: install-update §반복·미결 1 "부분 해소" ↔ threads.md 같은 스레드 "미결" → 미결로 맞춤 (`4b5c259`)
     - 대체됐는데 현재형 1: docs-wiki §반복·미결 2 "처리 중" (Task 8 로 이미 수정됨) → 해소, 검사기 표의 W-2 범위도 갱신 (`9e24b4a`)
     - 장기 보류 3 (날짜 확인, 3개월+): hook 승격 0건 (원칙 도입 2026-04-09 이후), Linux CI (phase-03, 2026-04-16 이전 계획), 거버넌스 Rule Prune 미실행 (hard 8,000w 2026-06-01 이후) → 조치는 사용자 결정 사항이라 수정 없음, threads.md 미결 스레드로 추적
     - 출처 없는 주장 1: sdd-cli "sdd 가 늘어나는 이유 중 하나" 해석에 "판단" 표시 누락 → 추가 (`9e24b4a`)
     - verify 마커 누락 0: 기계 검증 가능한 표 4개(hooks 2, sdd-cli, governance-commands)에 모두 마커. docs-wiki 의 doctor 검사기 표는 검증기 후보 (추정)
3. **Action**: 신규 세션 가정 질의 3개를 wiki 만으로 답하기
   - **Result**:
     - "sdd 서브커맨드 중 상태를 바꾸는 것은?" → sdd-cli.md 서브커맨드 표 "쓰는 것" 열로 답 가능 (`sdd-subcommands` 키로 보호).
     - "원본 수정 후 사본은 어떻게 반영?" → **처음엔 답 불완전.** install-update.md 에 drift *검사*만 있고 *반영 방법*이 없었다. `cp`(키트 작업 중) / `update.sh`(릴리스 후·대상 프로젝트)와 사본 낙후 시 위험(테스트는 `sources/` 를 실행해 통과, 세션은 옛 사본으로 동작 — 26개 테스트 파일이 `sources/bin/sdd` 직접 실행)을 보강 (`9e24b4a`).
     - "지금 미결인 것은?" → threads.md §미결 7개로 답 가능.

## 🔍 발견 사항

- **update.sh 가 사용자·키트 영역을 덮어쓴다 (2건 재현)**: ① 절 1a 가 PreToolUse·SessionStart 만 키트 키로 봐서 옛 Stop·Notification 배열이 새 키트 것을 이긴다. ② `installed.json` 의 uxMode·precheck 등 사용자 설정이 초기화된다. phase-15 와 같은 유형의 재발 → threads.md 미결, Icebox.
- **W-2 가 `components/` 를 보지 않았다** → Task 8 로 해소.
- **W-3 "90일+ 미참조" 는 실제로 마지막 커밋 시각을 잰다** → `docs/decisions/`·`docs/rca/` 의 `.md` 11개 전부 경고(잡음). docs-wiki.md·threads.md 미결 (queue 미등록).
- **constitution §13 "8,000w 초과 시 doctor 경고" ↔ doctor 실제 임계 7,000w** → governance-commands.md 부채.
- **문서의 옛 hook 경로** (`sources/CLAUDE.md:18`, `docs/project-guide.md:22`) → update 버그 spec-x 에 묶음.
- **`status --json` 의 kitVersion 이 0.15.0 으로 낡음** (설치본 0.22.0), 빈 `.harness-kit/lib/` → state-config.md 부채.
- **`hk-update.md` frontmatter description 없음, `sdd help` 에 `decision`·`plan reset` 누락** → governance-commands.md·sdd-cli.md 부채.
- **phase-15 가 P2 로 미룬 uninstall+install → in-place 리팩토링이 어디에도 등록돼 있지 않았다** → Icebox 등록.
- **TDD green 커밋마다 test-trust hook 경고**: 테스트를 red 커밋에 먼저 넣는 흐름이라 green 커밋엔 "동반 테스트 없음" 이 뜬다 (경고 전용, 이미 알려진 충돌).

## 🚧 이월 항목

- update.sh Stop·Notification 되돌림 + `installed.json` 사용자 설정 초기화 + 문서 옛 hook 경로 → `backlog/queue.md` Icebox (spec-x 예정)
- uninstall+install in-place 리팩토링 (spec-15-01 P2) → `backlog/queue.md` Icebox
- W-3 측정 대상 정정, docs-wiki 검사기 표의 verify 키 → threads.md·docs-wiki.md 에 기록 (queue 미등록, phase-30 회고에서 판단)
- ADR supersedes → threads.md 미결 (트리거: 첫 ADR 간 번복)
