-- CLAD Assistente: Ferraria - rota para subir barato, treinadores, vendedores
-- e missões com o lugar de cada um e o que dá dinheiro.
-- (Arquivo novo na 1.6.0: só carrega depois de fechar e abrir o jogo.)
--
-- Rota: o consenso dos guias de Ferraria do WoW Forever (WoW-Professions,
-- Method, GamingCy, Timesaver, Warcraft Tavern, Classic WoW Forever e Mythras,
-- dezembro de 2026). Onde eles divergem, ficou a opção mais barata com os
-- preços do leilão. Os passos foram conferidos com as cores das receitas
-- (Data/Recipes3.lua): cada um fica laranja ou amarelo na maior parte da faixa.
-- A aba Ferraria mostra o custo de cada passo com os preços do seu reino e,
-- em "Barato", o que sobe a perícia mais barato agora.

local _, ns = ...

-- Preço no vendedor (cobre) do que se compra pronto. O addon troca pelo preço
-- que você vir no vendedor (Prices.lua).
for id, price in pairs({
    [2880] = 100,      -- Weak Flux
    [3466] = 2000,     -- Strong Flux
    [18567] = 150000,  -- Elemental Flux
    [2605] = 100,      -- Green Dye
    [2320] = 10,       -- Coarse Thread
}) do
    ns.VENDOR_PRICES[id] = ns.VENDOR_PRICES[id] or price
end

-- Níveis da profissão (as mesmas regras da Alfaiataria): perícia mínima, novo
-- máximo, nível do personagem, custo e o nível de treinador que ensina.
ns.BLACKSMITH_TRAINING = {
    { skill = 50, cap = 150, level = 10, cost = 500, name = "Artífice (Journeyman)", tier = 2 },
    { skill = 125, cap = 225, level = 20, cost = 5000, name = "Especialista (Expert)", tier = 3 },
    { skill = 200, cap = 300, level = 35, cost = 50000, name = "Artesão (Artisan)", tier = 4 },
}

-- Pedras de amolar que você faz para usar em outras receitas: [pedra] = feitiço.
ns.OIL_FROM = ns.OIL_FROM or {}
ns.OIL_FROM[3470] = 3320   -- Rough Grinding Stone
ns.OIL_FROM[3478] = 3326   -- Coarse Grinding Stone
ns.OIL_FROM[3486] = 3337   -- Heavy Grinding Stone
ns.OIL_FROM[7966] = 9920   -- Solid Grinding Stone
ns.OIL_FROM[12644] = 16639 -- Dense Grinding Stone

-- Rota: { de, até, feitiço, nota }.
ns.BLACKSMITH_ROUTE = {
    { 1, 25, 2660, "Receita inicial, e as pedras não pedem bigorna. Já compre um Blacksmith Hammer: quase tudo depois delas pede o martelo na bolsa e uma bigorna por perto." },
    { 25, 75, 3320, "Do treinador. Só gasta Rough Stone. Sem treinar Artífice, a perícia para em 75." },
    { 75, 84, 3326, "Do treinador. Desde o ajuste de 10 de novembro de 2026 sobe a perícia até 90. Guarde umas 60: os passos até 140 usam 2 por criação." },
    { 84, 95, 2668, "Do treinador. Só Bronze Bar." },
    { 95, 100, 2672, "Do treinador. Gasta as Coarse Grinding Stone que você guardou." },
    { 100, 115, 3337, "Do treinador. As que sobrarem servem para Golden Scale Bracers ou para vender." },
    { 115, 125, 2672, "Fica amarelo até 140 e não usa prata: compare em Barato com os dois próximos passos. Em 125 já dá para treinar Especialista." },
    { 125, 135, 3331, "Do treinador." },
    { 135, 140, 3333, "Do treinador." },
    { 140, 175, 3501, "Só treinadores Especialista ensinam. Green Dye: vendedor de materiais de Alfaiataria. Sem treinar Especialista, a perícia para em 150. Com Steel Bar barato, Golden Scale Bracers (160) também serve." },
    { 175, 185, 9920, "Do treinador. Guarde todas: Mithril Spurs gasta 3 por criação, umas 110 pedras até 245." },
    { 185, 200, 9928, "Do treinador. Com Steel Bar barato, Golden Scale Bracers custa menos: veja em Barato." },
    { 200, 210, 9928, "Já dá para treinar Artesão: só Brikk Keencraft, em Booty Bay, ensina. Sem ele a perícia para em 225. Com nível 40 você também pode virar Armorsmith ou Weaponsmith (opcional: não ajuda a subir)." },
    { 210, 225, 9964, "O plano cai de criaturas do mundo todo: procure Plans: Mithril Spurs no leilão. Sem ele, Mithril Coif (Brikk Keencraft, em Booty Bay) fica laranja até 225." },
    { 225, 235, 16641, "Do treinador Artesão. Um Dense Stone por criação." },
    { 235, 245, 9964, "Volte às esporas. Sem o plano: Heavy Mithril Boots, do treinador Artesão." },
    { 245, 260, 16644, "O plano cai de criaturas do mundo todo: procure no leilão. Outra opção: Dazzling Mithril Rapier (plano no leilão), se Thorium Bar estiver caro." },
    { 260, 271, 16649, "O plano é recompensa da missão Imperial Plate Bracer, em Gadgetzan: pede nível 50 e 20 Thorium Bar. Antes faça A Blue Light Bargain, com o mesmo NPC." },
    { 271, 275, 16652, "Plano no leilão. Sem ele, siga com Imperial Plate Bracers até 275." },
    { 275, 300, 16662, "Plano no leilão; fica laranja até 295. Sem ele: Radiant Leggings (plano no leilão) ou Imperial Plate Leggings (missão em Gadgetzan), as duas mais caras." },
}

-- Dicas por receita (aparecem no detalhe da receita).
ns.BLACKSMITH_NOTES = {
    [3326] = "Desde o ajuste de 10 de novembro de 2026 sobe a perícia até 90 (antes parava em 75).",
    [9964] = "Só para subir a perícia: no leilão vale menos do que os materiais. Só ferreiros com 215 usam.",
    [9920] = "Vendida no leilão o tempo todo, mas confira antes quantas você vai gastar em Mithril Spurs.",
    [16639] = "Usada nas armas de Thorium: às vezes vale mais do que as 4 Dense Stone.",
    [1230171] = "Item de acampamento: dá Força a quem estiver por perto. Não soma com o Strength of Earth Totem.",
    [1263041] = "Item de acampamento: uma bigorna que você leva, com o bônus da Sharpening Wheel.",
    [1263073] = "Item de acampamento. As 65 receitas mais avançadas só se fazem perto de uma.",
    [3508] = "Usa Green Leather Armor, feita por Couraria: veja o preço antes.",
    [7224] = "O plano cai muito raramente. A corrente protege contra desarme e vende bem.",
    [3496] = "Vende bem. Também é pedida na missão de Weaponsmith (4 delas).",
    [3498] = "Vende bem. Também é pedida na missão de Weaponsmith (4 delas).",
    [9993] = "A missão de Weaponsmith pede 2.",
    [10001] = "A missão de Weaponsmith pede 2.",
    [9980] = "A missão de Armorsmith pede 4. Aprende-se na série The Mithril Order, depois de Galvan's Finest Pupil.",
    [9979] = "A missão de Armorsmith pede 2. Aprende-se na série The Mithril Order, depois de Galvan's Finest Pupil.",
    [9972] = "A missão de Armorsmith pede 1. Aprende-se na série The Mithril Order, depois de Galvan's Finest Pupil.",
    [9945] = "Faz parte da série The Mithril Order, que começa com McGavan, em Booty Bay.",
    [9950] = "Faz parte da série The Mithril Order, que começa com McGavan, em Booty Bay.",
    [9952] = "Faz parte da série The Mithril Order, que começa com McGavan, em Booty Bay.",
    [9957] = "Vale bem mais do que os materiais, mas poucas são vendidas por dia.",
    [22757] = "Consumível de raide: vende centenas por dia. O plano cai em Molten Core.",
    [20201] = "Todo encantador precisa de um: vende sempre, com lucro pequeno.",
    [14380] = "Todo encantador precisa de um: vende sempre.",
    [14379] = "Todo encantador precisa de um: vende sempre.",
    [7818] = "Todo encantador precisa de um: vende sempre.",
    [16729] = "Um dos elmos mais procurados do jogo: caro de fazer, e vende devagar.",
    [27832] = "Arma de quem lança feitiços: caro de fazer, com bom lucro quando vende.",
    [1306533] = "Hyjal Summit e The Barrow Deeps soltam o plano. Era o maior lucro da Ferraria nos sites de preço no fim de dezembro de 2026.",
    [1252290] = "Dava lucro em quase todos os reinos medidos no fim de dezembro de 2026.",
    [1252291] = "Dava lucro em quase todos os reinos medidos no fim de dezembro de 2026.",
    [1252293] = "Dava lucro em quase todos os reinos medidos no fim de dezembro de 2026.",
    [1252351] = "Barato de fazer e vendido por várias vezes o custo, mas saem poucos por dia.",
    [1252352] = "Barata de fazer, para nível 20. Saem poucas por dia.",
    [1301422] = "Rende bem para uma receita de perícia 50: o plano pede reputação com os Nightclaw Druids.",
    [1301446] = "Rende bem para uma receita de perícia 50: o plano pede reputação com os Nightclaw Druids.",
    [11454] = "O plano é feito por engenheiros (Engenharia).",
    [21161] = "O plano vem da missão A Binding Contract: no Classic, o contrato custava 1 Sulfuron Ingot.",
    [24912] = "O plano sai de Decoded True Believer Clippings (Silithus).",
    [24914] = "O plano sai de Decoded True Believer Clippings (Silithus).",
    [1317963] = "O plano custa 50s, mas nenhum guia confirmou quem vende.",
    [1317964] = "O plano custa 50s, mas nenhum guia confirmou quem vende.",
    [28242] = "No Classic, a Argent Dawn vendia o plano dentro de Naxxramas. No Forever ainda não confirmei.",
    [28243] = "No Classic, a Argent Dawn vendia o plano dentro de Naxxramas. No Forever ainda não confirmei.",
    [28244] = "No Classic, a Argent Dawn vendia o plano dentro de Naxxramas. No Forever ainda não confirmei.",
    [1252347] = "A receita existe no jogo, mas ninguém confirmou de onde vem o plano.",
}
for _, id in ipairs({ 27585, 27588, 28461, 28462, 28463 }) do
    ns.BLACKSMITH_NOTES[id] = "No Classic, vinha da reputação com o Cenarion Circle, em Silithus. No Forever ainda não confirmei."
