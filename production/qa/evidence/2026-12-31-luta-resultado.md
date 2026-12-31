# Resultado no Studio: luta, mascotes, dourado e Hoje (2026-12-31)

| Teste | Resultado |
|---|---|
| Regras (Lune e dentro do Studio) | 697 passaram, 0 falharam |
| Salvamento simulado | tudo certo |
| Robô, tela de PC | 0 falhas (antes da correção do mascote) |
| Robô, celular simulado (Galaxy S22 Ultra) | 0 falhas, na rodada final |
| `Jogar.rbxl`, teclado e clique, tela de PC | presente, escorregão, golpe certo, captura segurando espaço e mascote funcionaram |

## Corrigido

- O mascote ficava 1,9 enterrado: usava altura 0, mas o terreno é mais alto. Agora mede o chão.
  O robô confere isso; a conferência falhou com o código antigo e passou com o novo.
- Robô: o golpe certo passou a ser testado de propósito e a fuga do Colosso só corre quando ele chega perto.
  A fuga falhou uma vez no celular; a causa provável é o próprio robô, mas não foi confirmada.

## Regra nova: todo monstro se debate ao menos uma vez

| Teste | Resultado |
|---|---|
| Regras (Lune) | 716 passaram, 0 falharam |
| Robô, tela de PC | 0 falhas, já com o mascote corrigido |
| Robô, celular simulado (iPhone 17 Pro) | 0 falhas |
| Dois jogadores na mesma corda | 0 falhas nas duas janelas |

Com força nível 18 em dobro, seis comuns (14 a 24 kg, três em cada tela) pararam em 75%, se debateram
e só então saíram. O robô confere isso em cada captura forte.

## Não testado

- Celular de verdade, avatar normal, sons e salvamento na Roblox.
- Trocar o dia (presente do dia seguinte) e completar as três missões dentro do Studio.
