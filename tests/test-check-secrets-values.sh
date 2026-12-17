#!/usr/bin/env bash
# test-check-secrets-values.sh — RCA-005 의 막는 장치
# 불변식: check-secrets 는 시크릿 이름에 대입된 **값**으로 판정한다. 같은 줄의 다른 내용은 결과를 바꾸지 않는다.
#
# 값은 모두 지어낸 것이다. 이 파일 자신이 걸리지 않도록 이름과 값을 변수로 나눠 적는다.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
HOOK="$ROOT/sources/hooks/check-secrets.sh"

D="$(mktemp -d)"
trap '[ -n "${D:-}" ] && [ -d "$D" ] && rm -rf "$D"' EXIT
git -C "$D" init -q; git -C "$D" config user.email t@example.com; git -C "$D" config user.name t
git -C "$D" commit -q --allow-empty -m init

PASS=0; FAIL=0
ok()   { echo "  ✅ PASS: $*"; PASS=$((PASS + 1)); }
fail() { echo "  ❌ FAIL: $*"; FAIL=$((FAIL + 1)); }
judge() { if (cd "$D" && HARNESS_GIT_HOOK_MODE=1 bash "$HOOK" </dev/null >/dev/null 2>&1); then echo pass; else echo block; fi; }

# t <block|pass> <파일> <줄> [설명]
t() {
  local got
  mkdir -p "$D/$(dirname "$2")"
  printf '%s\n' "$3" > "$D/$2"; git -C "$D" add -- "$2"
  got="$(judge)"
  if [ "$got" = "$1" ]; then ok "$1 · $2 · ${4:-$3}"; else fail "$got (기대 $1) · $2 · ${4:-$3}"; fi
  git -C "$D" rm -q --cached -- "$2"; rm -f "$D/$2"
}

P=pass; P="${P}word"; S=sec; S="${S}ret"; K=api; K="${K}_key"; U=PASS; U="DB_${U}WORD"; E=API; E="${E}_KEY"
V="hunter2-Zq9"; Q="'"; B='`'

echo "▶ 1. 값이 시크릿이면 줄의 나머지가 무엇이든 막음"
t block app.conf "${P}=$V"
t block app.conf "HOST=\$DB_HOST ${P}=$V"            "앞에 다른 변수 대입"
t block app.conf "${P}=$V HOST=\$DB_HOST"            "뒤에 다른 변수 대입"
t block app.conf "mode=example ${P}=$V"              "앞에 예시 값"
t block run.sh   "connect --host=\$HOST --${P}=$V"   "이어진 인자"
t block run.sh   "${P}=$V; x=\${${K}:-none}"         "뒤에 기본값 문법"
t block app.conf "${K}=\$KEY ${S}=$V"                "둘 중 하나만 진짜"
t block app.conf "${S}=$V ${K}=\$KEY"                "순서를 바꿔도"
t block app.json "  \"${P}\": \"$V\","               "JSON"
t block app.json "{\"a\":\"\$x\",\"${P}\":\"$V\"}"   "한 줄 JSON"
t block log.txt  "body={\\\"${P}\\\":\\\"$V\\\"}"    "이스케이프된 JSON"
t block app.yml  "  ${P}: $V"                        "YAML"
t block app.yml  "  ${S}: |"                         "YAML 여러 줄 값"
t block Dockerfile "ENV ${U}=$V"                     "확장자 없는 파일"
t block env.sh   "export ${E}=\"$V\""             "export"
t block README.md "로그인: ${P}=$V"                  "문서"
t block app.conf "${P}=\$2b\$10\$abcdefghij"         "해시는 변수가 아님"