end
for _, id in ipairs({ 1301421, 1301423, 1301424, 1301425, 1301426, 1301445, 1301447, 1301448, 1301449, 1301450 }) do
    ns.BLACKSMITH_NOTES[id] = "O plano é da reputação com os Nightclaw Druids, em Zephras Isle."
end

-- O que os guias apontam como lucrativo (a aba mostra o lucro com os preços
-- do seu reino, quando o addon os tiver).
ns.BLACKSMITH_GOLD = {
    1306533, -- Ironwood Blade
    1306536, -- Evergreen Shield
    1306535, -- Greenhammer
    1306534, -- Forest Defender's Axe
    16729,   -- Lionheart Helm
    27832,   -- Sageblade
    20201,   -- Arcanite Rod
    22757,   -- Elemental Sharpening Stone
    16973,   -- Enchanted Battlehammer
    1252342, -- Blessed Plate Helm
    1252343, -- Blessed Plate Chest
    10007,   -- Phantom Blade
    9974,    -- Truesilver Breastplate
    9957,    -- Orcish War Leggings
    9972,    -- Ornate Mithril Breastplate
    1252290, -- Shining Mithril Pauldrons
    1252291, -- Shining Mithril Boots
    1252289, -- Shining Mithril Breastplate
    1252293, -- Shining Mithril Pants
    1252292, -- Shining Mithril Helm
    1252357, -- Mithril Warhammer
    3498,    -- Massive Iron Axe
    3496,    -- Moonsteel Broadsword
    7224,    -- Steel Weapon Chain
    3513,    -- Polished Steel Boots
    3508,    -- Green Iron Hauberk
    14380,   -- Truesilver Rod
    14379,   -- Golden Rod
    1252351, -- Brass Knuckles
    1252352, -- Bronze Dory
    3296,    -- Heavy Bronze Mace
    1301422, -- Cloudy Skyforged Wristguards
    1301446, -- Azure Skyforged Wristguards
}

----------------------------------------------------------------------
-- Onde aprender: treinadores, vendedores e missões
----------------------------------------------------------------------

-- Cada NPC: { nome, mapa, x, y (0 a 100), facção (false: as duas), lugar }, como
-- em Data/Tailoring.lua. Posições, vendedores e missões: QuestieDB (GPLv3, ver CREDITOS.md).
-- Quem ensina o quê: RankedBoost, conferido com WoW-Professions, Method e
-- GamingCy (dezembro de 2026).
ns.BLACKSMITH_NPCS = {
    -- treinadores da Horda
    [1383] = { "Snarl", 1454, 79.6, 23.3, "Horde" },
    [2998] = { "Karn Stonehoof", 1456, 39.4, 55.1, "Horde" },
    [3174] = { "Dwukk", 1411, 52.0, 40.7, "Horde", "Razor Hill" },
    [3355] = { "Saru Steelfury", 1454, 82.3, 23.0, "Horde" },
    [3478] = { "Traugh", 1413, 51.3, 28.9, "Horde", "The Crossroads" },
    [3557] = { "Guillaume Sorouy", 1421, 43.2, 41.1, "Horde", "The Sepulcher" },
    [4596] = { "James Van Brunt", 1458, 61.3, 30.6, "Horde" },
    [4605] = { "Basil Frye", 1458, 60.2, 29.1, "Horde" },
    [10266] = { "Ug'thok", 1454, 80.8, 23.7, "Horde" },
    [10278] = { "Thrag Stonehoof", 1456, 39.4, 56.7, "Horde" },
    [256658] = { "Gur'dok", 2548, 60.0, 46.3, "Horde", "Rog'mar" },
    [276067] = { "Angus Hammerhand", 1420, 21.2, 45.7, "Horde", "Bandarion Keep", note = "Ninguém por perto vende Blacksmith Hammer: compre antes, em Deathknell ou Brill." },
    -- treinadores da Aliança
    [514] = { "Smith Argus", 1429, 41.7, 65.5, "Alliance", "Goldshire" },
    [957] = { "Dane Lindgren", 1453, 64.1, 37.0, "Alliance" },
    [1241] = { "Tognus Flintfire", 1426, 45.3, 51.9, "Alliance", "Kharanos" },
    [3136] = { "Clarise Gnarltree", 1431, 74.0, 48.5, "Alliance", "Darkshire" },
    [4258] = { "Bengus Deepforge", 1455, 52.5, 41.5, "Alliance" },
    [5511] = { "Therum Deepforge", 1453, 63.7, 37.0, "Alliance" },
    [6299] = { "Delfrum Flintbeard", 1439, 38.2, 40.9, "Alliance", "Auberdine" },
    [10276] = { "Rotgath Stonebeard", 1455, 52.4, 42.5, "Alliance" },
    [10277] = { "Groum Stonebeard", 1455, 52.3, 41.9, "Alliance" },
    [28694] = { "Alard Schmied", 1416, 19.7, 63.4, "Alliance", "Dalaran" },
    [259250] = { "Alphonse Dumas", 2548, 64.5, 82.0, "Alliance", "Farholde Keep" },
    -- treinadores das duas facções
    [2836] = { "Brikk Keencraft", 1434, 29.0, 75.6, false, "Booty Bay", note = "Fica numa casa do nível de cima, atrás das lojas: suba até a saída da cidade e siga a trilha à direita." },
    [251913] = { "Aedi Thriceforged", 2521, 44.9, 44.4, false, "Shen'dar Village" },
    [252479] = { "Daeann Steelwind", 2521, 65.5, 80.3, false, "Valanaar" },
    -- quem ensina as especializações
    [5164] = { "Grumnus Steelshaper", 1455, 50.0, 42.8, "Alliance", note = "Só ensina Armorsmiths. Para virar um: missão The Art of the Armorsmith, com nível 40 e Ferraria 200." },
    [11146] = { "Ironus Coldsteel", 1455, 50.3, 43.6, "Alliance", note = "Só ensina Weaponsmiths. Para virar um: missão The Way of the Weaponsmith, com nível 40 e Ferraria 200." },
    [11177] = { "Okothos Ironrager", 1454, 79.8, 24.1, "Horde", note = "Só ensina Armorsmiths. Para virar um: missão The Art of the Armorsmith, com nível 40 e Ferraria 200." },
    [11178] = { "Borgosh Corebender", 1454, 79.4, 23.7, "Horde", note = "Só ensina Weaponsmiths. Para virar um: missão The Way of the Weaponsmith, com nível 40 e Ferraria 200." },
    -- quem dá missões
    [1698] = { "Frast Dokner", 1426, 69.0, 55.9, "Alliance", note = "Pede nível 7, 12 Copper Bar e 4 Toughened Boar Hide." },
    [6031] = { "Tormus Deepforge", 1455, 48.6, 42.5, "Alliance" },
    [7790] = { "Orokk Omosh", 1454, 79.2, 22.4, "Horde", note = "Pede nível 32. A série: Barbaric Battlements, On Iron Pauldrons, Trampled Under Foot, Horns of Frenzy e Joys of Omosh." },
    [7792] = { "Aturk the Anvil", 1454, 80.9, 23.3, "Horde", note = "Pede nível 40, 4 Steel Breastplate e 4 Steel Plate Helm." },
    [7798] = { "Hank the Hammer", 1453, 62.9, 36.8, "Alliance", note = "Pede nível 40 e 6 Golden Scale Bracers." },
    [7802] = { "Galvan the Ancient", 1434, 50.6, 20.5, false, note = "Antes: The Old Ways (Horda) ou The Origins of Smithing (Aliança) e The Mithril Order, com McGavan, em Booty Bay." },
    [7804] = { "Trenton Lighthammer", 1446, 51.4, 28.8, false, "Gadgetzan", note = "Pede antes a missão Galvan's Finest Pupil, de Galvan the Ancient." },
    [10637] = { "Malyfous Darkhammer", 1452, 61.0, 38.8, false, "Everlook", note = "Pede nível 55 e as missões anteriores da série." },
    [10918] = { "Lorax", 1452, 63.8, 73.8, false, note = "Pede nível 55 e a missão anterior da série; o alvo fica em Blackrock Spire." },
    [11191] = { "Lilith the Lithe", 1452, 61.3, 37.1, false, "Everlook", note = "Pede nível 50 e Weaponsmith; o alvo fica em Stratholme." },
    [11192] = { "Kilram", 1452, 61.3, 37.1, false, "Everlook", note = "Pede nível 50 e Weaponsmith; o alvo fica em Blackrock Spire." },
    [11193] = { "Seril Scourgebane", 1452, 61.3, 37.2, false, "Everlook", note = "Pede nível 50 e Weaponsmith; o alvo fica em Stratholme." },
    [14368] = { "Lorekeeper Lydros", 1444, 59.2, 45.1, false, inside = "Dire Maul", note = "Recebe os livros Enchanted Thorium Platemail, que caem dentro de Dire Maul." },
    [14567] = { "Derotain Mudsipper", 1446, 51.4, 28.7, false, "Gadgetzan", note = "Pede nível 50 e 20 Thorium Bar por plano. Antes: A Blue Light Bargain, com o mesmo NPC." },
    -- vendedores
    [1146] = { "Vharr", 1434, 32.4, 27.9, "Horde", "Grom'gol Base Camp" },
    [1471] = { "Jannos Ironwill", 1417, 46.0, 47.7, "Alliance", "Refuge Pointe" },
    [2482] = { "Zarena Cromwind", 1434, 28.3, 75.5, false, "Booty Bay" },
    [2483] = { "Jaquilina Dramet", 1434, 35.8, 10.7, false, "Nesingwary's Expedition" },
    [2843] = { "Jutak", 1434, 27.5, 77.5, false, "Booty Bay" },
    [3356] = { "Sumi", 1454, 82.6, 24.0, "Horde" },
    [5411] = { "Krinkle Goodsteel", 1446, 51.5, 28.8, false, "Gadgetzan" },
    [5512] = { "Kaita Deepforge", 1453, 63.3, 37.7, "Alliance" },
    [8161] = { "Harggan", 1425, 13.4, 44.1, "Alliance", "Aerie Peak" },
    [8176] = { "Gharash", 1435, 45.5, 51.4, "Horde", "Stonard" },
    [8878] = { "Muuran", 1443, 55.6, 56.5, "Horde", "Ghost Walker Post" },
    [9179] = { "Jazzrik", 1418, 42.5, 52.5, false },
    [15176] = { "Vargus", 1451, 51.2, 38.9, false, "Cenarion Hold", note = "Pede reputação com Cenarion Circle." },
    [15471] = { "Lieutenant General Andorov", 1451, 28.6, 92.3, false, inside = "Ruins of Ahn'Qiraj", note = "Pede reputação com Cenarion Circle." },
    [248197] = { "Gor'mak", 1413, 49.8, 29.7, "Horde", "Durotar Supply and Logistics", note = "Cobra em Merchant's Favor, que vem das Waylaid Crates." },
    [256730] = { "Stondry Darkhammer", 1433, 10.3, 74.7, "Alliance", "Azeroth Commerce Authority", note = "Cobra em Merchant's Favor, que vem das Waylaid Crates." },
    [259860] = { "Martha Wellsworth", 2548, 64.2, 84.1, "Alliance", "Farholde Keep" },
}
-- (os que também vendem padrões de Alfaiataria ou receitas de Alquimia)
for _, id in ipairs({ 10856, 10857, 11536, 11557, 12944, 14921, 32287, 253139, 264078, 264797, 266901 }) do
    ns.BLACKSMITH_NPCS[id] = ns.TAILOR_NPCS[id]
