-- CLAD Assistente: Alquimia - rota para subir barato, treinadores,
-- vendedores e missões com o lugar de cada um e o que dá dinheiro.
-- (Arquivo novo na 1.4.0: só carrega depois de fechar e abrir o jogo.)
--
-- Rota: o consenso dos guias de Alquimia do WoW Forever (WoW-Professions,
-- GamingCy, Guided, Space4Games, Timesaver, Warcraft Tavern e RankedBoost,
-- dezembro de 2026), trocando dois passos por receitas mais baratas com os
-- preços do leilão. Os passos foram conferidos com as cores das receitas
-- (Data/Recipes1.lua): cada um fica laranja ou amarelo na maior parte da faixa.
-- A aba Alquimia mostra o custo de cada passo com os preços do seu reino e,
-- em "Barato", o que sobe a perícia mais barato agora.

local _, ns = ...

-- Preço no vendedor (cobre) dos frascos. O addon troca pelo preço que você
-- vir no vendedor (Prices.lua).
for id, price in pairs({
    [3371] = 4,      -- Empty Vial
    [3372] = 40,     -- Leaded Vial
    [8925] = 500,    -- Crystal Vial
    [18256] = 6000,  -- Imbued Vial
}) do
    ns.VENDOR_PRICES[id] = ns.VENDOR_PRICES[id] or price
end

-- Níveis da profissão (as mesmas regras da Alfaiataria): perícia mínima, novo
-- máximo, nível do personagem, custo e o nível de treinador que ensina.
ns.ALCHEMY_TRAINING = {
    { skill = 50, cap = 150, level = 10, cost = 500, name = "Artífice (Journeyman)", tier = 2 },
    { skill = 125, cap = 225, level = 20, cost = 5000, name = "Especialista (Expert)", tier = 3 },
    { skill = 200, cap = 300, level = 35, cost = 50000, name = "Artesão (Artisan)", tier = 4 },
}

-- Óleos que você faz para usar em outras receitas: [óleo] = feitiço.
ns.OIL_FROM = {
    [6370] = 7836,   -- Blackmouth Oil
    [6371] = 7837,   -- Fire Oil
    [13423] = 17551, -- Stonescale Oil
}

-- Rota: { de, até, feitiço, nota }.
ns.ALCHEMY_ROUTE = {
    { 1, 11, 1245250, "Receita inicial, só com Silverleaf. No Forever, as poções de cura comuns são de Primeiros Socorros: a Alquimia faz elixires, poções de mana, óleos, tinturas e a linha Discolored." },
    { 11, 70, 7183, "Receita inicial. Fica amarela em 55, mas segue sendo o ponto mais barato até 70. Os guias trocam em 56 por Minor Mana Potion, do treinador. Sem treinar Artífice, a perícia para em 75." },
    { 70, 90, 2334, "Do treinador. Outra opção: Rage Potion (laranja até 90), se você tiver Sharp Claw; a receita custa 1s num vendedor." },
    { 90, 120, 3171, "Do treinador. Fica laranja até 120: um ponto por criação." },
    { 120, 130, 3173, "Do treinador. Fica laranja até 145: serve também se faltar peixe para o próximo passo." },
    { 130, 150, 7837, "Do treinador. Firefin Snapper vem da Pesca ou do leilão. Cada criação rende 2 óleos: guarde 32 para o próximo passo. Sem treinar Especialista, a perícia para em 150." },
    { 150, 166, 7845, "Do treinador. Gasta 2 Fire Oil por criação: os que você acabou de fazer (o custo aqui conta esses óleos de novo)." },
    { 166, 195, 3452, "Só treinadores Especialista ensinam. Lesser Invisibility Potion (165, mesmo treinador) tem cores parecidas: veja em Barato qual custa menos hoje." },
    { 195, 215, 7259, "Receita de vendedor, 20s, com estoque limitado. Se estiver em falta, Elixir of Defense (195, do treinador) custa quase o mesmo e fica laranja até 215." },
    { 215, 230, 7259, "Continue com a mesma poção. Sem treinar Artesão, a perícia para em 225. Outra opção: Greater Mana Potion (205, do treinador)." },
    { 230, 240, 15833, "Do treinador Artesão. É a escolha do addon pelos preços do leilão em dezembro de 2026: usa só Purple Lotus. Os guias fazem Draught of Detect Undead ou Elixir of Greater Intellect: compare em Barato." },
    { 240, 250, 11467, "Do treinador Artesão. Fica laranja até 255." },
    { 250, 260, 17551, "Do treinador Artesão. Stonescale Eel vem da Pesca ou do leilão. Perto de 260 o óleo quase não sobe a perícia, mas você vai precisar dele: Elixir of Greater Defense gasta 2 por criação, cerca de 84 óleos (42 criações, 2 óleos em cada) de 265 a 300." },
    { 260, 265, 11467, "Só para chegar a 265, quando dá para aprender Elixir of Greater Defense." },
    { 265, 300, 17554, "A receita se chama Recipe: Elixir of Superior Defense e custa 1g 30s no vendedor da sua facção. De 280 em diante, Greater Stoneshield Potion também serve, se você tiver a receita (drop)." },
}