echo "▶ 2. 코드에서도 문자열로 적은 값은 막음"
t block a.ts  "  ${P}: '$V',"
t block a.ts  "const ${P}: string = '$V';"           "타입 표기 뒤의 값"
t block a.ts  "  ${P} = ${B}$V${B};"                 "백틱"
t block a.ts  "login(process.env.HOST, { ${P}: '$V' })" "앞에 환경변수"
t block a.py  "${P} = \"$V\""
t block a.py  "cfg[${Q}${P}${Q}] = ${Q}$V${Q}"       "파이썬 사전"
t block a.py  "${P}: str = b${Q}$V${Q}"              "파이썬 타입 표기와 바이트"
t block a.go  "${P} := \"$V\""                       "Go"
t block a.php "${Q}${P}${Q} => ${Q}$V${Q},"          "PHP"
t block a.tf  "  ${P} = \"$V\""                      "Terraform"
t block a.py  "${P} = \"\"\"$V\"\"\""                "파이썬 세 따옴표"
t block a.ts  "const ${S} = process.env.KEY || '$V';"  "환경변수가 없을 때 쓰는 값"
t block a.ts  "const ${S} = process.env.KEY ?? '$V';"  "환경변수가 없을 때 쓰는 값 (??)"
t block a.py  "${P} = os.environ.get('X') or '$V'"     "환경변수가 없을 때 쓰는 값 (or)"
t block a.py  "${P} = os.getenv('X', '$V')"            "환경변수의 기본값"
t block a.ts  "  ${U}: z.string().min(8).default('$V'),"  "설정 스키마의 기본값"
t block a.go  "dsn := \"host=x ${P}=$V dbname=y\""   "코드 안의 접속 문자열"
t block a.cs  "var c = \"Server=x;Password=$V;\";"   "코드 안의 접속 문자열 (C#)"
t block a.py  "dsn = \"host=x ${P}='$V'\""           "접속 문자열 안의 따옴표"
t block a.py  "# ${P}=$V"                            "코드의 주석"
t block a.ts  "// don't: ${P} = '$V'"                "앞에 홑따옴표가 있는 주석"
t block Makefile "${P} := $V"                        "Makefile"

echo "▶ 3. 값이 시크릿이 아니면 통과"
t pass app.conf "${P}=\$DB_PASS"
t pass run.sh   "${P}=\"\${DB_PASS}\""               "따옴표 안의 변수"
t pass run.sh   "${S}=\$(cat /run/x)"                "명령 치환"
t pass run.sh   "${P}=\$1"                           "셸 인자"
t pass run.sh   "x=\${${P}:-none}"                   "기본값 문법"
t pass run.sh   "x=\${${P}:=none}"                   "기본값 대입 문법"
t pass run.sh   "${K}=\$KEY ${S}=\$SEC"              "둘 다 변수"
t pass run.sh   "if [ \"\$${P}\" = \"$V\" ]; then"   "셸 비교"
t pass app.yml  "${P}: changeme"
t pass app.yml  "${K}: your_key_here"
t pass app.yml  "${P}: {{ vault_pw }}"               "템플릿"
t pass app.yml  "${P}: <값을 넣으세요>"
t pass app.conf "${P}="                              "빈 값"
t pass app.conf "${P}=\"\""                          "빈 문자열"
t pass app.json "\"${P}\": null,"
t pass app.json "\"${S}\": {"                        "객체"
t pass ko.json  "\"${P}\": \"비밀번호를 입력하세요\"" "안내 문구"
t pass en.json  "\"${P}\": \"Enter your words\""     "영어 안내 문구"
t pass en.json  "\"${P}\": \"Password\","            "이름과 같은 낱말 (화면 글자)"
t pass guide.md "| ${P}: | 설명 |"                    "문서의 표"
t pass guide.md "- \`${P}\`: the login word"          "문서의 항목 설명"
t pass page.html "<label>${P}:</label>"              "화면의 이름표"
t block app.yml "${P}: ${P}"                         "따옴표 없이 이름과 같은 값은 지금처럼 막음"

echo "▶ 4. 코드의 식은 통과"
t pass a.ts "  ${P}: string;"                        "타입 선언"
t pass a.ts "  readonly ${P}?: string;"              "선택 타입"
t pass a.ts "  ${P}!: string;"                       "단언 타입"
t pass a.ts "  ${P}: process.env.${U},"              "환경변수"
t pass a.ts "  ${S}: config.get('JWT_KEY'),"         "설정 조회"
t pass a.ts "login({ ${P}: dto.${P} })"              "다른 객체의 값"
t pass a.ts "if (${P} == null) {"                    "비교"
t pass a.ts "const ${P} = await hash(raw);"          "함수 결과"
t pass a.ts "const ${P} = '';"                       "빈 문자열"
t pass a.ts "  ${P}: ${B}\${prefix}-x${B},"          "템플릿 문자열"
t pass a.py "${P} = os.environ[\"X\"]"               "파이썬 환경변수"
t pass a.py "${P}=f\"{x}\""                          "파이썬 f-문자열"
t pass a.ts "  ${S}: err.${S} || '',"                "빈 기본값"
t pass a.ts "  ${U}: z.string().default(''),"         "스키마의 빈 기본값"
t pass a.ts "  RESET_${U#DB_}: 'reset-${P}',"        "이름을 그대로 적은 상수"
t pass a.ts "log('${P}='+pw)"                        "이어 붙인 글"
t pass a.ts "log(\"${P}: \" + pw)"                   "이어 붙인 글 (콜론)"
t pass a.ts "icon = on ? \"hide-${P}\" : \"show-${P}\""  "삼항식"
t pass a.ts "  ${S}: cfg.get({ ${S}: 'JWT_${E}' }),"  "환경변수의 이름"
t pass app.json "\"${P}\": \"${U}\","                 "환경변수의 이름 (JSON)"
t pass guide.md "- \`${P}\`: \`z.string().min(8)\`"   "문서의 인라인 코드"
t block guide.md "- \`${P}\`: \`$V\`"                "문서에 적은 값"
t pass a.tsx "<In ${P}={pw} type=\"text\" />"         "JSX 의 다른 속성"
t pass a.ts "q(\"SET ${P}=? WHERE id=?\")"           "SQL 자리 표시"
t pass a.ts "q('SET ${P}=EXCLUDED.${P}')"            "SQL 의 같은 칸"
t pass a.go "fmt.Sprintf(\"${P}=%s&x=1\", pw)"       "서식 자리 표시"
t pass a.py "connect(host=h, ${P}=pw, user='$V')"    "다른 인자의 문자열"
t pass a.ts "({ ${P}: pw, name = '$V' })"            "다른 이름의 기본값"
t pass a.rs "S${S#s}::new(raw)"                      "경로 구분자"
t pass a.tf "  ${P} = var.db_pw"                     "Terraform 변수"
t pass schema.prisma "  ${P} String"                 "스키마"
t pass guide.md "${P}: process.env.${U}"             "문서에 적은 코드"
t pass guide.md "${P}: string;"                      "문서에 적은 타입"