end
ns.BLACKSMITH_NPCS[11278] = ns.ALCHEMY_NPCS and ns.ALCHEMY_NPCS[11278]

-- Quem ensina o quê, por nível de treinador (quem é 3 ensina também tudo do 1
-- e do 2):
--   1: Aprendiz (até 50), 2: Artífice (até 150), 3: Especialista (até 205),
--   4: Artesão (até 250), "armor" e "weapon": só as da especialização.
ns.BLACKSMITH_TRAINERS = {
    [3174] = 1, [3557] = 1, [4605] = 1, [10266] = 1, [10278] = 1, [256658] = 1,
    [514] = 1, [957] = 1, [1241] = 1, [6299] = 1, [10277] = 1, [259250] = 1,
    [251913] = 1,
    [1383] = 2, [2998] = 2, [3478] = 2, [4596] = 2, [276067] = 2,
    [3136] = 2, [5511] = 2, [10276] = 2, [252479] = 2,
    [3355] = 3, [4258] = 3, [28694] = 3,
    [2836] = 4,
    [5164] = "armor", [11177] = "armor",
    [11146] = "weapon", [11178] = "weapon",
}

-- Quem só ensina de um nível em diante (Especialista e Artesão).
ns.BLACKSMITH_TRAINER_FROM = { [2836] = 3 }

-- Receitas de cada nível de treinador; as outras receitas de treinador são do 1.
ns.BLACKSMITH_TIERS = {
    [2] = { 2664, 2668, 2670, 2672, 2674, 2675, 2740, 2741, 2742, 3117, 3292, 3296, 3328, 3331, 3333, 3337, 3491, 6517,
        7817, 7818, 8768, 9985, 9986, 9987, 14379, 19666, 19667, 1252305, 1252306, 1252307, 1252308, 1252309 },
    [3] = { 3501, 3502, 3506, 3508, 7223, 9916, 9918, 9920, 9921, 9926, 9928, 9931, 9935, 9959, 9993, 10001, 14380, 15972,
        19668 },
    [4] = { 9961, 9968, 16639, 16640, 16641, 19669, 20201 },
    ["armor"] = { 9954, 9974 },
    ["weapon"] = { 10003, 10007, 10011, 10015 },
}

-- Receitas que são recompensa de missão (npcs: qualquer um deles serve).
ns.BLACKSMITH_QUESTS = {
    [3321] = { { npcs = { 6031 }, quest = "Supplying the Front", faction = "Alliance" } }, -- Copper Chain Vest
    [8367] = { { npcs = { 6031 }, quest = "Gearing Redridge", faction = "Alliance" } },    -- Ironforge Breastplate
    [1302598] = { -- Rough Copper Chain Boots
        { npcs = { 10266 }, quest = "This Is Spinal Axe", faction = "Horde" },
        { npcs = { 1698 }, quest = "The Quarry's Smith", faction = "Alliance" },
    },
    [9813] = { { npcs = { 7790 }, quest = "Barbaric Battlements", faction = "Horde" } },  -- Barbaric Iron Breastplate
    [9811] = { { npcs = { 7790 }, quest = "On Iron Pauldrons", faction = "Horde" } },     -- Barbaric Iron Shoulders
    [9818] = { { npcs = { 7790 }, quest = "Trampled Under Foot", faction = "Horde" } },   -- Barbaric Iron Boots
    [9814] = { { npcs = { 7790 }, quest = "Horns of Frenzy", faction = "Horde" } },       -- Barbaric Iron Helm
    [9820] = { { npcs = { 7790 }, quest = "Joys of Omosh", faction = "Horde" } },         -- Barbaric Iron Gloves
    [11643] = { { npcs = { 7798 }, quest = "The Origins of Smithing", faction = "Alliance" } }, -- Golden Scale Gauntlets
    [9957] = { { npcs = { 7792 }, quest = "The Old Ways", faction = "Horde" } },          -- Orcish War Leggings
    [9945] = { { npcs = { 7802 }, quest = "Smelt On, Smelt Off" } },                      -- Ornate Mithril Pants
    [9950] = { { npcs = { 7802 }, quest = "The Great Silver Deceiver" } },                -- Ornate Mithril Gloves
    [9952] = { { npcs = { 7802 }, quest = "The Art of the Imbue" } },                     -- Ornate Mithril Shoulders
    [9980] = { { npcs = { 7804 }, quest = "A Good Head On Your Shoulders" } },            -- Ornate Mithril Helm
    [9979] = { { npcs = { 7804 }, quest = "The World At Your Feet" } },                   -- Ornate Mithril Boots
    [9972] = { { npcs = { 7804 }, quest = "The Mithril Kid" } },                          -- Ornate Mithril Breastplate
    [16647] = { { npcs = { 14567 }, quest = "Imperial Plate Belt" } },
    [16657] = { { npcs = { 14567 }, quest = "Imperial Plate Boots" } },
    [16649] = { { npcs = { 14567 }, quest = "Imperial Plate Bracer" } },
    [16663] = { { npcs = { 14567 }, quest = "Imperial Plate Chest" } },
    [16658] = { { npcs = { 14567 }, quest = "Imperial Plate Helm" } },
    [16730] = { { npcs = { 14567 }, quest = "Imperial Plate Leggings" } },
    [16646] = { { npcs = { 14567 }, quest = "Imperial Plate Shoulders" } },
    [16973] = { { npcs = { 11191 }, quest = "Sweet Serenity" } },                         -- Enchanted Battlehammer
    [16970] = { { npcs = { 11192 }, quest = "Snakestone of the Shadow Huntress" } },      -- Dawn's Edge
    [16978] = { { npcs = { 11193 }, quest = "Corruption" } },                             -- Blazing Rapier
    [16667] = { { npcs = { 10918 }, quest = "The Demon Forge" } },                        -- Demon Forged Breastplate
    [16655] = { { npcs = { 10637 }, quest = "Fiery Plate Gauntlets" } },
    [16745] = { { npcs = { 14368 }, quest = "Enchanted Thorium Platemail: Volume I" } },   -- Enchanted Thorium Breastplate
    [16744] = { { npcs = { 14368 }, quest = "Enchanted Thorium Platemail: Volume II" } },  -- Enchanted Thorium Leggings
    [16742] = { { npcs = { 14368 }, quest = "Enchanted Thorium Platemail: Volume III" } }, -- Enchanted Thorium Helm
    [21161] = { { npcs = { 12944 }, quest = "A Binding Contract" } },                     -- Sulfuron Hammer
}

