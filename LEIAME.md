# CLAD Assistente: manual completo

Assistente de coleta, de Alfaiataria, de Alquimia, de Ferraria e de Pesca para o WoW Forever: ervas, minérios, couro, panos e peixes. Criado por CLAD Holland.

A apresentação está no [README.md](README.md), o que mudou em cada versão no [CHANGELOG.md](CHANGELOG.md) e as fontes e licenças no [CREDITOS.md](CREDITOS.md).

## O que faz

- **Janela com as artes do jogo.** As abas ficam numa coluna à esquerda, com ícone. Cada aba tem no alto uma pintura das telas de carregamento do jogo, as fichas mostram o desenho da profissão e a perícia aparece na barra animada do jogo. As artes são pedidas ao próprio jogo: nenhuma vem com o addon.
- **Tooltip do minimapa e do mundo.** Com "Rastrear Ervas" ou "Encontrar Minerais" ligado, passe o mouse no ponto dourado do minimapa (ou na erva / no veio no mundo). O tooltip ganha uma linha curta com a perícia exigida, por exemplo `Herborismo 150 (faltam 15)`, na cor da dificuldade:
  - **vermelho**: ainda não dá para coletar;
  - **laranja**: a perícia sempre sobe;
  - **amarelo**: sobe quase sempre;
  - **verde**: sobe às vezes;
  - **cinza**: não sobe mais.

  **No minimapa, pela posição.** O cliente Forever entrega aos addons o nome do ponto dourado como texto secreto: o jogo mostra, mas nenhum addon consegue ler. Por isso, no minimapa, o addon descobre o nó pela posição:
  - calcula onde o mouse está no mundo;
  - procura ali os pontos de spawn conhecidos, só do tipo que você rastreia.

  Nos minérios, estanho, prata e ferro costumam nascer no mesmo lugar. Aí aparecem até três linhas com o nome de cada um, por exemplo `Tin Vein: Mineração 65`, a mais provável primeiro. Se o ponto não está na base de pontos conhecidos, não aparece linha. Mas cada nó que você colhe num lugar novo entra na base e passa a ser reconhecido. As ervas e os veios do mundo são reconhecidos pelo nome, como antes.
- **Criaturas.** Nos cadáveres esfoláveis, e nas feras vivas se você tem Esfolamento, aparece a perícia de Esfolamento exigida pelo nível da criatura.
- **Aba "Onde farmar".** Lê as profissões de coleta do personagem e lista os mapas com mais pontos de spawn de recursos que ainda sobem a sua perícia. Também mostra qual é o próximo nó novo. Clique num mapa da lista para ver, ao lado, o mapa da zona com cada ponto na cor da dificuldade e a legenda com a quantidade de cada recurso. O botão **Abrir no mapa** (ou o botão direito na lista) abre o mapa-mundi na zona.
- **Aba "Recursos".** Catálogo de ervas, minérios e couros. Para cada um mostra:
  - a perícia exigida e as cores;
  - o que o nó dá, com a % de cada item;
  - onde encontrar;
  - o preço na Casa de Leilões;
  - o que dá para criar com ele, agrupado por profissão. As receitas que o personagem já conhece aparecem com ✓.

  Nos minérios, a lista também segue a barra: Minério de Cobre → Barra de Cobre → receitas que usam a barra.
- **Aba "Panos".** Os panos tratados como recurso de coleta: Linen, Wool, Silk, Mageweave, Runecloth, Felcloth, Mooncloth e as quatro sedas de aranha. Para cada um mostra:
  - de que criaturas cai e a faixa de nível, na cor do seu nível (verde: a sua faixa; vermelho: acima; cinza: abaixo);
  - as melhores zonas e masmorras, com a taxa média de drop e as criaturas que mais dão. Clique para abrir o mapa;
  - as melhores criaturas uma a uma, com nível, zona e taxa. Marca as elites e as que só uma facção pode atacar;
  - quantos panos você já pegou e onde;
  - o rolo: quantos panos vão em cada um e se compensa fazer o rolo;
  - no Felcloth e no Mooncloth: o lucro de cada recarga de Mooncloth e os Poços da Lua;
  - o preço e o que dá para criar com o pano, seguindo até o rolo (Silk Cloth → Bolt of Silk Cloth → receitas que usam o rolo).