-- Dicas por receita (aparecem no detalhe da receita).
ns.ALCHEMY_NOTES = {
    [17187] = "O ouro mais constante da Alquimia, segundo os guias. Todas as transmutações de Arcanite, Legionite e elementos dividem a mesma recarga: faça a que render mais por dia.",
    [1317279] = "Divide a recarga com Transmute: Arcanite e as de elementos: faça a que render mais por dia.",
    [17559] = "Divide a recarga com Arcanite, Legionite e as outras de elementos. Esta libera em 23 horas; as de Arcanite e Legionite, em 47.",
    [17560] = "Divide a recarga com Arcanite, Legionite e as outras de elementos. Esta libera em 23 horas; as de Arcanite e Legionite, em 47.",
    [17561] = "Divide a recarga com Arcanite, Legionite e as outras de elementos. Esta libera em 23 horas; as de Arcanite e Legionite, em 47.",
    [17562] = "Divide a recarga com Arcanite, Legionite e as outras de elementos. Esta libera em 23 horas; as de Arcanite e Legionite, em 47.",
    [17563] = "Divide a recarga com Arcanite, Legionite e as outras de elementos. Esta libera em 23 horas; as de Arcanite e Legionite, em 47.",
    [17564] = "Divide a recarga com Arcanite, Legionite e as outras de elementos. Esta libera em 23 horas; as de Arcanite e Legionite, em 47.",
    [17565] = "Divide a recarga com Arcanite, Legionite e as outras de elementos. Esta libera em 23 horas; as de Arcanite e Legionite, em 47.",
    [17566] = "Divide a recarga com Arcanite, Legionite e as outras de elementos. Esta libera em 23 horas; as de Arcanite e Legionite, em 47.",
    [25146] = "Divide a recarga com as transmutações de Arcanite, Legionite e elementos.",
    [11479] = "Recarga própria, separada das outras transmutações: dá para fazer várias por dia.",
    [11480] = "Recarga própria, separada das outras transmutações: dá para fazer várias por dia.",
    [11459] = "Sem ela nenhuma transmutação funciona. Uma só serve para sempre: não é gasta.",
    [17635] = "Procurado por quem faz raides. Desde o ajuste de 11 de dezembro de 2026 gasta 20 Gromsblood (eram 30).",
    [17636] = "Procurado por quem faz raides. Desde o ajuste de 11 de dezembro de 2026 gasta 20 Dreamfoil (eram 30).",
    [17637] = "Procurado por quem faz raides. Desde o ajuste de 11 de dezembro de 2026 gasta 20 Dreamfoil (eram 30).",
    [17638] = "Desde o ajuste de 11 de dezembro de 2026 gasta 20 Icecap (eram 30).",
    [1293559] = "Flask novo do Forever, forte em Mount Hyjal. Até 25 de dezembro de 2026 nenhum guia sabia de onde vem a receita.",
    [1293560] = "Flask novo do Forever, forte em Mount Hyjal. Até 25 de dezembro de 2026 nenhum guia sabia de onde vem a receita.",
    [1293561] = "Flask novo do Forever, forte em Mount Hyjal. Até 25 de dezembro de 2026 nenhum guia sabia de onde vem a receita.",
    [1293562] = "Flask novo do Forever, forte em Mount Hyjal. Até 25 de dezembro de 2026 nenhum guia sabia de onde vem a receita.",
    [4508] = "Usa Murloc Eye. As poções Discolored curam na hora, mas parte da cura volta como dano aos poucos (a Warcraft Wiki fala em 75%).",
    [1244645] = "Usa Murloc Eye. Cura na hora, mas parte volta como dano aos poucos (a Warcraft Wiki fala em 75%).",
    [1244646] = "Usa Murloc Eye. Cura na hora, mas parte volta como dano aos poucos (a Warcraft Wiki fala em 75%).",
    [1244647] = "Usa Murloc Eye. Cura na hora, mas parte volta como dano aos poucos (a Warcraft Wiki fala em 75%).",
    [1244648] = "Usa Murloc Eye. Cura na hora, mas parte volta como dano aos poucos (a Warcraft Wiki fala em 75%).",
    [1231583] = "Usa Murloc Eye. Cura na hora, mas parte volta como dano aos poucos (a Warcraft Wiki fala em 75%).",
    [1249630] = "Tintura usada em Encantamento e outras profissões: veja os usos abaixo.",
    [1249631] = "Tintura usada em Encantamento e outras profissões: veja os usos abaixo.",
    [1249632] = "Tintura usada em Encantamento e outras profissões: veja os usos abaixo.",
    [1230564] = "Item de acampamento. A missão manda falar com o treinador da sua zona inicial ou cidade.",
    [1263005] = "Item de acampamento. Shadow Oil, Frost Oil, Goblin Rocket Fuel, Ghost Dye e Viridian Dye só se fazem perto de um.",
    [1263078] = "Item de acampamento. Os flasks e a Alchemist's Stone só se fazem perto de um. No Classic, o laboratório de Scholomance também servia.",
    [17551] = "Vende bem, mas confira antes quanto você vai gastar em Elixir of Greater Defense.",
    [7837] = "Faça alguns a mais só se o preço do óleo no leilão passar do preço do peixe.",
    [2335] = "Poção de corrida: compradores o tempo todo, principalmente no PvP.",
    [6624] = "Poção de PvP: tira da imobilização e da lentidão.",
    [11464] = "Poção de fuga, procurada no PvP.",
    [17553] = "Poção de mana para masmorras e raides.",
    [17580] = "A melhor poção de mana: quem cura e lança feitiços compra.",
    [17554] = "O item criado se chama Elixir of Greater Defense, mas a receita à venda tem o nome antigo: Recipe: Elixir of Superior Defense.",
    [2365] = "Não achei esta receita à venda nem como drop: deve vir do treinador. Ainda não confirmado.",
    [11447] = "Não achei esta receita à venda nem como drop: deve vir do treinador. Ainda não confirmado.",
    [1250775] = "Não achei esta receita à venda nem como drop: deve vir do treinador. Ainda não confirmado.",
    [11452] = "No Classic, a missão Badlands Reagent Run II ensina esta poção. No Forever ainda não confirmei.",
    [1251744] = "Segundo o Method, a receita vem da série de missões Badlands Reagent Run.",
    [17579] = "A receita existe no jogo, mas ninguém confirmou de onde ela vem.",
    [1277779] = "Receita nova do Forever: pede 12 Black Lotus e 32 Dreamfoil. Ninguém confirmou de onde ela vem.",
    [24266] = "No Classic, aprende-se na Tablet of Madness, dentro de Zul'Gurub. No Forever ainda não confirmei.",
    [11456] = "A receita é feita por engenheiros (Engenharia).",
    [17562] = "Magnus Frostwake, no Classic, só aparece para quem usa a Spectral Essence. Divide a recarga com Arcanite, Legionite e as outras de elementos: esta libera em 23 horas; aquelas, em 47.",
}

