---
id: RCA-008
type: failure-pattern
date: 2026-12-17
severity: low
status: resolved
sources:
  - archive/specs/spec-x-drift-stale-adr-glob/walkthrough.md
linked:
  - "[[wiki/components/sdd-cli]]"
updated: 2026-12-17
---

# RCA-008: 지금 없는 경로를 모두 지워진 것으로 봄

## 🔍 Symptom

`sdd status` 가 멀쩡한 ADR 을 `stale ADR: N (missing-path)` 로 알린다. ADR 을 고쳐도 사라지지 않거나, 저장소를 새로 복제한 사람에게만 보인다.

**발생 이력**

| 날짜 | 근거 | 당시 처리 |
|---|---|---|
| 2026-06-14 | #194 — `docs/wiki/*.md` 같은 glob 을 없는 파일로 봄 | glob 을 예외로 뺌 |
| 2026-07 | GitHub #167 (phase-27, #229) — `@scope/pkg@1.2`, `roles/x.y` 를 없는 파일로 봄 | npm·IAM 모양을 예외로 뺌 |
| 2026-10-22 | #238 (phase-29) — npm 예외가 넓어 `@app/…` 별칭까지 빠짐 | 예외를 좁힘. 별칭은 파일이 있어도 걸리게 됐다 |
| 2026-12-17 | 0.24.1 릴리스를 새 복제본에서 검증하다 발견 — git 이 무시하는 `.claude/state/` 를 적은 ADR 이 걸림 | 이 문서 |

같은 날 이 머신에 설치된 프로젝트의 ADR 을 세어 보니, 없다고 걸린 경로 262개 중 저장소에 있다가 지워진 것은 51개였다. 나머지는 줄여 쓴 폴더 이름, `{id}` 같은 자리표시, git 이 무시하는 파일 등이었다.

## 🔁 Reproduction

0.24.1 이하를 설치한 저장소에서 ADR 에 한 번도 만든 적 없는 경로를 적는다.

```bash
mkdir -p docs/decisions
printf '`specs/{id}/spec.md` 와 `dist/` 를 쓴다\n' > docs/decisions/ADR-001-t.md
sdd status      # stale ADR: 1 (missing-path) — docs/decisions/ADR-001-t.md
```

## 🎯 Root Cause

알고 싶은 것은 "ADR 이 말하는 파일이 사라졌는가" 인데, 검사는 "지금 그 이름의 파일이 있는가" 만 보았다. 처음부터 파일이 아니었던 글과 git 이 추적하지 않는 파일도 똑같이 "없음" 이다.

왜 되풀이됐나: 오경고가 나올 때마다 그 모양을 예외로 더했다. 파일이 아닌 글의 모양은 끝이 없어서 다음 모양이 또 나왔다.

왜 몰랐나: 테스트의 "없는 파일" 도 저장소에 있던 적이 없는 이름이라 틀린 기준이 그대로 통과했다. 이 저장소의 ADR 에는 걸리는 글이 없었고, 테스트를 새 복제본에서 돌린 적도 없었다.

## 🛡 Invariant Violated

> 사라졌다고 말하려면 전에 있었다는 근거가 있어야 한다.

## 🚧 Prevention

- **막는 장치** (2026-12-17): 구조 + 테스트.
  - 구조: `sources/bin/sdd` 의 `_drift_stale_adr` 가 git 이력에서 지워진 경로만 알린다. 모양으로 빼던 예외(URL·glob·npm·IAM)는 필요 없어져 지웠다.
  - 테스트: `tests/test-drift-stale-adr.sh` 가 임시 저장소에서 지운 것·옮긴 것은 알리고, 무시하는 파일과 있던 적 없는 글은 알리지 않는지 확인한다.
- **남은 한계**: 경로를 잘못 적었거나 아직 만들지 않은 파일은 알리지 않는다. 모노레포 별칭(`@app/…`)은 실제 경로로 풀지 못하므로 그 파일이 지워져도 알리지 않는다(#238 의 결정을 바꿈). 이력 없이 복제한 저장소(`--depth 1`)에서는 판정하지 않는다. `sdd archive` 가 옮긴 문서를 적은 ADR 은 여전히 걸린다(`backlog/queue.md` Icebox).

## 🔗 Related

- #194, GitHub #167, #238
- [[RCA-005]] — 글의 모양으로 판정하다 틀린 다른 검사. 장치가 달라 따로 다룬다
