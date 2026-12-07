---
name: plan-to-prod
description: Conduz uma mudança (feature, fix ou ajuste) do pedido ao deploy em fases com gates humanos — plano com critérios de aceite, desenvolvimento, validação de design/funcionalidade por você, testes feitos por um agente independente, smoke manual, entrega do código, ambientes (HML, PROD…) e atualização do contexto do projeto. Sem texto, retoma a entrega em andamento.
argument-hint: "[o que você quer] | status"
disable-model-invocation: true
---

# plan-to-prod

Uma mudança, do pedido ao ambiente. Conduza as fases em ordem e **pare em cada gate**
esperando resposta explícita do usuário. Nunca avance um gate por conta própria.

A skill é igual em todo projeto. O que muda de projeto para projeto fica no
`.claude/flow.json` (comandos, entrega, ambientes) e no contexto do projeto.

## Quem está envolvido e o padrão esperado

Todos aqui são seniores: o usuário, você e cada subagente. Isso vale para tudo que for
escrito, revisado ou testado:

- Siga o padrão do projeto: leia o `CLAUDE.md`, as skills do projeto e o código vizinho,
  e imite o exemplo vivo mais parecido. Não invente um estilo novo.
- Código bom, coeso e do tamanho do problema. Sem gambiarra, sem atalho que "funciona
  por enquanto", sem duplicar decisão, sem parâmetro ou import sem uso, sem
  comentário que repete o código. Comente só o porquê não óbvio.
- Se a opção limpa custa mais (mexer em outra camada, republicar uma função), diga e
  pergunte em vez de entregar o atalho em silêncio.
- Releia o próprio diff procurando cheiro antes de entregar.
- Trate o outro como par: aponte problema com evidência e proponha saída. Não reabra
  decisão já tomada sem fato novo.

**Ao delegar a qualquer subagente, copie esta seção inteira no prompt dele.**

## Regras que não mudam

1. Gate é resposta do usuário no chat. Silêncio, "ok" ambíguo ou pergunta não é aprovação.
2. Teste automático não substitui a validação humana. Os dois existem.
3. O testador nunca recebe o `plano.md`, o diff nem a conversa. A trava do agente
   (hook) bloqueia git, a pasta do fluxo e edição fora de arquivo de teste.
4. Todo ajuste pedido numa validação é gravado em `criterios.md` antes de seguir.
5. Cada ambiente é um gate separado. O sim para um não vale para o seguinte.
6. Nada de commit, push, PR, merge, migração, publicação de função ou deploy fora das
   fases 6 e 7, com ou sem hook para bloquear.
7. Falha não se contorna: reporte a saída real do comando e pare.
8. Ajuste ou feature nova: testar também o que já funcionava e pode ter sido tocado.
   No relato final, diga o que foi testado e o que não deu para testar.
9. Mudou código ou critério depois de um gate? O que foi validado deixa de valer:
   - critério mudou: volte à fase 3 e refaça 4 e 5;
   - só o código mudou (correção após teste ou smoke): refaça lint, typecheck, fase 4 e
     fase 5; refaça a fase 3 se mudou algo que o usuário já tinha visto;
   - mudou depois da entrega (fase 6): novo commit e novo gate de entrega.
   Registre o gate invalidado como `false` no `estado.json`.

## Estado

Tudo em `.claude/flow/<slug>/` do projeto (slug em kebab-case, até 5 palavras):

- `criterios.md`: o que deve ser verdade (comportamento, visual, limites). Sem implementação.
- `plano.md`: o "como", arquivos e etapas. Só o desenvolvimento lê.
- `regressao.md`: o que já funcionava e precisa continuar.
- `contexto-proposto.md`: diff proposto para a pasta de contexto, ou "sem mudança de contexto".
- `estado.json`: fase atual e gates passados. Atualize a cada transição.

