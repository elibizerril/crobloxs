# Conta desbloqueada: avatar normal e sons (2026-12-31)

A conta voltou a carregar arquivos da Roblox no Studio: nenhum "User is moderated" e nenhum HTTP 403 na Saída.

| Teste | Resultado |
|---|---|
| Regras (Lune) | 716 passaram, 0 falharam |
| Robô com o avatar da conta (R15), tela de PC | 68 conferências, 0 falhas |
| Andar, pular e pegar a corda pelo teclado | funcionam, com as animações normais da Roblox |
| Sons | os 8 carregaram (IsLoaded e duração maior que zero) |

## Corrigido

- Quem pegava a corda ficava 2 blocos enterrado, com as pernas dentro do chão. O terreno é mais alto que o
  pedido no código; agora o servidor mede o chão. A conferência nova falhou com o código antigo (2,00) e
  passou com o novo (0,00).

## Sons

| Som no jogo | Arquivo | Duração |
|---|---|---|
| click | rbxasset://sounds/clickfast.wav | 0,29 s |
| tap | rbxasset://sounds/snap.mp3 | 0,42 s |
| coin, win, lose, warn, strike, giant | rbxasset://sounds/electronicpingshort.wav | 0,72 s |

Seis sons usam o mesmo arquivo em velocidades diferentes. Nenhum falhou, então nenhum foi trocado.

## Capturas

- `2026-12-31-avatar-corda-antes.jpg` e `2026-12-31-avatar-corda-depois.jpg`
- `2026-12-31-avatar-pulo.jpg`, `2026-12-31-avatar-mascote.jpg`

## Não testado

- Ouvir os sons: só foi conferido que carregam.
- Celular simulado e dois jogadores depois da correção da altura; celular de verdade.
- O boneco azul (`Jogar.rbxl`) depois da correção.
- Salvamento na Roblox: só funciona com o jogo publicado.
- Não existe pose de segurar a corda: os braços ficam soltos ao puxar.
