#!/usr/bin/env bash
# PreToolUse hook (matcher: Bash)
# 목적: 커밋 메시지가 <type>(spec-NN-NN): ... 형식인지 검증 (constitution §10.2)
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
# heredoc("$(cat <<'EOF' …)")은 그 첫 줄. 변수나 다른 명령 치환, -F 는 읽을 수 없으므로 빈 값.
# (sed 의 \x27 은 macOS 에서 작은따옴표가 아니라 글자 x·2·7 로 해석돼 쓰지 않는다)
msg="$(printf '%s\n' "$cmd" | awk -v sq="'" '
  BEGIN { RS = "\001" }
  {
    if (!match($0, /git[ \t]+commit[^A-Za-z0-9_-]/)) exit
    s = substr($0, RSTART + RLENGTH - 1)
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
