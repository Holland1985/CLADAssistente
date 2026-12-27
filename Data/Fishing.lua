-- CLAD Assistente: Pesca - como treinar cada nível, onde pescar em cada
-- perícia, os peixes (preço, uso e hora em que mordem), varas, iscas e o
-- concurso de domingo.
--
-- Rota e perícias das zonas: guias de Pesca do WoW Forever que concordam
-- entre si (Warcraft Tavern, WoW-Professions, Method, Timesaver, guided.news
-- e RankedBoost, novembro e dezembro de 2026). Peixes por ponto: a média do
-- Classic/TBC (El's Extreme Anglin'), uma estimativa.
-- Itens, preços de vendedor e efeitos: tabelas do jogo (build 1.60.1.71619).
-- NPCs, missões e quem vende o quê: QuestieDB (GPLv3, ver CREDITOS.md).
-- Pontos de pesca: GatherLite, plugin de pesca (Wuild,
-- https://github.com/wuild/gatherlite, commit f9a693f054, licença MIT, a
-- mesma de Data/Spawns.lua): capturas anotadas por jogadores do Forever, não
-- lugares garantidos.

local _, ns = ...

ns.FISHING = 356

----------------------------------------------------------------------
-- Iscas e varas
----------------------------------------------------------------------

-- Iscas de vendedor, da mais barata por hora à mais cara:
-- bonus, duração em minutos, perícia que a isca pede e preço em cobre.
ns.FISH_LURES = {
    { id = 6529, bonus = 25, minutes = 10, skill = 1, price = 50 },    -- Shiny Bauble
    { id = 6530, bonus = 50, minutes = 10, skill = 50, price = 100 },  -- Nightcrawlers
    { id = 6532, bonus = 75, minutes = 10, skill = 100, price = 250 }, -- Bright Baubles
    { id = 6533, bonus = 100, minutes = 5, skill = 100, price = 250 }, -- Aquadynamic Fish Attractor
}

-- Encanto temporário da vara -> bônus da isca.
ns.FISH_LURE_ENCHANTS = { [263] = 25, [264] = 50, [265] = 75, [266] = 100, [8773] = 60 }

-- Varas: { bônus, perícia de Pesca que pede, nível que pede }.
ns.FISH_POLES = {
    [6256] = { 0, 0, 1 }, [12225] = { 3, 1, 1 }, [6365] = { 5, 10, 5 }, [6367] = { 20, 100, 25 },
    [19022] = { 25, 100, 1 }, [19970] = { 35, 300, 1 },
}

-- Preço no vendedor (cobre).
for id, price in pairs({
    [6256] = 23, [6365] = 901, [6529] = 50, [6530] = 100, [6532] = 250, [6533] = 250,
    [273636] = 300, [16083] = 10000, [4593] = 100, [4594] = 200, [8957] = 800,
}) do
    ns.VENDOR_PRICES[id] = ns.VENDOR_PRICES[id] or price
end

----------------------------------------------------------------------
-- Como funciona
----------------------------------------------------------------------

ns.FISH_HOW = {
    "Aprenda Pesca com um treinador (1s) e equipe uma vara de pescar: a Fishing Pole custa 23 de cobre.",
    "Fique de frente para a água e use a habilidade Pesca (Fishing). Quando a boia mexer e espirrar água, clique nela com o botão direito antes que ela suma.",
    "Cada peixe que você tira da água pode dar 1 ponto de perícia. Se ele escapar (Your fish got away), não vem peixe nem ponto.",
    "Isca: clique nela com o botão direito e depois na vara. Ela soma na perícia por 10 minutos.",
    "Treine antes de chegar ao máximo: 75 e 150 com um treinador, 225 com o livro de Booty Bay, 300 com a missão do Nat Pagle.",
    "Para subir, qualquer água serve. Os cardumes (peixes nadando em círculo) servem para pescar o peixe deles.",
}
ns.FISH_HOW_SKILL = {
    "Mínimo: abaixo dele não dá para pescar na zona.",
    "Nada escapa: com essa perícia, somando vara, isca e comida, todo peixe vem. Abaixo dela, cada ponto que falta é 1% de chance de o peixe escapar (conta do Classic).",
    "Zona mais difícil dá peixe melhor, não pontos mais rápidos: para subir, pesque onde nada escapa.",
}

----------------------------------------------------------------------
-- Treino
----------------------------------------------------------------------

-- A partir de que perícia, o novo máximo, o nível do personagem, o custo
-- (cobre) e como: treinador, livro (item) ou missão.
ns.FISH_TRAINING = {
    { skill = 1, cap = 75, cost = 100, kind = "trainer", name = "Aprendiz (Apprentice)",
        tips = { "Qualquer treinador de Pesca ensina, e não pede nível.",
            "Compre também uma Fishing Pole (23 de cobre) e algumas Shiny Bauble (50 de cobre cada)." } },
    { skill = 50, cap = 150, level = 10, cost = 500, kind = "trainer", name = "Artífice (Journeyman)",
        tips = { "Qualquer treinador de Pesca ensina. Treine assim que chegar a 50: a perícia para em 75 sem ele." } },
    { skill = 125, cap = 225, level = 20, cost = 10000, kind = "book", item = 16083, name = "Especialista (Expert)",
        tips = { "Nenhum treinador ensina este nível: é um livro. Compre e use (clique direito) com Pesca 125.",
            "O livro não vincula: também aparece na Casa de Leilões. Veja o preço de lá antes de viajar.",
            "O bônus de vara e isca não conta: os 125 têm de ser da perícia base." } },
    { skill = 225, cap = 300, level = 35, cost = 0, kind = "quest", quest = 6607, questName = "Nat Pagle, Angler Extreme", name = "Artesão (Artisan)",
        tips = { "Nenhum treinador ensina este nível: é uma missão. Pegue com o Nat Pagle, pesque os 4 peixes e volte a ele.",
            "Os 4 peixes só mordem com a missão aberta, em água comum (não precisa de cardume).",
            "Leve algumas Bright Baubles: Feralas pede 300 para nada escapar.",
            "O bônus de vara e isca não conta: os 225 têm de ser da perícia base." } },
}

-- Os 4 peixes do Nat Pagle, na ordem sugerida pelo addon (Kalimdor, barco ou
-- zepelim, Reinos do Leste): onde cada facção pesca.
-- spots: { facção (false: as duas), mapa, x, y, lugar }.
ns.FISH_QUEST_FISH = {
    { id = 16967, free = 300, spots = { { false, 1444, 62.6, 50.2, "Verdantis River" } } },
    { id = 16968, free = 225, spots = { { "Horde", 1443, 25.8, 77.5, "ao sul de Shadowprey Village" },
        { "Alliance", 1443, 38.8, 23.2, "Sar'theris Strand" } } },
    { id = 16969, free = 225, spots = { { "Horde", 1434, 29.4, 27.4, "perto de Grom'gol" },
        { "Alliance", 1434, 26.3, 67.8, "ao norte de Booty Bay" } } },
    { id = 16970, free = 225, spots = { { false, 1435, 94.2, 65.1, "Misty Reed Strand" } } },
}

-- Quantos peixes por ponto de perícia até cada perícia (média do Classic).
ns.FISH_CATCHES = { { 75, 1 }, { 145, 2 }, { 190, 3 }, { 225, 4 }, { 265, 5 }, { 300, 6 } }

----------------------------------------------------------------------
-- Zonas: perícia mínima para pescar e a perícia em que nada escapa
----------------------------------------------------------------------

ns.FISH_ZONES = {
    [1411] = { 1, 25 }, [1412] = { 1, 25 }, [1420] = { 1, 25 }, [1426] = { 1, 25 }, [1429] = { 1, 25 }, [1438] = { 1, 25 }, [2521] = { 1, 25 },
    [1453] = { 1, 75 }, [1454] = { 1, 75 }, [1455] = { 1, 75 }, [1456] = { 1, 75 }, [1457] = { 1, 75 }, [1458] = { 1, 75 },
    [1413] = { 1, 75 }, [1421] = { 1, 75 }, [1432] = { 1, 75 }, [1436] = { 1, 75 }, [1439] = { 1, 75 },
    [1424] = { 55, 150 }, [1431] = { 55, 150 }, [1433] = { 55, 150 }, [1437] = { 55, 150 }, [1440] = { 55, 150 }, [1442] = { 55, 150 },
    [1416] = { 130, 225 }, [1417] = { 130, 225 }, [1434] = { 130, 225 }, [1435] = { 130, 225 }, [1441] = { 130, 225 }, [1443] = { 130, 225 },
    [1445] = { 130, 225 }, [2548] = { 130, 225 },
    [1422] = { 205, 300 }, [1425] = { 205, 300 }, [1444] = { 205, 300 }, [1446] = { 205, 300 }, [1447] = { 205, 300 }, [1448] = { 205, 300 },
    [1449] = { 205, 300 }, [1450] = { 205, 300 },
    [1423] = { 330, 425 }, [1428] = { 330, 425 }, [1430] = { 330, 425 }, [1451] = { 330, 425 }, [1452] = { 330, 425 },
    [2482] = { 330, 425, name = "Mount Hyjal" },
}

-- Partes que pedem mais que o resto da zona: { nome, mínima, nada escapa }.
ns.FISH_PARTS = {
    [1434] = { "Jaguero Isle", 205, 300 },
    [1444] = { "Jademir Lake", 330, 425 },
    [1447] = { "Bay of Storms", 330, 425 },
}

----------------------------------------------------------------------
-- A rota de 1 a 300
----------------------------------------------------------------------