-- O plano se vincula e só esta facção tem a missão.
ns.BLACKSMITH_FACTION_RECIPES = { [9957] = "Horde" } -- Orcish War Leggings

-- (o resto do arquivo é gerado: tabelas do jogo na versão 1.60.1.71619 e QuestieDB)

-- Como se aprende cada receita: feitiço, fontes e custo no treinador (cobre;
-- 0: não sei). Fontes: 1 feita por outra profissão, 2 drop, 4 missão,
-- 5 vendedor, 6 treinador; "-" receita inicial ou origem desconhecida.
-- Custos: RankedBoost e Classic WoW Forever.
ns.BLACKSMITH_SOURCES = [[
2660 - 0
2663 - 0
3115 - 0
12260 - 0
1245287 - 0
2662 6 50
2737 6 50
2738 6 50
3319 6 50
1230171 6 105
2739 6 50
3320 6 100
8880 6 100
9983 6 100
2661 6 100
3293 6 250
3321 2,4 0
3323 6 100
3324 6 200
3325 2 0
1252229 6 105
1252230 6 105
1252231 6 105
2665 6 100
3116 6 100
7408 6 300
2666 6 200
3294 6 500
1252262 5 0
1252263 5 0
1252264 5 0
1252265 5 0
1252266 5 0
3326 6 250
1301422 5 0
1301424 5 0
1301446 5 0
1301448 5 0
1302598 4 0
2667 2 0
1301423 5 0
1301426 5 0
1301447 5 0
1301450 5 0
1301421 5 0
1301425 5 0
1301445 5 0
1301449 5 0
2664 6 500
3292 6 500
7817 6 200
7818 6 100
19666 6 100
2668 6 300
2670 6 500
3491 6 600
1252237 2 0
1252238 2 0
1252239 2 0
1252240 2 0
1252241 2 0
1252257 2,5 0
1252258 2,5 0
1252259 2,5 0
1252260 2,5 0
1252261 2,5 0
1252351 2 0
2740 6 200
3328 6 500
6517 6 800
1252252 5 0
1252253 5 0
1252254 5 0
1252255 5 0
1252256 5 0
2741 6 200
2672 6 500
2742 6 200
1252242 2 0
1252243 2 0
1252244 2 0
1252245 2 0
1252246 2 0
1252277 2,5 0
1252278 2,5 0
1252279 2,5 0
1252280 2,5 0
1252281 2,5 0
1252352 2 0
2674 6 1000
3117 6 1000
3295 2 0
3330 2 0
3337 6 1000
8367 4 0
9985 6 250
1252232 2 0
2673 2 0
3296 6 1000
3331 6 500
9986 6 500
1252233 2 0
1252234 2 0
3333 6 1000
9987 6 500
1252235 2 0
1252267 5 0
1252268 5 0
1252269 5 0
1252270 5 0
1252271 5 0
1317962 5 0
6518 2 0
2675 6 1000
3297 2 0
3334 2 0
3336 2 0
7221 2 0
8768 6 250
14379 6 250
19667 6 250
1252236 2 0
1252247 2 0
1252248 2 0
1252249 2 0
1252250 2 0
1252251 2 0
1252272 5 0
1252273 2,5 0
1252274 5 0
1252275 2,5 0
1252276 2,5 0
3494 5 0
3506 6 5000
12259 2 0
1252353 2 0
3492 5 0
3504 2 0
9811 4 0
9813 4 0
3501 6 1000
7222 2 0
1263041 2 0
3495 2 0
3502 6 1250
3507 2 0
1252282 2 0
3493 2 0
3505 2 0
9814 4 0
1252283 2 0
1252305 6 4250
1252306 6 4250
1252307 6 4250
1252308 6 4250
1252309 6 4250
3496 5 0
3508 6 7500
9818 4 0
15972 6 7500
3498 5 0
3513 2 0
7223 6 1000
9820 4 0
1252284 2 0
1252354 2 0
3503 5 0
7224 2 0
15973 2 0
21913 2 0
1252285 2 0
1252355 5 0
3511 2 0
1252286 2 0
3497 2 0
3500 2 0
3515 2 0
9916 6 2500
9918 6 2500
9920 6 2500
9921 6 2500
14380 6 2500
19668 6 2500
1252287 5 0
1252288 2 0
1252315 5 0
1252316 5 0
1252317 5 0
1252318 5 0
1252319 5 0
1301526 5 0
1301527 5 0
1301534 5 0
1301535 5 0
9926 6 5000
9928 6 5000
11643 4 0
1252356 2 0
9931 6 5000
9933 2 0
9993 6 10000
9935 6 5000
9937 5 0
9939 2 0
1252357 5 0
9945 4 0
9950 4 0
9995 2 0
1252289 2 0
1252290 2 0
1252358 2 0
1252359 2 0
1317963 5 0
9952 4 0
9954 6 10000
9997 2 0
11454 1 0
1252291 2 0
1252295 2 0
1252296 2 0
1252297 2 0
1252298 2 0
1252299 2 0
9957 4 0
9959 6 15000
9961 6 15000
10001 6 15000
9964 2 0
9966 2 0
9968 6 20000
10003 6 13500
1252325 5 0
1252326 5 0
1252327 5 0
1252328 5 0
1252329 5 0
1252360 2 0
9972 4 0
10005 2 0
1252292 2 0
1252361 2 0
9970 2 0
9974 6 10000
9979 4 0
9980 4 0
10007 6 13500
10009 2 0
1252293 2 0
1252294 2 0
10011 6 13500
16639 6 10000
16640 6 10000
16641 6 10000
16642 2 0
16643 2 0
1252330 5 0
1252331 5 0
1252332 5 0
1252333 5 0
1252334 5 0
10013 5 0
16644 2 0
10015 6 13500
16645 2 0
15292 2 0
16646 4 0
16647 4 0
1252310 5 0
1252311 5 0
1252312 5 0
1252313 5 0
1252314 5 0
1252335 2 0
1252336 2 0
15293 2 0
16648 2 0
16649 4 0
1252337 2 0
15294 2 0
16651 2 0
16969 5 0
16970 4 0
19669 6 10000
20201 6 10000
1252300 2 0
1252301 2 0
1252302 2 0
1252303 2 0
1252304 2 0
1252320 5 0
1252321 5 0
1252322 5 0
1252323 5 0
1252324 5 0
1252362 5 0
1252363 5 0
15295 2 0
16652 2 0
16653 2 0
16971 5 0
16973 4 0
16978 4 0
1252338 2 0
1252339 2 0
15296 2 0
16654 2 0
16667 4 0
16983 2 0
1252364 2 0
16655 4 0
16656 2 0
16660 5 0
16984 2 0
16985 2 0
23632 5 0
16657 4 0
16658 4 0
16659 2 0
20872 5 0
20874 5 0
1252340 2 0
1252341 2 0
1252365 5 0
1317964 5 0
16662 2 0
16663 4 0
16664 2 0
16665 2 0
1252342 2 0
16725 2 0
16726 2 0
16730 4 0
1252343 2 0
16731 2 0
16732 2 0
1297138 5 0
1297141 5 0
16724 2 0
1297139 5 0
1297142 5 0
1297140 5 0
1297143 5 0
16729 2 0
16741 2 0
16742 4 0
16744 4 0
16745 4 0
16988 2 0
16990 2 0
16991 2 0
16992 2 0
16993 2 0
16994 2 0
16995 2 0
20873 5 0
20876 5 0
20890 5 0
20897 5 0
21161 4 0
22757 2 0
23633 5 0
23636 5 0
23637 5 0
23638 5 0
23639 5 0
23650 5 0
23652 5 0
23653 5 0
24136 5 0
24137 5 0
24138 5 0
24139 5 0
24140 5 0
24141 5 0
24399 5 0
24912 2 0
24913 2 0
24914 2 0
27585 - 0
27586 5 0
27587 2 0
27588 - 0
27589 2 0
27590 5 0
27829 2 0
27830 2 0
27832 2 0
28242 - 0
28243 - 0
28244 - 0
28461 - 0
28462 - 0
28463 - 0
1252344 5 0
1252345 5 0
1252346 5 0
1252347 - 0
1252348 2 0
1252349 2 0
1252350 2 0
1252366 5 0
1252367 5 0
1252368 5 0
1263073 2 0
1292945 5 0
1292946 5 0
1292947 5 0
1292948 5 0
1292949 5 0
1292950 5 0
1292951 5 0
1292952 5 0
1292953 5 0
1292954 5 0
1292955 5 0
1292956 5 0
1292981 5 0
1292982 5 0
1292983 5 0
1292984 5 0
1292985 5 0
1292986 5 0
1292987 5 0
1292988 5 0
1306533 2 0
1306534 2 0
1306535 2 0
1306536 2 0
1306537 2 0
1306538 2 0
1306539 2 0
]]

