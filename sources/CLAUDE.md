# sources/ — 키트 원본 시점

이 디렉토리는 **harness-kit 자체** 의 원본입니다. 여기의 파일은 `install.sh` 또는 `update.sh` 를 통해 *다른 프로젝트로* 복사되어 적용됩니다.

## 핵심 주의

- **수정 영향**: 이 디렉토리의 파일을 수정해도 *이미 install 된 프로젝트* 는 자동 갱신되지 않습니다. `update.sh` 가 갱신 역할.
- **bash 3.2+ 호환**: 모든 스크립트는 bash 3.2 (macOS 기본) 에서 동작해야 합니다. bash 4+ 전용 기능 (`declare -A`, `mapfile`/`readarray`, `**` globstar, `${var,,}`/`${var^^}`, `coproc`) 금지.
- **한국어 산출물 원칙**: 거버넌스 문서 (`sources/governance/`) 외 사용자-대면 산출물 (templates, commands 설명) 은 한국어.

## 하위 디렉토리

| 경로 | install 대상 | 역할 |
|---|---|---|
| `governance/` | `.harness-kit/agent/` | constitution / agent.md / align.md (행동 규약) |
| `templates/` | `.harness-kit/agent/templates/` | spec/task 등 산출물 양식 |
| `commands/` | `.claude/commands/` | 슬래시 커맨드 (`/hk-*`) |
| `hooks/` | `.harness-kit/hooks/` | 후크 스크립트 (`settings.json` 이 이 경로를 등록, git `pre-commit` 도 여기 호출). 검사를 더하거나 옮길 때 자리 고르기 → `docs/decisions/ADR-012` |
| `bin/` | `.harness-kit/bin/` | `sdd` 메타 명령 |
| `claude-fragments/` | `.claude/settings.json` / `CLAUDE.md` 머지 | fragment 조각 |
| `extras/` | `.harness-kit/extras/` | 켤 때만 연결되는 부가 기능. `notify/` = telegram/discord 알림 — `sdd extend` 가 켠 채널만 루트 런처와 hook 을 만든다. `.env.*.example` 은 `bin/lib/extend-notify.sh` 가 생성 (키트엔 `.env*` 파일 없음 — 시크릿 안전) |
| `migrations/` | (설치 안 함) | 버전별 정리 스크립트 — 키트 루트의 `cleanup.sh --from --to` 가 읽어 실행 |