-- O que os guias apontam como lucrativo (a aba mostra o lucro com os preços
-- do seu reino, quando o addon os tiver).
ns.ALCHEMY_GOLD = {
    17187,   -- Transmute: Arcanite
    1317279, -- Transmute: Legionite
    17566,   -- Transmute: Earth to Life
    17563,   -- Transmute: Undeath to Water
    17561,   -- Transmute: Earth to Water
    17559,   -- Transmute: Air to Fire
    11479,   -- Transmute: Iron to Gold
    11480,   -- Transmute: Mithril to Truesilver
    17635,   -- Flask of the Titans
    17637,   -- Flask of Supreme Power
    17636,   -- Flask of Distilled Wisdom
    1293562, -- Flask of Natural Swiftness
    1293560, -- Flask of Natural Aggression
    1293559, -- Flask of Natural Accuracy
    1293561, -- Flask of Natural Precision
    17557,   -- Elixir of Brute Force
    1251752, -- Potion of Elemental Purging
    1250784, -- Elixir of Greater Fortitude
    1244648, -- Superior Discolored Healing Potion
    17580,   -- Major Mana Potion
    17553,   -- Superior Mana Potion
    1249632, -- Viridian Dye
    1249630, -- Cerulean Dye
    17551,   -- Stonescale Oil
    2335,    -- Swiftness Potion
    6624,    -- Free Action Potion
    11464,   -- Invisibility Potion
}

----------------------------------------------------------------------
-- Onde aprender: treinadores, vendedores e missões
----------------------------------------------------------------------

