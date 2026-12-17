# RCA — 되풀이된 버그 카드

> 여기 있는 문서는 분석 보고서가 아니라 **카드**입니다. 같은 실수를 막는 장치가 저장소에 들어갈 때까지 열려 있습니다.
> 규칙은 [`agent.md` §10](../../sources/governance/agent.md), 이렇게 정한 이유는 [ADR-011](../decisions/ADR-011-rca-closes-with-guard.md) 에 있습니다.

## 한눈에 보기

```mermaid
flowchart TD
    A["버그 발견"] --> D["과거 기록 검색<br/>처음 / N번째"]
    D --> B{"원인을 아는가?"}
    B -->|모름| C["/hk-rca: 재현 → 위치 → 가설<br/>고치기 전에 멈추고 물음"]
    B -->|앎| E
    C --> E{"같은 원인이 2번째?<br/>데이터·설정을 잃음?<br/>사용자가 요청?"}
    E -->|아니오| F["fix 커밋 + 원인: 한 줄<br/>여기서 끝"]
    E -->|예| G["RCA 카드 초안 → 사용자 확인"]
    G --> H{"막는 장치가<br/>저장소에 있는가?"}
    H -->|없음| I["active<br/>sdd status 에 계속 표시"]
    I --> H
    H -->|있음| J["resolved<br/>장치의 경로를 적음"]
    J -->|또 나면| G
```

**같은 원인** 은 증상이 같다는 뜻이 아닙니다. *장치 하나로 둘 다 막을 수 있으면* 같은 버그입니다.

## 누가 무엇을 하나

| 하는 일 | 주체 | 구현 |
|---|---|---|
| `fix` 커밋에 `원인:` 이 빠지면 알림 | hook | `sources/hooks/check-commit-msg.sh` |
| 그 파일에서 전에 고친 버그를 최대 5줄 보여 줌 | hook | 같은 파일의 `past_fixes` — 커밋, squash 된 커밋 속, `walkthrough.md` 에서 찾음 |
| `원인:` 을 `walkthrough.md` 로 옮김 | `sdd ship` | `sources/bin/sdd`. ship 뒤에 더 고쳤으면 `sdd ship --causes` |
| 닫히지 않은 카드를 표시 | `sdd status` | `_open_rca_report` — `status: active` 인 카드 |
| 같은 원인인지 판단하고 초안 작성 | Claude | `agent.md` §10, 항상 읽히는 요약 한 줄(`CLAUDE.fragment.md`) |
| 초안 확인, 같은 버그인지 애매할 때 결정 | 사용자 | |

알리기만 하고 커밋을 막지는 않습니다. 같은 원인인지는 뜻을 읽어야 알 수 있어, 기계로 막으면 잘못 막게 됩니다. 흐름 전체는 `tests/test-rca-flow.sh` 가 확인합니다.

## 막는 장치 고르기

위에서부터 되는 것을 고릅니다. 아래로 갈수록 약합니다.

| 순서 | 장치 | 이 저장소의 예 |
|---|---|---|
| 1 | 실수할 수 없는 구조 | RCA-002 — hook 이 입력을 받는 길을 하나로 줄임 |
| 2 | 실패하는 테스트나 hook | RCA-004 — 문제가 되는 bash 표기를 저장소 전체에서 찾는 테스트 |
| 3 | 안전한 기본값 | — |
| 4 | 항상 읽히는 규약 문장 | 앞의 셋이 안 되는 이유를 적어야 함 |

문서만 고치고 닫은 카드는 다시 열립니다. [RCA-001](RCA-001-sdd-ship-spec-add-missing.md) 은 조치 없이 해결로 적혀 있던 동안 두 번 더 났습니다.

## 카드 찾기

```bash
grep -H '^status:' docs/rca/RCA-*.md              # 카드별 상태
bash .harness-kit/bin/sdd search "낱말" --scope=rca     # 카드에서 검색
git log --grep='원인:' --oneline -- <파일>         # 카드가 없는 과거 원인
```

제목이 있는 목록은 [`docs/wiki/index.md`](../wiki/index.md) 에 있습니다. 새 카드는 [`rca.md` 양식](../../sources/templates/rca.md)으로, 번호는 가장 큰 번호 + 1 입니다.

## 알아 둘 한계

- 닫을 때 적은 장치의 경로가 실제로 있는지는 기계가 확인하지 않습니다. (2026-12-17 에 7건을 직접 확인했고 모두 있습니다)
- `git commit -F <파일>` 로 커밋하면 hook 이 메시지를 읽지 못해 안내가 나오지 않습니다.
- 커밋 hook 은 최근 2년, 그 파일의 커밋 100개까지만 봅니다.
- 2026-12-16 이전 커밋에는 `원인:` 이 거의 없습니다. 그때의 버그는 `fix` 커밋 제목으로 찾습니다.
