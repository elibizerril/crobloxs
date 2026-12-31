# Como testar o Puxe o Monstro do Buraco

## Abrir

1. Abra o **Roblox Studio** e entre com a sua conta.
2. Vá em **File > Open from File** e escolha `C:\PROJETOS\GAMES\crobloxs\build\PuxeOMonstro.rbxl`.
3. Aperte **F5** (Play). Para parar, **Shift+F5**.

O aviso "Modo de teste: o progresso não será salvo" é normal enquanto o jogo não estiver publicado.

## O que conferir

| Faça | Deve acontecer |
|---|---|
| Ande até o buraco e aperte **E** perto de uma corda | O personagem para virado para o buraco e aparece o botão PUXAR |
| Clique rápido em PUXAR (ou use espaço) | A barra enche e um vulto sobe do buraco |
| Pare quando aparecer **SEGURA!** e clique assim que aparecer **AGORA!** | Aparece "GOLPE CERTO!" e a barra dá um salto |
| Continue clicando durante **SEGURA!** | Aparece "Escorregou!" e a barra desce |
| Abra **Hoje** e pegue o presente | As moedas entram e o botão muda para "Volte amanhã" |
| Abra **Cercado** e clique em **Levar** | O monstro passa a andar com você |
| Com 3 iguais, clique em **Fundir 3** | Eles viram um dourado |
| Encha a barra | O monstro aparece, você ganha moedas e ele vai para o seu cercado |
| Abra **Cercado** e venda um monstro | Ele some do cercado e as moedas entram |
| Abra **Força** e compre um nível | O preço sai das moedas e o puxão fica mais forte |
| Abra **Álbum** | Os que você pegou aparecem coloridos, com a chance de cada um |
| Abra **Loja** e clique num preço | Aparece a janela de compra do Roblox. No Studio é um teste e não gasta Robux: confira o aviso antes de confirmar |

## Atalhos de teste

Com o jogo rodando, troque a visão para **Server** (botão Client/Server) e cole na **Command Bar**:

- Ganhar moedas: `workspace:SetAttribute("TesteMoedas", 100000)`. Para repetir, mude o número.
- Chamar o Colosso: `workspace:SetAttribute("TesteColosso", true)`. A próxima corda traz ele; solte a corda e corra.

Esses atalhos não existem no jogo publicado.

## Dois jogadores e celular

- **Dois jogadores:** na aba **Test**, escolha 2 jogadores em Clients and Servers e clique em Start. Faça um pegar a corda e o outro ajudar.
- **Celular:** na aba **Test**, clique em **Device** e escolha um telefone.

## Jogar sem o avatar

Se o avatar não carregar, use `build/Jogar.rbxl`: é o mesmo jogo, do zero, com um boneco azul no lugar do avatar.

```powershell
.\.tools\rojo\rojo.exe build jogar.project.json -o build/Jogar.rbxl
```

## O robô que joga sozinho

Há uma versão de teste com um robô que joga a partida inteira e escreve o resultado na Saída. Ela não entra no jogo de verdade. Gere e abra `build/Teste.rbxl`:

```powershell
.\.tools\rojo\rojo.exe build test.project.json -o build/Teste.rbxl
```

- **F5:** joga em cerca de 2 minutos. No fim deve aparecer `ROBO FIM: 0 falhas` (filtre a Saída por `ROBO`).
- **Servidor e clientes, com 2 pessoas:** os dois robôs puxam a mesma corda.

O boneco azul é só do teste, feito sem arquivos da Roblox. As fotos ficam em `production/qa/evidence`.

## Antes de publicar

Regras do Roblox conferidas em dezembro de 2026 na documentação oficial (create.roblox.com/docs); podem mudar.

- **Privado:** todo jogo novo nasce assim. Dá para convidar até 10 amigos em **File > Invite early testers**.
- **Público para 16 anos ou mais:** conta em dia, idade verificada (rosto ou documento) e a pergunta de conteúdo restrito do questionário.
- **Menores de 16:** além disso, verificação em duas etapas, questionário completo, 2 meses seguidos de assinatura ou taxa de 1.000 Robux, e avaliação do Roblox depois de um período com jogadores 16+.

Passos:

1. Publique como **privado** e, nas configurações do jogo, deixe **8 jogadores por servidor**. São 8 cercados.
2. Ligue **Enable Studio Access to API Services** em Experience Settings > Security para testar o salvamento.
3. Os dois passes e o produto já existem, e os IDs estão em `Products`, em `src/shared/Config.luau`. Com ID 0, o jogo publicado mostra "Em breve".
4. Gere o arquivo de novo (abaixo).

## Mudar e gerar de novo

Os números do jogo ficam em `src/shared/Config.luau` e `src/shared/Monsters.luau`. Na pasta do projeto:

```powershell
.\.tools\lune\lune.exe run tests/run.luau
```

```powershell
.\.tools\rojo\rojo.exe build -o build/PuxeOMonstro.rbxl
```

O primeiro confere as regras e o segundo gera o arquivo. Se mexer no salvamento, rode também `tests/save.luau`. `.tools` não vai para o GitHub: em outro PC, baixe o Rojo (rojo-rbx/rojo) e o Lune (lune-org/lune) das páginas oficiais.
