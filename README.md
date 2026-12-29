# CLAD Assistente

**Um guia de profissões dentro do World of Warcraft Forever.** Ele diz onde farmar, o que fabricar para subir gastando pouco, com quem aprender e quanto tudo vale na Casa de Leilões, sempre de acordo com o personagem que você está jogando.

Criado por **CLAD Holland**.

> [!WARNING]
> **Addon em desenvolvimento.** Já dá para usar, mas ele muda com frequência e pode ter erros e dados incompletos. A [situação atual](#situação-do-desenvolvimento) diz o que já foi testado no jogo e o que ainda não foi.

![Aba Onde farmar: os melhores mapas para o seu nível de Herborismo e o mapa da zona com os pontos de coleta](docs/onde-farmar.jpg)

| | |
|---|---|
| Versão | 1.6.0 (em desenvolvimento) |
| Cliente | WoW Forever (Interface 16001) |
| Idioma | Português do Brasil, com os nomes de itens, zonas e NPCs em inglês |
| Profissões | Herborismo, Mineração, Esfolamento, Alfaiataria, Alquimia, Ferraria e Pesca |
| Licença | GPL-3.0 |

## O que ele responde

- **Onde eu farmo agora?** A lista traz os mapas com mais pontos que ainda sobem a sua perícia, e o mapa mostra cada ponto na cor da dificuldade.
- **O que eu fabrico para subir gastando pouco?** A rota vai de 1 a 300, passo a passo, com o custo calculado pelos preços do seu reino.
- **Com quem eu aprendo isso?** Não é só "treinador". O addon dá o nome do NPC certo para a sua raça e facção, começando pela sua cidade.
- **Como eu chego lá?** Um clique no NPC cria a rota no [TomTom](https://www.curseforge.com/wow/addons/tomtom), contando barcos e zepelins. Sem o TomTom, ele marca o lugar no mapa do jogo.
- **Vale a pena vender?** A lista de lucro desconta a taxa da Casa de Leilões e o custo dos materiais.

## As abas

| Aba | O que tem |
|---|---|
| **Onde farmar** | Os melhores mapas para Herborismo, Mineração e Esfolamento no seu nível, com os pontos de coleta |
| **Recursos** | Ervas, minérios e couros: perícia, o que cada um dá, onde encontrar, preço e o que dá para criar |
| **Panos** | De que criaturas cai cada pano e em que zonas cai mais |
| **Alfaiataria** | Rota de 1 a 300, o que sobe mais barato, o que dá lucro e as 415 receitas |
| **Alquimia** | O mesmo para as 181 receitas de Alquimia, com recargas e óleos |
| **Ferraria** | O mesmo para as 431 receitas de Ferraria, com quem ensina ou vende cada plano e a especialização que ele pede |
| **Pesca** | Treinos, a isca certa para cada passo, zonas, 28 peixes, varas e o concurso de domingo |

### Alfaiataria

![Aba Alfaiataria: a rota de 1 a 300 e a ficha da receita com o treinador, o custo e os materiais](docs/alfaiataria.jpg)

### Alquimia

![Aba Alquimia: a rota de 1 a 300 e a ficha de uma poção](docs/alquimia.jpg)

### Ferraria

![Aba Ferraria: a rota de 1 a 300 e a ficha do passo atual, com o treinador e o custo](docs/ferraria.jpg)

### Pesca

![Aba Pesca: o passo atual, a isca certa e os lugares para pescar](docs/pesca.jpg)

### Panos

![Aba Panos: as zonas e criaturas que mais dão cada pano](docs/panos.jpg)

<sub>Imagens da versão 1.6.0 montadas fora do jogo, num cliente simulado que usa as artes do WoW Forever. O personagem é de exemplo e os preços mudam de reino para reino.</sub>

## Também faz

- **Tooltips curtos.** Nas ervas, nos veios e nos pontos do minimapa aparece a perícia exigida, na cor da dificuldade. Nos itens, o menor preço e de onde vêm.
- **Preços sozinho.** Ao abrir a Casa de Leilões, o addon busca o preço dos materiais das suas profissões, no máximo a cada 15 minutos. Dá para desligar nas opções.
- **Aprende enquanto você joga.** Guarda os pontos novos que você colhe, o que cada nó e cada peixe rende, de onde vêm os seus panos e os preços dos vendedores.

## Instalação

1. Baixe o `CLADAssistente-1.6.0.zip` em [Releases](https://github.com/Holland1985/CLADAssistente/releases).
2. Extraia o arquivo dentro de `World of Warcraft\_forever_\Interface\AddOns`. O resultado deve ser `AddOns\CLADAssistente\CLADAssistente.toc`.
3. Se o jogo estava aberto, feche-o por completo e abra de novo: um `/reload` não carrega arquivos novos.

Também dá para instalar com o git, de dentro da pasta `AddOns`:

```
git clone https://github.com/Holland1985/CLADAssistente.git
```

O TomTom é opcional, mas recomendado para a seta das rotas.

## Primeiros passos

1. Digite `/clad` ou clique no botão do minimapa para abrir a janela.
2. Abra uma vez a janela de cada profissão de criação, para o addon saber que receitas você conhece.
3. Visite a Casa de Leilões, para os custos e o lucro usarem os preços do seu reino.

## Comandos

| Comando | O que faz |
|---|---|
| `/clad` | abre ou fecha a janela |
| `/clad panos`, `alfaiataria`, `alquimia`, `ferraria`, `pesca` | abre direto na aba |
| `/clad precos` | atualiza os preços, com a Casa de Leilões aberta |
| `/clad tooltip` | liga ou desliga as linhas nos nós e criaturas |
| `/clad itens` | liga ou desliga o preço e a origem no tooltip dos itens |
| `/clad minimap` | mostra ou esconde o botão do minimapa |
| `/clad salvar` | recarrega a interface, o que grava o log no disco |

A lista completa e a explicação de cada conta estão no [manual](LEIAME.md).

## Situação do desenvolvimento

**Já testado no jogo** (até a versão 1.5.0, em sessões de até 5 horas, sem erros do addon):

- leitura das profissões, coleta, saque e tooltips;
- reconhecimento das ervas no minimapa pela posição;
- busca de preços na Casa de Leilões;
- a recomendação de NPC por raça e facção;
- a janela nova da versão 1.5.0, com todas as artes encontradas no jogo;
- o autoteste, que passa por todas as abas (414 de 414 passos).

**Ainda não testado no jogo:**

- a aba Ferraria, da versão 1.6.0, testada só num cliente simulado;
- o clique que cria a rota no TomTom, também só simulado.

**Limites conhecidos:**

- O jogo esconde dos addons o nome dos pontos do minimapa. O CLAD Assistente os reconhece pela posição, então um ponto que não está na base não mostra a linha.
- As faixas de nível dos couros são aproximadas, do Classic, e se ajustam com o que você esfola.
- Algumas receitas de Alquimia e de Ferraria ainda não têm a origem confirmada. A ficha avisa quando é o caso.
- Com letras muito largas, alguns textos compridos perdem o fim.

## Achou um erro?

Abra uma [issue](https://github.com/Holland1985/CLADAssistente/issues) com a versão do addon, a raça, a classe e o nível do personagem e o que você estava fazendo. Dados errados, como um NPC fora do lugar ou um ponto que não existe, também ajudam muito.

O addon grava um log de diagnóstico no disco e o `Tools\lerlog.py` mostra o conteúdo. O [manual](LEIAME.md#log-de-erros-lido-direto-do-disco) explica como usar. O log traz o nome do seu personagem e o do reino: tire os dois antes de postar.

## Créditos e licença

O código é distribuído sob a licença [GPL-3.0](LICENSE). Os dados vêm de projetos e guias da comunidade, como GatherLite, QuestieDB, OpenMap, Wowhead e Warcraft Wiki: a lista completa, com as licenças, está no [CREDITOS.md](CREDITOS.md).

World of Warcraft e suas artes pertencem à Blizzard Entertainment. Este é um projeto de fã, gratuito e sem vínculo com a Blizzard.

O que mudou em cada versão está no [CHANGELOG.md](CHANGELOG.md).
