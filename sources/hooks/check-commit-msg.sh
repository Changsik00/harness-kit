#!/usr/bin/env bash
# PreToolUse hook (matcher: Bash)
# 목적: 커밋 메시지가 <type>(spec-NN-NN): ... 형식인지 검증 (constitution §10.2)
#       + fix 커밋에 원인 한 줄이 없으면 안내 (agent.md §10)
#
# 허용 type: feat, fix, refactor, test, docs, chore, style, perf, build, ci
# docs, chore 등도 형식은 지켜야 함

HOOK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$HOOK_DIR/_lib.sh"
hook_resolve_mode "COMMIT_MSG" "warn"

cmd="$(hook_tool_input command)"
[ -z "$cmd" ] && exit 0

# git commit 만 검사
hook_has_git commit "$cmd" || exit 0

# 첫 -m/--message 의 첫 줄을 제목으로 읽는다. 뒤의 -m 은 본문이다.
# heredoc(-m "$(cat <<'EOF' …)", -F - <<'EOF')은 그 첫 줄. 변수나 다른 명령 치환, -F <파일> 은 읽을 수 없으므로 빈 값.
# (sed 의 \x27 은 macOS 에서 작은따옴표가 아니라 글자 x·2·7 로 해석돼 쓰지 않는다)
msg="$(printf '%s\n' "$cmd" | awk -v sq="'" '
  BEGIN { RS = "\001" }
  {
    if (!match($0, /git[ \t]+commit[^A-Za-z0-9_-]/)) exit
    s = substr($0, RSTART + RLENGTH - 1)
    m = match(s, /[ \t](-[A-Za-z]*m|--message)([ \t]+|=)/)
    f = match(s, /[ \t](-F[ \t]*|--file[ \t=]+)-[ \t]([^\n]*[ \t])?<<-?[^\n]*\n/)
    if (f && (!m || f < m)) { s = substr(s, f + RLENGTH); sub(/\n.*/, "", s); print s; exit }
    if (!match(s, /[ \t](-[A-Za-z]*m|--message)([ \t]+|=)/)) exit
    s = substr(s, RSTART + RLENGTH)
    q = substr(s, 1, 1)
    if (q == "\"" || q == sq) s = substr(s, 2); else q = ""
    if (match(s, /^\$\(cat[ \t]*<<-?[^\n]*\n/)) { s = substr(s, RLENGTH + 1); q = ""; heredoc = 1 }
    else if (q != sq && substr(s, 1, 1) == "$") exit
    sub(/\n.*/, "", s)
    if (q != "") { n = index(s, q); if (n > 0) s = substr(s, 1, n - 1) }
    else if (!heredoc) sub(/[ \t;&].*/, "", s)
    print s
  }')"

[ -z "$msg" ] && exit 0

# fix 커밋은 본문에 `원인:` 한 줄을 남긴다 (agent.md §10). 다음에 같은 버그가 났을 때 찾는 색인이다.
# 안내만 하므로 COMMIT_MSG 가 block 이어도 막지 않는다. 본문이 변수라 읽을 수 없으면 침묵.
if printf '%s' "$msg" | grep -qE '^fix(\([^)]*\))?!?:[[:space:]].+'; then
  case "$cmd" in
    *"원인:"*|*' -m "$'[A-Za-z_{]*|*' -m $'*) exit 0 ;;
  esac
  HARNESS_HOOK_MODE=warn
  hook_violation \
    "fix 커밋에 원인이 없음 (agent.md §10)" \
    "커밋한 뒤 바로 git commit --amend 로 본문에 한 줄을 보탤 것 (이미 push 했으면 다음 커밋부터):" \
    "  원인: <증상이 아니라 그 일이 생긴 이유>"
fi

# 허용: <type>(<scope>): <설명>. spec 밖 작업(릴리스, 키트 update, FF)은 scope 없이도 된다.
if printf '%s' "$msg" | grep -qE '^(feat|fix|refactor|test|docs|chore|style|perf|build|ci)(\([^)]*\))?!?:[[:space:]].+'; then
  exit 0
fi

# git 이 만드는 제목 허용
if printf '%s' "$msg" | grep -qE '^(Merge|Revert)[[:space:]]'; then
  exit 0
fi

hook_violation \
  "커밋 메시지 형식 위반 (constitution §10.2)" \
  "메시지: $msg" \
  "형식:   <type>(scope): <description>" \
  "type:   feat|fix|refactor|test|docs|chore|style|perf|build|ci" \
  "예시:   feat(spec-01-01): add webhook lock retry"
