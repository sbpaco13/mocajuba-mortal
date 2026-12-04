# Mocajuba Mortal no Roblox

Versão para o Roblox do jogo de carros de Mocajuba. A cidade é a mesma do jogo no navegador: mesmas ruas, casas, rio, igreja e prédios especiais (cidade nº 4242).

## Etapa 1: protótipo

- **Mapa:** a cidade inteira de Mocajuba, com ruas de asfalto, bloquete e piçarra, mais de 3 mil casas com telhado, postes, praças, cemitério, mercado, lago, o rio Tocantins e o mirante. Também tem a igreja matriz, o coreto, o letreiro MOCAJUBA, a Loja do Motociclista, a casa do Vô Bejo e o Comercial Lisboa.
- **Carro:** cada jogador entra direto num conversível inspirado na Lanora, com uma cor por jogador e o avatar à mostra no volante.
- **Vários jogadores:** todo mundo que entra no mesmo servidor anda na mesma cidade e pode bater nos outros.
- **Água:** quem cai no rio ou no lago volta para a rua mais próxima.

**Controles**
- Computador: `W A S D` ou as setas para dirigir, `R` para desvirar o carro.
- Celular e tablet: o direcional na tela dirige, e o botão "🔄 Desvirar" desvira o carro.

## Como abrir e testar

1. Instale o **Roblox Studio**, que é gratuito: https://create.roblox.com
2. Abra o Studio, clique em **File > Open from File** e escolha o arquivo `MocajubaMortal.rbxlx`.
3. Clique em **Play** (ou aperte F5). O mapa leva alguns segundos para ser montado e depois você aparece dentro do carro.
4. Para testar com mais de um jogador no mesmo computador, abra a aba **Test**, escolha **2 Players** em "Clients and Servers" e clique em **Start**.

## Como publicar para os sobrinhos jogarem

1. No Studio, clique em **File > Publish to Roblox**, dê um nome ao jogo e confirme.
2. Em **Home > Game Settings > Permissions**, deixe o jogo **Private** (só você) ou **Friends**, para só os amigos entrarem.
3. Para a criançada jogar pelo celular, adicione-os como amigos na sua conta Roblox, ou deixe o jogo público quando estiver pronto.

## Estrutura (para quem for mexer no código)

| Onde fica no Studio | Arquivo | O que faz |
|---|---|---|
| ReplicatedStorage > Config | `src/Config.lua` | Escala (1 m = 3,5 studs), gravidade e números do carro |
| ReplicatedStorage > MapData | `src/MapData.lua` | Dados do mapa exportados do jogo original |
| ServerScriptService > MapBuilder | `src/MapBuilder.server.lua` | Monta a cidade quando o servidor liga |
| ServerScriptService > CarService | `src/CarService.server.lua` | Cria o carro de cada jogador e senta o avatar |
| StarterPlayerScripts > CarClient | `src/CarClient.client.lua` | Física arcade do carro, rodas, velocímetro e botão de desvirar |

O arquivo `.rbxlx` é gerado a partir desses arquivos com o Rojo: `rojo build default.project.json -o MocajubaMortal.rbxlx`.