```json
{ "slug": "cupom-aviso-checkout", "tipo": "feature", "fase": "intent_review",
  "gates": { "plan": true, "intent": false, "smoke": false, "delivery": false, "context": false },
  "ambientes": { "hml": "pendente", "prod": "pendente" } }
```

Fases: `planning`, `developing`, `intent_review`, `testing`, `smoke`, `delivery`,
`environments`, `context`, `done`. Cada ambiente passa por `pendente` → `subido` →
`validado` (esta última só quando o usuário disser que está certo).

## Configuração do projeto

Leia `.claude/flow.json`. Ele diz como este projeto roda e sobe:

```json
{
  "commands": { "lint": "", "typecheck": "", "test": "", "build": "" },
  "preview": { "start": "", "note": "como ver uma tela ou chamada com dados inventados" },
  "delivery": { "procedure": "branch, commit, PR, quem faz merge e quando; o que o merge dispara" },
  "environments": [
    { "name": "hml",  "procedure": "passos exatos de deploy e como conferir" },
    { "name": "prod", "procedure": "passos exatos, aprovações e armadilhas", "production": true }
  ],
  "regressionSuites": [],
  "context": ".claude/contexto",
  "testPathRegex": "regex extra de caminho de teste, além dos padrões comuns",
  "agents": { "executor": "executor", "testador": "testador" }
}
```

- `environments` é uma lista em ordem de promoção: pode ter um ambiente só ou vários.
  O último marcado `production` é o fim do caminho.
- `context` e `agents` são opcionais; os valores acima são os padrões.
- Se o arquivo não existir, **não improvise comandos, entrega nem deploy**: proponha um
  `flow.json` a partir do `CLAUDE.md` e do `package.json`, mostre ao usuário e só grave
  com o sim dele.

## Fase 0: iniciar ou retomar

- Com texto: crie o slug e a pasta, grave o pedido literal no `estado.json` e vá para a fase 1.
  Se `.claude/flow/` não estiver no `.gitignore`, proponha adicionar (é estado de trabalho).
- Sem texto: leia os `estado.json` em `.claude/flow/`. Se houver mais de uma entrega
  aberta, liste e pergunte qual retomar. Retome da fase gravada.
- `status`: mostre fase, gates e ambientes e pare.

## Fase 1: plano  → GATE: aprovar plano

1. Leia `projeto.md` da pasta de contexto e só o arquivo da área tocada, se existirem.
   Se o resumo contradisser o código, corrija o resumo agora, antes de planejar em cima do erro.
2. Explore o código afetado e confira as skills do projeto que se aplicam.
3. Classifique em `feature`, `fix` ou `ajuste` e grave em `tipo`. Em `fix`, o primeiro
   critério é a reprodução: como o bug aparece hoje e o que deve acontecer no lugar.
4. Escreva `criterios.md`, `plano.md` e `regressao.md` (liste o que a mudança pode quebrar).
5. Mostre os critérios e a regressão em linguagem de usuário, não o plano técnico.
   Pergunte: **aprova ou ajusta?**
6. Se for tela nova, avise que haverá uma prévia antes da implementação completa.

## Fase 2: desenvolvimento

- Delegue ao agente de implementação (`agents.executor`), item a item do `plano.md`. No
  prompt, inclua a seção "Quem está envolvido" e os `commands` do `flow.json`, dizendo que
  valem no lugar de quaisquer comandos padrão do agente. Revise o diff de cada item.
- Tela nova: entregue primeiro uma prévia e peça direção antes de seguir o resto.
- Ao fim de cada item rode lint e typecheck. Não rode os testes finais ainda.
- Problema fora do escopo do item: liste na entrega, não corrija.

## Fase 3: validação de intenção → GATE: "é isso que pedi?"

1. Dê ao usuário o que ele precisa para julgar, conforme o tipo de mudança: tela com dados
   inventados (`preview`), chamada de exemplo com a resposta, saída de um comando, etc.
   Passe o caminho, a captura ou o comando exato.
