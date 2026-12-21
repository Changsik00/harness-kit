#!/usr/bin/env bash
# tests/test-extend-notify.sh
# spec-x-notify-opt-in: 알림 채널은 켠 것만 설치된다 (sdd extend telegram|discord).
#
# 케이스 (spec 검증 계획):
#   1) 새 설치 — 루트 파일·hook·권한 없음
#   2) 켜기 — 그 채널만, 멱등, 사용자 로컬 설정 보존, dry-run
#   3) update — 켠 것은 유지, 끈 것은 토큰이 있어도 꺼진 채
#   4) 옛 설치본(0.24.1 모양) 첫 update — 토큰 유무로 유지·정리
#   5) 내용이 다른 파일은 덮지도 지우지도 않음
#   6) 토큰 파일은 바이트까지 그대로
#   7) uninstall / --no-hooks / --dry-run
#   8) hook 이 새 위치에서 메시지를 보냄 (가짜 curl)

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
INSTALL="$ROOT/install.sh"
UPDATE="$ROOT/update.sh"
UNINSTALL="$ROOT/uninstall.sh"
export HARNESS_DRIFT_FETCH=0
unset NM_NOTIFY_CHANNEL

FAIL=0
TOTAL=0
pass() { TOTAL=$((TOTAL + 1)); echo "  ✅ $1"; }
fail() { TOTAL=$((TOTAL + 1)); echo "  ❌ $1"; FAIL=$((FAIL + 1)); }
assert() {  # assert "<설명>" <명령...>
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then pass "$desc"; else fail "$desc"; fi
}

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

new_repo() {  # new_repo <이름> → 경로
  local d="$WORK/$1"
  mkdir -p "$d"
  git -C "$d" init -q
  git -C "$d" config user.email "test@local"
  git -C "$d" config user.name "test"
  echo "$d"
}
install_in() { bash "$INSTALL" --yes "$@" >/dev/null 2>&1; }
update_in()  { bash "$UPDATE" --yes "$1" > "$1.log" 2>&1; }
extend()     { local d="$1"; shift; ( cd "$d" && bash .harness-kit/bin/sdd extend "$@" 2>&1 ); }

HOOK='"$CLAUDE_PROJECT_DIR"/.harness-kit/extras/notify/notify-on-input-wait.sh'
OLD_HOOK='"$CLAUDE_PROJECT_DIR"/.harness-kit/hooks/notify-on-input-wait.sh'
OLD_PERM='Bash(.harness-kit/bin/notify-telegram.sh:*)'

has_root() { [ -x "$1/$2.sh" ] && [ -f "$1/.env.$2.example" ]; }
no_root()  { [ ! -e "$1/$2.sh" ] && [ ! -e "$1/.env.$2.example" ]; }
recorded() { jq -e --arg c "$2" '.extensions | has($c)' "$1/.claude/harness.local.json"; }
not_recorded() { ! recorded "$@" >/dev/null 2>&1; }
# 알림 hook 이 Notification·Stop 에 각각 한 번
hook_on() {
  jq -e --arg c "$HOOK" '[.hooks.Notification, .hooks.Stop]
    | map([.[]?.hooks[]? | select(.command == $c)] | length) == [1, 1]' "$1/.claude/settings.local.json"
}
hook_off() { [ ! -f "$1/.claude/settings.local.json" ] || ! grep -q 'notify' "$1/.claude/settings.local.json"; }
shared_clean() { ! grep -q 'notify-' "$1/.claude/settings.json"; }
snap() {  # 추적 대상 파일 전체의 내용 요약 (시각이 적히는 백업 디렉토리 제외)
  ( cd "$1" && find . -type f ! -path './.git/*' ! -path './.harness-backup-*' ! -path './.harness-uninstall-backup-*' \
      ! -name cache.json | LC_ALL=C sort | while IFS= read -r f; do cksum "$f"; done )
}