-- Lugares da rota: { mapa, x, y, facção (false: as duas), lugar, note }.
ns.FISH_PLACES = {
    -- zonas iniciais (nada escapa em 25)
    tirisfal = { 1420, 66.2, 48.5, "Horde", "Brightwater Lake", note = "O treinador Clyde Kellen fica na beira do lago." },
    durotar = { 1411, 54.5, 72.6, "Horde", "Sen'jin Village", note = "Zansoa vende iscas na vila. O treinador Lau'Tiki fica mais ao sul, no litoral." },
    mulgore = { 1412, 44.3, 57.3, "Horde", "Stonebull Lake", note = "O treinador Uthan Stillwater fica na beira do lago. Harn Longcast vende iscas em Bloodhoof Village." },
    elwynn = { 1429, 48.7, 63.2, "Alliance", "Crystal Lake", note = "O treinador Lee Brown fica na beira do lago. Tharynn Bouden, em Goldshire, vende vara e Shiny Bauble." },
    dunmorogh = { 1426, 35.6, 40.5, "Alliance", "Iceflow Lake", note = "O treinador Paxton Ganter fica na beira do lago. Gretta Ganter vende iscas ali perto." },
    teldrassil = { 1438, 57.3, 67.8, "Alliance", "Lake Al'Ameth", note = "Narret Shadowgrove, em Dolanaar, vende vara e Shiny Bauble." },
    zephras = { 2521, 45.0, 48.4, false, "Shen'dar Village", note = "O ponto é o do treinador Fenn Fairweather: ainda não há capturas anotadas nesta ilha." },
    -- capitais e zonas 10-20 (nada escapa em 75)
    undercity = { 1458, 81.5, 31.6, "Horde", "Magic Quarter", note = "Armand Cromwell (treinador) e Lizbeth Cromwell (iscas) ficam ao lado. Um guia avisa que em Undercity vem mais lixo no anzol." },
    orgrimmar = { 1454, 68.5, 31.6, "Horde", "Valley of Honor", note = "Lumak (treinador) e Shankys (iscas) ficam ao lado." },
    thunderbluff = { 1456, 41.4, 59.3, "Horde", nil, note = "Kah Mistrunner (treinador) e Sewa Mistrunner (iscas) ficam na mesma cidade." },
    stormwind = { 1453, 47.0, 59.3, "Alliance", "canais", note = "Arnold Leland (treinador) e Catherine Leland (iscas) ficam na beira dos canais." },
    ironforge = { 1455, 48.1, 6.9, "Alliance", "Forlorn Cavern", note = "Grimnur Stonebrand (treinador) e Tansy Puddlefizz (iscas) ficam aqui." },
    darnassus = { 1457, 47.7, 56.5, "Alliance", nil, note = "Astaia (treinador) e Voloren (iscas) ficam ao lado." },
    silverpine = { 1421, 60.0, 34.3, "Horde", "The Decrepit Ferry" },
    ratchet = { 1413, 63.5, 41.4, false, "Ratchet", note = "Kilxx e Zizzek vendem todas as iscas na cidade." },
    westfall = { 1436, 29.7, 81.6, "Alliance", "Westfall Lighthouse" },
    darkshore = { 1439, 35.0, 43.3, "Alliance", "Auberdine" },
    lochmodan = { 1432, 41.4, 38.8, "Alliance", "The Loch", note = "Warg Deepwater (treinador) e Khara Deepwater (iscas) ficam na beira do lago." },
    -- zonas 30-40 (nada escapa em 225)
    bootybay = { 1434, 26.4, 73.7, false, "Booty Bay", note = "Old Man Heming, na cidade, vende o livro de Especialista e as Bright Baubles." },
    gromgol = { 1434, 33.1, 31.5, "Horde", "litoral ao sul de Grom'gol", note = "Nerrist, em Grom'gol, vende vara, Nightcrawlers e Bright Baubles." },
    mizjah = { 1434, 39.7, 26.4, false, "perto de Mizjah Ruins", note = "Água doce: é onde mais jogadores anotaram Raw Greater Sagefish." },
    shadowprey = { 1443, 25.1, 74.3, "Horde", "Shadowprey Village", note = "Mai'Lahii vende todas as iscas na vila." },
    brackenwall = { 1445, 38.3, 32.5, "Horde", "Brackenwall Village" },
    theramore = { 1445, 69.8, 54.3, "Alliance", "Theramore", note = "Helenia Olden, em Theramore, vende vara, Nightcrawlers e Bright Baubles." },
    faldir = { 1417, 30.1, 82.8, false, "Faldir's Cove" },
    misty = { 1416, 32.4, 30.4, false, "Misty Shore", note = "Água doce: também dá Raw Greater Sagefish." },
    pooltears = { 1435, 66.3, 43.5, false, "Pool of Tears" },
    powderfuse = { 2548, 78.4, 55.0, false, "Powderfuse Port", note = "O ponto é o de Gritta Chumwater, que vende todas as iscas: ainda não há capturas anotadas nesta zona." },
    natpagle = { 1445, 57.8, 62.2, false, "ilhota do Nat Pagle", note = "Ao lado do Nat Pagle: dá para continuar pescando logo depois de entregar a missão." },
    -- zonas 40-55 (nada escapa em 300)
    steamwheedle = { 1446, 67.5, 21.1, false, "Steamwheedle Port", note = "Litoral. Gikkix, na cidade, vende receitas de peixe (Nightfin Soup, Grilled Squid e outras)." },
    mojache = { 1444, 76.4, 46.3, "Horde", "Camp Mojache", note = "Água doce. Sheendra Tallgrass vende vara, Nightcrawlers e Bright Baubles." },
    sardor = { 1444, 30.9, 40.8, "Alliance", "Sardor Isle, ao norte de Feathermoon", note = "Litoral. Savanne, em Feathermoon Stronghold, vende todas as iscas." },
    revantusk = { 1425, 78.6, 83.3, "Horde", "litoral de Revantusk Village", note = "Litoral. Katoom the Angler vende todas as iscas e dá a missão da vara FC-5000 (+25)." },
    queldanil = { 1425, 30.5, 46.6, "Alliance", "Quel'Danil Lodge", note = "Água doce." },
    darrowmere = { 1422, 65.4, 79.3, false, "Darrowmere Lake", note = "Água doce." },
    elunara = { 1450, 50.7, 40.8, false, "Lake Elune'ara", note = "Água doce e zona tranquila. Lorelae Wintersong, em Nighthaven, vende vara, Nightcrawlers e Bright Baubles." },
    golakka = { 1449, 32.1, 51.8, false, "Golakka Hot Springs", note = "Água doce." },
    bloodvenom = { 1448, 37.5, 48.5, "Horde", "Bloodvenom Falls", note = "Água doce." },
    talonbranch = { 1448, 61.7, 23.5, "Alliance", "Talonbranch Glade", note = "Água doce." },
    -- zonas de 330 para cima (nada escapa em 425)
    mereldar = { 1423, 62.3, 80.7, false, "Lake Mereldar", note = "Água doce: é onde mais jogadores anotaram Raw Whitescale Salmon." },
    frostfire = { 1452, 36.7, 38.0, false, "Frostfire Hot Springs", note = "Água doce." },
    baystorms = { 1447, 52.2, 46.6, false, "Bay of Storms", note = "Litoral. Aqui também aparecem os Patch of Elemental Water." },
    karazhan = { 1430, 49.3, 71.7, false, "perto de Karazhan", note = "Água doce." },
}

-- Passos: de, até, isca (e até que perícia ela serve), lugares e dicas.
-- free: a perícia em que nada escapa nesses lugares.
-- other: outra forma de fazer o passo, sem isca.
ns.FISH_ROUTE = {
    { from = 1, to = 75, free = 25, title = "Lago da sua zona inicial", lure = 6529, lureTo = 25,
        places = { "tirisfal", "durotar", "mulgore", "elwynn", "dunmorogh", "teldrassil", "zephras" },
        tips = { "A isca só serve até 25: daí em diante nada escapa nesses lagos.",
            "Até 75 quase todo peixe sobe um ponto.",
            "Aos 50 (e nível 10) já dá para treinar Artífice, por 5s." } },
    { from = 75, to = 150, free = 75, title = "Sua capital, sem isca",
        places = { "undercity", "orgrimmar", "thunderbluff", "stormwind", "ironforge", "darnassus", "silverpine", "ratchet", "westfall",
            "darkshore", "lochmodan" },
        tips = { "Com 75 nada escapa nas capitais nem nas zonas 10-20: não gaste isca.",
            "O ponto vem de cada peixe pescado, não da zona: água mais difícil dá peixe melhor, não pontos mais rápidos.",
            "Aos 125 (e nível 20) já dá para usar o livro de Especialista." } },
    { from = 150, to = 225, free = 225, title = "Litoral das zonas 30-40", lure = 6532,
        places = { "bootybay", "gromgol", "mizjah", "shadowprey", "brackenwall", "theramore", "faldir", "misty", "pooltears", "powderfuse" },
        other = { title = "Mais barato: sem isca, na capital", free = 75,
            text = "Os pontos são os mesmos e você não gasta isca, mas os peixes valem bem menos.",
            places = { "undercity", "orgrimmar", "thunderbluff", "stormwind", "ironforge", "darnassus" } },
        tips = { "150 + 75 das Bright Baubles = 225: nada escapa nas zonas 30-40.",
            "Para vender: Oily Blackmouth e Firefin Snapper (óleos de Alquimia) no litoral, Raw Greater Sagefish em água doce.",
            "Aos 225 (e nível 35) faça a missão do Nat Pagle: sem ela a perícia para em 225." } },
    { from = 225, to = 300, free = 300, title = "Zonas 40-55", lure = 6532,
        places = { "steamwheedle", "mojache", "sardor", "revantusk", "queldanil", "darrowmere", "elunara", "golakka", "bloodvenom", "talonbranch" },
        other = { title = "Mais barato: sem isca, nas zonas 30-40", free = 225,
            text = "Com 225 nada escapa nestes lugares, sem gastar isca.",
            places = { "natpagle", "bootybay", "gromgol", "mizjah", "shadowprey", "brackenwall", "theramore", "misty", "powderfuse" } },
        tips = { "225 + 75 das Bright Baubles = 300: nada escapa em Tanaris, Feralas, The Hinterlands, Western Plaguelands e Moonglade.",
            "Para vender: Raw Nightfin Snapper e Raw Sunscale Salmon em água doce; Stonescale Eel e, no outono e inverno, Raw Winter Squid no litoral.",
            "É o trecho mais longo: cada ponto pede 5 ou 6 peixes." } },
    { from = 300, free = 425, title = "As zonas mais difíceis", lure = 6533,
        places = { "mereldar", "frostfire", "baystorms", "karazhan" },
        tips = { "Aqui não se pesca com menos de 330. 300 + 100 (Aquadynamic Fish Attractor, 5 minutos) + 25 (vara FC-5000) = 425: nada escapa.",
            "Sem a vara FC-5000, some a Big Iron Fishing Pole (+20) e uma comida de Pesca (+8 a +18): veja Vara e isca.",
            "É onde vêm o Raw Whitescale Salmon e o Large Raw Mightfish." } },
}

----------------------------------------------------------------------
-- Os peixes
----------------------------------------------------------------------