-- Planos de vendedor: "npcs : receitas".
ns.BLACKSMITH_VENDORS = [[
1146 2483 : 3498
1471 8878 9179 : 3494
2482 : 3496
2843 3356 5512 : 3492
5411 : 3503
8161 8176 : 9937
10856 10857 11536 : 23632 23633
11278 : 10013 16969 16971
11557 : 1252366 1252367
12944 : 20872 20874 20873 20876 20890 20897 23636 23637 23638 23639 23650 23652
12944 : 23653 24399
14921 : 24136 24137 24138 24139 24140 24141
15176 : 1297138 1297141 1297139 1297142 1297140 1297143
15471 : 27586 27590
32287 : 1301534 1301535
248197 256730 : 1252262 1252263 1252264 1252265 1252266 1252257 1252258 1252259 1252260 1252261 1252252 1252253
248197 256730 : 1252254 1252255 1252256 1252277 1252278 1252279 1252280 1252281 1252267 1252268 1252269 1252270
248197 256730 : 1252271 1317962 1252272 1252273 1252274 1252275 1252276 1252315 1252316 1252317 1252318 1252319
248197 256730 : 1252325 1252326 1252327 1252328 1252329 1252330 1252331 1252332 1252333 1252334 1252310 1252311
248197 256730 : 1252312 1252313 1252314 1252320 1252321 1252322 1252323 1252324 1252362 1252363 1252344 1252345
248197 256730 : 1252346 1252368
253139 : 1252355 1252287
259860 : 1252357
264078 : 1301526 1301527
264797 : 1292945 1292946 1292947 1292948 1292949 1292950 1292951 1292952 1292953 1292954 1292955 1292956
264797 : 1292981 1292982 1292983 1292984 1292985 1292986 1292987 1292988
266901 : 1252365
]]

-- Quanto custa o plano no vendedor (sem desconto de reputação).
ns.BLACKSMITH_RECIPE_PRICES = {
    [1252262] = "30 Merchant's Favor", -- Veteran's Chain Belt
    [1252263] = "30 Merchant's Favor", -- Guard's Chain Belt
    [1252264] = "30 Merchant's Favor", -- Protector's Chain Belt
    [1252265] = "30 Merchant's Favor", -- Acolyte's Chain Belt
    [1252266] = "30 Merchant's Favor", -- Crusader's Chain Belt
    [1252257] = "30 Merchant's Favor", -- Veteran's Gloves
    [1252258] = "30 Merchant's Favor", -- Guard's Gloves
    [1252259] = "30 Merchant's Favor", -- Protector's Gloves
    [1252260] = "30 Merchant's Favor", -- Acolyte's Gloves
    [1252261] = "30 Merchant's Favor", -- Crusader's Gloves
    [1252252] = "30 Merchant's Favor", -- Veteran's Boots
    [1252253] = "30 Merchant's Favor", -- Guard's Boots
    [1252254] = "30 Merchant's Favor", -- Protector's Boots
    [1252255] = "30 Merchant's Favor", -- Acolyte's Boots
    [1252256] = "30 Merchant's Favor", -- Crusader's Boots
    [1252277] = "30 Merchant's Favor", -- Veteran's Silvered Chain Helm
    [1252278] = "30 Merchant's Favor", -- Guard's Silvered Chain Helm
    [1252279] = "30 Merchant's Favor", -- Protector's Silvered Chain Helm
    [1252280] = "30 Merchant's Favor", -- Acolyte's Silvered Chain Helm
    [1252281] = "30 Merchant's Favor", -- Crusader's Silvered Chain Helm
    [1252267] = "30 Merchant's Favor", -- Veteran's Silvered Chain Shirt
    [1252268] = "30 Merchant's Favor", -- Guard's Silvered Chain Shirt
    [1252269] = "30 Merchant's Favor", -- Protector's Silvered Chain Shirt
    [1252270] = "30 Merchant's Favor", -- Acolyte's Silvered Chain Shirt
    [1252271] = "30 Merchant's Favor", -- Crusader's Silvered Chain Shirt
    [1317962] = "50s", -- Cracked Blacksmith Hammer
    [1252272] = "30 Merchant's Favor", -- Veteran's Silvered Chain Leggings
    [1252273] = "30 Merchant's Favor", -- Guard's Silvered Chain Leggings
    [1252274] = "30 Merchant's Favor", -- Protector's Silvered Chain Leggings
    [1252275] = "30 Merchant's Favor", -- Acolyte's Silvered Chain Leggings
    [1252276] = "30 Merchant's Favor", -- Crusader's Silvered Chain Leggings
    [3494] = "30s", -- Solid Iron Maul
    [3492] = "30s", -- Hardened Iron Shortsword
    [3496] = "44s", -- Moonsteel Broadsword
    [3498] = "44s", -- Massive Iron Axe
    [3503] = "44s", -- Golden Scale Coif
    [1252355] = "60 Carved Centaur Totem, com reputação Exaltado (Exalted)", -- Iron Morningstar
    [1252287] = "60 Carved Centaur Totem, com reputação Exaltado (Exalted)", -- Hard Gold Gauntlet
    [1252315] = "60 Merchant's Favor", -- Officer's Gauntlet
    [1252316] = "60 Merchant's Favor", -- Sentinel's Gauntlet
    [1252317] = "60 Merchant's Favor", -- Warder's Gauntlet
    [1252318] = "60 Merchant's Favor", -- Prefect's Gauntlet
    [1252319] = "60 Merchant's Favor", -- Justicar's Gauntlet
    [1301526] = "10g, com reputação Amigável (Friendly)", -- Cloudy Skyforged Helm
    [1301527] = "10g, com reputação Amigável (Friendly)", -- Cloudy Skyforged Pauldrons
    [1301534] = "10g, com reputação Amigável (Friendly)", -- Azure Skyforged Helm
    [1301535] = "10g, com reputação Amigável (Friendly)", -- Azure Skyforged Pauldrons
    [9937] = "60s", -- Mithril Plate Bracers
    [1252357] = "75s", -- Mithril Warhammer
    [1252325] = "60 Merchant's Favor", -- Officer's Pauldrons
    [1252326] = "60 Merchant's Favor", -- Sentinel's Pauldrons
    [1252327] = "60 Merchant's Favor", -- Warder's Pauldrons
    [1252328] = "60 Merchant's Favor", -- Prefect's Pauldrons
    [1252329] = "60 Merchant's Favor", -- Justicar's Pauldrons
    [1252330] = "90 Merchant's Favor", -- Officer's Wristguards
    [1252331] = "90 Merchant's Favor", -- Sentinel's Wristguards
    [1252332] = "90 Merchant's Favor", -- Warder's Wristguards
    [1252333] = "90 Merchant's Favor", -- Prefect's Wristguards
    [1252334] = "90 Merchant's Favor", -- Justicar's Wristguards
    [10013] = "1g", -- Ebon Shiv
    [1252310] = "90 Merchant's Favor", -- Officer's Sabatons
    [1252311] = "90 Merchant's Favor", -- Sentinel's Sabatons
    [1252312] = "90 Merchant's Favor", -- Warder's Sabatons
    [1252313] = "90 Merchant's Favor", -- Prefect's Sabatons
    [1252314] = "90 Merchant's Favor", -- Justicar's Sabatons
    [16969] = "1g 60s", -- Ornate Thorium Handaxe
    [1252320] = "90 Merchant's Favor", -- Officer's Waistguard
    [1252321] = "90 Merchant's Favor", -- Sentinel's Waistguard
    [1252322] = "90 Merchant's Favor", -- Warder's Waistguard
    [1252323] = "90 Merchant's Favor", -- Prefect's Waistguard
    [1252324] = "90 Merchant's Favor", -- Justicar's Waistguard
    [1252362] = "90 Merchant's Favor", -- Thorium Greatmace
    [1252363] = "90 Merchant's Favor", -- Thorium Cestus
    [16971] = "2g", -- Huge Thorium Battleaxe
    [23632] = "2g 20s, com reputação Honrado (Honored)", -- Girdle of the Dawn
    [20872] = "9g, com reputação Honrado (Honored)", -- Fiery Chain Girdle
    [20874] = "7g, com reputação Amigável (Friendly)", -- Dark Iron Bracers
    [1252365] = "10g", -- Bold Dirk
    [1297138] = "7g 50s, com reputação Amigável (Friendly)", -- Goregasher Grips
    [1297141] = "7g 50s, com reputação Amigável (Friendly)", -- Clutchlord's Grips
    [1297139] = "7g 50s, com reputação Honrado (Honored)", -- Goregasher Support
    [1297142] = "7g 50s, com reputação Honrado (Honored)", -- Clutchlord's Support
    [1297140] = "7g 50s, com reputação Honrado (Honored)", -- Goregasher Stompers
    [1297143] = "7g 50s, com reputação Honrado (Honored)", -- Clutchlord's Stompers
    [20873] = "20g, com reputação Reverenciado (Revered)", -- Fiery Chain Shoulders
    [20876] = "18g, com reputação Reverenciado (Revered)", -- Dark Iron Leggings
    [20890] = "22g, com reputação Honrado (Honored)", -- Dark Iron Reaver
    [20897] = "22g, com reputação Honrado (Honored)", -- Dark Iron Destroyer
    [23633] = "4g, com reputação Reverenciado (Revered)", -- Gloves of the Dawn
    [23636] = "6g, com reputação Honrado (Honored)", -- Dark Iron Helm
    [23637] = "8g, com reputação Reverenciado (Revered)", -- Dark Iron Gauntlets
    [23638] = "7g, com reputação Reverenciado (Revered)", -- Black Amnesty
    [23639] = "7g, com reputação Reverenciado (Revered)", -- Blackfury
    [23650] = "12g, com reputação Exaltado (Exalted)", -- Ebon Hand
    [23652] = "12g, com reputação Exaltado (Exalted)", -- Blackguard
    [23653] = "12g, com reputação Exaltado (Exalted)", -- Nightfall
    [24136] = "5g, com reputação Reverenciado (Revered)", -- Bloodsoul Breastplate
    [24137] = "5g, com reputação Honrado (Honored)", -- Bloodsoul Shoulders
    [24138] = "5g, com reputação Amigável (Friendly)", -- Bloodsoul Gauntlets
    [24139] = "5g, com reputação Reverenciado (Revered)", -- Darksoul Breastplate
    [24140] = "5g, com reputação Honrado (Honored)", -- Darksoul Leggings
    [24141] = "5g, com reputação Amigável (Friendly)", -- Darksoul Shoulders
    [24399] = "8g, com reputação Exaltado (Exalted)", -- Dark Iron Boots
    [27586] = "5g, com reputação Reverenciado (Revered)", -- Jagged Obsidian Shield
    [27590] = "8g, com reputação Exaltado (Exalted)", -- Obsidian Mail Tunic
    [1252344] = "120 Merchant's Favor", -- Enriched Thorium Breastplate
    [1252345] = "120 Merchant's Favor", -- Enriched Thorium Leggings
    [1252346] = "120 Merchant's Favor", -- Enriched Thorium Helm
    [1252366] = "reputação Reverenciado (Revered) com Timbermaw Hold", -- Stormcarver
    [1252367] = "reputação Reverenciado (Revered) com Timbermaw Hold", -- Bagh Nakh
    [1252368] = "120 Merchant's Favor", -- Legionite Glaive
    [1292945] = "8 Malleable Essence of Nature", -- Justice Leggings
    [1292946] = "6 Malleable Essence of Nature", -- Justice Gauntlets
    [1292947] = "6 Malleable Essence of Nature", -- Justice Spaulders
    [1292948] = "6 Malleable Essence of Nature", -- Justice Greaves
    [1292949] = "8 Malleable Essence of Nature", -- Justice Legplates
    [1292950] = "6 Malleable Essence of Nature", -- Justice Gloves
    [1292951] = "6 Malleable Essence of Nature", -- Justice Epaulets
    [1292952] = "6 Malleable Essence of Nature", -- Justice Treads
    [1292953] = "8 Malleable Essence of Nature", -- Justice Legguards
    [1292954] = "6 Malleable Essence of Nature", -- Justice Handguards
    [1292955] = "6 Malleable Essence of Nature", -- Justice Pauldrons
    [1292956] = "6 Malleable Essence of Nature", -- Justice Sabatons
    [1292981] = "8 Malleable Essence of Nature", -- Legplates of Glory
    [1292982] = "6 Malleable Essence of Nature", -- Gauntlets of Glory
    [1292983] = "6 Malleable Essence of Nature", -- Shoulders of Glory
    [1292984] = "6 Malleable Essence of Nature", -- Greaves of Glory
    [1292985] = "8 Malleable Essence of Nature", -- Legguards of Glory
    [1292986] = "6 Malleable Essence of Nature", -- Handguards of Glory
    [1292987] = "6 Malleable Essence of Nature", -- Pauldrons of Glory
    [1292988] = "6 Malleable Essence of Nature", -- Sabatons of Glory
}