-- Cada NPC: { nome, mapa, x, y (0 a 100), facção (false: as duas), lugar }, como
-- em Data/Tailoring.lua. Posições, vendedores e missões: QuestieDB (GPLv3, ver CREDITOS.md).
-- Quem ensina o quê: RankedBoost (dezembro de 2026) e Warcraft Wiki.
ns.ALCHEMY_NPCS = {
    -- treinadores da Horda
    [1386] = { "Rogvar", 1435, 48.5, 55.9, "Horde", "Stonard" },
    [2132] = { "Carolai Anise", 1420, 59.4, 52.2, "Horde", "Brill" },
    [2391] = { "Serge Hinott", 1424, 61.6, 19.2, "Horde", "Tarren Mill" },
    [3009] = { "Bena Winterhoof", 1456, 46.6, 33.2, "Horde" },
    [3184] = { "Miao'zan", 1411, 55.4, 74.0, "Horde", "Sen'jin Village" },
    [3347] = { "Yelmak", 1454, 56.8, 33.0, "Horde" },
    [4609] = { "Doctor Marsh", 1458, 50.9, 74.6, "Horde" },
    [4611] = { "Doctor Herbert Halsey", 1458, 47.8, 73.3, "Horde" },
    [11044] = { "Doctor Martin Felben", 1458, 46.6, 74.1, "Horde" },
    [11046] = { "Whuut", 1454, 55.8, 32.9, "Horde" },
    [11047] = { "Kray", 1456, 46.7, 34.4, "Horde" },
    -- treinadores da Aliança
    [1215] = { "Alchemist Mallory", 1429, 39.8, 48.2, "Alliance" },
    [1246] = { "Vosur Brakthel", 1455, 66.3, 55.7, "Alliance" },
    [1470] = { "Ghak Healtouch", 1432, 37.1, 49.4, "Alliance", "Thelsamar" },
    [3603] = { "Cyndra Kindwhisper", 1438, 57.6, 60.8, "Alliance", "Dolanaar" },
    [3964] = { "Kylanna", 1440, 50.9, 67.1, "Alliance", "Silverwind Refuge" },
    [4160] = { "Ainethil", 1457, 54.9, 24.0, "Alliance" },
    [4900] = { "Alchemist Narett", 1445, 63.9, 47.6, "Alliance", "Theramore" },
    [5177] = { "Tally Berryfizz", 1455, 66.6, 55.7, "Alliance" },
    [5499] = { "Lilyssia Nightbreeze", 1453, 55.7, 86.1, "Alliance" },
    [5500] = { "Tel'Athir", 1453, 55.5, 85.7, "Alliance" },
    [7948] = { "Kylanna Windwhisper", 1444, 32.6, 43.8, "Alliance", "Feathermoon Stronghold" },
    [11041] = { "Milla Fairancora", 1457, 55.4, 22.7, "Alliance" },
    [11042] = { "Sylvanna Forestmoon", 1457, 56.4, 24.2, "Alliance" },
    [246795] = { "Linzy Blackbolt", 1416, 18.5, 62.4, "Alliance", "Dalaran" },
    [253004] = { "Iaadaria Bitterwind", 2521, 66.3, 79.5, "Alliance", "Valanaar" },
    -- treinadores das duas facções
    [2837] = { "Jaxin Chong", 1434, 28.0, 78.0, false, "Booty Bay" },
    [257005] = { "Valiena Swiftgale", 2521, 59.3, 76.3, false, "Valanaar" },
    [257019] = { "Nyassa Swiftdraught", 2521, 43.7, 43.4, false, "Shen'dar Village" },
    [259585] = { "Master Mycologist Shurome", 1448, 51.5, 82.0, false, "Emerald Sanctuary" },
    -- quem ensina a linha Discolored
    [1937] = { "Apothecary Renferrel", 1421, 42.8, 40.9, "Horde", "The Sepulcher", note = "Só ensina depois das missões Wild Hearts e Wild Eyes, que começam com Rane Yorick, no norte de Silverpine Forest (nível 10; 3 Discolored Worg Heart e 3 Murloc Eye)." },
    [249713] = { "Odd Child", 1436, 42.8, 72.8, "Alliance", "Moonbrook", note = "Só ensina depois das missões My First Alchemy Set e My First Real Potion (nível 10; 5 Empty Vial, 5 Silverleaf, 5 Peacebloom e 3 Murloc Eye)." },
    -- quem dá missões
    [1950] = { "Rane Yorick", 1421, 53.5, 13.4, "Horde", "The Ivar Patch", note = "Pede nível 10. A série passa por Quinn Yorick e termina com Apothecary Renferrel, em The Sepulcher." },
    [2920] = { "Lucien Tosselwrench", 1418, 25.8, 44.2, false, note = "Pede uma missão anterior da mesma série." },
    [3621] = { "Kurll", 1447, 21.8, 52.1, "Horde", "Valormok", note = "Pede antes a missão Home on the Range." },
    [6868] = { "Jarkal Mossmeld", 1418, 2.4, 46.1, "Horde", "Kargath", note = "A segunda missão da série pede Alquimia 210." },
    [9274] = { "Dadanga", 1449, 43.6, 7.2, false, "Marshal's Refuge", note = "Pede nível 47." },
    [235906] = { "Elder Bramblesnap", 1447, 41.7, 19.5, false, "Ursolan", note = "Pede antes a missão Felfire Burn, Cauldron Bubble." },
    [240482] = { "Berdun Cliffbrew", 1447, 12.6, 77.4, "Alliance", "Talrendis Point", note = "Pede antes a missão Home on the Range." },
    -- vendedores
    [1313] = { "Maria Lumere", 1453, 55.9, 85.6, "Alliance" },
    [1669] = { "Defias Profiteer", 1436, 43.5, 66.8, false },
    [1685] = { "Xandar Goodbeard", 1432, 82.5, 63.4, "Alliance" },
    [2380] = { "Nandar Branson", 1424, 50.9, 57.1, "Alliance", "Southshore" },
    [2393] = { "Christoph Jeffcoat", 1424, 62.3, 19.0, "Horde", "Tarren Mill" },
    [2480] = { "Bro'kin", 1416, 38.2, 38.9, false },
    [2481] = { "Bliztik", 1431, 18.0, 54.4, false, "Raven Hill" },
    [2812] = { "Drovnar Strongbrew", 1417, 46.3, 47.0, "Alliance", "Refuge Pointe" },
    [2848] = { "Glyx Brewright", 1434, 28.1, 78.1, false, "Booty Bay" },
    [3134] = { "Kzixx", 1431, 81.8, 19.8, false },
    [3335] = { "Hagrus", 1454, 46.0, 45.7, "Horde" },
    [3348] = { "Kor'geld", 1454, 56.0, 34.1, "Horde" },
    [3490] = { "Hula'mahi", 1413, 51.4, 30.2, "Horde", "The Crossroads" },
    [3956] = { "Harklan Moongrove", 1440, 50.8, 67.0, "Alliance", "Silverwind Refuge" },
    [4083] = { "Jeeda", 1442, 47.6, 61.6, "Horde", "Sun Rock Retreat" },
    [4226] = { "Ulthir", 1457, 55.8, 24.5, "Alliance" },
    [4610] = { "Algernon", 1458, 51.7, 74.7, "Horde" },
    [4878] = { "Montarr", 1441, 45.2, 50.8, "Horde", "Freewind Post" },
    [5178] = { "Soolie Berryfizz", 1455, 66.2, 54.5, "Alliance" },
    [5594] = { "Alchemist Pestlezugg", 1446, 50.9, 27.0, false, "Gadgetzan" },
    [8157] = { "Logannas", 1444, 32.7, 44.0, "Alliance", "Feathermoon Stronghold" },
    [8158] = { "Bronk", 1444, 76.1, 43.3, "Horde", "Camp Mojache" },
    [8177] = { "Rartar", 1435, 45.4, 56.9, "Horde", "Stonard" },
    [8178] = { "Nina Lightbrew", 1419, 66.9, 18.2, "Alliance", "Nethergarde Keep" },
    [9499] = { "Plugger Spazzring", 1427, 27.1, 72.5, false, inside = "Blackrock Depths" },
    [11278] = { "Magnus Frostwake", 1422, 68.1, 77.6, false, "Caer Darrow" },
    [248196] = { "Apothecary Durelle", 1413, 49.9, 29.5, "Horde", "Durotar Supply and Logistics", note = "Cobra em Merchant's Favor, que vem das Waylaid Crates." },
    [256729] = { "Nina Surefire", 1433, 10.8, 72.5, "Alliance", "Azeroth Commerce Authority", note = "Cobra em Merchant's Favor, que vem das Waylaid Crates." },
}
-- (os que também vendem padrões de Alfaiataria)
for _, id in ipairs({ 3499, 10856, 10857, 11536, 11557, 12944, 14921, 253139 }) do
    ns.ALCHEMY_NPCS[id] = ns.TAILOR_NPCS[id]
