#!/usr/bin/env bash
# Trava do agente testador (plan-to-prod): ele não vê o plano nem o diff e só edita teste.
# Exit 2 bloqueia a chamada e devolve o motivo ao agente.
input=$(cat)
tool=$(jq -r '.tool_name // ""' <<<"$input")

deny() { echo "testador bloqueado: $1" >&2; exit 2; }

TEST_PATH='\.(test|spec)\.[A-Za-z0-9]+$|(^|/)(__tests__|tests?|e2e)/|(^|/)test_[^/]*\.py$|_test\.(go|py|ts|js)$'
cwd=$(jq -r '.cwd // ""' <<<"$input")
extra=$(jq -r '.testPathRegex // empty' "${cwd:-.}/.claude/flow.json" 2>/dev/null)
[[ -n $extra ]] && TEST_PATH="$TEST_PATH|$extra"

case "$tool" in
  Bash)
    cmd=$(jq -r '.tool_input.command // ""' <<<"$input")
    [[ $cmd =~ (^|[^[:alnum:]_./-])git([[:space:]]|$) ]] && deny "git é vedado (o diff não faz parte da sua entrada)."
    [[ $cmd == *"claude/flow"* ]] && deny "a pasta do fluxo é vedada; os critérios vieram no prompt."
    word='(^|[^[:alnum:]_./-])'
    [[ $cmd =~ ${word}(grep|egrep|fgrep)[[:space:]] && ( $cmd =~ [[:space:]]-[A-Za-z]*[rR] || $cmd == *--recursive* || $cmd == *--dereference-recursive* || $cmd =~ -d[[:space:]]*recurse ) \
      && ! $cmd =~ --exclude-dir[=[:space:]]+[\'\"]?(\.claude|flow) ]] \
      && deny "grep recursivo entraria na pasta do fluxo; acrescente --exclude-dir=.claude ou use rg."
    [[ $cmd =~ ${word}(rg|ag|ack)[[:space:]] && ( $cmd == *--no-ignore* || $cmd == *--hidden* || $cmd == *--unrestricted* || $cmd =~ [[:space:]]-u+([[:space:]]|$) ) ]] \
      && deny "busca que ignora .gitignore e arquivos ocultos é vedada."
    [[ $cmd =~ ${word}find[[:space:]] && $cmd =~ [[:space:]]-(exec|execdir|ok|delete)([[:space:]]|$) ]] && deny "find com -exec/-delete é vedado."
    [[ $cmd =~ ${word}xargs([[:space:]]|$) ]] && deny "xargs é vedado."
    stripped=${cmd//2>&1/}
    stripped=$(sed -E 's#[0-9&]?>+[[:space:]]*(/dev/null|&[0-9])##g' <<<"$stripped")
    stripped=${stripped//=>/}; stripped=${stripped//->/}; stripped=${stripped//>=/}
    [[ $stripped == *">"* ]] && deny "redirecionamento de saída é vedado; crie testes com Write/Edit."
    [[ $cmd =~ sed[[:space:]]+(-[A-Za-z]*i|--in-place) ]] && deny "edição in-place é vedada; use Edit em arquivo de teste."
    [[ $cmd =~ (^|[;\&\|\(]|[[:space:]])(rm|mv|cp|tee|patch|truncate|dd)([[:space:]]|$) ]] && deny "comando que altera arquivos é vedado no Bash."
    ;;
  Read|Grep|Glob|Edit|Write)
    refs=$(jq -r '[.tool_input.file_path, .tool_input.path, .tool_input.pattern, .tool_input.glob] | map(select(type == "string")) | .[]' <<<"$input")
    [[ $refs == *"claude/flow"* ]] && deny "a pasta do fluxo é vedada; os critérios vieram no prompt."
    ;;
esac

case "$tool" in
  Edit|Write)
    file=$(jq -r '.tool_input.file_path // ""' <<<"$input")
    [[ $file =~ $TEST_PATH ]] || deny "só arquivos de teste podem ser editados (recebi: $file). Se o código está errado, reporte."
    ;;
esac
exit 0
