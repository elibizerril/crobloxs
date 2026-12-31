# Teste no Studio, 31/12/2026

Versão de teste (`test.project.json`) no Roblox Studio 0.751, neste PC.

| Teste | Resultado |
|---|---|
| Regras dentro do Studio | 423 passaram, 0 falharam |
| Partida do robô, tela de PC | 0 falhas |
| Partida do robô, celular simulado (iPhone XR) | 0 falhas |
| Dois jogadores na mesma corda | 0 falhas nas duas janelas; dono ficou com o monstro e ajudante recebeu o prêmio |
| Arquivo final `PuxeOMonstro.rbxl` | Abre e mostra mapa e telas; o avatar não aparece com a conta usada |
| `Jogar.rbxl` (boneco azul), com teclado e clique | Andar, pegar com E, puxar com clique e espaço (tocando e segurando), soltar, vender, comprar força e renascer funcionaram |

O robô confere: pedidos inválidos, distância da corda, puxar, soltar, captura, cercado, renda, venda, força, vaga, loja no modo de teste, fúria, Colosso (pega e escapa) e queda no buraco.

## Não testado

- Avatar normal, animações e sons: a Roblox recusou esses arquivos (HTTP 403) para a conta usada.
- Salvamento no banco da Roblox: só com um banco simulado, em `tests/save.luau`.
- Compras reais e celular de verdade.