-- De que criaturas cai o plano, quando dá para dizer.
ns.BLACKSMITH_DROPS = {
    [1252237] = "criaturas de The Deadmines, Ragefire Chasm, Wailing Caverns e outros lugares", -- Veteran's Chain Shirt
    [1252238] = "criaturas de The Deadmines, Ragefire Chasm, Wailing Caverns e outros lugares", -- Guard's Chain Shirt
    [1252239] = "criaturas de The Deadmines, Ragefire Chasm, Shadowfang Keep e outros lugares", -- Protector's Chain Shirt
    [1252240] = "criaturas de The Deadmines, Ragefire Chasm, Shadowfang Keep e outros lugares", -- Acolyte's Chain Shirt
    [1252241] = "criaturas de The Deadmines, Ragefire Chasm, Shadowfang Keep e outros lugares", -- Crusader's Chain Shirt
    [1252257] = "Sneed, Rhahk'Zor (The Deadmines); Kresh, Lord Cobrahn (Wailing Caverns)", -- Veteran's Gloves
    [1252258] = "Kresh (Wailing Caverns); Fel Steed (Shadowfang Keep)", -- Guard's Gloves
    [1252259] = "Lord Cobrahn (Wailing Caverns); Shadow Charger (Shadowfang Keep); Oggleflint (Ragefire Chasm)", -- Protector's Gloves
    [1252260] = "Mr. Smite (The Deadmines)", -- Acolyte's Gloves
    [1252261] = "Cookie (The Deadmines); Lord Cobrahn (Wailing Caverns); Taragaman the Hungerer (Ragefire Chasm)", -- Crusader's Gloves
    [1252351] = "Gogger Rock Keeper (Stonetalon Mountains)", -- Brass Knuckles
    [1252242] = "criaturas de Shadowfang Keep, Wailing Caverns, Blackfathom Deeps e outros lugares", -- Veteran's Chain Leggings
    [1252243] = "criaturas de Shadowfang Keep, Wailing Caverns, Blackfathom Deeps e outros lugares", -- Guard's Chain Leggings
    [1252244] = "criaturas de Shadowfang Keep, Wailing Caverns, The Deadmines e outros lugares", -- Protector's Chain Leggings
    [1252245] = "criaturas de Shadowfang Keep, Wailing Caverns, Blackfathom Deeps e outros lugares", -- Acolyte's Chain Leggings
    [1252246] = "criaturas de Shadowfang Keep, Wailing Caverns, Blackfathom Deeps e outros lugares", -- Crusader's Chain Leggings
    [1252277] = "Targorr the Dread (The Stockade); Lord Serpentis (Wailing Caverns); Lady Sarevess (Blackfathom Deeps)", -- Veteran's Silvered Chain Helm
    [1252278] = "Baron Silverlaine, Fenrus the Devourer (Shadowfang Keep); Lady Sarevess (Blackfathom Deeps)", -- Guard's Silvered Chain Helm
    [1252279] = "Wolf Master Nandos, Fenrus the Devourer (Shadowfang Keep)", -- Protector's Silvered Chain Helm
    [1252280] = "Commander Springvale (Shadowfang Keep)", -- Acolyte's Silvered Chain Helm
    [1252281] = "Verdan the Everliving (Wailing Caverns)", -- Crusader's Silvered Chain Helm
    [1252352] = "Dark Strand Enforcer (Ashenvale)", -- Bronze Dory
    [1252232] = "Syndicate Watchman (Hillsbrad Foothills)", -- Sterling Silver Boots
    [1252233] = "Skeletal Warrior (Duskwood)", -- Sterling Silver Leggings
    [1252234] = "Wrathtail Myrmidon (Ashenvale)", -- Sterling Silver Gauntlet
    [1252235] = "Shadowhide Gnoll (Redridge Mountains)", -- Sterling Silver Shoulders
    [1252236] = "Grimtotem Bandit (Thousand Needles)", -- Sterling Silver Breastplate
    [1252247] = "criaturas de Razorfen Kraul, Blackfathom Deeps, Scarlet Monastery e outros lugares", -- Veteran's Chain Helm
    [1252248] = "criaturas de Razorfen Kraul, Blackfathom Deeps, Scarlet Monastery e outros lugares", -- Guard's Chain Helm
    [1252249] = "criaturas de Razorfen Kraul, Blackfathom Deeps, Scarlet Monastery e outros lugares", -- Protector's Chain Helm
    [1252250] = "criaturas de Razorfen Kraul, Blackfathom Deeps, Scarlet Monastery e outros lugares", -- Acolyte's Chain Helm
    [1252251] = "criaturas de Razorfen Kraul, Blackfathom Deeps, Scarlet Monastery e outros lugares", -- Crusader's Chain Helm
    [1252273] = "Aggem Thorncurse (Razorfen Kraul); Lorgus Jett (Blackfathom Deeps)", -- Guard's Silvered Chain Leggings
    [1252275] = "Aku'mai, Old Serra'kis (Blackfathom Deeps)", -- Acolyte's Silvered Chain Leggings
    [1252276] = "Twilight Lord Kelris (Blackfathom Deeps)", -- Crusader's Silvered Chain Leggings
    [1252353] = "Bleakheart Hellcaller (Ashenvale)", -- Iron Fists
    [1263041] = "Gilnid (The Deadmines)", -- Anvil
    [1252282] = "Screeching Roguefeather (Thousand Needles)", -- Hard Gold Cuirass
    [1252283] = "Syndicate Highwayman, Syndicate Smuggler (Arathi Highlands)", -- Hard Gold Boots
    [1252284] = "Slitherblade Naga (Desolace)", -- Hard Gold Bracers
    [1252354] = "Saltstone Crystalhide (Thousand Needles)", -- Steel Spear
    [7224] = "criaturas de Scarlet Monastery, Desolace, Arathi Highlands e outros lugares", -- Steel Weapon Chain
    [15973] = "criaturas de Uldaman, Scarlet Monastery, Arathi Highlands e outros lugares", -- Searing Golden Blade
    [21913] = "Redridge Alpha (Redridge Mountains)", -- Edge of Winter
    [1252285] = "Kurzen Jungle Fighter (Stranglethorn Vale)", -- Hard Gold Leggings
    [1252286] = "Dustbelcher Warrior (Badlands)", -- Hard Gold Coif
    [3515] = "criaturas de Scarlet Monastery, Arathi Highlands, Stranglethorn Vale e outros lugares", -- Golden Scale Boots
    [1252288] = "Crushridge Ogre (Alterac Mountains)", -- Hard Gold Pauldrons
    [1252356] = "Mirefin Coastrunner (Dustwallow Marsh)", -- Mithril Shortsword
    [1252289] = "Outcast Necromancer (Desolace)", -- Shining Mithril Breastplate
    [1252290] = "Daggerspine Sorceress (Arathi Highlands)", -- Shining Mithril Pauldrons
    [1252358] = "Stonevault Bonesnapper (Badlands)", -- Mithril Claws
    [1252359] = "Woodpaw Mongrel (Feralas)", -- Mithril Claymore
    [1252291] = "Stonevault Shaman (Badlands)", -- Shining Mithril Boots
    [1252295] = "criaturas de Uldaman, Zul'Farrak, Scarlet Monastery e outros lugares", -- Officer's Boots
    [1252296] = "criaturas de Uldaman, Zul'Farrak, Scarlet Monastery e outros lugares", -- Sentinel's Boots
    [1252297] = "criaturas de Uldaman, Zul'Farrak, Scarlet Monastery e outros lugares", -- Warder's Boots
    [1252298] = "criaturas de Uldaman, Zul'Farrak, Scarlet Monastery e outros lugares", -- Prefect's Boots
    [1252299] = "criaturas de Uldaman, Zul'Farrak, Scarlet Monastery e outros lugares", -- Justicar's Boots
    [1252360] = "Lost One Hunter (Swamp of Sorrows)", -- Mithril Stiletto
    [1252292] = "Naga Explorer (Stranglethorn Vale)", -- Shining Mithril Helm
    [1252361] = "Gordunni Brute (Feralas)", -- Charged Mithril Battleaxe
    [1252293] = "Witherbark Sadist (The Hinterlands)", -- Shining Mithril Pants
    [1252294] = "Southsea Pirate (Tanaris)", -- Shining Mithril Gauntlet
    [15292] = "Grizzle (Blackrock Depths)", -- Dark Iron Pulverizer
    [1252335] = "Highborne Apparition, Highborne Lichling (Azshara)", -- Blessed Plate Pauldrons
    [1252336] = "Dark Iron Taskmaster, Dark Iron Sentry, Dark Iron Lookout (Searing Gorge)", -- Blessed Plate Boots
    [15293] = "criaturas de Blackrock Depths", -- Dark Iron Mail
    [1252337] = "Deadwood Warrior, Deadwood Gardener, Deadwood Pathfinder (Felwood)", -- Blessed Plate Gauntlet
    [15294] = "Hammered Patron, Ribbly's Crony (Blackrock Depths)", -- Dark Iron Sunderer
    [1252300] = "criaturas de Blackrock Depths, Maraudon, Zul'Farrak e outros lugares", -- Officer's Gloves
    [1252301] = "criaturas de Blackrock Depths, Maraudon, Zul'Farrak e outros lugares", -- Sentinel's Gloves
    [1252302] = "criaturas de Blackrock Depths, Maraudon, Zul'Farrak e outros lugares", -- Warder's Gloves
    [1252303] = "criaturas de Blackrock Depths, Maraudon, Zul'Farrak e outros lugares", -- Prefect's Gloves
    [1252304] = "criaturas de Blackrock Depths, Maraudon, Zul'Farrak e outros lugares", -- Justicar's Gloves
    [15295] = "criaturas de Blackrock Depths", -- Dark Iron Shoulders
    [1252338] = "Blood Elf Reclaimer (Azshara)", -- Imperial Plate Gauntlets
    [1252339] = "Jadefire Trickster, Jadefire Betrayer (Felwood)", -- Blessed Plate Bracers
    [15296] = "Ribbly Screwspigot (Blackrock Depths)", -- Dark Iron Plate
    [16983] = "criaturas de Stratholme", -- Serenity
    [1252364] = "Anvilrage Soldier (Blackrock Depths)", -- Thorium Poleaxe
    [16984] = "Volchan (Burning Steppes)", -- Volcanic Hammer
    [16985] = "criaturas de Stratholme", -- Corruption
    [1252340] = "Raging Owlbeast, Crazed Owlbeast, Moontouched Owlbeast, Berserk Owlbeast (Winterspring)", -- Blessed Plate Leggings
    [1252341] = "Plaguehound Runt, Plaguehound, Plaguebat, Noxious Plaguebat (Eastern Plaguelands)", -- Blessed Plate Belt
    [16664] = "Strashaz Serpent Guard (Dustwallow Marsh)", -- Runic Plate Shoulders
    [16665] = "Scarlet Cavalier (Western Plaguelands)", -- Runic Plate Boots
    [1252342] = "Scarlet Sentinel, Scarlet Paladin, Scarlet Priest (Western Plaguelands)", -- Blessed Plate Helm
    [16726] = "Strashaz Warrior (Dustwallow Marsh)", -- Runic Plate Helm
    [1252343] = "Wormwing Harpy, Wormwing Windwitch, Wormwing Ambusher, Zarrat Wormwing (Mount Hyjal)", -- Blessed Plate Chest
    [16731] = "Strashaz Myrmidon (Dustwallow Marsh)", -- Runic Breastplate
    [16732] = "Scarlet Smith (Western Plaguelands)", -- Runic Plate Leggings
    [16729] = "criaturas de Blackrock Spire, Stratholme, Zul'Gurub e outros lugares", -- Lionheart Helm
    [16741] = "criaturas de Molten Core, Blackrock Spire, Stratholme e outros lugares", -- Stronghold Gauntlets
    [16988] = "Maleki the Pallid (Stratholme)", -- Hammer of the Titans
    [16990] = "Goraluk Anvilcrack (Blackrock Spire)", -- Arcanite Champion
    [16991] = "Quartermaster Zigris (Blackrock Spire)", -- Annihilator
    [16992] = "Foreman Marcrid (Western Plaguelands)", -- Frostguard
    [16993] = "Goraluk Anvilcrack (Blackrock Spire)", -- Masterwork Stormhammer
    [16994] = "Bannok Grimaxe (Blackrock Spire)", -- Arcanite Reaper
    [16995] = "Cannon Master Willey (Stratholme)", -- Heartseeker
    [22757] = "criaturas de Molten Core", -- Elemental Sharpening Stone
    [24912] = "Decoded True Believer Clippings (Silithus)", -- Darkrune Gauntlets
    [24913] = "criaturas de Silithus", -- Darkrune Helm
    [24914] = "Decoded True Believer Clippings (Silithus)", -- Darkrune Breastplate
    [27587] = "The Prophet Skeram (Ahn'Qiraj)", -- Thick Obsidian Breastplate
    [27589] = "Moam (Ruins of Ahn'Qiraj)", -- Black Grasp of the Destroyer
    [27829] = "criaturas de Scholomance, Blackrock Depths, Western Plaguelands e outros lugares", -- Titanic Leggings
    [27830] = "criaturas de Ahn'Qiraj, Naxxramas, Alterac Valley e outros lugares", -- Persuader
    [27832] = "criaturas de Molten Core, Ahn'Qiraj, Zul'Gurub e outros lugares", -- Sageblade
    [1252348] = "Bloodaxe Veteran (Blackrock Spire)", -- Stalwart Helm
    [1252349] = "Gordok Brute (Dire Maul)", -- Martyr's Legplates
    [1252350] = "Legashi Summoner (Blackmaw Hold)", -- Breastplate of Salvation
    [1263073] = "Golem Lord Argelmach (Blackrock Depths)", -- Master Forge
    [1306533] = "criaturas de Hyjal Summit e The Barrow Deeps", -- Ironwood Blade
    [1306534] = "criaturas de Hyjal Summit e The Barrow Deeps", -- Forest Defender's Axe
    [1306535] = "criaturas de Hyjal Summit e The Barrow Deeps", -- Greenhammer
    [1306536] = "criaturas de Hyjal Summit e The Barrow Deeps", -- Evergreen Shield
    [1306537] = "criaturas de Hyjal Summit e The Barrow Deeps", -- Depleted Thorium Sabatons
    [1306538] = "criaturas de Hyjal Summit e The Barrow Deeps", -- Heavy Thorium Gauntlets
    [1306539] = "criaturas de Hyjal Summit e The Barrow Deeps", -- Azerothium Legplates
}

