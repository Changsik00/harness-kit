#!/usr/bin/env bash
# lib/extend-notify.sh — 알림 채널(telegram·discord) opt-in (spec-x-notify-opt-in)
#
# 원본은 .harness-kit/extras/notify/ 에 두고, 켠 채널만 연결한다:
#   루트        <채널>.sh (런처), .env.<채널>.example
#   개인 설정   .claude/harness.local.json  extensions.<채널>  — 켠 기록 (SSOT)
#   로컬 설정   .claude/settings.local.json — 알림 hook·권한 (키트가 넣는 명령과 정확히 같은 것만 다룸)
#
# 토큰 파일(.env.telegram·.env.discord)은 존재만 확인한다 — 만들거나 고치거나 지우지 않는다.
# 루트 파일은 키트가 만든 내용과 같을 때만 덮거나 지운다. 다르면 남기고 알린다.
#
# sdd·install.sh·uninstall.sh 가 source 한다. source 만으로 부작용 없음.
# config.sh 와 호출자의 ok·warn·err 가 필요. bash 3.2.

HK_NOTIFY_CHANNELS="telegram discord"
HK_NOTIFY_REL=".harness-kit/extras/notify"

# .env.<채널>.example 의 내용
_hk_notify_example() {
  case "$1" in
    telegram) cat <<'ENVEOF'
# 이 파일을 .env.telegram 으로 복사한 뒤 실제 값을 채우세요.
#   cp .env.telegram.example .env.telegram
# .env.telegram 은 절대 커밋하지 마세요 (.gitignore 에 추가됨).
# TELEGRAM_BOT_TOKEN: BotFather 발급 봇 토큰 / TELEGRAM_CHAT_ID: 수신 chat_id
TELEGRAM_BOT_TOKEN=
TELEGRAM_CHAT_ID=
ENVEOF
      ;;
    discord) cat <<'ENVEOF'
# 이 파일을 .env.discord 으로 복사한 뒤 실제 값을 채우세요.
#   cp .env.discord.example .env.discord
# .env.discord 은 절대 커밋하지 마세요 (.gitignore 에 추가됨).
# DISCORD_BOT_TOKEN: Discord 봇 토큰 / DISCORD_CHANNEL_ID: 발송 대상 채널 ID
DISCORD_BOT_TOKEN=
DISCORD_CHANNEL_ID=
ENVEOF
      ;;
  esac
}

# 런처가 키트가 만든 그대로인지 — 새 원본 또는 이미 설치된 원본과 같으면 참
_hk_notify_launcher_is_kit() {  # <root> <채널> <원본 디렉토리>
  cmp -s "$1/$2.sh" "$3/$2.sh" || cmp -s "$1/$2.sh" "$1/$HK_NOTIFY_REL/$2.sh"
}
_hk_notify_example_is_kit() {  # <root> <채널>
  _hk_notify_example "$2" | cmp -s - "$1/.env.$2.example"
}

_hk_notify_put_files() {  # <root> <채널> <원본 디렉토리>
  local root="$1" ch="$2" src="$3"
  if [ ! -e "$root/$ch.sh" ] || _hk_notify_launcher_is_kit "$root" "$ch" "$src"; then
    cp -f "$src/$ch.sh" "$root/$ch.sh" && chmod +x "$root/$ch.sh" || return 1
  else
    warn "내용이 달라 남겨 둡니다: $ch.sh"
  fi
  if [ ! -e "$root/.env.$ch.example" ]; then
    _hk_notify_example "$ch" > "$root/.env.$ch.example" || return 1
  elif ! _hk_notify_example_is_kit "$root" "$ch"; then
    warn "내용이 달라 남겨 둡니다: .env.$ch.example"
  fi
}

# 루트의 런처·example 을 지운다 (키트가 만든 그대로일 때만)
# hk_notify_remove_files <root> <채널> <원본 디렉토리>
hk_notify_remove_files() {
  local root="$1" ch="$2" src="$3"
  if [ -f "$root/$ch.sh" ]; then
    if _hk_notify_launcher_is_kit "$root" "$ch" "$src"; then
      rm -f "$root/$ch.sh" && ok "루트 파일 제거: $ch.sh"
    else
      warn "내용이 달라 남겨 둡니다: $ch.sh"
    fi
  fi
  if [ -f "$root/.env.$ch.example" ]; then
    if _hk_notify_example_is_kit "$root" "$ch"; then
      rm -f "$root/.env.$ch.example" && ok "루트 파일 제거: .env.$ch.example"
    else
      warn "내용이 달라 남겨 둡니다: .env.$ch.example"
    fi
  fi
  return 0
}