-- makes: { produto, efeito, receita (item) }; ref: preço de um guia em
-- dezembro de 2026 (RankedBoost, outros reinos), em cobre; hours: { de, até }
-- no horário do reino; season: "winter" ou "summer"; when e tip: textos.
ns.FISH = {
    [6291] = { makes = { { 6290, "+2 de poder de ataque por 15 min", 6325 } }, tip = "O peixe dos lagos iniciais e das capitais. Com 1 Empty Vial também vira Fish Bowl (acampamento)." },
    [6303] = { makes = { { 787, "+6 de poder de ataque por 15 min", 6326 } }, when = "Litoral das zonas iniciais e 10-20." },
    [6289] = { makes = { { 4592, "+10 de poder de ataque por 15 min", 6328 } }, when = "Água doce das zonas iniciais até as 20-30." },
    [6317] = { makes = { { 6316, "+3 de Pesca por 15 min" } }, when = "Só em Loch Modan." },
    [6308] = { makes = { { 4593, "+8 de Pesca por 15 min", 6330 } }, when = "Água doce." },
    [6361] = { makes = { { 5095, "+1 de dano mágico por 15 min", 6368 } }, when = "Litoral das zonas 10-30." },
    [6358] = { ref = 271, makes = { { 6370, "Alquimia: 2 peixes e 1 Empty Vial" } }, when = "Cardume próprio (Oily Blackmouth School); também vem em água aberta.", tip = "Os alquimistas compram: é um dos peixes mais fáceis de vender enquanto você sobe a perícia." },
    [6359] = { ref = 100, makes = { { 6371, "Alquimia: 2 peixes e 1 Empty Vial" } }, when = "Litoral. Cardume próprio (Firefin Snapper School).", tip = "Os alquimistas compram." },
    [6362] = { makes = { { 4594, "+12 de Pesca por 15 min", 6369 } }, when = "Litoral." },
    [8365] = { makes = { { 8364, "+20 de poder de ataque por 15 min", 17062 } }, when = "Água doce.", tip = "2 deles entram no Fishing Rack (acampamento, Pesca 140)." },
    [4603] = { makes = { { 6887, "+22 de dano mágico por 15 min", 13939 } }, when = "Litoral." },
    [6522] = { ref = 645, makes = { { 6657, "transforma quem come em pirata ou ninja", 6661 }, { 6662, "Alquimia: aumenta o tamanho e a força" } }, when = "Só nos oásis de The Barrens. Cardume próprio (School of Deviate Fish).", tip = "Vale bem mais que os outros peixes de zona baixa." },
    [251524] = { ref = 1491, makes = { { 251525, "comida nova do Forever", 251526 } }, when = "Só em Redridge Mountains: o rio ao sul e a leste de Lake Everstill e o lago perto de Stonewatch Keep.", tip = "O peixe mais caro que os guias apontam. Aparecem só cerca de 2 cardumes por vez: chegue antes e faça a volta." },
    [21071] = { ref = 182, makes = { { 21072, "+4 de dano mágico por 15 min", 21099 } }, when = "Cardume próprio (Sagefish School), em água doce.", tip = "Mesmo cru recupera mana: magos, sacerdotes e curandeiros compram." },
    [21153] = { ref = 338, makes = { { 21217, "+7 de dano mágico por 15 min", 21219 } }, when = "Cardume próprio (Greater Sagefish School), em água doce." },
    [13422] = { ref = 244, makes = { { 13423, "Alquimia: 1 peixe e 1 Leaded Vial" } }, when = "Litoral; melhor à noite.", tip = "Os alquimistas compram." },
    [13754] = { makes = { { 13927, "+30 de poder de ataque por 15 min", 13940 } }, when = "Litoral." },
    [13755] = { ref = 335, season = "winter", makes = { { 13928, "+1% de chance de crítico por 15 min", 13942 } }, when = "Litoral, em água aberta (não tem cardume). Só no outono e inverno: de 23 de setembro a 20 de março, mais ou menos." },
    [13756] = { season = "summer", makes = { { 13929, "+1% de chance de crítico por 15 min", 13943 } }, when = "Litoral. Só na primavera e verão: de 20 de março a 23 de setembro, mais ou menos." },
    [13757] = { when = "Água doce.", tip = "Nenhuma receita do jogo usa este peixe: venda ao vendedor." },
    [13758] = { makes = { { 13930, "+18 de Pesca por 15 min", 13941 } }, when = "Água doce.", tip = "O prato é a melhor comida de Pesca, junto com a Spinefin Halibut." },
    [13759] = { ref = 250, hours = { 18, 12 }, makes = { { 13931, "+22 de dano mágico por 15 min", 13945 } }, when = "Água doce. Morde das 18h ao meio-dia; melhor depois da meia-noite." },
    [13760] = { ref = 296, hours = { 6, 24 }, makes = { { 13932, "+40 de poder de ataque por 15 min", 13946 } }, when = "Água doce. Morde das 6h à meia-noite; melhor à tarde." },
    [13888] = { makes = { { 13933, "+28 de dano mágico por 15 min", 13947 } }, when = "Litoral das zonas mais difíceis." },
    [13889] = { ref = 916, makes = { { 13935, "+28 de dano mágico por 15 min", 13949 } }, when = "Água doce das zonas mais difíceis." },
    [13890] = { makes = { { 286152, "+150 de armadura", 286153 } }, when = "Zonas mais difíceis (330 para cima)." },
    [13893] = { makes = { { 13934, "+40 de poder de ataque por 15 min", 13948 } }, when = "Litoral das zonas mais difíceis." },
    [8959] = { makes = { { 8957, "+18 de Pesca por 15 min" } }, tip = "Os guias não dizem onde ele morde. A comida pronta é vendida pelos pescadores (8s)." },
}

-- Outras coisas que vêm na pesca e valem dinheiro.
ns.FISH_EXTRAS = {
    { id = 7080, free = 425, text = "Vem dos Patch of Elemental Water, na Bay of Storms (Azshara), e de alguns baús. Os guias dizem que a maior parte do ouro da Pesca vem dela e dos baús.",
        ways = { { "Patch of Elemental Water", 1447, 60.1, 39.7, "Bay of Storms" } } },
    { id = 7079, free = 425, text = "Vem dos Patch of Elemental Water, em Azshara. Vários pratos e itens novos do Forever pedem: veja o preço antes de vender ao vendedor.",
        ways = { { "Patch of Elemental Water", 1447, 60.1, 39.7, "Bay of Storms" } } },
    { id = 7070, free = 425, text = "Vem dos Patch of Elemental Water, em Azshara.",
        ways = { { "Patch of Elemental Water", 1447, 60.1, 39.7, "Bay of Storms" } } },
    { id = 21228, text = "Baú: não pede nível nem perícia para abrir e pode ser vendido fechado no leilão." },
    { id = 21150, text = "Baú: não pede nível nem perícia para abrir e pode ser vendido fechado no leilão." },
    { id = 21113, text = "Baú: não pede nível nem perícia para abrir e pode ser vendido fechado no leilão." },
    { id = 20708, text = "Baú: não pede nível nem perícia para abrir e pode ser vendido fechado no leilão." },
    { id = 3820, text = "A erva Stranglekelp também vem no anzol, no litoral." },
}

-- Receitas de peixe: { Cozinha que pede, preço no vendedor (cobre) }.
-- text: as que nenhum vendedor tem. ways: { nome, mapa, x, y, lugar }.
ns.FISH_RECIPES = {
    [6325] = { 1, 40 }, [6326] = { 1, 40 }, [6328] = { 50, 400 }, [6330] = { 100, 1200 }, [6368] = { 50, 400 }, [6369] = { 175, 2200 },
    [17062] = { 175, 2200 }, [21099] = { 80, 500 }, [21219] = { 175, 5000 }, [13939] = { 225, 16000 }, [13940] = { 225, 16000 },
    [13941] = { 225, 16000 }, [13942] = { 240, 16000 }, [13943] = { 240, 16000 }, [13945] = { 250, 20000 }, [13946] = { 250, 20000 },
    [13947] = { 275, 20000 }, [13948] = { 275, 20000 }, [13949] = { 275, 20000 },
    [6661] = { 85, nil, text = "Nenhum vendedor tem: cai de criaturas. Procure no leilão." },
    [251526] = { 85, nil, text = "Nenhum vendedor tem: cai de criaturas de Redridge Mountains, cerca de 1 em 4.100. Procure no leilão." },
    [286153] = { 225, nil, text = "Nenhum vendedor tem: a receita fica no chão, em Deadwind Pass. Vincula.", ways = { { "Recipe: Plated Armorfish", 1430, 52.4, 34.5 } } },
}

----------------------------------------------------------------------
-- Missões
----------------------------------------------------------------------

-- { nome, npc, faction, level, skill, text, ways = { nome, mapa, x, y, lugar } }
ns.FISH_QUESTS = {
    [7815] = { name = "Snapjaws, Mon!", npc = 14740, faction = "Horde", level = 44,
        text = "Mate 15 Saltwater Snapjaw, as tartarugas de nível 49-50 do litoral de The Hinterlands, e volte ao Katoom.",
        ways = { { "Saltwater Snapjaw (perto da vila)", 1425, 80.3, 72.0, "The Overlook Cliffs" }, { "Saltwater Snapjaw (norte)", 1425, 84.9, 45.4, "The Overlook Cliffs" } } },
    [1141] = { name = "The Family and the Fishing Pole", npc = 10216, faction = "Alliance", level = 10,
        text = "Pesque 6 Darkshore Grouper no litoral de Auberdine e entregue a Gubber Blump.",
        ways = { { "Darkshore Grouper", 1439, 35.7, 44.7, "Auberdine" } } },
    [1580] = { name = "Electropellers", npc = 3666, faction = "Alliance", level = 10, skill = 30,
        text = "Pesque 12 Electropellers em Darkshore e entregue a Wizbang Cranktoggle.",
        ways = { { "Electropellers (sul)", 1439, 44.3, 74.4, "Grove of the Ancients" }, { "Electropellers (norte)", 1439, 50.7, 23.8 } } },
}

----------------------------------------------------------------------
-- Vara, isca, comida, acampamento e concurso
----------------------------------------------------------------------