-- O que a criação pede além dos materiais: { texto, receitas }.
ns.BLACKSMITH_NEEDS = {}
for _, need in ipairs({
    { "Pede uma bigorna por perto e o Blacksmith Hammer na bolsa.", [[2663 12260 1245287 2662 2737 2738 3319 2739 8880 9983 2661 3293 3321 3323 3324 3325 1252229 1252230 1252231 7408 2666 3294 1252262 1252263 1252264 1252265 1252266 1301422 1301424 1301446 1301448 1302598 2667 1301423 1301426 1301447 1301450 1301425 1301445 1301449 2664 3292 7817 7818 19666 2668 2670 3491 1252237 1252238 1252239 1252240 1252241 1252257 1252258 1252259 1252260 1252261 1252351 2740 3328 6517 1252252 1252253 1252254 1252255 1252256 2741 2672 2742 1252242 1252243 1252244 1252245 1252246 1252277 1252278 1252279 1252280 1252281 1252352 3295 3330 8367 9985 1252232 2673 3296 3331 9986 1252233 1252234 3333 9987 1252235 1252267 1252268 1252269 1252270 1252271 6518 2675 3297 3334 3336 7221 8768 14379 19667 1252236 1252247 1252248 1252249 1252250 1252251 1252272 1252273 1252274 1252275 1252276 3494 3506 12259 1252353 3492 3504 9811 9813 3501 7222 3495 3502 3507 1252282 3493 3505 9814 1252283 1252305 1252306 1252307 1252308 1252309 3496 3508 9818 15972 3498 3513 7223 9820 1252284 1252354 3503 7224 15973 21913 1252285 1252355 3511 1252286 3497 3500 3515 9916 14380 19668 1252287 1252288 1252315 1252316 1252317 1252318 1252319 1301526 1301527 1301534 1301535 9926 9928 11643 1252356 9931 9933 9993 9935 9937 9939 1252357 9945 9950 9995 1252289 1252290 1252358 1252359 9952 9997 11454 1252291 1252295 1252296 1252297 1252298 1252299 9957 9959 9961 10001 9964 9966 9968 1252325 1252326 1252327 1252328 1252329 1252360 9972 10005 1252292 1252361 9970 9979 9980 10009 1252293 1252294 16642 16643 1252330 1252331 1252332 1252333 1252334 10013 16644 16645 16646 16647 1252310 1252311 1252312 1252313 1252314 1252335 1252336 16648 16649 1252337 16651 16969 19669 20201 1252300 1252301 1252302 1252303 1252304 1252320 1252321 1252322 1252323 1252324 1252362 1252363 16652 16653 16971 1252338 1252339 16654 1252364 16656 16984 23632 16657 16658 16659 1252340 1252341 1252365 16662 16663 16664 16665 1252342 16725 16726 16730 1252343 16731 16732 24136 24137 24138 24139 24140 24141 24912 24913 24914 27586 27587 27588 27589 27590]] },
    { "Pede uma Master Forge por perto e o Blacksmith Hammer na bolsa.", [[1297138 1297141 1297139 1297142 1297140 1297143 23633 27585 28461 28462 28463 1252344 1252345 1252346 1252347 1252348 1252349 1252350 1252366 1252367 1252368 1292945 1292946 1292947 1292948 1292949 1292950 1292951 1292952 1292953 1292954 1292955 1292956 1292981 1292982 1292983 1292984 1292985 1292986 1292987 1292988 1306533 1306534 1306535 1306536 1306537 1306538 1306539]] },
    { "Só para Armorsmith. Pede a Black Anvil, em Blackrock Depths, e o Blacksmith Hammer na bolsa.", [[15296 20872 20874 20873 20876 23636 23637 24399]] },
    { "Só para Armorsmith. Pede uma Master Forge por perto e o Blacksmith Hammer na bolsa.", [[16724 16729 16741 16742 16744 16745 27829]] },
    { "Só para Armorsmith. Pede uma bigorna por perto e o Blacksmith Hammer na bolsa.", [[9954 9974 16667 16655 16660]] },
    { "Pede uma bigorna por perto.", [[1301421 1317962 1317963 1317964]] },
    { "Só para Weaponsmith. Pede uma bigorna por perto e o Blacksmith Hammer na bolsa.", [[10003 10007 10011 10015]] },
    { "Só para Weaponsmith. Pede a Black Anvil, em Blackrock Depths, e o Blacksmith Hammer na bolsa.", [[15292 15294 23638 23639]] },
    { "Pede a Black Anvil, em Blackrock Depths, e o Blacksmith Hammer na bolsa.", [[15293 15295 21161]] },
    { "Só para Hammersmith (martelos). Pede uma Master Forge por perto e o Blacksmith Hammer na bolsa.", [[16988 16993 27830]] },
    { "Só para Swordsmith (espadas). Pede uma Master Forge por perto e o Blacksmith Hammer na bolsa.", [[16990 16992 27832]] },
    { "Pede a Icebellow Anvil, em Naxxramas, e o Blacksmith Hammer na bolsa.", [[28242 28243 28244]] },
    { "Só para Axesmith (machados). Pede uma bigorna por perto e o Blacksmith Hammer na bolsa.", [[16970 16991]] },
    { "Só para Hammersmith (martelos). Pede uma bigorna por perto e o Blacksmith Hammer na bolsa.", [[16973 16983]] },
    { "Só para Swordsmith (espadas). Pede uma bigorna por perto e o Blacksmith Hammer na bolsa.", [[16978 16985]] },
    { "Só para Swordsmith (espadas). Pede a Black Anvil, em Blackrock Depths, e o Blacksmith Hammer na bolsa.", [[20890 23652]] },
    { "Só para Axesmith (machados). Pede a Black Anvil, em Blackrock Depths, e o Blacksmith Hammer na bolsa.", [[20897 23653]] },
    { "Só para Axesmith (machados). Pede uma Master Forge por perto e o Blacksmith Hammer na bolsa.", [[16994]] },
    { "Só para Weaponsmith. Pede uma Master Forge por perto e o Blacksmith Hammer na bolsa.", [[16995]] },
    { "Só para Hammersmith (martelos). Pede a Black Anvil, em Blackrock Depths, e o Blacksmith Hammer na bolsa.", [[23650]] },
}) do
    for id in need[2]:gmatch("%d+") do ns.BLACKSMITH_NEEDS[tonumber(id)] = need[1] end
end

-- Planos de drop que se vinculam a quem pega: não aparecem no leilão.
ns.BLACKSMITH_BOUND = {}
for id in ([[1252237 1252238 1252239 1252240 1252241 1252257 1252258 1252259 1252260 1252261 1252351 1252242 1252243 1252244 1252245 1252246 1252277 1252278 1252279 1252280 1252281 1252352 1252232 1252233 1252234 1252235 1252236 1252247 1252248 1252249 1252250 1252251 1252273 1252275 1252276 1252353 1252282 1252283 1252284 1252354 1252285 1252286 1252288 1252356 1252289 1252290 1252358 1252359 9997 1252291 1252295 1252296 1252297 1252298 1252299 1252360 1252292 1252361 1252293 1252294 1252335 1252336 15293 1252337 1252300 1252301 1252302 1252303 1252304 15295 1252338 1252339 1252364 1252340 1252341 16664 16665 1252342 16726 1252343 16731 16732 1252348 1252349 1252350 1306533 1306534 1306535 1306536 1306537 1306538 1306539 22757]]):gmatch("%d+") do ns.BLACKSMITH_BOUND[tonumber(id)] = true end
