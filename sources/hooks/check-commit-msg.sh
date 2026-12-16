#!/usr/bin/env bash
# PreToolUse hook (matcher: Bash)
# 목적: 커밋 메시지가 <type>(spec-NN-NN): ... 형식인지 검증 (constitution §10.2)
#       + fix 커밋에 원인 한 줄이 없으면 안내하고, 그 파일에서 전에 고친 버그를 보여 줌 (agent.md §10)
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

# 커밋할 파일에서 전에 고친 버그를 한 줄씩 낸다. 원인이 적힌 것 먼저, 최대 5줄.
#   ① walkthrough 의 `- 원인:` (sdd ship 이 파일 이름과 함께 옮긴 것) ② 원인이 적힌 커밋 ③ 원인 없던 때의 fix 제목
# 같은 원인인지는 판단하지 않는다 — 보여 주기만 하고 에이전트와 사용자가 정한다.
past_fixes() {
  local f docs="" list
  local -a files words pats
  files=(); words=(); pats=()
  list="$(git -C "$HARNESS_ROOT" -c core.quotePath=false diff --cached --name-only 2>/dev/null)"
  # hook 은 명령이 실행되기 전에 돈다. `git add … && git commit` 은 아직 스테이징 전이라 고친 파일을 함께 보고,
  # `sed … && git add … && git commit` 은 아직 고치기도 전이라 git commit 앞에 적힌 파일 이름도 본다.
  if printf '%s\n' "$cmd" | grep -qE 'git[[:space:]]+add|git[[:space:]]+commit[[:space:]]+(.*[[:space:]])?(-[a-z]*a[a-z]*|--all)([[:space:]]|$)'; then
    list="$list
$(git -C "$HARNESS_ROOT" -c core.quotePath=false diff --name-only 2>/dev/null)"
    while IFS= read -r f; do
      f="${f#"$HARNESS_ROOT"/}"; f="${f#./}"
      case "$f" in ""|/*|../*) continue ;; esac
      [ -f "$HARNESS_ROOT/$f" ] && words+=("$f")
    done <<EOF
$(printf '%s\n' "$cmd" | awk 'BEGIN { RS = "\001" } { if (match($0, /git[ \t]+commit/)) print substr($0, 1, RSTART - 1) }' \
  | LC_ALL=C tr -s ' \t"'"'"';&|()<>=' '\n' | sort -u | head -300)
EOF
    if [ "${#words[@]}" -gt 0 ]; then
      list="$list
$(git -C "$HARNESS_ROOT" --literal-pathspecs -c core.quotePath=false ls-files -- "${words[@]}" 2>/dev/null)"
    fi
  fi
  while IFS= read -r f; do
    case "$f" in ""|specs/*|backlog/*|archive/*|docs/*) continue ;; esac
    files+=("$f"); pats+=(-e "\`$f\`")
  done <<EOF
$(printf '%s\n' "$list" | sort -u)
EOF
  [ "${#files[@]}" -gt 0 ] || return 0
  docs="$(cd "$HARNESS_ROOT" && grep -rF "${pats[@]}" specs archive/specs --include=walkthrough.md 2>/dev/null \
    | sed -n 's/ (`[^()]*`)$//; s#^\([^:]*walkthrough\.md\):- 원인: *\(.*\)$#\2 (\1)#p')"
  {
    printf '%s\n' "$docs" | sed '/^$/d; s/^/1 /'
    git -C "$HARNESS_ROOT" log -n 100 --since='2 years ago' -E --grep='^원인:|^fix[(:!]' \
      --date=short --format='%x01%h %ad%x02%s%x02%b' -- "${files[@]}" 2>/dev/null \
      | DOCS="$docs" awk '
          BEGIN { RS = "\001"; FS = "\002" }
          NF < 3 { next }
          {
            n = split($3, l, "\n"); causes = 0; first = ""; open = 0; seen = 0
            for (i = 1; i <= n; i++) {
              if (l[i] ~ /^원인:/) { causes++; open = (causes == 1); if (open) first = l[i]; if (index(ENVIRON["DOCS"], substr(l[i], length("원인:") + 2))) seen = 1; continue }
              if (l[i] ~ /^[ \t]*$/ || l[i] ~ /^[*-] / || l[i] ~ /^[A-Za-z][A-Za-z-]*: /) open = 0
              if (open) { sub(/^[ \t]+/, "", l[i]); first = first " " l[i] }
            }
            sub(/^원인:[ \t]*/, "", first)
            if (seen) next   # walkthrough 에 이미 있음
            if (causes == 1) print "1 " first " — " $2 " (" $1 ")"
            else if (causes > 1) print "1 " $2 " (" $1 ", 원인 " causes "건 — git show 로 확인)"
            else if ($2 ~ /^fix[(:!]/) print "2 " $2 " (" $1 ")"
          }'
  } | sort -s -k1,1 | awk '{ sub(/^[12] /, "") } !dup[$0]++' | head -5
}

# fix 커밋은 본문에 `원인:` 한 줄을 남긴다 (agent.md §10). 다음에 같은 버그가 났을 때 찾는 색인이다.
# 안내만 하므로 COMMIT_MSG 가 block 이어도 막지 않는다. 본문이 변수라 읽을 수 없으면 원인 안내는 하지 않는다.
if printf '%s' "$msg" | grep -qE '^fix(\([^)]*\))?!?:[[:space:]].+'; then
  title=""; notes=()
  case "$cmd" in
    *"원인:"*|*' -m "$'[A-Za-z_{]*|*' -m $'*) ;;
    *)
      title="fix 커밋에 원인이 없음 (agent.md §10)"
      notes+=("커밋한 뒤 바로 git commit --amend 로 본문에 한 줄을 보탤 것 (이미 push 했으면 다음 커밋부터):"
              "  원인: <증상이 아니라 그 일이 생긴 이유>") ;;
  esac
  past=""
  case "$cmd" in *--amend*) ;; *) past="$(past_fixes)" ;; esac
  if [ -n "$past" ]; then
    [ -n "$title" ] && notes+=("이 파일에서 전에 고친 버그:") || title="이 파일에서 전에 고친 버그가 있음 (agent.md §10)"
    while IFS= read -r line; do notes+=("- $line"); done <<EOF
$past
EOF
    notes+=("이번 것과 장치 하나로 함께 막을 수 있는 것이 있으면 같은 버그다 → 사용자에게 \"N번째\" 라고 알리고, docs/rca/ 초안을 써서(이미 있으면 발생 이력에 한 줄) 확인을 받는다. 없으면 그대로 진행한다.")
  fi
  [ -n "$title" ] || exit 0
  HARNESS_HOOK_MODE=warn
  hook_violation "$title" "${notes[@]}"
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
