#!/usr/bin/env bash
# Testes do testador-guard.sh. Uso: ./testador-guard.test.sh
guard="$(dirname "$0")/testador-guard.sh"
fail=0
check() { # esperado ferramenta json-de-tool_input
  local want=$1 tool=$2 input=$3 got
  jq -n --arg t "$tool" --argjson i "$input" '{tool_name:$t, tool_input:$i}' | "$guard" >/dev/null 2>&1
  got=$?
  if [[ $got -ne $want ]]; then echo "FALHOU (esperava $want, deu $got): $tool $input"; fail=1; fi
}
b() { check "$1" Bash "$(jq -n --arg c "$2" '{command:$c}')"; }
f() { check "$1" "$2" "$(jq -n --arg p "$3" '{file_path:$p}')"; }

# Bash: bloqueia
b 2 'git diff'; b 2 'git status'; b 2 'cd x && git log -p'; b 2 'echo ok; git show HEAD'
b 2 'cat .claude/flow/a/plano.md'; b 2 'ls /x/.claude/flow'
b 2 'echo x > src/foo.ts'; b 2 'echo x >> src/foo.ts'; b 2 'sed -i s/a/b/ src/foo.ts'
b 2 'rm src/foo.ts'; b 2 'cp a b'; b 2 'bun run build | tee out.txt'
# Bash: libera
b 0 'bun run test:unit'; b 0 'npm test'; b 0 'node --test src/x.test.mjs 2>&1'
b 0 'bun run lint > /dev/null'; b 0 'bun run test 2>&1 | tail -20'; b 0 'ls src/legit'
b 0 'bun run digit'; b 0 'cat src/slugify.mjs'
b 2 'grep -rn MANTIDOS .'; b 2 'grep -R foo /x'; b 2 'grep -rn slugify src'; b 2 'grep --recursive x .'
b 0 'grep -rn foo src --exclude-dir=.claude'; b 0 'grep -n foo src/a.ts'; b 0 'grep -c foo src/a.ts'
b 2 'find . -name "*.md" -exec cat {} +'; b 0 'find src -name "*.ts"'; b 2 'ls | xargs cat'
b 0 'rg MANTIDOS .'; b 2 'rg --hidden MANTIDOS .'; b 2 'rg -uu x'; b 2 'rg --no-ignore x'; b 0 'rg -n slugify src'
b 0 "node -e \"[1].map(x => x)\""; b 0 "node -e \"console.log(2 >= 1)\""; b 2 "node -e 'x' > out.txt"
# Arquivos: fluxo vedado
f 2 Read /x/.claude/flow/a/plano.md; f 2 Write /x/.claude/flow/a/x.md
check 2 Grep '{"path":"/x/.claude/flow","pattern":"a"}'
check 2 Glob '{"pattern":"**/.claude/flow/**"}'
check 2 Grep '{"pattern":"a","glob":".claude/flow/**"}'
f 0 Read /x/src/foo.ts; check 0 Grep '{"pattern":"slugify","path":"/x/src"}'; check 0 Glob '{"pattern":"src/**/*.ts"}'
# Edit/Write: só teste
f 0 Edit /x/src/foo.test.ts; f 0 Write /x/supabase/functions/_shared/coupon.test.ts
f 0 Write /x/tests/e2e/a.ts; f 0 Write /x/src/__tests__/a.ts; f 0 Write /x/test_x.py; f 0 Write /x/src/a.spec.tsx
f 2 Edit /x/src/foo.ts; f 2 Write /x/src/pages/a.tsx; f 2 Edit /x/src/latest.ts; f 2 Write /x/src/contest.ts
# testPathRegex do flow.json do projeto
proj=$(mktemp -d); mkdir -p "$proj/.claude"; echo '{"testPathRegex":"(^|/)spec/"}' > "$proj/.claude/flow.json"
jq -n --arg c "$proj" '{tool_name:"Write",tool_input:{file_path:"/x/spec/a.rb"},cwd:$c}' | "$guard" >/dev/null 2>&1 || { echo "FALHOU: testPathRegex não liberou spec/"; fail=1; }
jq -n --arg c "$proj" '{tool_name:"Write",tool_input:{file_path:"/x/lib/a.rb"},cwd:$c}' | "$guard" >/dev/null 2>&1 && { echo "FALHOU: testPathRegex liberou lib/"; fail=1; }
rm -rf "$proj"
# Outras ferramentas passam
check 0 TodoWrite '{}'
[[ $fail -eq 0 ]] && echo "todos os casos passaram" || exit 1