-- header: título de grupo; id: item; bonus: Pesca que dá; level e skill: o
-- que pede; seller: mostra quem vende; quest: missão; text: parágrafos;
-- ways: lugares; faction: só uma facção consegue.
ns.FISH_GEAR = {
    { header = "Varas" },
    { id = 6256, bonus = 0, seller = true, text = { "A vara básica: sem uma vara equipada não dá para pescar. Quase todo vendedor de materiais tem." } },
    { id = 12225, bonus = 3, skill = 1, faction = "Alliance", quest = 1141, text = { "Recompensa de missão (vincula). A Strong Fishing Pole, de 9s, já dá mais." } },
    { id = 6365, bonus = 5, level = 5, skill = 10, seller = true, text = { "A melhor vara que um vendedor tem." } },
    { id = 6367, bonus = 20, level = 25, skill = 100, text = { "Não vincula: procure na Casa de Leilões. Cai (cerca de 1%) das Shellfish Trap, no fundo do mar do litoral de Desolace." },
        ways = { { "Shellfish Trap", 1443, 23.1, 81.0, "litoral ao sul de Shadowprey Village" }, { "Shellfish Trap (oeste)", 1443, 18.9, 77.2, "litoral ao sul de Shadowprey Village" } } },
    { id = 19022, short = "Extreme Angler FC-5000", bonus = 25, skill = 100, faction = "Horde", quest = 7815, text = { "A melhor vara de missão, e só a Horda faz. Vincula." } },
    { id = 19970, bonus = 35, skill = 300, text = { "Prêmio de quem vence o concurso de domingo. Vincula." }, contest = true },
    { header = "Iscas (duram na vara)" },
    { id = 6529, bonus = 25, minutes = 10, seller = true, text = { "10 minutos. Não pede perícia: serve para os primeiros 25 pontos." } },
    { id = 6530, bonus = 50, minutes = 10, skill = 50, seller = true, text = { "10 minutos." } },
    { id = 6811, bonus = 50, minutes = 10, skill = 50, faction = "Alliance", quest = 1580, text = { "10 minutos. Recompensa da missão; o Fishing Rack também dá iscas." } },
    { id = 6532, bonus = 75, minutes = 10, skill = 100, seller = true, text = { "10 minutos. É a isca da rota de 150 a 300." } },
    { id = 7307, bonus = 75, minutes = 10, skill = 100, text = { "10 minutos. Cai das Rotted One (nível 25-26), em Duskwood. A Bright Baubles dá o mesmo bônus e se compra." },
        ways = { { "Rotted One", 1431, 21.5, 36.0 } } },
    { id = 6533, bonus = 100, minutes = 5, skill = 100, seller = true, text = { "Só 5 minutos: gasta o dobro por hora. Use nas zonas de 425, ou para pescar onde a Bright Baubles não basta." } },
    { id = 291005, bonus = 60, minutes = 5, skill = 50, text = { "5 minutos. Vem do Fishing Rack (acampamento). Vincula." } },
    { header = "Comida de Pesca (15 minutos)" },
    { id = 6316, bonus = 3, level = 5, text = { "Feita com Raw Loch Frenzy, de Loch Modan." } },
    { id = 5476, bonus = 5, level = 5, text = { "Feita de Cozinha, para quem começa." } },
    { id = 4593, bonus = 8, level = 15, seller = true, text = { "Pronta no vendedor: a mais barata que ajuda de verdade." } },
    { id = 4594, bonus = 12, level = 25, seller = true, text = { "Pronta no vendedor." } },
    { id = 13930, bonus = 18, level = 35, text = { "Cozinha 225: 1 Raw Redgill. A receita é de Kelsey Yance, em Booty Bay." }, fish = 13758 },
    { id = 8957, bonus = 18, level = 45, seller = true, text = { "Pronta no vendedor (8s)." } },
    { header = "Outros bônus" },
    { id = 11152, short = "Enchant Gloves - Fishing", bonus = 2, text = { "Encantamento de luvas (Encantamento 145). A fórmula cai dos murlocs de Hillsbrad Foothills e não vincula." },
        ways = { { "Torn Fin Muckdweller", 1424, 26.5, 74.1, "Western Strand" } } },
    { id = 19972, bonus = 5, contest = true, text = { "Chapéu: entregue Keefer's Angelfish ao Fishbot 5000 durante o concurso. Vincula." } },
    { id = 19969, short = "Extreme Anglin' Boots", bonus = 5, contest = true, text = { "Botas: entregue Brownell's Blue Striped Racer ao Fishbot 5000 durante o concurso. Vincula." } },
    { id = 19971, short = "Eternium Fishing Line", bonus = 5, skill = 150, contest = true, text = { "Linha que fica na vara para sempre: entregue Dezian Queenfish ao Fishbot 5000 durante o concurso. Vincula." } },
    { id = 259846, bonus = 25, text = { "Ao usar, põe na vara uma isca de +25 por 10 minutos, sem gastar nada. Vincula. As fontes ainda não dizem onde se consegue." } },
    { header = "Acampamento e talentos" },
    { id = 279967, skill = 20, text = { "Pesca 20: 1 Raw Brilliant Smallfish e 1 Empty Vial.", "Perto de uma fogueira, quem descansa ali ganha +8% em todos os atributos (não soma com Blessing of Kings)." } },
    { id = 279965, skill = 140, text = { "Pesca 140: 2 Simple Wood, 1 Crystal Vial e 2 Raw Mithril Head Trout.", "Por 1 hora o grupo pode pescar peixes incomuns, e cada um pega iscas ali.",
        "A planta (Blueprint: Fishing Rack) cai de Gelihast, em Blackfathom Deeps, e não vincula: procure no leilão.", "Os três itens de acampamento dividem 1 hora de recarga." }, plan = 273141 },
    { id = 279966, skill = 300, text = { "Pesca 300: 5 Simple Wood, 2 Bolt of Runecloth e 1 Seasonal Fish Steaks.", "Como o Fishing Rack, mas para peixes raros.",
        "A planta (Blueprint: Fishing Hut) cai de Jammal'an the Prophet, em Sunken Temple, e não vincula." }, plan = 273119 },
    { key = "legacy", name = "Talentos de Legado (Legacy)", short = "Talentos de Legado", text = { "Working Overtime: +10% de chance de subir a perícia, em qualquer profissão. É o que mais ajuda a subir a Pesca.",
        "Luremaster: com uma isca na vara, até 50% de chance de vir um peixe a mais (o peixe extra não dá ponto)." } },
    { header = "Concurso" },
    { key = "contest", name = "Concurso de domingo", contest = true, text = {
        "Todo domingo, das 14h às 16h no horário do reino, em Stranglethorn Vale; a entrega vai até as 17h.",
        "Pesque Speckled Tastyfish nos cardumes School of Tastyfish do litoral (dentro de Booty Bay não aparecem) e entregue 40 a Riggle Bassbait, em Booty Bay. O peixe some em 4 horas.",
        "Com 225 de Pesca, contando vara e isca, nada escapa. Com menos de 130 não dá para participar.",
        "Quem vence leva a Arcanite Fishing Pole (+35) e uma Extravagant Extravaganza Coin, que se troca com Jang. Quem não vence pode entregar 5 peixes ao Jang.",
        "A Blizzard aumentou o número de vencedores em novembro, sem dizer para quantos (os guias falam em 50 ou 250)." } },
}
-- Lugares do concurso: { nome, mapa, x, y, lugar }.
ns.FISH_CONTEST = { day = 1, from = 14, to = 16, turnin = 17,
    ways = { { "School of Tastyfish", 1434, 34.6, 32.2, "litoral ao sul de Grom'gol" }, { "Riggle Bassbait", 1434, 27.4, 76.9, "Booty Bay" },
        { "Jang", 1434, 26.7, 76.4, "Booty Bay" }, { "Fishbot 5000", 1434, 26.8, 76.5, "Booty Bay" } } }

----------------------------------------------------------------------
-- NPCs: treinadores, vendedores e missões
----------------------------------------------------------------------

