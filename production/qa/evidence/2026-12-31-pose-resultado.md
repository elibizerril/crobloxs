# Pose de quem puxa a corda: resultado no Studio

Data: 2026-12-31. Arquivo: `build/RoboAvatar.rbxl` (robô com o avatar R15 da conta), só no PC.

## O que mudou

- As mãos ficam ao alcance dos braços (`HANDS` em `src/client/Pose.luau`).
- A corda termina no meio das duas mãos e sai do lado certo da trave (antes apareciam duas cordas).
- O corpo balança menos ao puxar e se inclina mais quando o monstro se debate.
- Quem puxa fica um pouco mais longe da trave (`RopeRadius` de 21 para 22,2).

## Conferido

| O quê | Resultado |
|---|---|
| Distância das mãos até a corda | 0,75 antes, 0,33 depois (limite do robô: 0,55) |
| Pose entra ao pegar e some ao soltar | ok |
| Corpo volta a ficar reto | ok |
| Pés no chão | ok, enterrado 0,00 |
| `tests/run.luau` | 716 passaram, 0 falharam |
| `tests/save.luau` | tudo certo |
| Robô com uma pessoa | 1 falha, no som do clique (abaixo); repetido, 0 falhas |
| Robô com duas pessoas | 0 falhas nas duas telas |

Fotos: `2026-12-31-pose-lado-puxando.jpg`, `2026-12-31-pose-frente-puxando.jpg`, `2026-12-31-pose-segura.jpg`.

## Falhas vistas

- **Som do clique** (`clickfast.wav`): na última volta com uma pessoa não carregou em 8 s. Tinha carregado nas
  duas voltas anteriores. Repetido às 19:04 com uma só janela do Studio: 0 falhas, e o som carregou. A causa mais
  provável é o PC lento (o segundo som também demorou quase 5 s na volta que falhou), mas não foi confirmada.
- **Primeira volta com duas pessoas**: 2 e 3 falhas. Havia cinco janelas do Studio abertas e quase nenhuma
  memória livre, e a segunda pessoa pegou a corda 41 s depois da primeira. Com o mesmo código e só uma janela
  do Studio aberta antes do teste, passou tudo.

## Não conferido

- Celular e outros avatares.
- A distância das mãos com duas pessoas na mesma corda: o robô só mede isso com uma pessoa.
- O jogo privado ainda está com a pose antiga: esta versão não foi publicada.