# settings.local.json 의 키트 알림 항목을 켠 채널에 맞춘다. 사용자 항목은 그대로.
# hk_notify_settings_sync <root> [켠 채널...]   — 채널이 없으면 키트 항목만 지운다
hk_notify_settings_sync() {
  local file="$1/.claude/settings.local.json"; shift
  local src="{}" tmp out
  if [ -f "$file" ]; then
    jq -e 'type == "object"' "$file" >/dev/null 2>&1 || return 1
    src="$(cat "$file")"
  elif [ $# -eq 0 ]; then
    return 0
  fi
  # shellcheck disable=SC2016
  out="$(printf '%s' "$src" | jq --arg on "$*" --arg dir "$HK_NOTIFY_REL" '
    ("\"$CLAUDE_PROJECT_DIR\"/" + $dir + "/notify-on-input-wait.sh") as $cmd
    | def perm: "Bash(" + $dir + "/notify-" + . + ".sh:*)";
    ($on | split(" ") | map(select(. != ""))) as $chs
    | (["telegram", "discord"] | map(perm)) as $kit_perms
    | ($chs | map(perm)) as $perms
    # hook — 이미 맞으면 그대로, 켰는데 없으면 끝에 추가, 껐으면 제거
    | reduce ("Notification", "Stop") as $e (.;
        ([.hooks[$e][]?.hooks[]? | select(.command == $cmd)] | length) as $n
        | if ($chs | length) > 0 then
            if $n > 0 then . else .hooks[$e] = ((.hooks[$e] // []) + [{hooks: [{type: "command", command: $cmd}]}]) end
          elif $n > 0 then
            .hooks[$e] |= map(
              if any(.hooks[]?; .command == $cmd)
              then .hooks |= map(select(.command != $cmd)) | select((.hooks | length) > 0)
              else . end)
            | if (.hooks[$e] | length) == 0 then del(.hooks[$e]) else . end
            | if (.hooks | length) == 0 then del(.hooks) else . end
          else . end)
    # 권한 — 끈 채널의 것은 빼고 켠 채널의 것은 없을 때만 추가
    | (.permissions.allow // []) as $a
    | (($a | map(select(. as $p | ($kit_perms - $perms) | index($p) | not))) as $keep
       | $keep + ($perms - $keep)) as $new
    | if $new == $a then .
      elif ($new | length) > 0 then .permissions.allow = $new
      else del(.permissions.allow) | if (.permissions | length) == 0 then del(.permissions) else . end end
  ' 2>/dev/null)" || return 1

  if [ "$out" = "{}" ] && [ "$(printf '%s' "$src" | jq -c .)" != "{}" ]; then
    rm -f "$file"
    return 0
  fi
  # 내용이 같으면 쓰지 않는다 — 사용자의 서식 유지
  if [ "$(printf '%s' "$out" | jq -c .)" = "$(printf '%s' "$src" | jq -c .)" ]; then return 0; fi
  mkdir -p "$(dirname "$file")" || return 1
  tmp="$(mktemp "${TMPDIR:-/tmp}/hk-notify.XXXXXX")" || return 1
  printf '%s\n' "$out" > "$tmp" && cat "$tmp" > "$file" || { rm -f "$tmp"; return 1; }
  rm -f "$tmp"
}

# 켠 채널 (공백으로 구분)
hk_notify_enabled() {  # <root>
  hk_cfg_json "$1/$HK_CFG_LOCAL_REL" extensions \
    | jq -r '[("telegram", "discord") as $c | select(has($c)) | $c] | join(" ")' 2>/dev/null
}

_hk_notify_record() {  # <root> <채널> <on|off>
  local cfg="$1/$HK_CFG_LOCAL_REL" ext
  ext="$(hk_cfg_json "$cfg" extensions | jq -c --arg c "$2" --arg on "$3" \
    'if $on == "off" then del(.[$c]) elif has($c) then . else .[$c] = {} end' 2>/dev/null)" || return 1
  hk_cfg_set "$cfg" extensions "$ext"
}

# 알림이 기본 설치이던 옛 설치본인지 — 키트 디렉토리를 비우기 전에만 알 수 있다
hk_notify_is_legacy() { [ -f "$1/.harness-kit/bin/notify.sh" ]; }

# 옛 설치본: 토큰이 있는 채널은 쓰는 중으로 보고 기록, 없으면 루트 파일 정리 (한 번만)
# hk_notify_migrate <root> <원본 디렉토리>
hk_notify_migrate() {
  local root="$1" src="$2" ch
  for ch in $HK_NOTIFY_CHANNELS; do
    if [ -f "$root/.env.$ch" ]; then
      _hk_notify_record "$root" "$ch" on || return 1
      ok "알림 채널 유지: $ch (.env.$ch 있음)"
    else
      hk_notify_remove_files "$root" "$ch" "$src"
    fi
  done
}

# 기록대로 루트 파일과 hook 을 다시 맞춘다 (install·update)
# hk_notify_apply <root> <원본 디렉토리> <hook 등록 1|0>
hk_notify_apply() {
  local root="$1" src="$2" hooks="$3" on ch
  on="$(hk_notify_enabled "$root")"
  for ch in $on; do
    _hk_notify_put_files "$root" "$ch" "$src" || return 1
  done
  [ "$hooks" = "1" ] || return 0
  # shellcheck disable=SC2086
  hk_notify_settings_sync "$root" $on
}

# sdd extend telegram|discord [--remove] [--dry-run]
_extend_notify() {
  local ch="$1"; shift
  local remove="false" dry_run="false" src="$SDD_ROOT/$HK_NOTIFY_REL" on
  while [ $# -gt 0 ]; do
    case "$1" in
      --remove)  remove="true" ;;
      --dry-run) dry_run="true" ;;
      -h|--help) _extend_help; return 0 ;;
      *)         err "알 수 없는 옵션: $1"; return 1 ;;
    esac
    shift
  done

  if [ "$dry_run" = "true" ]; then
    if [ "$remove" = "true" ]; then echo "[dry-run] $ch 알림을 끕니다. 지울 것:"; else echo "[dry-run] $ch 알림을 켭니다. 만들 것:"; fi
    echo "  $ch.sh, .env.$ch.example"
    echo "  $HK_CFG_LOCAL_REL 의 기록, .claude/settings.local.json 의 알림 hook·권한"
    return 0
  fi

  if [ ! -f "$src/$ch.sh" ]; then
    err "$HK_NOTIFY_REL/$ch.sh 가 없습니다 — 키트를 업데이트하세요 (/hk-update)"
    return 1
  fi

  on="$(hk_notify_enabled "$SDD_ROOT")"
  if [ "$remove" = "true" ]; then
    on="$(printf '%s\n' $on | grep -vxF "$ch" | tr '\n' ' ')"
  else
    case " $on " in *" $ch "*) ;; *) on="$on $ch" ;; esac
  fi
  # 실패할 수 있는 설정 파일부터 — 여기서 멈추면 바뀐 것이 없다
  # shellcheck disable=SC2086
  if ! hk_notify_settings_sync "$SDD_ROOT" $on; then
    err ".claude/settings.local.json 을 고치지 못했습니다 — JSON 형식을 확인하세요"
    return 1
  fi

  if [ "$remove" = "true" ]; then
    _hk_notify_record "$SDD_ROOT" "$ch" off || { err "기록 실패: $HK_CFG_LOCAL_REL"; return 1; }
    hk_notify_remove_files "$SDD_ROOT" "$ch" "$src"
    ok "$ch 알림을 껐습니다."
    [ ! -f "$SDD_ROOT/.env.$ch" ] || echo "  토큰 파일 .env.$ch 는 그대로 두었습니다. 필요 없으면 직접 지우세요."
    return 0
  fi

  _hk_notify_record "$SDD_ROOT" "$ch" on || { err "기록 실패: $HK_CFG_LOCAL_REL"; return 1; }
  _hk_notify_put_files "$SDD_ROOT" "$ch" "$src" || { err "루트 파일을 만들지 못했습니다"; return 1; }
  ok "$ch 알림을 켰습니다."
  echo ""
  echo "  ▶ 다음 단계:"
  if [ ! -f "$SDD_ROOT/.env.$ch" ]; then
    echo "    cp .env.$ch.example .env.$ch   # 토큰을 채우세요 (커밋 금지)"
  fi
  echo "    ./$ch.sh                       # 이 채널로 알림을 받으며 Claude Code 실행"
  echo ""
  echo "  끄기: sdd extend $ch --remove"
}