end
ns.ALCHEMY_NPCS[256629] = { "Dala Fairmaw", 2482, 21.1, 78.5, false }

-- Quem ensina o quê, por nível de treinador (quem é 3 ensina também tudo do 1
-- e do 2):
--   1: Aprendiz (até 50), 2: Artífice (até 140), 3: Especialista (até 215),
--   4: Artesão (até 250), "discolored": a linha Discolored.
ns.ALCHEMY_TRAINERS = {
    [2132] = 1, [3184] = 1, [11044] = 1, [11046] = 1, [11047] = 1,
    [1215] = 1, [1246] = 1, [1470] = 1, [3603] = 1, [5500] = 1, [11041] = 1,
    [253004] = 1, [257005] = 1, [257019] = 1,
    [2391] = 2, [3009] = 2, [3347] = 2, [4609] = 2,
    [3964] = 2, [4900] = 2, [5177] = 2, [5499] = 2, [11042] = 2, [2837] = 2,
    [4611] = 3, [4160] = 3, [246795] = 3,
    [1386] = 4, [7948] = 4, [259585] = 4,
    [1937] = "discolored", [249713] = "discolored",
}

-- Quem só ensina de um nível em diante (Especialista e Artesão).
ns.ALCHEMY_TRAINER_FROM = { [259585] = 3 }

-- Receitas de cada nível de treinador; as outras receitas de treinador são do 1.
ns.ALCHEMY_TIERS = {
    [2] = { 2365, 3171, 3173, 3176, 3177, 7179, 7836, 7837, 7841, 7845, 1249631 },
    [3] = { 3448, 3452, 11447, 11448, 11449, 11450, 11451, 12609, 22808, 1249632, 1250775 },
    [4] = { 11460, 11461, 11465, 11467, 11478, 15833, 17551 },
    ["discolored"] = { 1231583, 1244645, 1244646, 1244647, 1244648 },
}

-- Receitas que são recompensa de missão (npcs: qualquer um deles serve).
ns.ALCHEMY_QUESTS = {
    [1230564] = { -- Mana Well
        { npcs = { 2132, 11046, 11047, 1215, 1246, 3603, 257019 }, quest = "Camping 101: Alchemy" },
    },
    [4508] = { -- Minor Discolored Healing Potion
        { npcs = { 1950 }, quest = "Wild Hearts, Return to Quinn e Wild Eyes", faction = "Horde" },
        { npcs = { 249713 }, quest = "My First Alchemy Set e My First Real Potion", faction = "Alliance" },
    },
    [4942] = { { npcs = { 2920 }, quest = "Liquid Stone" } }, -- Lesser Stoneshield Potion
    [11452] = { -- Restorative Potion
        { npcs = { 6868 }, quest = "Badlands Reagent Run II", faction = "Horde" },
        { npcs = { 1470 }, quest = "Badlands Reagent Run II", faction = "Alliance" },
    },
    [1251744] = { -- Greater Mender's Potion
        { npcs = { 6868 }, quest = "Badlands Reagent Run", faction = "Horde" },
        { npcs = { 1470 }, quest = "Badlands Reagent Run", faction = "Alliance" },
    },
    [17557] = { { npcs = { 9274 }, quest = "Dadanga is Hungry!" } }, -- Elixir of Brute Force
    [1244421] = { { npcs = { 235906 }, quest = "Running Firewater" } }, -- Distilled Firewater
    [1251753] = { -- Potion of Beast Slaying
        { npcs = { 3621 }, quest = "Gettin' Buzzed", faction = "Horde" },
        { npcs = { 240482 }, quest = "Gettin' Buzzed", faction = "Alliance" },
    },
}

-- (o resto do arquivo é gerado: tabelas do jogo na versão 1.60.1.71619 e QuestieDB)