2. Liste cada critério com o que mostrar para conferir.
3. Pergunte: **é isso, ou o que muda?**
4. Se pedir mudança: atualize `criterios.md`, mostre o que mudou e volte à fase 2.
   Repita até aprovar.
5. Aprovada a intenção, grave `contexto-proposto.md`: o diff que faria na pasta de
   contexto, ou "sem mudança de contexto". Não aplique ainda.

## Fase 4: testes independentes

Dispare o agente `testador` (`agents.testador`) com **somente**, colados **no texto do prompt**:

- o conteúdo de `criterios.md` e de `regressao.md`, não os caminhos: a pasta do fluxo é
  vedada ao testador;
- como rodar os testes do projeto (`commands` do `flow.json`) e, se houver, `testPathRegex`;
- a seção "Quem está envolvido".

Ele escreve e roda os testes e devolve o resultado, mais o que ficou sem cobertura
(ex.: tela). Ele só consegue editar arquivo de teste. Se a trava bloquear algo, ele reporta
em vez de contornar.

Se um teste falhar, confronte com `criterios.md`:
- código errado: o agente de implementação corrige e o testador roda de novo;
- teste errado: o testador corrige o teste;
- critério ambíguo ou em conflito: pare e pergunte ao usuário.

Máximo de 3 voltas; depois pare e reporte.

## Fase 5: smoke manual → GATE: "quebrou algo?"

Gere um roteiro de poucos minutos com os passos de `regressao.md` mais o que os testes
não cobrem. Se a fase 3 não tocou em nada existente, o roteiro é mínimo.
Pergunte: **passou ou quebrou o quê?**

Se quebrou: registre em `regressao.md`, volte à fase 2 e aplique a regra 9.

## Fase 6: entrega do código → GATE: commit e PR

Com tudo validado, mostre o que será commitado (arquivos e mensagem) e a branch. Com o
sim, siga `delivery.procedure`. Não faça merge sem o sim explícito para isso. Se o merge
disparar deploy, diga qual antes de pedir o sim.

## Fase 7: ambientes → um GATE de subida e um de conferência por ambiente

Para cada ambiente de `environments`, na ordem:

1. Só suba se o anterior estiver `validado`. Pergunte se sobe; com o sim, siga a
   `procedure` do ambiente e grave `subido`.
2. Peça a conferência no ambiente. Grave `validado` só quando o usuário disser que está certo.
   Se estiver errado, pare e aplique a regra 9.
3. No ambiente `production`, antes de pedir o sim, confirme o que vai subir (funções,
   migrações, branch) e as armadilhas da `procedure`. Se falhar ou for revertido,
   **pare**: o contexto não muda.

## Fase 8: atualizar contexto e arquivar

Depois do ambiente `production` validado:

1. Mostre `contexto-proposto.md` e pergunte se algo mudou durante a subida e a conferência.
2. Ajuste o diff e aplique com o sim do usuário. Se isso exigir commit na branch principal,
   siga `delivery.procedure` e confirme antes se esse commit dispara algum deploy.
3. Arquive a pasta em `.claude/flow/_arquivo/<slug>/` e grave `done`.

Regras do contexto (pasta `context` do `flow.json`, padrão `.claude/contexto/`):

- `projeto.md` = visão geral, mapa das áreas e armadilhas gerais; um arquivo por área.
- Só entra o que o código não diz: o porquê, as armadilhas, decisões que não são acidente.
- Aponte para `docs/` quando já houver nota da área; não copie.
- Atualize no lugar: fato que mudou substitui o antigo, nunca se acrescenta no fim.
- Teto de uma página por arquivo de área; se passar, proponha dividir.
- Nada durável mudou (ajuste visual, correção pontual): registre "sem mudança de contexto".
- A entrega só é arquivada com o contexto resolvido. Se a sessão cair antes, a retomada lembra.

## Resumo final

Ao arquivar, diga em poucas linhas: o que foi entregue, o que foi testado, o que não deu
para testar, e o que ficou fora do escopo.
