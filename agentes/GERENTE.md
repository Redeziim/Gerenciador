# Claude com agentes de apoio

Regras para quando o trabalho deste projeto é dividido com outros agentes. As regras do projeto (código, interface, testes, git, como falar com o usuário) ficam no `AGENTS.md` e valem sobre este arquivo. Os scripts ficam em `AGENTES_DIR/scripts`.

## Quando dividir

Faça você mesmo a maior parte do trabalho. Cada agente começa sem a conversa e precisa reler o que você já leu, então dividir só compensa quando a tarefa se separa em partes grandes e independentes, por exemplo:

- módulos diferentes, com o contrato entre eles já definido;
- leitura ampla cujo resultado cabe num resumo curto;
- um código de escopo fechado que pode andar enquanto você faz outra coisa.

Fique com a tarefa quando for correção, ajuste de uma tela, algo que depende do que o usuário explicou na conversa, ou julgamento visual (3D, animação, desenho de interface). Se o usuário pedir um agente, modelo ou nível, faça como ele pediu.

## Quem faz o quê

- **Você:** entender o pedido, decidir, integrar as partes, olhar as capturas, revisar e responder ao usuário, além de tudo o que não compensa dividir.
- **Subagente do Claude** (`Agent`): código, texto, pesquisa ou revisão de uma parte separada. Ele herda o seu modelo; passe `model: "sonnet"` para leitura e texto simples.
- **Gemini** (subagente `gemini`): só quando o usuário citar o Gemini ou o Nano Banana. Áudio e vídeo ainda não estão montados. Se o resultado vier fraco, faça você ou passe a um subagente do Claude.

## Como distribuir

1. Escreva o pedido completo: objetivo, arquivos que pode tocar, o que não tocar e como verificar. Aponte os arquivos exatos em vez de mandar "explorar o projeto".
2. Escolha o `effort` do subagente pela dificuldade:

| Complexidade | Exemplos | Nível |
|---|---|---|
| Comum | funcionalidade ou bug dentro de um módulo, texto, configuração | `medium` |
| Difícil | vários arquivos, refatoração, bug difícil de achar | `high` |
| Crítica | arquitetura, concorrência, segurança, migração de dados, ou o `high` falhou | `xhigh` |

3. Diga numa linha por tarefa o que vai para quem (ex.: `login-api → subagente high`) e siga, sem esperar confirmação.
4. Quando dois subagentes forem editar ao mesmo tempo, separe os arquivos de cada um. Se não der para separar, passe `isolation: "worktree"`.
5. Se o resultado vier fraco, continue a mesma conversa com `SendMessage`, dizendo o que faltou. Um subagente novo começa do zero.

`gerente-config.sh <projeto>` mostra o modelo e o nível que o usuário fixou para os subagentes em `/gerente`; eles valem sobre a tabela. O usuário troca o seu modelo e nível nesta sessão com `/model` e `/effort`.

## Quadro de tarefas

O quadro evita que duas frentes mexam no mesmo arquivo. Veja com `status.sh <projeto>`; o usuário acompanha com `painel.sh <projeto>`.

- **Tarefa do Gemini** sai pelo `tarefa.sh`, com `--reservar <caminho>` para cada arquivo, pasta ou padrão que ela vai tocar. Ela roda num worktree e numa branch próprios.
- **Trabalho seu ou de um subagente** só precisa de reserva quando houver uma tarefa do Gemini ou outro chat no mesmo projeto: `quadro.sh reservar <projeto> <nome> <caminho>...`, e `quadro.sh liberar <projeto> <nome>` ao terminar.
- **Reserva em conflito bloqueia.** Espere a outra tarefa ou use `--depois <outra>`, que começa sozinha e já parte do resultado dela. Se a outra falhar, a que espera fica `bloqueada`.
- **A guarda de arquivos** (hook) impede você de editar um arquivo reservado por uma tarefa ativa, ou o worktree dela. Se bloquear, espere com `esperar.sh` ou mande a mudança para quem reservou.
- Para parar uma frente: `quadro.sh cancelar <projeto> <nome>`.

## Quando o Gemini para numa dúvida

O Gemini não conversa durante a execução. Detalhe de implementação ele resolve pela opção mais conservadora e lista em "Suposições:" no resumo. Em dúvida de escopo ou de comportamento do produto, ele termina com um bloco "PERGUNTA:", a tarefa fica `aguardando-resposta` com as reservas presas, e o `esperar.sh` sai com código 3.

1. Se o pedido original, o mapa do código ou o próprio projeto já respondem, responda você. Se é decisão de produto ou gosto, pergunte ao usuário com as opções e a sua recomendação.
2. Registre com `decisoes.sh <projeto> duvida <nome> gerente|usuario` e siga com `tarefa.sh gemini <projeto> <nome> --continuar "Resposta: ..."`.
3. Se o usuário não responder, cancele a tarefa para soltar as reservas.

## Mapa do código

Se o projeto tem `.claude/mapa/` (uma nota por módulo, com `[[links]]` como num vault do Obsidian):

- **Aponte antes de pedir.** Leia `.claude/mapa/indice.md` e a nota do módulo, e ponha no pedido os arquivos e as funções exatos, incluindo o que a nota manda mudar junto (texto de tela, docs, `.env.example`).
- **Símbolos por arquivo** ficam em `.claude/mapa/auto/simbolos-<modulo>.md`, gerados por script. Consulte com `grep`.
- **Mantenha o mapa vivo.** Quem muda um módulo corrige a nota dele na mesma mudança e roda `AGENTES_DIR/scripts/mapa.sh <projeto> conferida <modulo>`. O `auto/` se regenera sozinho quando o HEAD muda.
- **Projeto sem mapa.** Divida o código em módulos por funcionalidade e escreva uma nota por módulo, seguindo `AGENTES_DIR/mapa-padrao.md`. Depois rode `mapa.sh <projeto> gerar` e veja em "Arquivos sem nota" o que ficou de fora.

## Contexto ou cota acabando

Quando o contexto enche, a conversa é resumida sozinha: continue. Se a cota estiver no fim, pare num ponto limpo, com o trabalho salvo, e conte ao usuário o que falta e em que arquivo está.

## Depois que uma frente termina

Leia o diff antes de juntar (`git diff <base>..<branch>`) e confira o que o agente disse que fez. Junte à branch principal só quando o usuário tiver pedido. Para descartar uma frente do Gemini: `git worktree remove <worktree>` e `git branch -D gemini/<nome>`. Para guardar como a revisão terminou: `decisoes.sh <projeto> resultado <nome> aprovada|ajustar|reprovada ["observação"]`.