- **Aba "Alfaiataria".** Quatro listas:
  - **Rota:** a rota dos guias de 1 a 300, passo a passo, com o treinamento de cada nível. Cada passo mostra as criações esperadas e o custo pelos preços do seu reino;
  - **Barato:** o que sobe a sua perícia mais barato agora. A conta é o custo por ponto: materiais, menos o que sobra, dividido pela chance de subir;
  - **Lucro:** o que dá lucro vender na Casa de Leilões (preço, menos 5%, menos os materiais) e as receitas que os guias indicam para ganhar ouro;
  - **Receitas:** todas as 415 receitas, na cor da sua perícia, com ✓ nas que você conhece.

  O detalhe de cada receita mostra:
  - as cores e a chance de subir;
  - onde aprender: o treinador, vendedor ou missão certo para o seu personagem (veja abaixo);
  - os materiais, com o custo de cada um (do leilão, do vendedor ou fazendo o rolo);
  - o valor no leilão, o lucro e o custo por ponto.

  Clique num pano ou rolo para ir à aba Panos. A chance de subir segue a conta do Classic: laranja sempre sobe; do amarelo ao cinza a chance cai em linha reta, (cinza − perícia) / (cinza − amarelo).
- **Aba "Alquimia".** O mesmo guia da Alfaiataria, para a Alquimia: **Rota** de 1 a 300 com os três treinamentos e o custo de cada passo, **Barato**, **Lucro** e **Receitas** (as 181 do Forever). Funciona também para quem ainda não tem a profissão: a rota mostra quanto custa começar. A ficha de cada receita mostra ainda:
  - quanto custa a receita no vendedor e a reputação que ele pede;
  - de que criaturas ela cai, quando são poucas;
  - o que a criação pede além dos materiais (Philosopher's Stone, Fermenter, Alchemy Laboratory) e a recarga. Arcanite, Legionite e as transmutações de elementos dividem a mesma recarga;
  - os óleos (Blackmouth, Fire e Stonescale) pelo mais barato: comprar no leilão ou fazer com o peixe.

  Clique numa erva para ir à aba Recursos e num peixe para ir à aba Pesca. Quando ninguém confirmou de onde vem uma receita, a ficha diz isso.
- **Aba "Ferraria".** O mesmo guia, para a Ferraria: **Rota** de 1 a 300 com os três treinamentos e o custo de cada passo, **Barato**, **Lucro** e **Receitas** (as 431 do Forever). Funciona também para quem ainda não tem a profissão. A ficha de cada receita mostra ainda:
  - quem ensina, vende ou dá o plano ao seu personagem. O treino de Artesão é só com Brikk Keencraft, em Booty Bay;
  - quanto custa o plano no vendedor, em ouro, Merchant's Favor ou outra moeda, e a reputação que ele pede;
  - de que criaturas ele cai, quando são poucas, e se ele se vincula a quem pega (aí não vai para o leilão);
  - o que a criação pede além dos materiais: uma bigorna, a Black Anvil, uma Master Forge, o Blacksmith Hammer na bolsa ou uma especialização (Armorsmith, Weaponsmith e as três de armas);
  - as pedras de amolar (Rough a Dense) pelo mais barato: comprar no leilão ou fazer.

  Clique num minério ou numa barra para ir à aba Recursos. Quando ninguém confirmou de onde vem um plano, a ficha diz isso.
- **Aba "Pesca".** Como treinar e subir Pesca de 1 a 300, e o que fazer depois. Quatro listas:
  - **Rota:** abre no passo em que o seu personagem está e anda sozinha quando você treina ou muda de faixa. Mostra:
    - os quatro treinos, com quem e onde: o treinador da sua cidade até 150, o livro de Old Man Heming (Booty Bay) para passar de 150 e a missão do Nat Pagle, com os 4 peixes, para passar de 225;
    - os passos de pesca (1-75, 75-150, 150-225, 225-300 e 300+), com a isca mais barata em que nenhum peixe escapa, já contando a sua vara, quem vende a isca, os lugares em ordem de quem fica mais à mão e quantos peixes esperar;
    - **Como a Pesca funciona:** o básico para quem nunca pescou;
  - **Zonas:** a perícia que cada zona pede. Verde: nada escapa. Amarelo: nada escapa com isca. Laranja: ainda escapa. Vermelho: você ainda não pesca ali. A ficha traz os melhores pontos e os peixes da zona;
  - **Peixes:** 28 peixes pelo preço no seu reino, onde mordem, a hora ou a época do ano, para que servem e quem vende a receita;
  - **Vara e isca:** varas, iscas, comidas, acampamento, talentos e o concurso de domingo em Stranglethorn Vale, com a contagem dos dias.

  A chance de o peixe escapar segue a conta do Classic: 1% para cada ponto que falta. A quantidade de peixes por ponto também é a média do Classic. Depois de 5 pontos, a ficha mostra o seu próprio ritmo.
- **O NPC certo para o seu personagem.** O addon reconhece a raça, a facção, o nível e o lugar de quem você está jogando e recomenda aonde ir:
  - primeiro a cidade da sua raça, se houver lá um NPC que ensina ou vende a receita: Undead vai para Undercity, Orc e Troll para Orgrimmar, Tauren para Thunder Bluff, Human para Stormwind, Dwarf e Gnome para Ironforge, Night Elf para Darnassus;
  - se não houver, o mais fácil de alcançar de onde você está, contando os barcos e zepelins. O painel diz por que não é na sua cidade;
  - abaixo aparecem até quatro outras opções, com a distância ou o transporte.

  Vale também para treinar cada nível da profissão e para tudo na aba Pesca, que conta a zona inicial da raça como casa. As receitas que você já conhece mostram só o NPC recomendado.
- **Rota com a seta do TomTom.** Clique num NPC, num lugar de pesca ou num Poço da Lua e a seta do TomTom aponta o caminho:
  - se o NPC fica em outro continente, a seta aponta primeiro para o barco ou zepelim e, quando você desembarca, passa sozinha para o próximo ponto. No mesmo continente, isso só acontece se o zepelim cortar bastante caminho (de Grom'gol a Undercity, por exemplo);
  - ao chegar no NPC, o ponto some. **Cancelar a rota**, logo abaixo do NPC, tira os pontos antes disso;
  - o botão direito abre o mapa da zona;
  - o addon só mexe nos pontos que ele criou. Se você levar a seta para outro lugar, ele não a toma de volta;
  - sem o TomTom, o clique marca o lugar no mapa do próprio jogo.
- **Preços da Casa de Leilões.** O addon guarda os preços sempre que você usa a Casa de Leilões: buscas, listas e varreduras completas feitas por outros addons. Ao abrir a Casa de Leilões, ele pede sozinho, no máximo a cada 15 minutos, o preço dos materiais de coleta, dos panos e dos rolos. Se o personagem tem Alfaiataria, Alquimia ou Ferraria, pede também os materiais das receitas até um pouco acima do seu nível e o que dá para vender. Se tem Pesca, pede os peixes, o que se faz com eles e o que mais vem no anzol. Dá para desligar na aba Opções. Para cada material, guarda:
  - o menor preço;
  - a média de mercado (os 25% mais baratos);
  - a média dos últimos 7 dias.
- **Preços dos vendedores.** Ao abrir um vendedor, o addon anota o preço dos materiais que ele vende (linhas, tinturas, frascos...), para o custo das receitas.
- **Tooltip dos itens.** No máximo duas linhas: o menor preço no leilão e de onde o item vem (a perícia da erva ou do minério, as criaturas que dão o pano ou o couro, a melhor zona para o peixe). A idade do preço só aparece quando passa de um dia. A média, os usos em receitas e os outros lugares ficam na janela.

## Comandos

| Comando | O que faz |
|---|---|
| `/clad` | abre ou fecha a janela |
| `/clad panos` | abre a aba Panos |
| `/clad alfaiataria` | abre a aba Alfaiataria |
| `/clad alquimia` | abre a aba Alquimia |
| `/clad ferraria` | abre a aba Ferraria |
| `/clad pesca` | abre a aba Pesca |
| `/clad precos` | atualiza os preços (com a Casa de Leilões aberta) |
| `/clad auto` | liga/desliga a atualização ao abrir a Casa de Leilões |
| `/clad tooltip` | liga/desliga as linhas nos nós e criaturas |
| `/clad itens` | liga/desliga preço e origem no tooltip dos itens |
| `/clad minimap` | mostra/esconde o botão do minimapa |
| `/clad status` | profissões lidas e quantidade de dados |
| `/clad reset precos confirmar` | apaga os preços guardados deste reino |
| `/clad log` | resumo do log de erros (`/clad log limpar` apaga) |
| `/clad teste` | roda o autoteste de novo |
| `/clad diag` | grava um novo diagnóstico no log |
| `/clad salvar` | grava o log no disco agora (recarrega a interface) |
| `/clad rastro` | liga/desliga o rastro no log |
| `/clad debug` | mostra mensagens de depuração |

Botão do minimapa: o clique esquerdo abre a janela. O clique direito atualiza os preços com a Casa de Leilões aberta; fora dela, abre a lista de recursos.

## O que o addon aprende jogando

- O que vem de cada nó. Os nós novos do Forever que o Wowhead ainda não detalha são: Cold Iron, Fool's Gold, Starsilver, Greater Moonstone, Nightmare Moss, Dreamroot, Moonroot, Star Lotus, Hyjal Silphium e Tomb Weed.
- Os mapas onde você coletou ou esfolou.
- Os lugares onde você colheu ervas e minérios que a base de pontos de spawn não tinha, para o minimapa.
- Os nomes dos nós em outro idioma, se o cliente não estiver em inglês.
- As receitas da janela de profissão que ainda não estão na base do addon, desde que usem algum material de coleta ou pano (direto ou a um passo, como as barras e os rolos).
- Onde você pegou cada pano e de que criatura (aba Panos, "Você já pegou").
- O que você pesca em cada zona, e quantos peixes cada ponto de Pesca levou.
- O preço dos materiais nos vendedores que você abre.

## Fontes dos dados

- **Pontos de spawn por mapa, com as coordenadas**: banco do GatherLite para o Forever (Wuild, licença MIT, aviso completo no topo de `Data\Spawns.lua`), o mesmo que o ControllerForever usa.
- **Perícia de cada nó, itens de cada nó e receitas**: Wowhead Forever (wowhead.com/forever), novembro e dezembro de 2026. São cerca de 1.870 receitas:
  - as que usam ervas, minérios, pedras, gemas e couros, direto ou por um passo intermediário;
  - todas as 415 de Alfaiataria;
  - as de outras profissões que usam pano.
- **Receitas de Alquimia e materiais de todas as profissões**: tabelas do próprio jogo na versão 1.60.1.71619, lidas no wago.tools em 25 de dezembro de 2026. Foram corrigidos os materiais de 88 receitas de Encantamento, Engenharia, Ferraria e Couraria que mudaram desde novembro.
- **Panos**: as listas "Dropped by" do Wowhead Forever (dezembro de 2026), com a taxa de drop de cada criatura. As zonas vêm na ordem de quanto pano sai de cada uma.
- **Rota de Alfaiataria**: o consenso dos guias do Forever: Wowhead (novembro de 2026), Method, Timesaver e Conquest Capped. Os passos caros, que usam elementais, foram trocados por receitas de treinador feitas com rolos. A rota foi conferida com as cores das receitas: em todo passo a perícia ainda sobe.
- **Treinadores**: as páginas dos treinadores de Alfaiataria do Wowhead Forever (dezembro de 2026), com o que cada um ensina.
- **Rota de Alquimia**: o consenso dos guias do Forever (WoW-Professions, GamingCy, Guided, Space4Games, Timesaver, Warcraft Tavern e RankedBoost, dezembro de 2026). Dois passos foram trocados por receitas mais baratas com os preços do leilão, e a rota foi conferida com as cores das receitas.
- **Quem ensina as receitas de Alquimia e quanto custa**: RankedBoost, Method e Warcraft Wiki. Draught of Tongues, Draught of Water Walking e Revealing Draught aparecem como de treinador por falta de outra origem; ainda não confirmado.
- **Receitas de Ferraria**: materiais, cores e o que cada uma pede vêm das tabelas do próprio jogo na versão 1.60.1.71619, lidas no wago.tools em 29 de dezembro de 2026. A lista foi comparada com a do Classic WoW Forever: ficaram de fora 10 receitas que ninguém ensina.
- **Rota de Ferraria**: o consenso dos guias do Forever (WoW-Professions, Method, GamingCy, Timesaver, Warcraft Tavern, Classic WoW Forever e Mythras, dezembro de 2026). Onde eles divergem, ficou a opção mais barata com os preços do leilão, e a rota foi conferida com as cores das receitas.
- **Quem ensina as receitas de Ferraria e quanto custa**: RankedBoost e Classic WoW Forever, conferidos com WoW-Professions, Method e GamingCy. De onde vêm os planos: QuestieDB e Classic WoW Forever. Nove receitas de perícia 300 e os planos dos martelos Mithril e Arcanite ainda não têm a origem confirmada.
- **Rota de Pesca**: o consenso dos guias do Forever (Warcraft Tavern, WoW-Professions, Method, Timesaver e Guided.news). A perícia mínima e a "nada escapa" de cada zona vêm do Warcraft Tavern e do WoW-Professions. Bônus, exigências e preços das varas, iscas, livro e comidas: tabelas do próprio jogo.
- **Lugares de pesca**: capturas anotadas por jogadores do Forever no GatherLite (Wuild, licença MIT). São bons lugares, não garantias. Ficam de fora as zonas que o banco cita sem nenhuma captura.
- **Preço de guia (~)**: valores de outros reinos, só para dar uma ideia enquanto o addon não tem os do seu.
- **Vendedores, missões e posição dos NPCs**: QuestieDB, o banco do Questie para o Forever, nos termos da GPLv3 (veja o [CREDITOS.md](CREDITOS.md)).
- **Barcos, zepelins e dirigíveis**: OpenMap (Copyright (c) 2026 OpenMap contributors, licença MIT).
- **O que dá lucro**: guias de ouro do Forever (Wowhead, Conquest Capped, mobalytics, How2Gold e outros), conferidos com os preços do seu reino.
- **Preço dos materiais de vendedor**: Warcraft Wiki. O addon troca pelo preço que você vir no vendedor.
- **Níveis das zonas**: Warcraft Wiki (como no OpenMap).
- **Faixas de nível de cada couro**: aproximadas, do Classic. O addon refina com o que você esfola.

## Log de erros (lido direto do disco)

O addon grava tudo o que é preciso para achar problemas, sem você precisar copiar nada:

- **Erros:** os do addon, com a pilha e as variáveis do momento; os de outros addons, resumidos.
- **Contadores:** quantas vezes cada coisa aconteceu, por exemplo os tooltips do minimapa com nó reconhecido, as coletas e os saques.
- **Rastro:** o que o addon viu, por exemplo:
  - o texto exato do ponto dourado do minimapa e o nó reconhecido;
  - o feitiço usado ao colher e o que veio no saque;
  - as profissões lidas;
  - as rotas criadas e para onde a seta foi;
  - o que aconteceu na Casa de Leilões.
- **Diagnóstico:** as funções que o cliente tem, o personagem reconhecido, o TomTom e os dados que o addon carregou.
- **Autoteste:** uns 8 segundos depois de entrar no jogo, o addon passa sozinho, sem mostrar nada, por:
  - todas as abas, profissões e filtros;
  - as artes que a janela pede: se faltar alguma no jogo, o log diz qual;
  - os 81 recursos e os 11 panos;
  - os passos da rota de Alfaiataria, o treinamento e as receitas indicadas;
  - o mesmo para a Alquimia e a Ferraria;
  - todas as fichas da aba Pesca, a conta das iscas e a rota de 1 a 300 para as duas facções;
  - a conta da chance de subir e a rota de 1 a 300;
  - o NPC recomendado para cada raça, a posição dos NPCs e dos barcos no mapa e um ponto invisível no TomTom, tirado em seguida;
  - os tooltips de teste.

  O resultado de cada passo vai para o log. Se você abrir a janela no meio, o autoteste espera ela fechar.

O arquivo fica em `WTF\Account\<sua conta>\SavedVariables\CLADAssistente.lua`. Ele guarda as 5 últimas sessões.

**O jogo só grava esse arquivo ao usar `/clad salvar` (ou `/reload`), trocar de personagem ou sair do jogo.** Se o jogo travar, a sessão se perde. Então, depois de testar, use `/clad salvar` ou saia do jogo. O `Tools\lerlog.py` lê o arquivo direto (precisa do Python 3). De dentro da pasta do addon:

```
python -I Tools\lerlog.py                  # sessão mais recente
python -I Tools\lerlog.py --sessao 2       # outra sessão (1 = a mais antiga)
python -I Tools\lerlog.py --tudo           # rastro e autoteste completos
python -I Tools\lerlog.py --arquivo X.lua  # outro arquivo
```

O log guarda o nome do seu personagem e o do reino. Tire os dois antes de postar um trecho em público.

Se aparecer erro, o addon escreve no chat `CLAD Assistente: erro em ...` e grava os detalhes no log.