echo "▶ 5. 파일마다 따로 판정"
printf '%s\n' "  ${P}: string;" > "$D/a.ts"; printf '%s\n' "${P}=$V" > "$D/b.conf"; git -C "$D" add a.ts b.conf
[ "$(judge)" = block ] && ok "코드 뒤의 설정 파일" || fail "코드 뒤의 설정 파일을 놓침"
git -C "$D" rm -q --cached a.ts b.conf; rm -f "$D/a.ts" "$D/b.conf"
t block "한글 폴더/설정.conf" "${P}=$V"                "한글·공백 경로"
t pass  "한글 폴더/코드.ts"   "${P}: string;"          "한글·공백 경로의 코드"
printf '%s\n' "++ b/x.ts" "${P}=$V" > "$D/c.conf"; git -C "$D" add c.conf
[ "$(judge)" = block ] && ok "내용이 diff 머리글처럼 생겨도 속지 않음" || fail "내용을 파일 이름으로 읽음"
git -C "$D" rm -q --cached c.conf; rm -f "$D/c.conf"

echo "▶ 6. 추가한 줄만, 사용자 git 설정과 무관하게"
printf '%s\n' "${P}=$V" > "$D/d.conf"; git -C "$D" add d.conf; git -C "$D" commit -q --no-verify -m d
echo "x=1" > "$D/d.conf"; git -C "$D" add d.conf
[ "$(judge)" = pass ] && ok "지우는 줄은 보지 않음" || fail "지우는 줄을 막음"
git -C "$D" commit -q --no-verify -m d2
git -C "$D" config color.ui always
t block app.conf "${P}=$V" "git 색 출력을 항상 켜 둔 사용자"
git -C "$D" config --unset color.ui; git -C "$D" config diff.noprefix true
t pass a.ts "  ${P}: string;" "diff.noprefix 사용자"
git -C "$D" config --unset diff.noprefix
t block "한글 폴더/.env" "A=1" "한글 폴더의 .env"
out="$(printf '%s\n' "x=1" "${P}=$V" > "$D/where.conf"; git -C "$D" add where.conf; cd "$D" && HARNESS_GIT_HOOK_MODE=1 bash "$HOOK" </dev/null 2>&1)"
case "$out" in *where.conf:2*) ok "걸린 곳을 파일:줄로 알림" ;; *) fail "걸린 곳을 알리지 않음" ;; esac
case "$out" in *"$V"*) fail "메시지에 값이 나옴" ;; *) ok "메시지에 값은 적지 않음" ;; esac

echo "▶ 7. 검사 자체가 실패하면 통과시키지 않음"
mkdir -p "$D/.bin"; printf '#!/bin/sh\nexit 2\n' > "$D/.bin/awk"; chmod +x "$D/.bin/awk"
echo "x=1" > "$D/e.conf"; git -C "$D" add e.conf
out="$(cd "$D" && PATH="$D/.bin:$PATH" HARNESS_GIT_HOOK_MODE=1 bash "$HOOK" </dev/null 2>&1)"; rc=$?
[ "$rc" -ne 0 ] && ok "awk 가 실패하면 막음" || fail "awk 가 실패했는데 통과"
case "$out" in *"검사하지 못함"*) ok "이유를 알림" ;; *) fail "이유를 알리지 않음" ;; esac

echo ""
echo "  결과: PASS=$PASS  FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
