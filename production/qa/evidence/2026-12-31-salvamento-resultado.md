# Resultado do salvamento real, no jogo privado (2026-12-31)

Regras em `design/puxe-o-monstro.md`. Jogo publicado como privado, com o acesso do Studio aos dados ligado.
Testado com o Play do Roblox Studio, tela de PC, um jogador.

| Dado | Ao parar | Ao rodar de novo |
|---|---|---|
| Moedas | 112 | 124 aos 12 s de Play, com renda de 1 por segundo |
| Monstro no cercado | Sapo de Meia | Sapo de Meia |
| Mascote | Sapo de Meia, andando junto | o mesmo, andando junto |
| Força | nível 2 | nível 2 |
| Presente do dia | já pego | já pego ("Volte amanhã") |
| Missão "Pegue 10 monstros" | não vista antes de parar (1 captura feita) | 1/10 |

- Terceira rodada, com o jogo aberto pela lista da nuvem: moedas (187), monstro, mascote e força continuavam lá.
- O aviso "Modo de teste: o progresso não será salvo" não foi visto em nenhuma das três rodadas.
- Nenhum erro de DataStore na Saída nem nos registros do Studio.
- Regras (Lune e dentro do Studio): 716 passaram, 0 falharam.

## Não testado

- O salvamento fora do Studio. O Studio usa um registro separado (`Jogadores_v1_Studio`): quem abrir pelo
  aplicativo Roblox começa do zero, e esse registro ainda não foi exercitado.
- Celular de verdade, dois servidores disputando os mesmos dados e queda do servidor no meio da partida.
- Compras com Robux: os passes e o produto não foram criados.

## Pendente

- O limite de jogadores por servidor está em 12 (padrão do Roblox). O jogo tem 8 cercados: ajustar para 8 na Central do Criador.