-- Cada NPC: { nome, mapa, x, y (0 a 100), facção (false: as duas), lugar },
-- como em ns.TAILOR_NPCS (Data/Tailoring.lua).
ns.FISH_NPCS = {
    [66] = { "Tharynn Bouden", 1429, 41.8, 67.2, "Alliance", "Goldshire" },
    [777] = { "Amy Davenport", 1433, 24.0, 47.3, "Alliance", "Lakeshire" },
    [843] = { "Gina MacGregor", 1436, 57.6, 54.0, "Alliance", "Sentinel Hill" },
    [960] = { "Gunder Thornbush", 1431, 73.8, 45.1, "Alliance", "Darkshire" },
    [989] = { "Banalash", 1435, 44.8, 56.6, "Horde", "Stonard" },
    [1148] = { "Nerrist", 1434, 32.7, 29.2, "Horde", "Grom'gol Base Camp" },
    [1250] = { "Drake Lindgren", 1429, 83.3, 66.7, "Alliance", "Eastvale Logging Camp" },
    [1286] = { "Edna Mullby", 1453, 64.7, 71.3, "Alliance" },
    [1456] = { "Kersok Prond", 1437, 10.4, 60.6, "Alliance", "Menethil Harbor" },
    [1465] = { "Drac Roughcut", 1432, 35.6, 49.1, "Alliance", "Thelsamar" },
    [1651] = { "Lee Brown", 1429, 47.6, 62.3, "Alliance", "Crystal Lake" },
    [1678] = { "Vernon Hale", 1433, 22.4, 47.8, "Alliance", "Lakeshire" },
    [1680] = { "Matthew Hooper", 1433, 21.9, 51.1, "Alliance", "Lakeshire" },
    [1683] = { "Warg Deepwater", 1432, 40.5, 39.7, "Alliance", "The Loch" },
    [1684] = { "Khara Deepwater", 1432, 40.3, 39.3, "Alliance", "The Loch" },
    [1692] = { "Golorn Frostbeard", 1426, 46.7, 53.5, "Alliance", "Kharanos" },
    [1700] = { "Paxton Ganter", 1426, 35.5, 40.2, "Alliance", "Iceflow Lake" },
    [2118] = { "Abigail Shiel", 1420, 61.0, 52.4, "Horde", "Brill" },
    [2367] = { "Donald Rabonne", 1424, 50.4, 64.2, "Alliance", "Southshore" },
    [2381] = { "Micha Yance", 1424, 48.9, 55.0, "Alliance", "Southshore" },
    [2383] = { "Lindea Rabonne", 1424, 50.0, 62.7, "Alliance", "Southshore" },
    [2393] = { "Christoph Jeffcoat", 1424, 62.3, 19.0, "Horde", "Tarren Mill" },
    [2397] = { "Derak Nightfall", 1424, 63.1, 19.4, "Horde", "Tarren Mill" },
    [2626] = { "Old Man Heming", 1434, 27.4, 77.2, false, "Booty Bay", note = "Também vende Shiny Bauble, Nightcrawlers e Bright Baubles." },
    [2664] = { "Kelsey Yance", 1434, 28.2, 74.3, false, "Booty Bay" },
    [2810] = { "Hammon Karwn", 1417, 46.5, 47.4, "Alliance", "Refuge Pointe" },
    [2821] = { "Keena", 1417, 74.1, 32.7, "Horde", "Hammerfall" },
    [2834] = { "Myizz Luckycatch", 1434, 27.5, 77.1, false, "Booty Bay" },
    [2842] = { "Wigcik", 1434, 28.0, 77.0, false, "Booty Bay" },
    [3027] = { "Naal Mistrunner", 1456, 51.0, 52.5, "Horde" },
    [3028] = { "Kah Mistrunner", 1456, 56.1, 46.4, "Horde" },
    [3029] = { "Sewa Mistrunner", 1456, 55.8, 47.0, "Horde" },
    [3081] = { "Wunna Darkmane", 1412, 45.6, 61.7, "Horde", "Bloodhoof Village" },
    [3085] = { "Gloria Femmel", 1433, 21.6, 43.5, "Alliance", "Lakeshire" },
    [3086] = { "Gretchen Vogel", 1433, 17.8, 44.3, "Alliance", "Lakeshire" },
    [3168] = { "Flakk", 1411, 53.0, 42.0, "Horde", "Razor Hill" },
    [3178] = { "Stuart Fleming", 1437, 8.0, 58.4, "Alliance", "Menethil Harbor" },
    [3179] = { "Harold Riggs", 1437, 8.1, 58.6, "Alliance", "Menethil Harbor" },
    [3187] = { "Tai'tasi", 1411, 56.4, 73.8, "Horde", "Sen'jin Village" },
    [3332] = { "Lumak", 1454, 69.8, 29.2, "Horde", "Valley of Honor" },
    [3333] = { "Shankys", 1454, 70.0, 29.8, "Horde", "Valley of Honor" },
    [3367] = { "Felika", 1454, 60.6, 48.9, "Horde" },
    [3400] = { "Xen'to", 1454, 57.6, 52.9, "Horde" },
    [3482] = { "Tari'qa", 1413, 51.7, 30.0, "Horde", "The Crossroads" },
    [3497] = { "Kilxx", 1413, 62.8, 38.2, false, "Ratchet" },
    [3499] = { "Ranik", 1413, 61.9, 38.7, false, "Ratchet" },
    [3540] = { "Hal McAllister", 1424, 50.8, 62.7, "Alliance", "Southshore" },
    [3550] = { "Martine Tramblay", 1420, 65.9, 59.6, "Horde" },
    [3556] = { "Andrew Hilbert", 1421, 43.2, 40.7, "Horde", "The Sepulcher" },
    [3572] = { "Zizzek", 1413, 62.0, 39.1, false, "Ratchet" },
    [3607] = { "Androl Oakhand", 1438, 55.9, 93.5, "Alliance", "Rut'theran Village" },
    [3614] = { "Narret Shadowgrove", 1438, 55.3, 57.1, "Alliance", "Dolanaar" },
    [3666] = { "Wizbang Cranktoggle", 1439, 37.0, 44.1, "Alliance", "Auberdine" },
    [3779] = { "Syurana", 1452, 51.6, 29.8, "Alliance", "Starfall Village" },
    [3954] = { "Dalria", 1440, 35.1, 52.1, "Alliance", "Astranaar" },
    [3955] = { "Shandrina", 1440, 49.5, 67.1, "Alliance", "Silverwind Refuge" },
    [4084] = { "Chylina", 1442, 35.5, 6.2, "Alliance", "Stonetalon Peak" },
    [4156] = { "Astaia", 1457, 47.9, 56.6, "Alliance" },
    [4194] = { "Ullanna", 1439, 43.8, 76.4, "Alliance", "Grove of the Ancients" },
    [4200] = { "Laird", 1439, 36.8, 44.3, "Alliance", "Auberdine" },
    [4221] = { "Talaelar", 1457, 47.5, 57.5, "Alliance" },
    [4222] = { "Voloren", 1457, 46.9, 57.0, "Alliance" },
    [4223] = { "Fyldan", 1457, 48.5, 21.6, "Alliance" },
    [4229] = { "Mythrin'dir", 1457, 61.0, 17.7, "Alliance" },
    [4265] = { "Nyoma", 1438, 57.2, 61.3, "Alliance", "Dolanaar" },
    [4305] = { "Kriggon Talsone", 1436, 36.2, 90.2, "Alliance", "Westfall Lighthouse" },
    [4307] = { "Heldan Galesong", 1439, 37.0, 56.4, "Alliance" },
    [4553] = { "Ronald Burch", 1458, 62.3, 43.1, "Horde" },
    [4561] = { "Daniel Bartlett", 1458, 64.0, 37.4, "Horde" },
    [4573] = { "Armand Cromwell", 1458, 80.7, 31.3, "Horde", "Magic Quarter" },
    [4574] = { "Lizbeth Cromwell", 1458, 81.0, 30.8, "Horde", "Magic Quarter" },
    [4775] = { "Felicia Doan", 1458, 64.1, 50.6, "Horde" },
    [4877] = { "Jandia", 1441, 46.2, 51.5, "Horde", "Freewind Post" },
    [4897] = { "Helenia Olden", 1445, 66.4, 51.5, "Alliance", "Theramore" },
    [5100] = { "Fillius Fizzlespinner", 1455, 38.1, 73.7, "Alliance" },
    [5160] = { "Emrul Riknussun", 1455, 59.9, 37.4, "Alliance" },
    [5161] = { "Grimnur Stonebrand", 1455, 48.1, 6.9, "Alliance", "Forlorn Cavern" },
    [5162] = { "Tansy Puddlefizz", 1455, 48.2, 6.5, "Alliance", "Forlorn Cavern" },
    [5163] = { "Burbik Gearspanner", 1455, 46.4, 26.9, "Alliance" },
    [5483] = { "Erika Tate", 1453, 78.5, 52.9, "Alliance" },
    [5493] = { "Arnold Leland", 1453, 55.0, 69.7, "Alliance" },
    [5494] = { "Catherine Leland", 1453, 55.1, 69.8, "Alliance" },
    [5690] = { "Clyde Kellen", 1420, 67.2, 51.0, "Horde", "Brightwater Lake" },
    [5748] = { "Killian Sanatha", 1421, 33.0, 17.9, "Horde" },
    [5814] = { "Innkeeper Thulbek", 1434, 31.5, 29.8, "Horde", "Grom'gol Base Camp" },
    [5817] = { "Shimra", 1454, 47.9, 80.3, "Horde" },
    [5938] = { "Uthan Stillwater", 1412, 44.2, 63.8, "Horde", "Stonebull Lake" },
    [5940] = { "Harn Longcast", 1412, 46.7, 59.1, "Horde", "Bloodhoof Village" },
    [5941] = { "Lau'Tiki", 1411, 53.2, 81.6, "Horde", "Sen'jin Village" },
    [5942] = { "Zansoa", 1411, 56.1, 73.4, "Horde", "Sen'jin Village" },
    [6301] = { "Gorbold Steelhand", 1439, 38.1, 41.2, "Alliance", "Auberdine" },
    [6727] = { "Innkeeper Brianna", 1433, 21.9, 44.8, "Alliance", "Lakeshire" },
    [6738] = { "Innkeeper Kimlya", 1440, 37.0, 49.2, "Alliance", "Astranaar" },
    [6791] = { "Innkeeper Wiley", 1413, 62.0, 39.4, false, "Ratchet" },
    [6807] = { "Innkeeper Skindle", 1434, 27.0, 77.3, false, "Booty Bay" },
    [7943] = { "Harklane", 1444, 31.0, 46.2, "Alliance", "Feathermoon Stronghold" },
    [7945] = { "Savanne", 1444, 31.1, 46.1, "Alliance", "Feathermoon Stronghold" },
    [7946] = { "Brannock", 1444, 32.2, 41.6, "Alliance", "Feathermoon Stronghold" },
    [7947] = { "Vivianna", 1444, 31.3, 43.5, "Alliance", "Feathermoon Stronghold" },
    [8137] = { "Gikkix", 1446, 66.6, 22.1, false, "Steamwheedle Port" },
    [8145] = { "Sheendra Tallgrass", 1444, 74.5, 42.7, "Horde", "Camp Mojache" },
    [8307] = { "Tarban Hearthgrain", 1413, 55.2, 32.1, "Horde", "The Crossroads" },
    [8363] = { "Shadi Mistrunner", 1456, 40.6, 64.0, "Horde" },
    [8508] = { "Gretta Ganter", 1426, 31.5, 44.6, "Alliance", "Brewnall Village" },
    [8931] = { "Innkeeper Heather", 1436, 52.9, 53.7, "Alliance", "Sentinel Hill" },
    [8934] = { "Christopher Hewen", 1436, 52.2, 52.8, "Alliance", "Sentinel Hill" },
    [9636] = { "Kireena", 1443, 51.0, 53.5, "Horde" },
    [10118] = { "Nessa Shadowsong", 1438, 56.3, 92.4, "Alliance", "Rut'theran Village" },
    [10216] = { "Gubber Blump", 1439, 36.1, 44.9, "Alliance", "Auberdine" },
    [11187] = { "Himmik", 1452, 61.3, 39.2, false, "Everlook" },
    [11189] = { "Qia", 1452, 61.2, 37.2, false, "Everlook" },
    [12022] = { "Lorelae Wintersong", 1450, 48.2, 40.1, false, "Nighthaven" },
    [12028] = { "Lah'Mawhani", 1443, 23.1, 71.6, "Horde", "Shadowprey Village" },
    [12031] = { "Mai'Lahii", 1443, 22.6, 72.0, "Horde", "Shadowprey Village" },
    [12032] = { "Lui'Mala", 1443, 22.7, 72.4, "Horde", "Shadowprey Village" },
    [12033] = { "Wulan", 1443, 26.2, 69.7, "Horde", "Shadowprey Village" },
    [12043] = { "Kulwia", 1442, 45.4, 59.3, "Horde", "Sun Rock Retreat" },
    [12245] = { "Vendor-Tron 1000", 1443, 60.3, 38.1, false, "Kormek's Hut" },
    [12919] = { "Nat Pagle", 1445, 58.6, 60.1, false, "ilhota ao sul de Theramore", note = "Para chegar é preciso nadar um pouco." },
    [12941] = { "Jase Farlane", 1423, 70.9, 48.1, false },
    [12957] = { "Blimo Gadgetspring", 1447, 45.2, 90.8, false, "The Ruined Reaches" },
    [12958] = { "Gigget Zipcoil", 1425, 34.5, 38.6, false },
    [12961] = { "Kil'Hiwana", 1440, 10.8, 33.7, "Horde", "Zoram'gar Outpost" },
    [12962] = { "Wik'Tar", 1440, 11.7, 34.1, "Horde", "Zoram'gar Outpost" },
    [14731] = { "Lard", 1425, 78.1, 81.4, "Horde", "Revantusk Village" },
    [14738] = { "Otho Moji'ko", 1425, 79.4, 79.1, "Horde", "Revantusk Village" },
    [14740] = { "Katoom the Angler", 1425, 80.3, 81.5, "Horde", "Revantusk Village", note = "Treina, vende todas as iscas e dá a missão da vara FC-5000 (Horda)." },
    [15077] = { "Riggle Bassbait", 1434, 27.4, 76.9, false, "Booty Bay" },
    [15078] = { "Jang", 1434, 26.7, 76.3, false, "Booty Bay" },
    [15079] = { "Fishbot 5000", 1434, 26.8, 76.5, false, "Booty Bay" },
    [15179] = { "Mishta", 1451, 49.9, 36.3, false, "Cenarion Hold" },
    [248198] = { "Aza'bek", 1413, 49.7, 29.4, "Horde", "The Crossroads" },
    [251905] = { "Zerril Softbreeze", 2521, 43.9, 43.8, false, "Shen'dar Village" },
    [251992] = { "Fenn Fairweather", 2521, 45.0, 48.4, false, "Shen'dar Village" },
    [252020] = { "Jack Findle", 1416, 13.2, 71.6, "Alliance", "Dalaran" },
    [252083] = { "Derek Odds", 1416, 12.5, 66.0, "Alliance" },
    [252449] = { "Iallion Featherfall", 2521, 59.0, 75.5, false, "Valanaar" },
    [254360] = { "Belandiel Farflight", 2521, 44.8, 45.0, false, "Shen'dar Village" },
    [255701] = { "Maralus", 2652, 42.9, 78.8, false },
    [255877] = { "Hunter Moore", 1424, 54.1, 80.3, "Alliance", "ilha ao sul da costa" },
    [256731] = { "Kalsey Sanden", 1433, 10.8, 72.7, "Alliance" },
    [257006] = { "Nyalah Brightfire", 2521, 60.6, 72.7, false, "Valanaar" },
    [257008] = { "Baelann Swiftcurrent", 2521, 63.3, 75.7, false, "Valanaar" },
    [259962] = { "Fimbo Greasemitz", 2548, 79.0, 54.2, false, "Powderfuse Port" },
    [260487] = { "Gritta Chumwater", 2548, 78.4, 55.0, false, "Powderfuse Port" },
    [260558] = { "Krix", 2548, 79.3, 54.8, false, "Powderfuse Port" },
    [260559] = { "Gilliwigs", 2548, 79.3, 54.7, "Alliance", "Powderfuse Port" },
    [267000] = { "Paige", 1416, 20.8, 74.7, "Alliance" },
    [270545] = { "Kenneth \"Kirby\" Millstead", 2548, 65.4, 90.0, "Alliance" },
    [270780] = { "Qujo", 1425, 78.0, 77.8, "Horde", "Revantusk Village" },
    [272646] = { "Miranda Turner", 2548, 63.5, 82.5, "Alliance" },
}

