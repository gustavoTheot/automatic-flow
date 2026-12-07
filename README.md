# plan-to-prod

Um fluxo para o Claude Code levar uma mudança (feature, fix ou ajuste) do pedido ao deploy,
com gates humanos e um testador que não vê o plano nem o diff.

```
/plan-to-prod quero que o botão de pagamento mostre o total com desconto
```

O Claude conduz as fases e **para em cada gate** esperando a sua resposta:

1. **Plano e critérios de aceite** → você aprova
2. **Desenvolvimento**
3. **Validação de intenção** ("é isso que pedi?", design e funcionalidade) → você aprova
4. **Testes independentes**, escritos por um agente que só recebe os critérios
5. **Smoke manual** curto → você aprova
6. **Entrega do código** (commit e PR) → você aprova
7. **Ambientes**, em ordem, com um gate de subida e um de conferência por ambiente
8. **Atualização do contexto** do projeto e arquivamento

Sem texto (`/plan-to-prod`), ele retoma a entrega em andamento a partir do `estado.json`.
`/plan-to-prod status` mostra fase, gates e ambientes.

## Instalação

Requisitos: Claude Code, `bash` e `jq`.

```bash
./install.sh
```

| Opção | Efeito |
|---|---|
| (nenhuma) | Copia os arquivos para `~/.claude`, com backup do que já existir e for diferente |
| `--link` | Cria links simbólicos para este repositório (bom para evoluir a skill) |
| `--uninstall` | Remove só o que o script instalou |
| `--no-test` | Não roda os testes da trava ao final |

Abra uma sessão nova do Claude Code depois de instalar: skills e agentes são lidos ao iniciar.

## O que é instalado

| Arquivo | Papel |
|---|---|
| `skills/plan-to-prod/SKILL.md` | A skill. Só é iniciada por você (`disable-model-invocation`) |
| `agents/testador.md` | O testador independente |
| `hooks/testador-guard.sh` | A trava do testador, ligada pelo `hooks:` do agente |
| `hooks/testador-guard.test.sh` | Testes da trava |

A skill usa também um agente de implementação (`executor` por padrão), que **não** vem aqui.
Troque o nome em `agents.executor` do `flow.json`, ou crie um agente com esse nome.

## Configuração por projeto

Cada projeto tem um `.claude/flow.json` (modelo em [`examples/flow.json`](examples/flow.json)):

| Campo | Para quê |
|---|---|
| `commands` | lint, typecheck, test, build do projeto |
| `preview` | como ver uma tela ou chamada com dados inventados |
| `delivery` | branch, commit, PR, merge e o que o merge dispara |
| `environments` | lista **em ordem de promoção**; um ambiente só ou vários; o último com `production: true` |
| `context` | pasta com o resumo do projeto (padrão `.claude/contexto`) |
| `testPathRegex` | regex extra de caminho de teste, além dos padrões comuns |
| `agents` | nomes dos agentes de implementação e de teste |

Se o arquivo não existir, a skill não improvisa: propõe um a partir do `CLAUDE.md` e do
`package.json` e só grava com o seu sim.

As entregas ficam em `.claude/flow/<slug>/` do projeto (a skill propõe colocar no `.gitignore`).

## Como a independência do testador é garantida

O testador recebe os critérios **colados no prompt**. O hook `testador-guard.sh`, ligado só
àquele agente, bloqueia:

- qualquer `git` (o diff não faz parte da entrada);
- a pasta `.claude/flow/` (plano e estado);
- edição de arquivo que não seja de teste, e comandos Bash que gravam arquivos;
- `grep` recursivo sem `--exclude-dir=.claude`, `find -exec`, `xargs` e buscas que ignoram `.gitignore`.

**Limite:** a trava protege contra descuido, não contra um adversário. Um `node -e` pode gravar
arquivo. E o testador ainda lê o código de produto para ligar os testes; o que ele nunca deve
usar para decidir o comportamento esperado é a implementação, só os critérios.

Testes da trava:

```bash
~/.claude/hooks/testador-guard.test.sh
```

## Estado do projeto

Testado: a trava (testes unitários e ao vivo, via subagente) e o testador numa fixture com bug
plantado. **Ainda não testado de ponta a ponta:** a skill inteira numa entrega real.
