# Itens da loja e atualização do jogo privado (31/12/2026)

Jogo: Puxe o Monstro do Buraco, Place 73932912218421, privado, até 8 pessoas. Atualizado às 19:57 e aberto da nuvem em seguida (versão 3).

| Item | Tipo | ID | Preço |
|---|---|---|---|
| Força em dobro | passe | 2135883699 | 149 Robux |
| Cercado gigante | passe | 2136087308 | 99 Robux |
| Puxão gigante | produto | 3757508181 | 49 Robux |

Preços gerenciados desligados nos três.

## Testado

- `tests/run.luau`: 716 passaram. `tests/save.luau`: tudo certo, com 7 conferências novas da entrega: recibo repetido, em outro servidor, compra sem gravação e produto desconhecido.
- Robô no Studio, arquivo local: 0 falhas, com o efeito dos três itens. A primeira rodada teve 1 falha: a conta que criou os passes já é dona deles, então as 6 vagas vinham desde o começo e o teste não contava com isso. Corrigido no robô.
- Jogo aberto da nuvem no Studio:
  - `loja-precos`: Puxão gigante por 49 Robux; os dois passes como "Você já tem".
  - `loja-aviso-teste`: "Esta é uma compra de teste. Nada será cobrado da sua conta."
  - `loja-compra-entregue`: a compra de teste deu 5 minutos de força em dobro, uma vez.
  - `loja-cercado-12-vagas`: 12 vagas com o Cercado gigante.
  - `loja-pose-na-nuvem`: pose nova na corda.
  - `loja-reinicio`: ao entrar de novo, a compra não foi entregue outra vez e as moedas continuaram salvas.

## Não testado

- Compra dos dois passes pela janela do Roblox: a conta do dono já os possui. Falta uma conta que não os tenha.
- O preço dos dois passes dentro do jogo, pelo mesmo motivo. Na Central do Criador estão certos.
- Compra real com Robux, celular, e o jogo pelo aplicativo normal do Roblox.