-- Ensinam Aprendiz e Artífice.
ns.FISH_TRAINERS = { 1651, 1680, 1683, 1700, 2367, 2834, 3028, 3179, 3332, 3607, 4156, 4573, 5161, 5493, 5690, 5938, 5941, 7946, 12032, 12961, 14740, 251992, 255877, 257008, 260558 }

-- Quem vende: "NPCs : itens" (varas, iscas, o livro, comidas e receitas).
ns.FISH_SELLERS = [[
989 1148 1286 2810 2821 3367 3779 3954 3955 4229 4561 4775 4897 5163 8363 11189 12022 12245 12941 12957 12958 15179 252020 255701 260559 : 6256 6530 6532
2834 2842 3086 3540 4200 4221 5814 6727 6738 6791 6807 7943 8931 11187 14731 : 4593 4594 8957
3085 3400 4223 5160 5483 8307 14738 248198 251905 252083 256731 259962 267000 270780 272646 : 21099 21219
777 843 1465 3482 3499 3556 4194 12043 252449 254360 : 6256 6529 6530
1250 1692 2118 3081 3168 3187 3614 10216 : 6256 6529
3572 4222 7945 12031 14740 257008 270545 : 6256 6365 6529 6530 6532 6533 273636
960 1456 2393 4877 5100 9636 : 6530 6532
5817 6301 8934 12028 : 6256 6529 6530 6532
7947 8145 : 6256 6530 6532 13947 13948 13949
4084 : 4593
1684 : 4593 4594 6256 6325 6328 6365 6529 6530 6532 6533 8957 273636
3497 : 4593 4594 6256 6330 6365 6368 6529 6530 6532 6533 8957 273636
3178 : 4593 4594 6256 6365 6368 6369 6529 6530 6532 6533 8957 17062 273636
12962 : 4593 4594 6256 6365 6369 6529 6530 6532 6533 8957 17062 273636
1678 : 4593 4594 6256 6365 6529 6530 6532 6533 8957 273636
4305 : 4593 4594 6326 6368 8957
4307 : 4593 4594 6368 6369 8957 17062
8137 : 4593 4594 8957 13939 13942 13945 13946
251992 : 6256
3550 : 6256 6325 6326 6529 6530 6532 273636
4574 : 6256 6325 6328 6365 6369 6529 6530 6532 6533 17062 273636
5940 : 6256 6325 6328 6365 6529 6530 6532 6533 273636
66 : 6256 6325 6328 6529
5494 : 6256 6325 6330 6365 6368 6529 6530 6532 6533 273636
3029 : 6256 6325 6330 6365 6529 6530 6532 273636
8508 : 6256 6325 6365 6529 6530 6532 6533 273636
5162 : 6256 6326 6328 6365 6369 6529 6530 6532 6533 17062 273636
10118 : 6256 6326 6365 6368 6529 6530 6532 6533 273636
5942 : 6256 6326 6368 6529 6530 6532 273636
260487 : 6256 6330 6365 6368 6529 6530 6532 6533 273636
2383 : 6256 6330 6365 6369 6529 6530 6532 6533 17062 273636
3333 : 6256 6368 6369 6529 6530 6532 6533 17062 273636
2626 : 6256 6529 6530 6532 16083 273636
4265 : 6325 6328 21099 21219
257006 : 6326 6328
3027 : 6328 6330 21099 21219
5748 : 6328 6368
4553 : 6330 6368 21099 21219
2397 : 6330 21099 21219
2664 : 6369 13940 13941 13943 17062 21099 21219
12033 : 6369 17062 21099 21219
2381 : 6530 6532 21099 21219
]]

----------------------------------------------------------------------
-- Onde cada peixe foi pescado
----------------------------------------------------------------------

