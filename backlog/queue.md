# Backlog Queue

> 본 문서는 *대시보드* 입니다. "지금 무엇을 하고 있고, 다음에 무엇을 해야 하는가"를 한눈에 보기 위함.
>
> **자동 갱신 마커**: `active`, `specx`, `done` — 마커 (`<!-- sdd:... -->`) 사이는 sdd 가 관리하므로 그대로 두세요.
> **사람 편집 섹션**: `🧊 Icebox`, `📋 대기 Phase` — 자유 메모.

## 📦 진행 중 Phase

<!-- sdd:active:start -->
(active phase 없음. `bin/sdd phase new <slug>` 로 시작)
<!-- sdd:active:end -->

## 📥 spec-x 대기

<!-- sdd:specx:start -->
<!-- sdd:specx:end -->

## 🧊 Icebox

> 아이디어·보류 항목 보관소. 실행 불가. 관련 항목이 쌓이면 Phase로, 단발이면 spec-x로 승격.

- ~~`check-diff-size` 가 `git add … && git commit` 을 한 명령으로 쓰면 경고하지 못함~~ → ✓ **해소** (2026-12-17 spec-x-check-accuracy — git pre-commit 으로 옮김). 원인·장치는 RCA-006
- ~~`sdd phase done` 이 phase 파일의 상태 칸을 바꾸지 않음~~ → ✓ **해소** (2026-12-17 spec-x-check-accuracy — 명령이 쓰고, 지난 파일 19개 정정)
- ~~precheck 명령이 2개 이상이면 `task.md` 체크리스트가 갱신되지 않음~~ → ✓ **해소** (2026-12-17 FF). 원인·장치는 RCA-007
- ~~`sdd specx done` 이 이름이 겹치는 다른 spec-x 도 대기 목록에서 지움~~ → ✓ **해소** (2026-12-17 FF, `tests/test-specx-queue.sh`)
- ~~새로 설치한 프로젝트의 첫 작업이 spec-x 면 대기 목록에 오르지 않고 `specx done` 이 실패함~~ → ✓ **해소** (2026-12-17 FF, `tests/test-specx-queue.sh`)
- ~~새로 복제한 저장소에서 `sdd status` 가 멀쩡한 ADR 을 stale 로 알리고 테스트 4개가 실패함~~ → ✓ **해소** (2026-12-17 FF). 원인·장치는 RCA-008
- **`sdd archive` 가 옮긴 문서를 적은 ADR 이 stale 로 나옴** (2026-12-17 RCA-008 작업 중 확인) — `specs/` 의 문서를 `archive/` 로 옮긴 것은 키트 자신인데 ADR 을 고치라고 알린다. ADR 이 많은 프로젝트 하나에서 남은 55곳 중 9곳. `archive/<경로>` 가 있으면 조용히 하거나, 옮길 때 ADR 의 경로를 함께 바꾸는 것 중 골라야 한다
- **닫힌 RCA 의 장치 경로가 실제로 있는지 검사** (2026-12-17 문서 점검) — ADR-011 은 `resolved` 카드에 막는 장치의 경로를 요구하지만, 경로가 비었거나 파일이 지워져도 알 수 없다. `sdd doctor` 의 docs 무결성에 경고로 넣는 작은 일
- **phase 의 spec 과 spec-x 가 state 의 `spec` 칸 하나를 함께 씀** (2026-05-17 spec-x-sdd-state-guard 의 이월, 2026-12-17 문서 점검에서 다시 등록) — 지금은 `die_if_active_spec` 이 덮어쓰기를 막는다. 두 칸으로 나누는 것이 근본 해결이라며 ADR 로 미뤘으나 등록되지 않았다. 가드로 충분했으므로, 다시 불편해지면 검토
- **다른 hook 이벤트의 안내가 Claude 에게 보이지 않음** (2026-12-16 spec-x-hook-input-delivery 에서 발견) — exit 0 의 stderr 는 모델에 보이지 않는다. ① SessionStart 의 "/hk-align 권유" ② `post-commit-verify` 의 "커밋을 되돌렸다"·연속 실패 정지 알림(turbo·auto). ②는 되돌려진 줄 모르고 작업을 이어갈 수 있어 더 중요하다. ①은 압축 직후에도 안내할지 정해야 한다
- **`docs/wiki/patterns.md` 에 "신호" 와 날짜 붙은 사례 필드** (2026-12-16 phase-32 에서 이연) — "이제 될 겁니다" 처럼 멈춰야 할 순간의 말을 패턴마다 적는 형식. phase-30 의 3층 구조(patterns.md = 출처별 로그)와 충돌하면 하지 않는다
- ~~`check-secrets` 가 한 줄에 다른 변수 대입이 있으면 시크릿을 놓침~~ → ✓ **해소** (2026-12-17 spec-x-check-accuracy — 값으로 판정). 원인·장치는 RCA-005
- **`/hk-extend` 로 설치한 serena 가 세션마다 대시보드 탭을 엶** (2026-12-16) — 세션이 끝나면 남은 탭에 "Error loading configuration" 이 떠 고장처럼 보인다. `sources/bin/lib/extend.sh` 의 등록 명령에 `--open-web-dashboard false` 를 넣고, 이미 등록한 사용자에게는 전역 설정 `web_dashboard_open_on_launch: false` 를 안내한다
- **`permissions.deny` 의 `Write(...)` 규칙을 Claude Code 가 쓰지 않음** (2026-12-16 같은 spec, Claude Code 2.1.347 시작 경고) — 파일 권한 검사는 `Edit(...)` 규칙만 본다. 같은 경로의 `Edit` 규칙이 함께 있어 보호는 유지되지만 시작할 때마다 경고가 나온다. fragment 에서 빼고 은퇴 목록에 등록
- **`test-sdd-status-cross-check` 가 600초 넘게 멈춘 건** (phase-29, 1회) — "원격 fetch 대기로 추정" 이나 fixture 에 원격이 없어 추정이 틀렸을 수 있음. 다시 나면 원인 조사 (2026-12-15 spec-32-01 도그푸딩 대상에서 제외하며 기록)
- ~~Claude Code 쪽 hook 이 명령을 받지 못해 조용히 통과함~~ → ✓ **해소** (2026-12-16 spec-x-hook-input-delivery #252, #253 — 0.23.1). 원인·장치는 RCA-002
- ~~[spec-x 예정 — spec-30-03 후] update 가 키트 Stop·Notification hook 변경을 되돌림~~ → **phase-31 로 승격** → ✓ **해소** (2026-12-15 spec-31-03·31-04 — 키트 hook 명령 식별 + update 복원 단계 제거, 설정 초기화는 31-02. `tests/test-update-inplace.sh` 케이스 1·3·4) (2026-12-13, 방향 번복: 복원 목록 보완 → 키트 소유 영역 덮어쓰기, ADR-010 proposed). 원 기록 — `update.sh` 1a 가 `PreToolUse`·`SessionStart` 만 키트 키로 보고 나머지 이벤트를 사용자 hook 으로 백업 → `.hooks + $saved` 로 새 키트 위에 덮음. fragment 도 `Stop`·`Notification` 을 쓰므로 업데이트 전 배열이 이김(2026-12-13 scratch 설치로 재현). 영향: 키트가 이 이벤트에 hook 추가·변경 시 기존 사용자에 미전달(예: 0.17.0 `post-commit-verify`). 수정 방향: 키트 이벤트 키를 fragment 에서 읽어 판정 + stateful 회귀 테스트. **같은 원인 2건째**: update 가 `installed.json` 사용자 설정(`uxMode`·`precheck`, 코드상 `directorMode`·`extensions` 도)을 초기화 — install 이 덮어쓰고 update 가 복원하지 않음(2026-12-13 재현: uxMode text→interactive, precheck 소실). `harness.config.json` `models` 사용자 값도 같은 경로(코드 확인). (함께 묶기로 했던 문서의 옛 hook 경로는 2026-12-13 문서 정리에서 먼저 해소.) 상세 → `docs/wiki/components/install-update.md` §기술 부채. (2026-12-13 사용자 결정: spec-30-03 후 spec-x)
- ~~update uninstall+install 모델의 in-place 리팩토링 (spec-15-01 P2, 기록 누락분)~~ → **phase-31 spec-31-04 으로 흡수** (2026-12-13) → ✓ **해소** (2026-12-15, update = install 재실행). 원 기록 — "OVERWRITE-then-restore 가 모든 보존 로직의 부담 원천" 이라며 별도 research 로 미뤄졌으나 어디에도 등록되지 않았던 항목. 2026-12-13 wiki 작성 중 발견해 등록

- ~~`sdd doctor` wikilink 검사기가 `[[ADR-NNN]]` 을 못 찾음~~ → ✓ **phase-28** phase-FF `wikilink-adr-prefix` 로 해소 (접두 매칭, 고아 65→30. 잔여는 archive 된 spec 참조·예시 플레이스홀더). 2026-10-20
- **turbo 모드 deprecate 검토** — auto 도입 후 turbo 와 메커니즘이 겹침(둘 다 Plan Accept 생략 + post-commit-verify). 차이는 attended/unattended 단 하나라 `auto ≈ turbo + 무인 안전망`. turbo 의 고유 니치(사람 옆 + 질문받기 + 비가역 경고)가 *별도 모드*까지 가치 있는지 재검토. ADR-009 는 "attended vs unattended 는 질적으로 다른 축"이라 남겼으나 거버넌스 단순화 방향과 충돌. deprecate 시 ADR-009 갱신 + `sdd mode` 정리 필요. (2026-06-22 0.20.0 릴리스 중 사용자 제기)
- ~~check-irreversible fail-open 일관성 (phase-25 W2)~~ → ✓ 해소 (0.21.0 phase-26: 모드 불명 시 block, `test-stop-rules.sh` W2). 2026-10-21 확인
- ~~settings permissions 미러 잔재 (phase-25 W3)~~ → ✓ 해소 (0.21.0 spec-26-01, #225). 2026-10-21 확인
- ~~hook 우회 변형 명시 테스트 (phase-25 W1 잔여)~~ → ✓ 해소 (`test-stop-rules.sh` W1-a/b/c 로 고정). 2026-10-21 확인
- **GitHub #212 칸1 — 뮤테이션 테스트** — 비용 사다리의 중간 칸. "심은 버그를 테스트가 잡나"의 *수치* 답("테스트가 올바른가"의 정량 지표). 컴퓨트 비싸고 **중요 모듈 한정**이라 phase-25(칸0 상시 + 칸2 위험비례) 에 안 넣고 보류. **phase-26(테스트 신뢰 심화) 후보** — 칸0/칸2 운영 데이터가 쌓인 뒤 ROI 판단. (출처 #212 비용 사다리, 2026-06-22 phase-25 착수 시 분리)
- **PR 을 `sdd ship` 없이 머지하면 phase.md spec 이 `Active` 로 stale 잔존** — gh pr create 로 직접 머지 시 spec 표가 Merged 로 안 바뀌고, 비활성 spec 은 `sdd ship`(active spec 대상)으로도 못 고쳐 수동 보정 필요(phase-24 24-01·24-02 에서 2회 발생, 2026-06-21). `sdd status` 가 git↔phase.md 불일치는 감지하나 *자동 보정 명령*(예: `sdd reconcile` 또는 `sdd ship <spec-id>`)이 없음. 검토 권장
- **테스트가 실제 저장소 파일을 백업·복원함** (2026-12-15 phase-31 ship 중 발견) — `test-doctor-docs-integrity.sh`·`test-status-backlog-residue.sh`·`test-sdd-marker-idempotent.sh` 가 이 저장소의 `backlog/queue.md`(마지막 것은 `.claude/state/current.json` 도)를, `test-adr-index.sh`·`test-doctor-docs-integrity.sh` 가 `docs/decisions/README.md` 를 고쳤다가 끝날 때 시작 시점 내용으로 되돌린다. 테스트가 도는 동안 고친 내용이 조용히 사라진다(queue.md 수정 1회 소실). 우회: 전체 테스트 중에는 저장소 파일을 고치지 않음. 해소: 다른 테스트처럼 임시 fixture 저장소에서 실행
- **첫 install 뒤 다시 install 하면 `.claude/settings.json` 권한 순서·서식이 한 번 바뀜** (2026-12-15 phase-31 phase-ship 시나리오 3 에서 발견, main 에도 있던 동작) — 첫 install 은 fragment 를 그대로 복사하고, 이후 install 은 병합 경로(`hk_settings_merge` 의 `unique`)를 타 정렬된다. 내용은 같고 한 번 정렬된 뒤엔 안정. 새 clone 에서 처음 install 한 팀원에게 추적 파일 diff 가 한 번 생기는 잡음. 첫 install 도 병합 경로로 쓰면 해소(작음, FF 후보)
- kit 새 버전 알림이 `sdd status` drift 섹션 한 줄에 그쳐 사용자 도달이 약함 — SessionStart 시 자동 노출 또는 알림 시각 강화 필요
- ~~ADR frontmatter `type:` 값 유효성 미검증 (phase-27 W3)~~ → ✓ **phase-29** `_check_adr_type_closure`
- ~~`_adr_field` frontmatter 경계 미인식 (phase-27 W4)~~ → ✓ **phase-29** awk 블록 한정 + 인라인 주석 제거
- ~~stale-ADR 오탐 제외 패턴 `^@` 과광범위 (phase-27 W5)~~ → ✓ **phase-29** `^@[^/]+/[^/]+$` 로 한정
- ~~ADR 템플릿 footgun~~ → ✓ **phase-29** 허용값 힌트를 frontmatter 밖 주석으로 이동
- ~~**`sdd phase done` (및 state_set 호출부 전반) state 파일 부재 시 exit 1**~~ → **phase-31 spec-31-02 로 흡수** (2026-12-14) — state 를 사용자 소유로 바꾸며 `state_set` 이 파일 부재 시 기본 state 를 만든다. 원 기록 — `.claude/state/current.json` 없으면 queue 갱신만 되고 state 리셋에서 죽는 부분 실패. graceful 처리(파일 없으면 자동 생성 또는 skip) 필요. 2026-06-01 도그푸딩 중 발견
- ~~**릴리스 절차에 self `update.sh` re-sync 단계 검토**~~ → ✓ **phase-31 spec-31-04 로 해소** (2026-12-15) — update 가 제자리 install 재실행이 되어 이 저장소에 실행해도 추적 파일 변경이 없다(두 번째 실행부터 변경 0 확인). `docs/release-strategy.md` 절차 2 의 `installed.json` 수동 갱신을 `./update.sh --yes .` 로 바꿈. 원 기록 — version 만 올리고 자기 자신에 install 재실행을 안 하면 도그푸딩 설치본이 `sources/` 원본보다 drift (0.15.x 에서 실제 발생). spec-28-02 로 drift 감지는 먼저 해소
- ~~**uninstall 이 사용자 소유가 된 파일을 어떻게 다룰지**~~ → ✓ **phase-31 phase-FF 로 해소** (2026-12-15, phase-ship 때 사용자 결정) — ① `.gitignore` 의 남는 파일을 지키는 줄은 의도적으로 남김(지운 것의 줄만 삭제) ② uninstall 기본이 state 보존(`--purge-state` 로 삭제). 원 기록 — 31-02 가 넣은 줄 때문에 블록 인식이 끊겨 줄 3개가 남았고, 기본 uninstall 이 state 를 지워 ADR-010·phase-31 시나리오 2 와 달랐다
- **GitHub #167/#168** — stale ADR 오탐(npm/IAM) + docs integrity 도구군(ADR index 생성·integrity check·archive 잔여 감지). 둘 다 `sdd doctor`/stale 검사 영역 — 묶어서 doctor 강화 phase 로 승격 권장
- (phase-16 W9) ADR 승격 가이드 ROI metric — *측정 누적 (3 개월+) 선행 필요*. phase-17 종료 후 spec 의 ADR 승격 ratio 데이터 보고 결정
- ~~`tests/test-uninstall-cmd-list.sh` Scenario 1 pre-existing FAIL~~ → ✓ 해소 확인 (2026-10-20 전체 테스트 PASS 84 / FAIL 0)
- 거버넌스 문서 단어 수 한계 초과 — `sdd doctor` 7000w soft-warn 인데 현재 7786w (constitution+agent.md). 하드 한도 8000 은 미만이나 여유 적음. rule-prune(§13) 또는 상세의 ADR 이관 검토 (spec-23-01 에서 +106w 누적)
- **root CLAUDE.md 슬림화** — 릴리스 전략 등 저빈도 내용을 `docs/release-strategy.md` 로 분리, root 는 포인터만. 항상-온 컨텍스트 토큰 절감 (Claude Code harness 기사 인사이트 #1) → phase-19 spec-19-03 에서 처리
- **권한 프롬프트 줄이기 (settings)** — governed 모드에서 git/gh/jq 등 명령마다 권한 다이얼로그가 떠 불편. `/fewer-permission-prompts` 로 자주 쓰는 read-only/git 명령을 `.claude/settings.json` 허용목록에 추가. (2026-06-14 사용자 요청, 차후 진행)
- ~~기존 테스트 5건 pre-existing FAIL~~ → ✓ 해소 확인 (2026-10-20 전체 테스트 PASS 84 / FAIL 0)
- **분기별 governance prune protocol** — 거버넌스 ratchet 누적 방지. `/hk-governance-refresh` 또는 sdd 진단에 "rule age > 6mo" 경고. 모델 진화에 맞춰 stale rule 제거 메커니즘 부재 (기사 인사이트 #2) → phase-19 spec-19-03 에서 처리
- **하위 디렉토리 CLAUDE.md** — `sources/CLAUDE.md` (키트 원본 시점) / `specs/CLAUDE.md` (작업 로그 시점) 분리로 두 시점 혼동 방지 (기사 인사이트 #3)
- **LSP/MCP 활용 가이드** — agent.md §6.5 (Static Analysis First) 확장. 적용 대상 프로젝트가 LSP 지원 언어일 때 grep 대신 심볼 기반 정의/참조 추적 권장 (기사 인사이트 #4)
- **queue.md 파생 파일 전환** — 다중 사용자/디바이스 환경에서 queue.md merge conflict 를 줄이기 위해 active/done 등을 파생 파일로 분리하는 리팩터링 아이디어 (2026-05-28 드래프트 미착수, 통합 테스트 필요)
- **lefthook 네이티브 hook 통합** — install 시 `.git/hooks/pre-commit` append 대신 `lefthook.yml` 에 harness 검사를 등록하는 방식. lefthook install 이 디스패처를 재생성하면 append 블록이 덮이는 fragility 해소 (issue #161 제안 #2). bash YAML 편집 비용·사용자 파일 침습으로 보류 — lefthook 타깃 수요 누적 시 승격
- ~~모델 오케스트레이션 3-tier + 디렉터 모드~~ → **phase-20** (director-mode) 승격 — 설계 문서 `backlog/phase-20.md` + [[ADR-006]] 초안. 2026-06-03
- ~~`sdd ship` base-mode 갭~~ → **won't fix** (2026-10-19 결정, phase-28). `sdd ship` = PR 생성 시점에 Merged 표시로 확정. PR 반려는 드물고, 정확성을 위한 post-merge 보정 커밋이 오히려 toil. 연관 `_status_diagnose` 오탐은 phase-28 phase-FF `diagnose-msg-fix` 에서 교정 (PR 머지 표식 `(#N)` 만 머지로 간주)

**[phase-17 으로 promote 된 항목 — 처리 진행 중]**:
- ~~접근성 개선~~ → phase-17 **spec-17-02** (accessibility-install-and-entry)
- ~~sdd marker 버그 (W5/W10)~~ → ✓ **spec-17-01** 머지로 종식 (RCA-001 은 다른 원인 — 2026-12-16 phase-32 FF 로 따로 해소)
- ~~installed.json 캐시 (C3)~~ / ~~phase integration test (W2)~~ / ~~doctor 새 경로 (W6)~~ → phase-17 **spec-17-03** (internal-reliability-infra)
- ~~§6.4 표현 (W1)~~ / ~~stale ADR 회귀 마커 (W3)~~ / ~~ADR 가이드 (W4)~~ / ~~CHANGELOG 정책 (W7)~~ → phase-17 **spec-17-04** (governance-test-coherence)
- ~~sdd phase done title 버그~~ → ✓ **spec-17-01** 머지로 종식 (normalize)

## 📋 대기 Phase

> 다음에 진행할 phase 를 자유롭게 메모합니다 (사람이 직접 편집).
> 자동 갱신되지 않습니다 — Icebox 와 동일한 정책.

- **(후보, 번호 미정) 하네스 효과 측정 — 경량 prove** — 키트 적용 전/후로 같은 과제를 실행해 결과가 나아지는지 비교하는 장치를 만들지 정하는 리서치(2026-12-16 phase-32 에서 이연). 먼저 답할 것: "전" 의 정의, 판정 방법(명령 exit code 만으로 충분한가), bash 3.2 + `claude -p` 로 되는가, 여러 spec 에 걸쳐 쌓이는 효과를 단발 시나리오가 잴 수 있는가, 비용 상한. 입력 → phase-32 문서의 spec-32-02 절
- **(후보, 번호 미정) Claude Code plugin 배포 전환** — spec-31-01 판정 조건부 Go(2026-12-14). 키트 코드를 프로젝트 밖(plugin)으로 옮겨 머신 안 버전 분열·update 복사·자기 저장소 `cp` 를 원리적으로 없앰. 조건(입력): ① 권한은 `settings.json` 에 남음 ② git pre-commit 안정 경로 ③ 커맨드 `/<plugin>:<name>` ④ 거버넌스 본문의 `.harness-kit/` 경로 ⑤ 전환 비용(구조 재배치·기존 설치 이전·테스트 재작성·압축 뒤 재주입 실측). **착수 계기**: 여러 머신·팀 사용이 생기거나 phase-31 뒤에도 update 통증이 재발할 때. 근거 → `archive/specs/spec-31-01-delivery-model-research/spec.md` § 결과. (2026-12-14 사용자 결정: 복사 유지 + plugin 후속)

## ✅ 완료

<!-- sdd:done:start -->
| Phase | 제목 | SPECs |
|-------|------|-------|
| [phase-01](phase-01.md) | 설치/운영 마찰 해소 | 2 (Merged) |
| [phase-02](phase-02.md) | 토큰 최적화 & 거버넌스 경량화 | 3 (Merged) |
| [phase-03](phase-03.md) | macOS 네이티브 설치 모드 | 1 (Merged) |
| [phase-04](phase-04.md) | 옵셔널 Sub-agent 리뷰 시스템 | 2 (Merged) |
| [phase-05](phase-05.md) | spec-kit 패턴 도입 & 크로스 에이전트 | 1 (Merged) |
| [phase-06](phase-06.md) | SDD UX 개선 및 커맨드 정리 | 2 (Merged) |
| [phase-07](phase-07.md) | SDD 프로세스 일관성 및 품질 강화 | 4 (Merged) |
- **phase-08** — 작업 관리 모델 재정립 — completed 2026-04-12
- **phase-09** — 설치 충돌 방어 — completed 2026-04-17
- **phase-10** — sdd 상태 진단 신뢰성 강화 — completed 2026-04-16
- **phase-11** — 식별자 체계 개선 및 디렉토리 아카이브 — completed 2026-04-17
- [x] spec-x-sdd-ux-fixes (완료)
- **phase-12** — 프로젝트 확장성 강화 — completed 2026-04-22
- **phase-13** — 개발자 경험(DX) 향상 — 자동화 & 온보딩 — completed 2026-04-25
- **phase-14** — 정합성 / 멱등성 버그 일괄 수정 — completed 2026-04-25
- [x] spec-x-phase-14-finalize (완료)
- [x] spec-x-update-preserve-state (완료)
- [x] spec-x-install-phase-ship-template (완료)
- [x] spec-x-sdd-phase-activate (완료)
- **phase-15** — upgrade-safety — 기존 사용자 update 경로 안전성 — completed 2026-04-30
- [x] spec-x-phase-15-finalize (완료)
- [x] spec-x-hk-align-drift-detect (완료)
- [x] spec-x-fix-archive-test-expectation (완료)
- [x] spec-x-install-fragment-fixes (완료)
- [x] spec-x-hook-bypass-fix (완료)
- [x] spec-x-output-ux (완료)
- [x] spec-x-confirm-ux (완료)
- [x] spec-x-precommit-chmod-fix (완료)
- [x] spec-x-kit-update-check (완료)
- [x] spec-x-doctor-hooks-path-fix (완료)
- [x] spec-x-archive-include-specx (완료)
- [x] spec-x-archive-clean-commit (완료)
- [x] spec-x-hook-allow-ff-when-no-spec (완료)
- [x] spec-x-phase-lifecycle-coherence (완료)
- [x] spec-x-governance-distribute-workflow-patterns (완료)
- [x] spec-x-hk-update-remote (완료)
- [x] spec-x-kit-update-hook (완료)
- [x] spec-x-readme-refresh (완료)
- [x] spec-x-phase-16-define (완료)
- **phase-16** — Reliability Layer 강화 — completed 2026-05-16
- [x] spec-x-phase-17-define (완료)
- **phase-17** — 운영 성숙도 (Operational Maturity) — completed 2026-05-17
- [x] spec-x-planning-economy (완료)
- [x] spec-x-sdd-state-guard (완료)
- [x] spec-x-ask-mode-toggle (완료)
- [x] spec-x-sdd-search (완료)
- [x] spec-x-claude-md-slim (완료)
- [x] spec-x-claude-md-nested (완료)
- [x] spec-x-kit-update-notify (완료)
- **phase-18** — Precheck Gate — 설정 기반 PR 사전 검증 자동화 — completed 2026-05-21
- [x] spec-x-check-secrets-dual-mode (완료)
- [x] spec-x-harness-footguns (완료)
- [x] spec-x-doctor-hookspath-lefthook (완료)
- **phase-19** — 문서 지식 그래프 (Doc Knowledge Graph) — completed 2026-06-01
- **phase-20** — 디렉터 모드 (Director Mode) — context-preserving orchestration — completed 2026-06-04
- **phase-21** — Ceremony 경량화 — Turbo 모드 + 문서 구조 개선 — completed 2026-06-13
- **phase-22** — extend — 외부 도구 opt-in 통합 — completed 2026-06-14
- [x] spec-x-align-mode-salience (완료)
- [x] spec-x-sdd-bugfix (완료)
- [x] spec-x-drift-stale-adr-glob (완료)
- **phase-23** — extension-first — completed 2026-06-14
- [x] spec-x-fix-failing-tests (완료)
- **phase-24** — auto-mode — completed 2026-06-22
- **phase-25** — auto-reliability (auto 신뢰성) — completed 2026-06-22
- [x] spec-x-doctor-template-sync (완료)
- [x] spec-x-auto-mode-ux (완료)
- **phase-26** — auto-safety-residue (auto 안전망 잔여) — completed 2026-06-30
- **phase-27** — docs-integrity — completed 2026-07-05
- **phase-28** — docs-freshness — completed 2026-10-20
- **phase-29** — doctor-accuracy — completed 2026-10-22
- **phase-30** — wiki-as-knowledge — completed 2026-12-13
- **phase-31** — update = 키트 소유 영역 덮어쓰기 (복원 없는 update) — completed 2026-12-15
- [x] spec-x-hook-input-delivery (완료)
- **phase-32** — 외부 하네스 벤치마킹 도입 — completed 2026-12-16
- [x] spec-x-check-accuracy (완료)
- [x] spec-x-notify-opt-in (완료)
<!-- sdd:done:end -->

---

## 📖 사용 방법

| 명령 | 동작 |
|---|---|
| `sdd phase new <slug>` | 새 Phase 생성 → 진행 중으로 등록 |
| `sdd phase new <slug> --base` | Phase base branch 모드로 생성 (opt-in) |
| `sdd spec new <slug>` | 진행 중 Phase에 다음 spec 등록 |
| `sdd plan accept` | spec Plan Accept → 실행 모드 진입 |
| `sdd ship` | spec 완료 처리 → Merged 갱신 + state 초기화 + NEXT 안내 |
| `sdd phase done <N>` | Phase 완료 → 완료 섹션으로 이동 |

자세한 사용법: `agent/constitution.md` §3 Work Type Model, `agent/agent.md`