-- Como se aprende cada receita: feitiço, fontes e custo no treinador (cobre;
-- 0: não sei). Fontes: 1 feita por outra profissão, 2 drop, 4 missão,
-- 5 vendedor, 6 treinador; "-" receita inicial ou origem desconhecida.
-- Custos: RankedBoost.
ns.ALCHEMY_SOURCES = [[
7183 - 0
1245246 - 0
1245250 - 0
2329 6 50
3170 6 50
1250793 2 0
1230564 4 0
2331 6 100
1250788 2 0
1251741 2 0
1251729 2 0
2332 6 150
1249630 6 150
1249633 6 150
1251735 2 0
1250779 2 0
2334 6 250
3230 2 0
4508 4 0
2335 2 0
6617 5 0
1250794 5 0
1250789 5 0
7836 6 250
1251742 2 0
1244645 6 0
1251730 2 0
3171 6 500
7179 6 450
8240 2 0
1251736 2 0
1250780 5 0
1250801 5 0
2365 6 0
7255 5 0
7841 6 1000
3172 2 0
1250795 2 0
3173 6 1500
3174 2 0
1249631 6 1500
1250791 5 0
3176 6 1500
3177 6 2000
7837 6 1000
1251743 5 0
7256 5 0
1244646 6 0
1250802 2 0
1251731 5 0
2333 2 0
7845 6 3000
1251737 5 0
1263005 2 0
1250781 2 0
3188 2 0
6624 5 0
1250783 2 0
1250798 2 0
3452 6 5000
3448 6 5000
3449 5 0
7257 5 0
1250796 5 0
3450 2 0
6618 5 0
1244647 6 0
1250790 5 0
3451 2 0
11447 6 0
1251744 4 0
11449 6 6500
1251732 5 0
7258 5 0
7259 5 0
21923 2 0
1251738 5 0
3453 2 0
11450 6 7500
1250776 2 0
1250782 5 0
3454 5 0
12609 6 8000
1250784 5 0
11448 6 9000
11451 6 8000
1250775 6 0
11452 4 0
11453 2 0
11456 1 0
4942 4 0
22808 6 10000
1249632 6 10000
11458 2 0
11459 5 0
11479 5 0
11480 5 0
11460 6 5000
15833 6 10000
1244648 6 0
1251745 2 0
11461 6 10000
11464 2 0
11465 6 12000
1251733 2 0
11466 2 0
11467 6 12000
11468 2 0
1251739 2 0
11472 2 0
11473 5 0
1251751 5 0
3175 2 0
11476 5 0
11477 5 0
11478 6 14000
17551 6 15000
26277 2 0
1231583 6 0
1244421 4 0
1250778 5 0
17552 2 0
17553 5 0
17554 5 0
1251749 5 0
17555 2 0
17187 5 0
17557 4 0
17559 5 0
17560 5 0
17561 5 0
17562 5 0
17563 2 0
17564 2 0
17565 2 0
17566 2 0
24365 5 0
24366 5 0
1250777 5 0
1250787 5 0
1250797 5 0
1250799 5 0
1251748 5 0
1317279 2 0
17570 2 0
17571 2 0
1250786 5 0
1251747 5 0
1251752 5 0
1251753 4 0
17572 2 0
17573 2 0
24367 5 0
1250785 5 0
1250792 5 0
1251734 5 0
17574 2 0
17575 2 0
17576 2 0
17577 2 0
17578 2 0
17579 - 0
24368 5 0
1251740 5 0
17580 2,5 0
17632 5 0
17634 2 0
17635 2 0
17636 2 0
17637 2 0
17638 2 0
22732 2 0
25146 5 0
1250800 5 0
1263078 2 0
1277779 - 0
1293559 - 0
1293560 - 0
1293561 - 0
1293562 - 0
24266 - 0
]]

-- Receitas de vendedor: "npcs : receitas".
ns.ALCHEMY_VENDORS = [[
1313 4610 : 11476
1669 1685 3335 3499 : 6617
1685 3134 3490 : 7255
2380 4083 : 7257
2393 3956 : 7256
2480 : 3454
2481 4878 : 3449
2812 2848 : 7258
2848 5594 8157 8158 : 7259
3335 4226 : 6618
3348 4226 5178 : 6624
3348 5178 : 17554
4226 4610 : 17553
5594 : 11459 11479 11480 17187
8157 8158 : 11473
8177 8178 : 11477
9499 : 17560
10856 10857 11536 : 17559
11278 : 17562 17580
11557 : 17561
12944 : 25146
14921 : 24365 24366 24367 24368
248196 256729 : 1250794 1250789 1250780 1250801 1250791 1251743 1251731 1251737 1250796 1250790 1250782 1250784
248196 256729 : 1251751 1250778 1251749 1250777 1250787 1250797 1250799 1251748 1250786 1251747 1251752 1250785
248196 256729 : 1250792 1251734 1251740 1250800
253139 : 1251732 1251738
256629 : 17632
]]

