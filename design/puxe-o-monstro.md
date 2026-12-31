# Puxe o Monstro do Buraco: regras da primeira versão

Os números ficam em `src/shared/Config.luau` e `src/shared/Monsters.luau`. Este documento explica as regras.

## O jogo

Um buraco no centro do mapa, 6 cordas em volta e 8 cercados (um por jogador, 8 por servidor).

1. O jogador pega uma corda (`ProximityPrompt`). O servidor sorteia o monstro e não revela qual é.
2. Tocar em PUXAR soma a força do jogador. O monstro puxa de volta conforme o peso. Há 24 s de limite.
3. Outros jogadores podem ajudar na mesma corda (até 4). Quem pegou a corda fica com o monstro; cada ajudante recebe metade do prêmio em moedas.
   Se o tempo acabar, quem puxou ganha um consolo que cresce com a altura a que o monstro chegou. Se o dono soltar a corda, ninguém ganha.
4. O monstro vai para o cercado do dono e rende moedas por segundo. Cercado cheio: o jogo vende sozinho o de menor renda, contando o novo.
5. Moedas compram força e vagas. Fora do jogo, os monstros rendem 25% por até 2 horas.

## O que segura o jogador

Acrescentado depois de Eli jogar a primeira versão e achar pouco interativa.

- **Luta na puxada** (`Fight.luau`): o monstro fica calmo, avisa, se debate e cansa. Puxar enquanto ele se debate faz o dono perder 8% do peso. O primeiro toque quando ele cansa é um golpe certo e vale 7 toques; golpes seguidos aumentam os puxões. Quem segura o botão puxa mais devagar, sem errar nem acertar golpes. Um toque nunca sobe mais que uma parte do peso, para nenhum monstro sair na hora. Antes da primeira luta a puxada para em 75%, e chegar lá já faz o monstro se debater: todo monstro luta ao menos uma vez, até com força máxima.
- **Mascote** (`Pets.luau`): um monstro do cercado anda com o jogador e dá um poder: força, prêmio, velocidade, luta mais curta ou golpe mais forte. Ele continua rendendo e nunca é vendido sozinho. Nenhum poder muda o sorteio.
- **Fusão**: 3 iguais viram 1 dourado, que rende 5 vezes mais.
- **Álbum com efeito**: cada tipo descoberto aumenta toda a renda em 2%, e cada dourado em 3%.
- **Hoje** (`Today.luau`, `Daily.luau`): presente diário com sequência de 7 dias e 3 missões por dia, iguais para todos. Os dias 3 e 7 e as 3 missões completas dão um puxão dourado. Nada disso é sorteado nem vendido.

## Colosso

Chance de 0,2%, ou garantido quando a fúria do buraco chega a 60 capturas no servidor. Preso ou não, ele sai e persegue todos por 35 s. Quem é tocado volta ao início, sem perder nada. Quem escapa ganha moedas. Só existe um por vez.

## Loja (Robux)

- Passe: força em dobro.
- Passe: mais 6 vagas.
- Produto: força em dobro para o servidor todo por 5 minutos.

Não se vende sorte nem moedas. O sorteio (`Rules.pick`) não recebe força nem compras, e o álbum mostra a chance real de cada monstro. Com ID 0 em `Config.Products`, o botão mostra "Em breve" no jogo publicado e dá o item de graça só no Studio.

## Arquitetura

- `src/shared`: configuração, regras puras, textos (pt e en), aparência e montagem dos monstros.
- `src/server`: sessões das cordas, cercados, dados, loja, Colosso e mapa. O servidor decide tudo; o cliente só envia toques e pedidos.
- `src/client`: telas, efeitos e tradução.
- Dados: `DataStoreService` com trava de sessão. Sem acesso a dados no Studio, o jogo roda sem salvar e avisa.
- Compras: um único `ProcessReceipt`, que só confirma depois de salvar o `PurchaseId`.
- `rojo build` gera o arquivo `.rbxl` a partir de `default.project.json`.

## Situação

Escritos: regras, servidor, telas, mapa e testes das regras (`tests/`). Os testes das regras passam no Lune.
Jogado no Roblox Studio em 2026-12-31; o que foi e o que não foi testado está em `production/qa/evidence/`. Passos em `docs/COMO-TESTAR.md`.
