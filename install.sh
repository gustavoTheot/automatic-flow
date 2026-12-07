#!/usr/bin/env bash
# Instala a skill plan-to-prod, o agente testador e a trava dele em ~/.claude.
#
#   ./install.sh              copia os arquivos (faz backup do que já existir e for diferente)
#   ./install.sh --link       cria links simbólicos para este repositório (bom para desenvolver)
#   ./install.sh --uninstall  remove só o que este script instala
#   ./install.sh --no-test    não roda os testes da trava ao final
set -euo pipefail

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
dest="$HOME/.claude"
mode=copy
run_tests=1

for arg in "$@"; do
  case $arg in
    --link) mode=link ;;
    --uninstall) mode=uninstall ;;
    --no-test) run_tests=0 ;;
    -h|--help) sed -n '2,8p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "opção desconhecida: $arg" >&2; exit 2 ;;
  esac
done

files=(
  skills/plan-to-prod/SKILL.md
  agents/testador.md
  hooks/testador-guard.sh
  hooks/testador-guard.test.sh
)

if [[ $mode != uninstall ]] && ! command -v jq >/dev/null; then
  echo "jq é necessário (a trava do testador o usa). Instale e rode de novo." >&2
  exit 1
fi

stamp=$(date +%Y%m%d%H%M%S)

for f in "${files[@]}"; do
  src="$repo/claude/$f"
  target="$dest/$f"

  if [[ $mode == uninstall ]]; then
    if [[ -e $target || -L $target ]]; then rm "$target"; echo "removido: $target"; fi
    continue
  fi

  mkdir -p "$(dirname "$target")"
  if [[ -L $target ]]; then
    rm "$target"
  elif [[ -e $target ]]; then
    if cmp -s "$src" "$target"; then
      rm "$target"
    else
      mv "$target" "$target.bak-$stamp"
      echo "backup: $target.bak-$stamp"
    fi
  fi

  if [[ $mode == link ]]; then ln -s "$src" "$target"; else cp "$src" "$target"; fi
  echo "instalado: $target"
done

if [[ $mode == uninstall ]]; then
  rmdir "$dest/skills/plan-to-prod" 2>/dev/null || true
  echo "pronto. O flow.json e a pasta .claude/flow/ de cada projeto não foram tocados."
  exit 0
fi

chmod +x "$repo/claude/hooks/"*.sh
if [[ $run_tests -eq 1 ]]; then
  echo "testando a trava..."
  "$dest/hooks/testador-guard.test.sh"
fi

cat <<'MSG'

Instalado. Abra uma sessão nova do Claude Code (a lista de skills e de agentes é lida ao iniciar)
e, em cada projeto, crie o .claude/flow.json a partir de examples/flow.json.
Depois: /plan-to-prod <o que você quer>
MSG