-- Quanto custa a receita no vendedor (sem desconto de reputação).
ns.ALCHEMY_RECIPE_PRICES = {
    [6617] = "1s", -- Rage Potion
    [1250794] = "45 Merchant's Favor", -- Elixir of Lesser Spirit
    [1250789] = "45 Merchant's Favor", -- Lesser Mageblood Elixir
    [1250780] = "Merchant's Favor", -- Lesser Cleric's Elixir
    [1250801] = "Merchant's Favor", -- Elixir of Lesser Intellect
    [7255] = "8s", -- Holy Protection Potion
    [1250791] = "Merchant's Favor", -- Lesser Arcane Elixir
    [1251743] = "Merchant's Favor", -- Mender's Potion
    [7256] = "9s", -- Shadow Protection Potion
    [1251731] = "Merchant's Favor", -- Spellblasting Potion
    [1251737] = "Merchant's Favor", -- Frenzy Potion
    [6624] = "18s", -- Free Action Potion
    [3449] = "15s", -- Shadow Oil
    [7257] = "15s", -- Fire Protection Potion
    [1250796] = "120 Merchant's Favor, com reputação Amigável (Friendly)", -- Elixir of Greater Spirit
    [6618] = "20s", -- Great Rage Potion
    [1250790] = "120 Merchant's Favor, com reputação Amigável (Friendly)", -- Greater Mageblood Elixir
    [1251732] = "15 Carved Centaur Totems, com reputação Honrado (Honored)", -- Greater Spellblasting Potion
    [7258] = "20s", -- Frost Protection Potion
    [7259] = "20s", -- Nature Protection Potion
    [1251738] = "15 Carved Centaur Totems, com reputação Honrado (Honored)", -- Greater Frenzy Potion
    [1250782] = "120 Merchant's Favor, com reputação Amigável (Friendly)", -- Greater Cleric's Elixir
    [3454] = "25s", -- Frost Oil
    [1250784] = "120 Merchant's Favor, com reputação Amigável (Friendly)", -- Elixir of Greater Fortitude
    [11459] = "80s", -- Philosopher's Stone
    [11479] = "80s", -- Transmute: Iron to Gold
    [11480] = "80s", -- Transmute: Mithril to Truesilver
    [11473] = "90s", -- Ghost Dye
    [1251751] = "120 Merchant's Favor, com reputação Amigável (Friendly)", -- Dragonfire Potion
    [11476] = "1g", -- Elixir of Shadow Power
    [11477] = "1g", -- Potion of Demon Slaying
    [1250778] = "180 Merchant's Favor, com reputação Honrado (Honored)", -- Elixir of the Phalanx
    [17553] = "1g 20s", -- Superior Mana Potion
    [17554] = "1g 30s", -- Elixir of Greater Defense
    [1251749] = "180 Merchant's Favor, com reputação Honrado (Honored)", -- Caustic Smog Potion
    [17187] = "5g", -- Transmute: Arcanite
    [17559] = "1g 50s, com reputação Honrado (Honored)", -- Transmute: Air to Fire
    [17560] = "1g 50s", -- Transmute: Fire to Earth
    [17561] = "1g 50s, com reputação Amigável (Friendly)", -- Transmute: Earth to Water
    [17562] = "1g 50s", -- Transmute: Water to Air
    [24365] = "5g, com reputação Reverenciado (Revered)", -- Mageblood Elixir
    [24366] = "5g, com reputação Amigável (Friendly)", -- Greater Dreamless Sleep Potion
    [1250777] = "180 Merchant's Favor, com reputação Honrado (Honored)", -- Elixir of Cunning
    [1250787] = "180 Merchant's Favor, com reputação Honrado (Honored)", -- Elixir of Sages
    [1250797] = "180 Merchant's Favor, com reputação Honrado (Honored)", -- Elixir of the Whale
    [1250799] = "180 Merchant's Favor, com reputação Honrado (Honored)", -- Elixir of Ferocity
    [1251748] = "180 Merchant's Favor, com reputação Honrado (Honored)", -- Potion of Venomous Blood
    [1250786] = "180 Merchant's Favor, com reputação Honrado (Honored)", -- Elixir of the Owl
    [1251747] = "180 Merchant's Favor, com reputação Honrado (Honored)", -- Major Mender's Potion
    [1251752] = "180 Merchant's Favor, com reputação Honrado (Honored)", -- Potion of Elemental Purging
    [24367] = "5g, com reputação Exaltado (Exalted)", -- Living Action Potion
    [1250785] = "180 Merchant's Favor, com reputação Honrado (Honored)", -- Elixir of Wicked Regeneration
    [1250792] = "180 Merchant's Favor, com reputação Honrado (Honored)", -- Elixir of Nature Power
    [1251734] = "180 Merchant's Favor, com reputação Honrado (Honored)", -- Major Spellblasting Potion
    [24368] = "5g, com reputação Honrado (Honored)", -- Major Troll's Blood Elixir
    [1251740] = "240 Merchant's Favor, com reputação Honrado (Honored)", -- Major Frenzy Potion
    [17580] = "3g", -- Major Mana Potion
    [17632] = "10 Deadwood Tribal Beads, com reputação Exaltado (Exalted)", -- Alchemist's Stone
    [25146] = "12g, com reputação Amigável (Friendly)", -- Transmute: Elemental Fire
    [1250800] = "240 Merchant's Favor, com reputação Honrado (Honored)", -- Elixir of the Grizzly
}

-- De que criaturas cai a receita, quando são poucas.
ns.ALCHEMY_DROPS = {
    [1250793] = "Gnarlpine Gardener (Teldrassil); Kul Tiras Sailor (Durotar)", -- Elixir of Minor Spirit
    [1250788] = "Young Wendigo (Dun Morogh); Venture Co. Hireling (Mulgore)", -- Minor Mageblood Elixir
    [1251741] = "Tirisfal Farmer (Tirisfal Glades); Gnarlpine Mystic (Teldrassil)", -- Minor Mender's Potion
    [1251729] = "Kobold Geomancer (Elwynn Forest); Dustwind Harpy (Durotar)", -- Minor Spellblasting Potion
    [1251735] = "Bloodfeather Harpy, Hatescreech, Windmistress Gaedress (Teldrassil); Windfury Wind Witch (Mulgore)", -- Minor Frenzy Potion
    [1250779] = "Murloc Forager, Elder Finseer (Elwynn Forest); Vile Fin Muckdweller, Vile Fin Attacker (Tirisfal Glades)", -- Minor Cleric's Elixir
    [1251742] = "Stormscale Siren (Darkshore); Theramore Preserver (The Barrens)", -- Lesser Mender's Potion
    [1251730] = "Blackwood Totemic (Darkshore); Witchwing Windcaller (The Barrens)", -- Lesser Spellblasting Potion
    [1251736] = "Raging Rot Hide (Silverpine Forest)", -- Lesser Frenzy Potion
    [1250795] = "Bloodfury Harpy (Stonetalon Mountains)", -- Elixir of Spirit
    [1250802] = "Galak Mauler (Thousand Needles)", -- Elixir of Intellect
    [1263005] = "Rath'mael (Ruins of Lordaeron)", -- Fermenter
    [1250781] = "Xavian Hellcaller (Ashenvale)", -- Cleric's Elixir
    [1250783] = "Kolkar Centaur (Desolace)", -- Elixir of Fortitude
    [1250798] = "Shadethicket Oracle (Ashenvale)", -- Elixir of Strength
    [21923] = "Frenzied Plaguehound (Eastern Plaguelands)", -- Elixir of Frost Power
    [1250776] = "Nether Sorceress (Desolace)", -- Potion of Predatory Senses
    [1251745] = "Vilebranch Witch Doctor (The Hinterlands)", -- Superior Mender's Potion
    [1251733] = "Spitelash Screamer (Azshara)", -- Superior Spellblasting Potion
    [11466] = "Skeletal Flayer, Slavering Ghoul (Western Plaguelands)", -- Gift of Arthas
    [1251739] = "Northspring Roguefeather (Feralas)", -- Superior Frenzy Potion
    [26277] = "Dark Iron Slaver, Dark Iron Taskmaster, Dark Iron Watchman (Searing Gorge)", -- Elixir of Holy Power
    [17552] = "Blackrock Slayer (Burning Steppes)", -- Mighty Rage Potion
    [17555] = "Scarlet Cleric, Scarlet Curate, Scarlet Archmage, Scarlet Enchanter (Eastern Plaguelands)", -- Elixir of the Sages
    [1317279] = "Felguard Sentinel, Mazzogore (Mount Hyjal)", -- Transmute: Legionite
    [17571] = "Legashi Rogue (Azshara); Jadefire Rogue (Felwood)", -- Elixir of the Mongoose
    [17574] = "Firebrand Invoker, Firebrand Pyromancer (Blackrock Spire)", -- Greater Fire Protection Potion
    [17575] = "Frostmaul Giant (Winterspring)", -- Greater Frost Protection Potion
    [17576] = "Rotting Behemoth, Decaying Horror (Western Plaguelands)", -- Greater Nature Protection Potion
    [17577] = "Cobalt Mageweaver (Winterspring)", -- Greater Arcane Protection Potion
    [17578] = "Dark Adept, Shadowmage (Eastern Plaguelands)", -- Greater Shadow Protection Potion
    [17580] = "Darkmaster Gandling (Scholomance)", -- Major Mana Potion
    [17635] = "General Drakkisath (Blackrock Spire)", -- Flask of the Titans
    [17636] = "Balnazzar (Stratholme)", -- Flask of Distilled Wisdom
    [17637] = "Ras Frostwhisper (Scholomance)", -- Flask of Supreme Power
    [17638] = "Gyth (Blackrock Spire)", -- Flask of Chromatic Resistance
    [22732] = "criaturas de Molten Core", -- Major Rejuvenation Potion
    [1263078] = "Ras Frostwhisper (Scholomance)", -- Alchemy Laboratory
}

