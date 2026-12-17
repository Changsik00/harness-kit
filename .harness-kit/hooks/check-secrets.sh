#!/usr/bin/env bash
# PreToolUse hook (matcher: Bash) + git pre-commit hook 겸용
# 목적: git commit 시 staged 파일에 시크릿/토큰/키 패턴이 포함되어 있는지 검사
#
# 실행 경로:
#   1. Claude Code PreToolUse (Bash 도구): stdin JSON 의 tool_input.command = "git commit ..."
#   2. pre-commit.sh 에서 직접 호출:       HARNESS_GIT_HOOK_MODE=1
#
# 검사 패턴:
#   - AWS 키: AKIA[0-9A-Z]{16}
#   - Private key: -----BEGIN (RSA|EC|OPENSSH) PRIVATE KEY-----
#   - 일반 시크릿: password · secret · api_key 같은 이름에 대입한 **값** (아래 find_secrets)
#     (이 파일도 설치된 저장소에서 커밋된다. 이름 뒤에 등호를 붙여 적으면 자신을 막는다 — RCA-003)
#   - .env 파일 staged 여부

HOOK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$HOOK_DIR/_lib.sh"
hook_resolve_mode "SECRETS" "block"

# 이 커밋에서 키트의 git pre-commit 이 돌 것인가 (설치돼 있고 --no-verify·-n 으로 건너뛰지 않음)
precommit_will_run() {
  hook_segments "$1" | sed 's/|.*//' | grep -E '^[[:space:]]*git[[:space:]]+commit' \
    | grep -qE '[[:space:]](--no-verify|-[A-Za-z]*n[A-Za-z]*)([[:space:]]|$)' && return 1
  ( cd "$HARNESS_ROOT" && f="$(git rev-parse --git-path hooks 2>/dev/null)/pre-commit" \
      && [ -x "$f" ] && grep -q 'harness-kit:start' "$f" ) 2>/dev/null
}

cmd="$(hook_tool_input command)"
if [ -n "$cmd" ]; then
  # Claude Code 모드 — git commit 명령만 검사
  hook_has_git commit "$cmd" || exit 0
  # 명령이 스테이징을 바꾸면 지금의 스테이징은 옛것이다: 고친 파일을 `git add … && git commit` 해도 다시 막힌다 (RCA-006).
  # 커밋 직전에 도는 pre-commit 에 맡긴다. 그것이 돌지 않으면 여기가 마지막이므로 그대로 본다.
  if { hook_has_git 'add|rm|mv|reset|restore|checkout|stash' "$cmd" \
       || hook_segments "$cmd" | grep -qE '^[[:space:]]*git[[:space:]]+commit[[:space:]]+(.*[[:space:]])?(-[A-Za-z]*a[A-Za-z]*|--all)([[:space:]]|$)'; } \
     && precommit_will_run "$cmd"; then
    exit 0
  fi
elif [ "${HARNESS_GIT_HOOK_MODE:-0}" = "1" ]; then
  # pre-commit.sh 에서 호출 (직접 commit 모드) — 명령어 매칭 불필요
  :
else
  # 명령도 없고 git hook 모드도 아님 → 검사할 것이 없음
  exit 0
fi

violations=""

