# Teste no Studio, 31/12/2026

Versão de teste (`test.project.json`) no Roblox Studio 0.751, neste PC.

| Teste | Resultado |
|---|---|
| Regras dentro do Studio | 423 passaram, 0 falharam |
| Partida do robô, tela de PC | 0 falhas |
| Partida do robô, celular simulado (iPhone XR) | 0 falhas |
| Dois jogadores na mesma corda | Dono ficou com o monstro; ajudante entrou. O prêmio do ajudante ainda precisa ser conferido |

O robô confere: pedidos inválidos, distância da corda, puxar, soltar, captura, cercado, renda, venda, força, vaga, loja no modo de teste, fúria, Colosso (pega e escapa) e queda no buraco.

## Não testado

- Avatar normal, animações e sons: a Roblox recusou esses arquivos (HTTP 403) para a conta usada.
- Salvamento no banco da Roblox: só com um banco simulado, em `tests/save.luau`.
- Compras reais e celular de verdade.
- Depois da última foto, o Colosso passou a sair de frente para o ponto de início; isso ainda não foi visto no Studio.