-- O que a criação pede além dos materiais, e a recarga.
ns.ALCHEMY_NEEDS = {
    [3449] = "Pede um Fermenter por perto.", -- Shadow Oil
    [3454] = "Pede um Fermenter por perto.", -- Frost Oil
    [11456] = "Pede um Fermenter por perto.", -- Goblin Rocket Fuel
    [1249632] = "Pede um Fermenter por perto.", -- Viridian Dye
    [11479] = "Pede a Philosopher's Stone na bolsa. Recarga: 1 hora.", -- Transmute: Iron to Gold
    [11480] = "Pede a Philosopher's Stone na bolsa. Recarga: 1 hora.", -- Transmute: Mithril to Truesilver
    [11473] = "Pede um Fermenter por perto.", -- Ghost Dye
    [17187] = "Pede a Philosopher's Stone na bolsa. Recarga: 47 horas.", -- Transmute: Arcanite
    [17559] = "Pede a Philosopher's Stone na bolsa. Recarga: 23 horas.", -- Transmute: Air to Fire
    [17560] = "Pede a Philosopher's Stone na bolsa. Recarga: 23 horas.", -- Transmute: Fire to Earth
    [17561] = "Pede a Philosopher's Stone na bolsa. Recarga: 23 horas.", -- Transmute: Earth to Water
    [17562] = "Pede a Philosopher's Stone na bolsa. Recarga: 23 horas.", -- Transmute: Water to Air
    [17563] = "Pede a Philosopher's Stone na bolsa. Recarga: 23 horas.", -- Transmute: Undeath to Water
    [17564] = "Pede a Philosopher's Stone na bolsa. Recarga: 23 horas.", -- Transmute: Water to Undeath
    [17565] = "Pede a Philosopher's Stone na bolsa. Recarga: 23 horas.", -- Transmute: Life to Earth
    [17566] = "Pede a Philosopher's Stone na bolsa. Recarga: 23 horas.", -- Transmute: Earth to Life
    [1317279] = "Pede a Philosopher's Stone na bolsa. Recarga: 47 horas.", -- Transmute: Legionite
    [17632] = "Pede um Alchemy Laboratory por perto.", -- Alchemist's Stone
    [17634] = "Pede um Alchemy Laboratory por perto e a Philosopher's Stone na bolsa.", -- Flask of Petrification
    [17635] = "Pede um Alchemy Laboratory por perto.", -- Flask of the Titans
    [17636] = "Pede um Alchemy Laboratory por perto.", -- Flask of Distilled Wisdom
    [17637] = "Pede um Alchemy Laboratory por perto.", -- Flask of Supreme Power
    [17638] = "Pede um Alchemy Laboratory por perto.", -- Flask of Chromatic Resistance
    [25146] = "Pede a Philosopher's Stone na bolsa. Recarga: 10 minutos.", -- Transmute: Elemental Fire
    [1277779] = "Pede a Moonwell corrompida de Jaedenar (Felwood).", -- Blessed Moonwell Water
    [1293559] = "Pede um Alchemy Laboratory por perto.", -- Flask of Natural Accuracy
    [1293560] = "Pede um Alchemy Laboratory por perto.", -- Flask of Natural Aggression
    [1293561] = "Pede um Alchemy Laboratory por perto.", -- Flask of Natural Precision
    [1293562] = "Pede um Alchemy Laboratory por perto.", -- Flask of Natural Swiftness
}