old_example() {  # 0.24.1 install 이 만들던 내용
  if [ "$1" = telegram ]; then
    cat <<'X'
# 이 파일을 .env.telegram 으로 복사한 뒤 실제 값을 채우세요.
#   cp .env.telegram.example .env.telegram
# .env.telegram 은 절대 커밋하지 마세요 (.gitignore 에 추가됨).
# TELEGRAM_BOT_TOKEN: BotFather 발급 봇 토큰 / TELEGRAM_CHAT_ID: 수신 chat_id
TELEGRAM_BOT_TOKEN=
TELEGRAM_CHAT_ID=
X
  else
    cat <<'X'
# 이 파일을 .env.discord 으로 복사한 뒤 실제 값을 채우세요.
#   cp .env.discord.example .env.discord
# .env.discord 은 절대 커밋하지 마세요 (.gitignore 에 추가됨).
# DISCORD_BOT_TOKEN: Discord 봇 토큰 / DISCORD_CHANNEL_ID: 발송 대상 채널 ID
DISCORD_BOT_TOKEN=
DISCORD_CHANNEL_ID=
X
  fi
}

old_install() {  # old_install <이름> → 0.24.1 모양의 설치본
  local d c t
  d="$(new_repo "$1")"
  install_in "$d"
  rm -rf "$d/.harness-kit/extras"
  echo '#!/usr/bin/env bash' > "$d/.harness-kit/bin/notify.sh"
  echo '#!/usr/bin/env bash' > "$d/.harness-kit/hooks/notify-on-input-wait.sh"
  for c in telegram discord; do
    cp "$ROOT/sources/extras/notify/$c.sh" "$d/$c.sh" 2>/dev/null
    chmod +x "$d/$c.sh" 2>/dev/null
    old_example "$c" > "$d/.env.$c.example"
  done
  t="$(mktemp)"
  jq --arg h "$OLD_HOOK" --arg p "$OLD_PERM" '
    .hooks.Notification = [{hooks: [{type: "command", command: $h}]}]
    | .hooks.Stop[0].hooks |= ([{type: "command", command: $h}] + .)
    | .permissions.allow += [$p]' "$d/.claude/settings.json" > "$t" && cat "$t" > "$d/.claude/settings.json"
  rm -f "$t"
  echo "$d"
}

echo "▶ 1) 새 설치"
P="$(new_repo fresh)"; install_in "$P"
assert "1-1 루트에 telegram 파일 없음" no_root "$P" telegram
assert "1-2 루트에 discord 파일 없음" no_root "$P" discord
assert "1-3 settings.json 에 알림 hook·권한 없음" shared_clean "$P"
assert "1-4 settings.local.json 을 만들지 않음" test ! -e "$P/.claude/settings.local.json"
assert "1-5 bin·hooks 에 알림 스크립트 없음" eval '! ls "$P"/.harness-kit/bin/notify* "$P"/.harness-kit/hooks/notify*'
assert "1-6 켤 때 쓸 원본은 있음" test -f "$P/.harness-kit/extras/notify/notify.sh"
assert "1-7 토큰 보호 줄은 있음" eval 'grep -qxF .env.telegram "$P/.gitignore" && grep -qxF .env.discord "$P/.gitignore"'

echo "▶ 2) 켜기"
printf '{"model":"opus","hooks":{"Stop":[{"hooks":[{"type":"command","command":"my-stop.sh"}]}]}}\n' > "$P/.claude/settings.local.json"
before="$(snap "$P")"
extend "$P" telegram --dry-run >/dev/null
assert "2-1 --dry-run 은 아무것도 쓰지 않음" test "$before" = "$(snap "$P")"
extend "$P" telegram >/dev/null
assert "2-2 telegram 파일 생김" has_root "$P" telegram
assert "2-3 discord 파일은 없음" no_root "$P" discord
assert "2-4 기록됨" recorded "$P" telegram
assert "2-5 hook 이 이벤트마다 한 번" hook_on "$P"
assert "2-6 사용자 로컬 설정 보존" jq -e '.model == "opus" and ([.hooks.Stop[].hooks[].command] | index("my-stop.sh") != null)' "$P/.claude/settings.local.json"
assert "2-7 로컬 설정은 git 에 안 보임" eval '[ -z "$(git -C "$P" status --porcelain -uall -- .claude/settings.local.json .claude/harness.local.json)" ]'
before="$(snap "$P")"
extend "$P" telegram >/dev/null
assert "2-8 두 번 켜도 같음" test "$before" = "$(snap "$P")"
assert "2-9 모르는 옵션은 실패" eval '! extend "$P" telegram --nope'