-- "peixe zona facção x y capturas perícia lugar": o ponto com mais capturas
-- por perto, uma linha por facção quando o melhor fica numa cidade inimiga
-- (- : as duas). Peixe 0: os melhores pontos da zona, com quantas capturas há
-- em volta. Perícia: em que nada escapa ali, se for diferente da zona (0: a
-- da zona). "peixe zona": pescado na zona, sem o ponto.
ns.FISH_SPOTS = [[
0 1411 H 37.5 15.9 13 0 Thunder Ridge
0 1411 H 54.5 72.6 6 0 Sen'jin Village
0 1411 H 34.9 55.6 6 0 Southfury River
0 1412 H 44.3 57.3 26 0 Stonebull Lake
0 1413 - 63.5 41.4 41 0 Ratchet
0 1413 - 47.1 39.4 22 0 Lushwater Oasis
0 1413 - 64.2 57.7 15 0 litoral de Northwatch Hold
0 1416 - 32.4 30.4 26 0 Misty Shore
0 1416 - 15.1 53.5 22 0 Lordamere Lake
0 1416 - 35.5 12.9 18 0
0 1417 - 27.0 53.2 26 0 Stromgarde Keep
0 1417 - 30.1 82.8 15 0 Faldir's Cove
0 1417 - 44.8 74.7 13 0 Thandol Span
0 1420 H 66.2 48.5 17 0 Brightwater Lake
0 1420 H 50.4 52.2 8 0 Stillwater Pond
0 1421 H 37.0 28.1 24 0 North Tide's Hollow
0 1421 - 60.0 34.3 20 0 The Decrepit Ferry
0 1421 - 42.3 76.3 9 0 Pyrewood Village
0 1421 A 33.1 20.4 23 0 The Skittering Dark
0 1422 - 33.8 69.4 110 0
0 1422 - 65.4 79.3 103 0 Darrowmere Lake
0 1422 - 54.0 73.3 78 0 Sorrow Hill
0 1423 - 62.3 80.7 81 0 Lake Mereldar
0 1423 - 32.7 17.4 31 0 Stratholme
0 1423 - 98.4 79.6 26 0 litoral leste
0 1424 - 66.1 85.5 15 0 Eastern Strand
0 1424 - 65.0 38.8 15 0
0 1424 H 38.0 69.9 15 0 Western Strand
0 1424 A 51.6 63.5 42 0 Southshore
0 1425 - 50.8 35.1 77 0 Agol'watha
0 1425 H 78.6 83.3 66 0 The Overlook Cliffs
0 1425 A 30.5 46.6 90 0 Quel'Danil Lodge
0 1426 A 35.6 40.5 8 0 Iceflow Lake
0 1428 - 83.0 46.1 2 0 Dreadmaul Rock
0 1429 A 48.7 63.2 23 0 Crystal Lake
0 1429 A 32.5 65.2 17 0
0 1429 A 74.5 72.7 11 0
0 1430 - 49.3 71.7 49 0 Karazhan
0 1430 - 42.5 28.0 34 0 Deadman's Crossing
0 1431 - 81.6 16.2 5 0 The Darkened Bank
0 1432 - 48.2 65.3 12 0 The Loch
0 1432 - 62.0 52.8 8 0
0 1432 H 56.6 35.0 7 0 The Loch
0 1432 A 41.4 38.8 22 0 The Loch
0 1433 - 64.0 70.5 0 0 rio ao sul de Lake Everstill
0 1433 - 75.0 60.0 0 0 lago perto de Stonewatch Keep
0 1434 H 33.1 31.5 63 0 litoral ao sul de Grom'gol
0 1434 - 26.4 73.7 55 0 Booty Bay
0 1434 - 21.7 18.2 47 0 litoral noroeste
0 1434 A 39.0 60.9 44 0 Ruins of Aboraz
0 1434 - 38.9 77.3 39 300 Jaguero Isle
0 1435 - 78.9 95.4 8 0 litoral sul
0 1435 - 90.4 73.4 7 0 Misty Reed Strand
0 1435 - 66.3 43.5 6 0 Pool of Tears
0 1436 - 29.7 81.6 18 0 Westfall Lighthouse
0 1436 - 25.6 61.3 16 0 litoral oeste
0 1436 - 52.9 8.3 15 0
0 1437 - 12.5 41.9 49 0 Bluegill Marsh
0 1437 - 30.5 14.6 23 0 Saltspray Glen
0 1437 H 18.2 22.3 19 0 Sundown Marsh
0 1437 A 6.6 60.0 105 0 Menethil Harbor
0 1438 A 57.3 67.8 11 0 Lake Al'Ameth
0 1438 A 40.3 64.7 9 0 Pools of Arlithrien
0 1438 A 43.6 28.6 8 0 Wellspring Lake
0 1439 - 41.7 25.2 19 0 litoral norte
0 1439 - 51.8 27.4 15 0 Cliffspring River
0 1439 H 42.6 74.5 15 0 Grove of the Ancients
0 1439 A 35.0 43.3 50 0 Auberdine
0 1440 H 10.2 30.0 28 0 The Zoram Strand
0 1440 - 9.2 14.4 12 0 The Zoram Strand
0 1440 - 47.3 69.6 11 0 Mystral Lake
0 1440 A 37.8 49.8 10 0 Astranaar
0 1441 - 35.5 33.7 12 0 Darkcloud Pinnacle
0 1442 - 70.3 52.7 19 0 Windshear Crag
0 1442 - 47.9 39.9 12 0 Mirkfallon Lake
0 1443 H 25.1 74.3 34 0 Shadowprey Village
0 1443 - 36.3 26.7 33 0 Ethel Rethor
0 1443 - 41.6 79.8 8 0
0 1443 A 24.7 81.5 10 0 litoral ao sul de Shadowprey Village
0 1444 H 76.4 46.3 142 0 Camp Mojache
0 1444 - 63.4 51.4 84 0 Verdantis River
0 1444 - 44.3 45.0 81 0 The Forgotten Coast
0 1444 A 30.9 40.8 65 0 Sardor Isle
0 1444 - 49.6 8.7 52 425 Jademir Lake
0 1445 - 62.4 33.3 31 0 Witch Hill
0 1445 H 38.3 32.5 30 0 Brackenwall Village
0 1445 - 57.0 14.5 27 0 Witch Hill
0 1445 A 69.8 54.3 54 0 Theramore
0 1446 - 67.5 21.1 90 0 Steamwheedle Port
0 1446 - 70.0 39.8 67 0 Lost Rigger Cove
0 1446 - 65.5 59.9 32 0 Southbreak Shore
0 1447 - 52.2 46.6 184 425 Bay of Storms
0 1447 - 60.9 63.0 119 425 Southridge Beach
0 1447 - 39.9 80.2 44 0 Lake Mennar
0 1448 H 37.5 48.5 44 0 Bloodvenom Falls
0 1448 - 47.4 23.8 20 0 Irontree Woods
0 1448 H 62.0 11.2 10 0 Felpaw Village
0 1448 A 61.7 23.5 32 0 Talonbranch Glade
0 1448 A 41.3 48.8 25 0 Bloodvenom Falls
0 1449 - 37.1 26.7 54 0 Lakkari Tar Pits
0 1449 - 32.1 51.8 48 0 Golakka Hot Springs
0 1450 - 50.7 40.8 174 0 Lake Elune'ara
0 1450 - 47.3 59.6 132 0 Lake Elune'ara
0 1450 - 60.3 48.6 102 0 Lake Elune'ara
0 1451 - 58.6 75.4 8 0 Hive'Regal
0 1452 - 36.7 38.0 30 0 Frostfire Hot Springs
0 1453 A 47.0 59.3 31 0 canais
0 1453 A 62.5 48.7 16 0 canais
0 1454 H 68.5 31.6 28 0 Valley of Honor
0 1454 H 36.2 82.0 8 0 Valley of Spirits
0 1455 A 48.1 6.9 0 0 Forlorn Cavern
0 1456 H 41.4 59.3 21 0
0 1457 A 42.3 44.8 25 0
0 1457 A 54.2 32.6 12 0
0 1457 A 47.7 56.5 8 0
0 1458 H 66.9 40.4 6 0 canais
0 2521 - 45.0 48.4 0 0 Shen'dar Village
0 2521 - 63.3 75.7 0 0 Valanaar
0 2548 - 78.4 55.0 0 0 Powderfuse Port
4603 1417
4603 1423
4603 1425
4603 1434
4603 1435
4603 1443
4603 1444
4603 1445
4603 1446
4603 1447
6289 1411
6289 1412
6289 1413
6289 1420
6289 1421
6289 1424
6289 1426
6289 1429
6289 1431
6289 1432
6289 1433
6289 1436
6289 1437
6289 1438
6289 1439
6289 1440
6289 1442
6289 1453
6289 1454
6289 1456
6289 1457
6289 1458
6291 1411 H 37.5 15.9 46 0 Thunder Ridge
6291 1412 H 44.3 57.3 52 0 Stonebull Lake
6291 1413 - 47.1 39.4 26 0 Lushwater Oasis
6291 1420 H 66.2 48.5 42 0 Brightwater Lake
6291 1421 - 60.0 34.3 19 0 The Decrepit Ferry
6291 1426 A 35.6 40.5 13 0 Iceflow Lake
6291 1429 A 48.7 63.2 122 0 Crystal Lake
6291 1431 - 81.6 16.2 9 0 The Darkened Bank
6291 1432 H 48.2 65.3 10 0 The Loch
6291 1432 A 41.4 38.8 10 0 The Loch
6291 1436 - 46.4 57.9 14 0 Moonbrook
6291 1438 A 57.3 67.8 43 0 Lake Al'Ameth
6291 1439 - 52.0 28.9 30 0 Cliffspring River
6291 1453 A 47.0 59.3 74 0 canais
6291 1454 H 68.5 31.6 36 0 Valley of Honor
6291 1456 H 41.4 59.3 21 0
6291 1457 A 42.3 44.8 38 0
6291 1458 H 66.9 40.4 14 0 canais
6303 1411
6303 1413
6303 1420
6303 1421
6303 1436
6303 1438
6303 1439
6308 1413
6308 1416
6308 1417
6308 1421
6308 1424
6308 1431
6308 1432
6308 1433
6308 1434
6308 1435
6308 1436
6308 1437
6308 1439
6308 1440
6308 1441
6308 1442
6308 1443
6308 1445
6308 1453
6308 1454
6308 1456
6308 1457
6308 1458
6317 1432 H 48.2 65.3 25 0 The Loch
6317 1432 A 41.4 38.8 25 0 The Loch
6358 1413 - 63.5 41.4 33 0 Ratchet
6358 1417 - 29.9 83.1 17 0 Faldir's Cove
6358 1421 H 37.3 28.6 35 0 North Tide's Hollow
6358 1421 A 36.1 25.4 35 0 North Tide's Hollow
6358 1422 - 33.8 69.4 154 0
6358 1424 H 65.5 83.0 59 0 Eastern Strand
6358 1424 A 51.6 63.5 59 0 Southshore
6358 1425 H 50.8 35.1 45 0 Agol'watha
6358 1425 A 30.1 47.2 45 0 Quel'Danil Lodge
6358 1434 H 31.0 32.2 169 0 litoral ao sul de Grom'gol
6358 1434 A 26.7 73.4 169 0 Booty Bay
6358 1435 - 78.9 95.3 14 0 litoral sul
6358 1436 - 28.6 30.7 64 0 litoral oeste
6358 1437 H 12.1 43.4 95 0 Bluegill Marsh
6358 1437 A 6.6 60.0 95 0 Menethil Harbor
6358 1439 H 41.7 25.2 80 0 litoral norte
6358 1439 A 34.8 43.2 80 0 Auberdine
6358 1440 H 9.1 35.4 17 0 The Zoram Strand
6358 1440 A 9.9 16.1 17 0 The Zoram Strand
6358 1443 H 25.8 77.5 35 0 Shadowprey Village
6358 1443 A 37.2 25.4 35 0 Ethel Rethor
6358 1444 H 75.5 44.7 99 0 Camp Mojache
6358 1444 A 44.4 43.4 99 0 The Forgotten Coast
6358 1445 H 57.8 62.2 123 0 ilhota do Nat Pagle
6358 1445 A 69.8 54.3 123 0 Theramore
6358 1446 - 68.1 39.7 53 0 Lost Rigger Cove
6358 1447 - 49.9 55.6 62 425 Bay of Storms
6358 1448 H 37.3 49.1 16 0 Bloodvenom Falls
6358 1448 A 61.7 23.5 16 0 Talonbranch Glade
6358 1449 - 36.4 24.9 17 0 Lakkari Tar Pits
6358 1450 - 47.4 59.6 129 0 Lake Elune'ara
6359 1417 - 28.2 85.6 15 0 Faldir's Cove
6359 1424 H 65.5 83.0 51 0 Eastern Strand
6359 1424 A 51.6 62.7 51 0 Southshore
6359 1425 H 78.5 83.3 34 0 The Overlook Cliffs
6359 1425 A 82.2 56.0 34 0 The Overlook Cliffs
6359 1434 H 31.0 32.2 188 0 litoral ao sul de Grom'gol
6359 1434 A 26.7 73.4 188 0 Booty Bay
6359 1435 - 90.4 73.4 16 0 Misty Reed Strand
6359 1437 H 12.5 40.5 85 0 Bluegill Marsh
6359 1437 A 5.6 58.6 85 0 Menethil Harbor
6359 1440 H 10.8 33.4 9 0 The Zoram Strand
6359 1440 A 3.8 39.6 9 0 The Zoram Strand
6359 1442 - 70.3 52.7 30 0 Windshear Crag
6359 1443 H 25.8 77.5 34 0 Shadowprey Village
6359 1443 A 37.2 25.4 34 0 Ethel Rethor
6359 1444 - 44.3 45.1 75 0 The Forgotten Coast
6359 1445 H 47.1 37.7 127 0 The Quagmire
6359 1445 A 69.8 54.3 127 0 Theramore
6359 1446 - 68.5 34.3 82 0 litoral ao sul de Steamwheedle Port
6359 1447 - 50.6 48.3 156 425 Bay of Storms
6361 1413 - 64.6 42.4 36 0 The Merchant Coast
6361 1421 - 32.7 17.2 32 0 The Skittering Dark
6361 1424 H 24.7 68.2 38 0 Western Strand
6361 1424 A 51.3 62.9 38 0 Southshore
6361 1436 - 29.7 81.6 55 0 Westfall Lighthouse
6361 1437 H 12.5 41.9 98 0 Bluegill Marsh
6361 1437 A 6.6 60.0 98 0 Menethil Harbor
6361 1439 H 32.4 42.0 43 0 litoral de Auberdine
6361 1439 A 35.0 43.3 43 0 Auberdine
6361 1440 H 10.2 30.0 32 0 The Zoram Strand
6361 1440 A 9.2 14.4 32 0 The Zoram Strand
6362 1417
6362 1425
6362 1434
6362 1435
6362 1443
6362 1444
6362 1445
6362 1446
6362 1447
6522 1413 - 46.6 38.5 22 0 Lushwater Oasis
8365 1416 - 75.4 65.4 82 0 Chillwind Point
8365 1417 - 27.0 53.2 57 0 Stromgarde Keep
8365 1422 - 33.8 69.4 160 0
8365 1425 H 50.8 35.1 44 0 Agol'watha
8365 1425 A 30.9 46.3 44 0 Quel'Danil Lodge
8365 1434 - 39.9 16.7 80 0 Lake Nazferiti
8365 1435 - 66.3 43.5 28 0 Pool of Tears
8365 1441 - 35.5 33.7 19 0 Darkcloud Pinnacle
8365 1443 H 22.8 73.3 40 0 Shadowprey Village
8365 1443 A 36.1 28.3 40 0 Ethel Rethor
8365 1444 H 76.6 46.7 64 0 Camp Mojache
8365 1444 A 62.9 51.5 64 0 Verdantis River
8365 1445 H 38.3 32.5 125 0 Brackenwall Village
8365 1445 A 58.0 31.5 125 0 Witch Hill
8365 1447 - 39.8 80.2 21 0 Lake Mennar
8365 1448 H 37.2 49.1 15 0 Bloodvenom Falls
8365 1448 A 61.7 23.5 15 0 Talonbranch Glade
8365 1449 - 36.4 24.9 17 0 Lakkari Tar Pits
8365 1450 - 50.6 41.1 125 0 Lake Elune'ara
13422 1423 - 98.4 79.6 6 0 litoral leste
13422 1425 H 78.5 83.3 26 0 The Overlook Cliffs
13422 1425 A 82.4 52.5 26 0 The Overlook Cliffs
13422 1434 - 29.3 83.3 88 0 Wild Shore
13422 1444 - 44.3 45.1 76 0 The Forgotten Coast
13422 1446 - 68.5 34.3 81 0 litoral ao sul de Steamwheedle Port
13422 1447 - 52.1 46.2 263 425 Bay of Storms
13754 1425 H 78.5 83.3 33 0 The Overlook Cliffs
13754 1425 A 82.2 56.0 33 0 The Overlook Cliffs
13754 1434 - 38.9 77.3 13 300 Jaguero Isle
13754 1444 H 44.3 45.0 51 0 The Forgotten Coast
13754 1444 A 30.9 40.8 51 0 Sardor Isle
13754 1446 - 67.5 21.0 54 0 Steamwheedle Port
13754 1447 - 52.1 46.2 138 425 Bay of Storms
13755 1425 H 78.6 83.3 29 0 The Overlook Cliffs
13755 1425 A 83.3 42.1 29 0 The Overlook Cliffs
13755 1434 - 38.9 77.3 17 300 Jaguero Isle
13755 1444 H 44.3 45.1 42 0 The Forgotten Coast
13755 1444 A 32.0 41.4 42 0 Sardor Isle
13755 1446 - 68.3 28.8 47 0 litoral ao sul de Steamwheedle Port
13755 1447 - 53.6 46.4 255 425 Bay of Storms
13756 1423 - 98.4 79.6 7 0 litoral leste
13756 1425 H 80.0 81.1 25 0 The Overlook Cliffs
13756 1425 A 82.2 56.0 25 0 The Overlook Cliffs
13756 1444 H 43.6 42.6 24 0 The Forgotten Coast
13756 1444 A 32.0 41.4 24 0 Sardor Isle
13756 1446 - 67.5 20.7 27 0 Steamwheedle Port
13756 1447 - 55.8 44.8 100 425 Bay of Storms
13757 1422 - 32.3 68.5 27 0
13757 1423 - 62.0 80.4 27 0 Lake Mereldar
13757 1425 H 54.6 37.1 19 0 Agol'watha
13757 1425 A 30.5 46.6 19 0 Quel'Danil Lodge
13757 1428 - 83.0 46.1 1 0 Dreadmaul Rock
13757 1430 - 42.5 28.0 13 0 Deadman's Crossing
13757 1444 H 75.5 44.7 39 0 Camp Mojache
13757 1444 A 62.9 51.5 39 0 Verdantis River
13757 1447 - 39.8 79.3 12 0 Lake Mennar
13757 1448 H 38.0 48.9 16 0 Bloodvenom Falls
13757 1448 A 61.7 23.5 16 0 Talonbranch Glade
13757 1449 - 31.1 54.5 18 0 Golakka Hot Springs
13757 1450 - 50.4 41.4 14 0 Lake Elune'ara
13757 1451 - 58.6 75.4 4 0 Hive'Regal
13757 1452 - 36.6 36.7 12 0 Frostfire Hot Springs
13758 1422 - 33.8 69.4 240 0
13758 1423 - 64.4 79.2 10 0 Lake Mereldar
13758 1425 - 50.8 35.1 93 0 Agol'watha
13758 1430 - 49.3 71.7 17 0 Karazhan
13758 1444 H 76.4 46.3 92 0 Camp Mojache
13758 1444 A 63.4 51.4 92 0 Verdantis River
13758 1447 - 39.9 80.2 33 0 Lake Mennar
13758 1448 H 41.1 48.3 44 0 Bloodvenom Falls
13758 1448 A 47.4 23.8 44 0 Irontree Woods
13758 1449 - 32.1 51.8 57 0 Golakka Hot Springs
13758 1450 - 50.6 41.1 198 0 Lake Elune'ara
13758 1451 - 58.6 75.4 2 0 Hive'Regal
13758 1452 - 36.7 38.0 10 0 Frostfire Hot Springs
13759 1422 - 33.8 69.4 194 0
13759 1423 - 62.3 80.7 44 0 Lake Mereldar
13759 1425 - 50.8 35.1 64 0 Agol'watha
13759 1430 - 49.3 71.7 20 0 Karazhan
13759 1444 H 76.4 46.3 85 0 Camp Mojache
13759 1444 A 62.9 51.5 85 0 Verdantis River
13759 1447 - 41.3 79.7 25 0 Lake Mennar
13759 1448 H 37.2 49.1 22 0 Bloodvenom Falls
13759 1448 A 61.7 23.5 22 0 Talonbranch Glade
13759 1449 - 36.4 24.7 27 0 Lakkari Tar Pits
13759 1450 - 50.7 40.8 158 0 Lake Elune'ara
13759 1451 - 58.6 75.4 2 0 Hive'Regal
13759 1452 - 36.7 38.1 12 0 Frostfire Hot Springs
13760 1422 - 65.0 78.0 136 0 Darrowmere Lake
13760 1423 - 62.0 80.4 35 0 Lake Mereldar
13760 1425 H 51.6 36.3 42 0 Agol'watha
13760 1425 A 29.0 46.2 42 0 Quel'Danil Lodge
13760 1430 - 42.2 27.9 16 0 Deadman's Crossing
13760 1444 H 76.6 46.7 67 0 Camp Mojache
13760 1444 A 62.9 51.5 67 0 Verdantis River
13760 1447 - 39.9 80.2 23 0 Lake Mennar
13760 1448 H 38.0 48.9 20 0 Bloodvenom Falls
13760 1448 A 61.7 23.5 20 0 Talonbranch Glade
13760 1449 - 31.8 52.8 17 0 Golakka Hot Springs
13760 1450 - 50.6 41.1 109 0 Lake Elune'ara
13760 1451 - 58.6 75.4 4 0 Hive'Regal
13760 1452 - 36.6 36.7 11 0 Frostfire Hot Springs
13888 1423 - 98.3 79.5 6 0 litoral leste
13888 1447 - 55.5 51.8 143 425 Bay of Storms
13889 1423 - 63.3 80.6 60 0 Lake Mereldar
13889 1428 - 83.0 46.1 1 0 Dreadmaul Rock
13889 1430 - 49.3 71.7 28 0 Karazhan
13889 1444 - 49.6 8.7 19 425 Jademir Lake
13889 1451 - 58.6 75.4 4 0 Hive'Regal
13889 1452 - 36.7 38.1 13 0 Frostfire Hot Springs
13893 1423 - 98.4 79.6 7 0 litoral leste
13893 1447 - 55.5 51.8 116 425 Bay of Storms
21071 1421 - 59.4 33.4 22 0 The Decrepit Ferry
21071 1424 - 65.0 38.8 62 0
21071 1432 - 59.9 41.6 36 0
21071 1440 - 47.3 69.6 39 0 Mystral Lake
21071 1442 - 47.9 39.9 12 0 Mirkfallon Lake
21153 1416 - 32.4 30.4 48 0 Misty Shore
21153 1434 - 39.7 26.4 50 0 Mizjah Ruins
251524 1433 - 64.0 70.5 0 0 rio ao sul de Lake Everstill
251524 1433 - 75.0 60.0 0 0 lago perto de Stonewatch Keep
]]

