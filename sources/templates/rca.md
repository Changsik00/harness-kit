---
id: RCA-{NNN}
type: failure-pattern
date: YYYY-MM-DD
severity: medium    # critical | high | medium | low
status: active      # active | resolved
---

# RCA-{NNN}: <한 줄 제목>

## 🔍 Symptom
<!-- 관찰된 현상. 1~3 줄. 외부에서 보이는 *증상*만. 원인 추론 금지. -->

**발생 이력** <!-- 확인한 것만. 사용자 보고와 기록(커밋·walkthrough)을 구분하고 모르면 "모름". 또 나면 줄을 보탠다. -->

| 날짜 | 근거 | 당시 처리 |
|---|---|---|
| YYYY-MM-DD | <커밋 / spec / 사용자 보고> | <무엇을 했나> |

## 🔁 Reproduction
<!-- 어떻게 재현하는가. 명령 / 조건 / 시점. 다음 사람이 그대로 따라 할 수 있도록. -->

## 🎯 Root Cause
<!-- 표면 증상이 아닌 *진짜 원인*. 1~3 줄. "왜?"를 최소 3번 묻고 도달한 지점. -->

## 🛡 Invariant Violated
<!-- 어떤 시스템 불변식이 깨졌는가. 이전에 명시되지 않았다면 *지금* 명시. -->

## 🚧 Prevention
<!-- 막는 장치가 저장소에 들어가야 resolved 다. 문서만으로는 닫지 않는다 (agent.md §10). 위에서부터 되는 것을 고른다:
     1. 실수할 수 없는 구조  2. 실패하는 테스트·hook  3. 안전한 기본값·설정  4. 항상 읽히는 규약 문장 (앞의 셋이 안 되는 이유를 적는다)
     아직 없으면 active 로 두고 backlog/queue.md 에 올린다. resolved 뒤에 또 나면 active 로 되돌리고 더 위의 장치를 고른다. -->

- **막는 장치**: <형태> — `<경로>`
- **남은 한계**: <이 장치가 잡지 못하는 것>

## 🔗 Related
<!-- 관련 PR / ADR / spec / 다른 RCA. 링크 형식 자유. 없으면 섹션 삭제 가능. -->