echo "▶ 3) update"
update_in "$P"
assert "3-1 켠 채널 유지" eval 'has_root "$P" telegram && recorded "$P" telegram && hook_on "$P"'
assert "3-2 켜지 않은 채널은 안 생김" no_root "$P" discord
printf 'TELEGRAM_BOT_TOKEN=t\nTELEGRAM_CHAT_ID=1\n' > "$P/.env.telegram"
extend "$P" discord >/dev/null
extend "$P" telegram --remove >/dev/null
assert "3-3 하나를 꺼도 남은 채널의 hook 유지" eval 'no_root "$P" telegram && has_root "$P" discord && hook_on "$P"'
extend "$P" discord --remove >/dev/null
assert "3-4 모두 끄면 hook 제거" hook_off "$P"
assert "3-5 끈 뒤에도 사용자 로컬 설정 보존" jq -e '.model == "opus" and .hooks.Stop[0].hooks[0].command == "my-stop.sh"' "$P/.claude/settings.local.json"
update_in "$P"
assert "3-6 토큰이 있어도 끈 채널은 다시 안 켜짐" eval 'no_root "$P" telegram && not_recorded "$P" telegram && hook_off "$P"'

echo "▶ 4) 옛 설치본의 첫 update"
P="$(old_install old-unused)"; update_in "$P"
assert "4-1 토큰 없음 → 루트 파일 정리" eval 'no_root "$P" telegram && no_root "$P" discord'
assert "4-2 무엇을 지웠는지 알림" grep -q 'telegram.sh' "$P.log"
assert "4-3 옛 hook·권한 정리" shared_clean "$P"
assert "4-4 로컬 hook 도 없음" hook_off "$P"
P="$(old_install old-used)"
printf 'TELEGRAM_BOT_TOKEN=t\nTELEGRAM_CHAT_ID=1\n' > "$P/.env.telegram"
cp "$P/.env.telegram" "$WORK/token.bak"
update_in "$P"
assert "4-5 토큰 있는 채널은 켜짐" eval 'has_root "$P" telegram && recorded "$P" telegram && hook_on "$P"'
assert "4-6 토큰 없는 채널은 정리" no_root "$P" discord
assert "4-7 옛 hook 은 남지 않음 (이중 알림 방지)" shared_clean "$P"
before="$(snap "$P")"; update_in "$P"
assert "4-8 두 번째 update 는 변경 없음" test "$before" = "$(snap "$P")"

echo "▶ 5) 내용이 다른 파일"
P="$(old_install edited)"
echo '# 내가 고침' >> "$P/telegram.sh"
sed -i.tmp 's/^DISCORD_BOT_TOKEN=.*/DISCORD_BOT_TOKEN=real/' "$P/.env.discord.example"; rm -f "$P/.env.discord.example.tmp"
update_in "$P"
assert "5-1 고친 런처는 남김" grep -q '내가 고침' "$P/telegram.sh"
assert "5-2 토큰을 적은 example 은 남김" grep -q 'DISCORD_BOT_TOKEN=real' "$P/.env.discord.example"
assert "5-3 남긴 것을 알림" eval 'grep -q "남겨.*telegram.sh" "$P.log" && grep -q "남겨.*.env.discord.example" "$P.log"'
extend "$P" telegram >/dev/null; extend "$P" discord >/dev/null
assert "5-4 켜도 덮지 않음" eval 'grep -q "내가 고침" "$P/telegram.sh" && grep -q "DISCORD_BOT_TOKEN=real" "$P/.env.discord.example"'
extend "$P" telegram --remove >/dev/null; extend "$P" discord --remove >/dev/null
assert "5-5 꺼도 지우지 않음" eval 'grep -q "내가 고침" "$P/telegram.sh" && grep -q "DISCORD_BOT_TOKEN=real" "$P/.env.discord.example"'
P="$(new_repo older-launcher)"; install_in "$P"; extend "$P" telegram >/dev/null
echo '# 옛 키트 판' >> "$P/.harness-kit/extras/notify/telegram.sh"
cp "$P/.harness-kit/extras/notify/telegram.sh" "$P/telegram.sh"
update_in "$P"
assert "5-6 고치지 않은 옛 런처는 새 판으로 갱신" cmp "$P/telegram.sh" "$ROOT/sources/extras/notify/telegram.sh"
P="$(new_repo bad-json)"; install_in "$P"; echo '{ 깨짐' > "$P/.claude/settings.local.json"
assert "5-7 로컬 설정이 깨졌으면 켜기 실패" eval '! extend "$P" telegram'
assert "5-8 깨진 파일은 그대로, 만든 것 없음" eval 'grep -q "깨짐" "$P/.claude/settings.local.json" && no_root "$P" telegram && not_recorded "$P" telegram'