# 일반 시크릿을 찾아 "파일:줄" 로 출력한다. 값은 출력하지 않는다. stdin 은 -U0 diff.
#
# 이름 바로 뒤의 값 하나하나로 판정한다. 줄 전체의 모양으로 예외를 두면 같은 줄의 다른 대입이
# 진짜 시크릿을 가린다(RCA-005). 예외를 더할 때는 harmless() 에 값의 조건으로 넣는다.
#   - 문자열(따옴표) 값: 모든 파일에서 본다
#   - 따옴표 없는 값: 설정·셸·문서 등에서만 본다. 코드에서는 변수·타입·식이다.
#     단 코드라도 문자열이나 주석 안에 붙여 쓴 것(접속 문자열)과 식에 적은 기본값(|| ?? or default)은 본다
# awk 는 macOS·mawk·gawk·busybox 에서 같아야 한다: {n,m} 과 [[:class:]] 를 쓰지 않는다.
find_secrets() {
  LC_ALL=C awk '
  # s 가 문자열로 시작하면 1, 내용은 STR. 앞 글자(b"" f"" $"")와 이스케이프된 따옴표(\")도 받는다
  function is_string(s,   q, esc, i, c) {
    STR = ""
    if (!match(s, /^[A-Za-z@$]?[A-Za-z]?\\*["\047`]/)) return 0
    q = substr(s, RLENGTH, 1)
    esc = (RLENGTH > 1 && substr(s, RLENGTH - 1, 1) == "\\")
    s = substr(s, RLENGTH + 1)
    if (substr(s, 1, 2) == q q) s = substr(s, 3)   # 세 따옴표
    for (i = 1; i <= length(s); i++) {
      c = substr(s, i, 1)
      if (c == q) break
      if (c == "\\") { if (esc) break; i++ }
    }
    STR = substr(s, 1, i - 1)
    return 1
  }

  # 시크릿이 아닌 값. bare: 따옴표 없는 값
  function harmless(v, name, bare,   low, last) {
    low = tolower(v)
    if (v == "" || v ~ /[^!-~]/) return 1                                  # 빈 값, 문장(공백·한글)
    if (v ~ /^[$]([A-Za-z_{(@*]|[0-9]$|[0-9][^0-9A-Za-z$])/) return 1      # 변수
    if (v ~ /^([{][{]|[{][A-Za-z0-9_.]*[}]|#[{]|<%|%[({]|%[sdvq]$|%[sdvq][^A-Za-z0-9]|%[A-Za-z_]+%$)/) return 1  # 서식
    if (low ~ /^(changeme|change-me|placeholder|example|sample|your[_-]|xxx|dummy|todo|<[^>]+>|[.][.][.]|[*][*][*])/) return 1
    if (low ~ /^(null|none|nil|undefined|true|false|string|str|bytes|boolean|bool|number)$/) return 1
    if (bare && low !~ /[.]/) return 0
    if (!bare && v ~ /^[A-Z0-9_]*(PASSWORD|SECRET|API_KEY|ACCESS_TOKEN|PRIVATE_KEY)[A-Z0-9_]*$/) return 1        # 환경변수의 이름
    last = low; sub(/^.*[.]/, "", last)                                    # 이름을 그대로 적은 값
    gsub(/[^a-z0-9]/, "", last); gsub(/[^a-z0-9]/, "", name)
    return last == name
  }

  # 코드의 식에서 이 이름에 딸린 부분만: 바깥 쉼표·세미콜론·닫는 괄호 앞까지
  function own_expr(s,   i, c, q, depth) {
    for (i = 1; i <= length(s); i++) {
      c = substr(s, i, 1)
      if (c == "\\") { i++; continue }
      if (q != "") { if (c == q) q = ""; continue }
      if (c ~ /["\047`]/) q = c
      else if (c ~ /[[({]/) depth++
      else if (c ~ /[])}]/) { if (--depth < 0) break; if (depth == 0 && s ~ /^[{]/) { i++; break } }   # JSX 의 이름={식}
      else if (depth == 0 && c ~ /[,;]/) break
    }
    return substr(s, 1, i - 1)
  }

  # head 안에서 따옴표 q 가 열린 채인가 (아주 긴 줄은 세지 않는다)
  function is_open(head, q,   n) {
    if (length(head) > 20000) return 0
    gsub(/\\./, "", head)
    n = (q == "\"") ? gsub(/"/, "", head) : (q == "`") ? gsub(/`/, "", head) : gsub(/\047/, "", head)
    return n % 2
  }

  # line 의 at 에서 끝나는 이름 name 에 시크릿이 대입됐나. before: 이름 바로 앞 글자
  function is_secret(line, at, name, before, code,   rest, len, op, tight, tick, head, text) {
    rest = substr(line, at + 1, 400); len = length(rest)
    if (match(rest, /^\\*["\047`]/)) {                       # "이름": 값, cfg["이름"] = 값
      if (before !~ /["\047`]/) return 0
      tick = (substr(rest, RLENGTH, 1) == "`")
      rest = substr(rest, RLENGTH + 1); sub(/^\]/, "", rest)
    } else if (rest ~ /^[?!][ \t]*:/) rest = substr(rest, 2)  # TypeScript 의 이름?: 이름!:

    if (!match(rest, /^[ \t]*(=>|:=|===|==|=|:)/)) return 0
    op = substr(rest, 1, RLENGTH); rest = substr(rest, RLENGTH + 1)
    if (op ~ /:$/ && rest ~ /^[-:?+]/) return 0               # 기본값 문법, 경로 구분자
    if (op ~ /=$/ && rest ~ /^~/) return 0                    # 정규식 비교
    tight = (op == "=" && rest !~ /^[ \t]/)
    sub(/^[ \t]+/, "", rest)
    head = substr(line, 1, at)

    if (rest ~ /^["\047`][ \t]*([]+.,:;)}]|$)/ && is_open(substr(line, 1, at + len - length(rest)), substr(rest, 1, 1))) return 0   # "이름=" + 변수
    if (is_string(rest)) return !(harmless(STR, name, 0) || (!code && STR ~ DOC_CODE))
    if (tick) return 0

    if (code) {
      text = tight && (is_open(head, "\"") || is_open(head, "\047") || is_open(head, "`") || line ~ /^[ \t]*(\/\/|\/\*|[*]|#|--)/)
      if (!text) {
        rest = own_expr(rest)
        while (match(rest, /([|][|]|[?][?]|[ \t]or)[ \t]*["\047`]|[^=!<>]=[ \t]*[A-Za-z]?[A-Za-z]?["\047`]|(getenv|environ[.]get|env)[(][^()]*,[ \t]*["\047`]|[.]default[(][ \t]*["\047`]/)) {
          rest = substr(rest, RSTART + RLENGTH - 1)
          is_string(rest)
          if (!harmless(STR, name, 0)) return 1
          rest = substr(rest, length(STR) + 3)
        }
        return 0
      }
      if (rest ~ /^[:?@]/) return 0                           # SQL 자리 표시
    } else if (rest ~ /^[|>][-+0-9]*[ \t]*$/) return 1        # YAML 여러 줄 값

    if (rest ~ /^([[({]|<[^>]+>)/) return 0                   # 구조, 자리 표시
    if (rest ~ DOC_CODE) return 0
    if (!match(rest, /^[^] \t"\047`,;&|)}]+/)) return 0
    return !harmless(substr(rest, 1, RLENGTH), name, 1)
  }

  function has_secret(line, code,   low, pos, at, i, name) {
    low = tolower(line); pos = 1
    while (match(substr(low, pos), /password|secret|api_key|api_secret|access_token|private_key/)) {
      i = pos + RSTART - 2; at = i + RLENGTH; pos = at + 1
      name = substr(low, i + 1, RLENGTH)
      while (i > 0 && substr(low, i, 1) ~ /[a-z0-9_.-]/ && length(name) < 80) { name = substr(low, i, 1) name; i-- }
      if (i > 1 && substr(low, i - 1, 2) == "${") continue    # ${이름:-기본값}
      if (i > 1 && substr(low, i > 6 ? i - 5 : 1, i > 6 ? 5 : i - 1) ~ /[?][ \t]*$/) continue   # 삼항식의 글자
      if (is_secret(line, at, name, i > 0 ? substr(low, i, 1) : "", code)) return 1
    }
    return 0
  }

  BEGIN { DOC_CODE = "^((process|import[.]meta|Deno|os)[.]env|ENV[[]|[A-Za-z_][A-Za-z0-9_.]*[(][^()]*[)])" }   # 문서에 적은 코드
  /^diff --git / { hunk = 0; next }
  !hunk && /^\+\+\+ / {
    file = substr($0, 5); sub(/\t$/, "", file); sub(/"$/, "", file); sub(/^"?b\//, "", file)
    ext = tolower(file); sub(/^.*\//, "", ext)
    if (ext ~ /[.]/) sub(/^.*[.]/, "", ext); else ext = ""
    code = (ext ~ /^([cm]?[jt]sx?|vue|svelte|pyi?|go|java|kts?|scala|groovy|gradle|rb|php|rs|cs|swift|dart|ex|exs|lua|c|cc|cpp|cxx|h|hpp|m|mm|sql|prisma|graphql|gql|proto|tf|tfvars|hcl)$/)
    next
  }
  /^@@ / { hunk = 1; match($0, /[+][0-9]+/); n = substr($0, RSTART + 1, RLENGTH - 1) - 1; next }
  hunk && /^\+/ { n++; sub(/\r$/, ""); if (has_secret(substr($0, 2), code)) print file ":" n }
  '
}

# 1. .env 파일이 staged 되어 있는지
#    단, .example / .sample / .template 접미사는 시크릿이 아닌 문서용 템플릿이므로 제외
#    (install.sh 가 생성하는 .env.*.example 은 추적 대상 — 이 hook 이 막으면 안 됨)
env_files="$(git -C "$HARNESS_ROOT" -c core.quotePath=off diff --cached --name-only 2>/dev/null | grep -E '(^|/)\.env(\..+)?$' | grep -vE '\.(example|sample|template)$')"
if [ -n "$env_files" ]; then
  violations="${violations}  .env 파일 staged: ${env_files}\n"
fi

# 2. staged diff 에서 시크릿 패턴 검색
#    사용자 git 설정(색, 외부 diff, 접두, 한글 경로)이 출력을 바꾸지 않게 고정한다
staged_diff="$(git -C "$HARNESS_ROOT" -c core.quotePath=off diff --cached --no-color --no-ext-diff \
  --src-prefix=a/ --dst-prefix=b/ -U0 2>/dev/null)"

if [ -n "$staged_diff" ]; then
  # AWS Access Key (추가된 줄만 검사)
  if echo "$staged_diff" | grep -E '^\+[^+]' | grep -qE 'AKIA[0-9A-Z]{16}'; then
    violations="${violations}  AWS Access Key 패턴 발견 (AKIA...)\n"
  fi

  # Private Key (추가된 줄만 검사 — 제거 라인의 self-trigger 방지)
  # _pk_begin 변수 분리: staged diff 내 리터럴 패턴 매칭 방지
  _pk_begin="-----BEGIN"
  if echo "$staged_diff" | grep -E '^\+[^+]' | grep -qE -- "${_pk_begin}.*(PRIVATE KEY|RSA|EC|OPENSSH)"; then
    violations="${violations}  Private Key 패턴 발견\n"
  fi

  # 일반 시크릿 (추가된 줄만)
  found="$(printf '%s\n' "$staged_diff" | find_secrets)" \
    || violations="${violations}  시크릿 할당을 검사하지 못함 (awk 실행 실패)\n"
  if [ -n "$found" ]; then
    count="$(printf '%s\n' "$found" | wc -l | tr -d ' ')"
    where="$(printf '%s\n' "$found" | head -3 | tr '\n' ' ')"
    [ "$count" -gt 3 ] && where="${where}외 $((count - 3))곳"
    violations="${violations}  시크릿 할당 패턴 발견 (password · secret · api_key 등에 값 대입): ${where}\n"
  fi

  # GitHub/GitLab 토큰 (추가된 줄만 검사)
  if echo "$staged_diff" | grep -E '^\+[^+]' | grep -qE '(ghp_[a-zA-Z0-9]{36}|gho_[a-zA-Z0-9]{36}|glpat-[a-zA-Z0-9\-]{20,})'; then
    violations="${violations}  GitHub/GitLab 토큰 패턴 발견\n"
  fi
fi

if [ -n "$violations" ]; then
  hook_violation \
    "시크릿/토큰 패턴 감지 — 커밋 전 확인 필요" \
    "$(printf '%b' "$violations")" \
    "해결: 해당 파일을 .gitignore 에 추가하거나 시크릿을 환경변수로 분리"
fi

exit 0