----------------------------------------------------------------------
-- Nomes em inglês, para quando o jogo ainda não carregou o item
----------------------------------------------------------------------

for id, name in pairs({
    [787] = "Slitherskin Mackerel", [3820] = "Stranglekelp", [4592] = "Longjaw Mud Snapper",
    [4593] = "Bristle Whisker Catfish", [4594] = "Rockscale Cod", [4603] = "Raw Spotted Yellowtail",
    [5095] = "Rainbow Fin Albacore", [5476] = "Fillet of Frenzy", [6256] = "Fishing Pole",
    [6289] = "Raw Longjaw Mud Snapper", [6290] = "Brilliant Smallfish", [6291] = "Raw Brilliant Smallfish",
    [6303] = "Raw Slitherskin Mackerel", [6308] = "Raw Bristle Whisker Catfish", [6316] = "Loch Frenzy Delight",
    [6317] = "Raw Loch Frenzy", [6325] = "Recipe: Brilliant Smallfish", [6326] = "Recipe: Slitherskin Mackerel",
    [6328] = "Recipe: Longjaw Mud Snapper", [6330] = "Recipe: Bristle Whisker Catfish", [6358] = "Oily Blackmouth",
    [6359] = "Firefin Snapper", [6361] = "Raw Rainbow Fin Albacore", [6362] = "Raw Rockscale Cod",
    [6365] = "Strong Fishing Pole", [6367] = "Big Iron Fishing Pole", [6368] = "Recipe: Rainbow Fin Albacore",
    [6369] = "Recipe: Rockscale Cod", [6370] = "Blackmouth Oil", [6371] = "Fire Oil", [6522] = "Deviate Fish",
    [6529] = "Shiny Bauble", [6530] = "Nightcrawlers", [6532] = "Bright Baubles",
    [6533] = "Aquadynamic Fish Attractor", [6657] = "Savory Deviate Delight",
    [6661] = "Recipe: Savory Deviate Delight", [6662] = "Elixir of Giant Growth", [6811] = "Aquadynamic Fish Lens",
    [6887] = "Spotted Yellowtail", [7070] = "Elemental Water", [7079] = "Globe of Water", [7080] = "Essence of Water",
    [7307] = "Flesh Eating Worm", [8364] = "Mithril Head Trout", [8365] = "Raw Mithril Head Trout",
    [8957] = "Spinefin Halibut", [8959] = "Raw Spinefin Halibut", [11152] = "Formula: Enchant Gloves - Fishing",
    [12225] = "Blump Family Fishing Pole", [13422] = "Stonescale Eel", [13423] = "Stonescale Oil",
    [13754] = "Raw Glossy Mightfish", [13755] = "Raw Winter Squid", [13756] = "Raw Summer Bass",
    [13757] = "Lightning Eel", [13758] = "Raw Redgill", [13759] = "Raw Nightfin Snapper",
    [13760] = "Raw Sunscale Salmon", [13888] = "Darkclaw Lobster", [13889] = "Raw Whitescale Salmon",
    [13890] = "Raw Plated Armorfish", [13893] = "Large Raw Mightfish", [13927] = "Cooked Glossy Mightfish",
    [13928] = "Grilled Squid", [13929] = "Hot Smoked Bass", [13930] = "Filet of Redgill", [13931] = "Nightfin Soup",
    [13932] = "Poached Sunscale Salmon", [13933] = "Lobster Stew", [13934] = "Mightfish Steak",
    [13935] = "Baked Salmon", [13939] = "Recipe: Spotted Yellowtail", [13940] = "Recipe: Cooked Glossy Mightfish",
    [13941] = "Recipe: Filet of Redgill", [13942] = "Recipe: Grilled Squid", [13943] = "Recipe: Hot Smoked Bass",
    [13945] = "Recipe: Nightfin Soup", [13946] = "Recipe: Poached Sunscale Salmon", [13947] = "Recipe: Lobster Stew",
    [13948] = "Recipe: Mightfish Steak", [13949] = "Recipe: Baked Salmon",
    [16083] = "Expert Fishing - The Bass and You", [16967] = "Feralas Ahi", [16968] = "Sar'theris Striker",
    [16969] = "Savage Coast Blue Sailfin", [16970] = "Misty Reed Mahi Mahi", [17062] = "Recipe: Mithril Head Trout",
    [19022] = "Nat Pagle's Extreme Angler FC-5000", [19969] = "Nat Pagle's Extreme Anglin' Boots",
    [19970] = "Arcanite Fishing Pole", [19971] = "High Test Eternium Fishing Line", [19972] = "Lucky Fishing Hat",
    [20708] = "Tightly Sealed Trunk", [21071] = "Raw Sagefish", [21072] = "Smoked Sagefish",
    [21099] = "Recipe: Smoked Sagefish", [21113] = "Watertight Trunk", [21150] = "Iron Bound Trunk",
    [21153] = "Raw Greater Sagefish", [21217] = "Sagefish Delight", [21219] = "Recipe: Sagefish Delight",
    [21228] = "Mithril Bound Trunk", [251524] = "Whimsyfin", [251525] = "Savory Whimsyfin Delight",
    [251526] = "Recipe: Savory Whimsyfin Delight", [259846] = "Wide-Brimmed Fishing Hat",
    [273119] = "Blueprint: Fishing Hut", [273141] = "Blueprint: Fishing Rack", [273636] = "Chef's Knife",
    [279965] = "Fishing Rack", [279966] = "Fishing Hut", [279967] = "Fish Bowl", [286152] = "Plated Armorfish",
    [286153] = "Recipe: Plated Armorfish", [291005] = "Camper's Lure",
}) do
    ns.ITEM_NAMES[id] = ns.ITEM_NAMES[id] or name
end