echo "▶ 7) uninstall / --no-hooks / --dry-run"
P="$WORK/old-used"
bash "$UNINSTALL" --yes "$P" >/dev/null 2>&1
assert "7-1 uninstall → 루트 파일·hook 제거" eval 'no_root "$P" telegram && hook_off "$P"'
assert "7-2 켠 기록은 남음" recorded "$P" telegram
assert "7-3 로컬 설정 보호 줄은 남음" grep -qxF '.claude/settings.local.json' "$P/.gitignore"
install_in "$P"
assert "7-4 다시 설치하면 기록대로 켜짐" eval 'has_root "$P" telegram && hook_on "$P"'
assert "6-1 토큰 파일은 모든 과정 뒤에도 그대로" cmp "$P/.env.telegram" "$WORK/token.bak"
P="$WORK/edited"
bash "$UNINSTALL" --yes "$P" >/dev/null 2>&1
assert "7-5 uninstall 도 고친 런처는 남김" grep -q '내가 고침' "$P/telegram.sh"
P="$(old_install no-hooks)"; echo 'TELEGRAM_BOT_TOKEN=t' > "$P/.env.telegram"
install_in --no-hooks "$P"
assert "7-6 --no-hooks 면 hook 등록 안 함" hook_off "$P"
P="$(old_install dry)"; before="$(snap "$P")"
bash "$INSTALL" --dry-run "$P" >/dev/null 2>&1
assert "7-7 --dry-run 은 아무것도 쓰지 않음" test "$before" = "$(snap "$P")"

echo "▶ 8) hook 실행"
P="$(new_repo run)"; install_in "$P"; extend "$P" telegram >/dev/null; extend "$P" discord >/dev/null
printf 'TELEGRAM_BOT_TOKEN=t\nTELEGRAM_CHAT_ID=1\n' > "$P/.env.telegram"
printf 'DISCORD_BOT_TOKEN=d\nDISCORD_CHANNEL_ID=2\n' > "$P/.env.discord"
mkdir -p "$WORK/stub" "$WORK/tmp"
printf '#!/bin/sh\necho "$@" >> "%s/curl.log"\n' "$WORK" > "$WORK/stub/curl"
chmod +x "$WORK/stub/curl"
for c in telegram discord; do
  rm -f "$WORK/tmp"/notify-*
  cmd="$(jq -r '.hooks.Stop[-1].hooks[-1].command' "$P/.claude/settings.local.json" 2>/dev/null)"
  echo '{"hook_event_name":"Stop","message":"x"}' \
    | CLAUDE_PROJECT_DIR="$P" NM_NOTIFY_CHANNEL="$c" TMPDIR="$WORK/tmp" PATH="$WORK/stub:$PATH" sh -c "$cmd" >/dev/null 2>&1
done
assert "8-1 telegram 으로 보냄" grep -q 'api.telegram.org/bott/' "$WORK/curl.log"
assert "8-2 discord 로 보냄" grep -q 'discord.com/.*2/messages' "$WORK/curl.log"

echo ""
if [ "$FAIL" -eq 0 ]; then
  echo "✅ ALL PASS ($TOTAL)"
  exit 0
fi
echo "❌ FAIL $FAIL / $TOTAL"
exit 1
