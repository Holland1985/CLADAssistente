-- CLAD Assistente: os mapas do mundo aberto.
-- [uiMapID] = { nivel minimo, nivel maximo, nome em ingles, continente }
-- O nome mostrado vem do proprio jogo (C_Map.GetMapInfo, no idioma do
-- cliente); o nome daqui so aparece se o jogo nao responder.
-- Faixas de nivel: Warcraft Wiki, "Zones by level (original)", e as paginas
-- das zonas novas do Forever (Zephras Isle, Riverglades), como no OpenMap.
-- Cidades nao tem faixa (nil).

local _, ns = ...

ns.KALIMDOR, ns.EASTERN_KINGDOMS = 1414, 1415

ns.ZONES = {
    -- Reinos do Leste
    [1416] = { 30, 40, "Alterac Mountains", 1415 },
    [1417] = { 30, 40, "Arathi Highlands", 1415 },
    [1418] = { 35, 45, "Badlands", 1415 },
    [1419] = { 45, 55, "Blasted Lands", 1415 },
    [1420] = { 1, 10, "Tirisfal Glades", 1415 },
    [1421] = { 10, 20, "Silverpine Forest", 1415 },
    [1422] = { 51, 58, "Western Plaguelands", 1415 },
    [1423] = { 53, 60, "Eastern Plaguelands", 1415 },
    [1424] = { 20, 30, "Hillsbrad Foothills", 1415 },
    [1425] = { 40, 50, "The Hinterlands", 1415 },
    [1426] = { 1, 10, "Dun Morogh", 1415 },
    [1427] = { 45, 50, "Searing Gorge", 1415 },
    [1428] = { 50, 58, "Burning Steppes", 1415 },
    [1429] = { 1, 10, "Elwynn Forest", 1415 },
    [1430] = { 55, 60, "Deadwind Pass", 1415 },
    [1431] = { 18, 30, "Duskwood", 1415 },
    [1432] = { 10, 20, "Loch Modan", 1415 },
    [1433] = { 15, 25, "Redridge Mountains", 1415 },
    [1434] = { 30, 45, "Stranglethorn Vale", 1415 },
    [1435] = { 35, 45, "Swamp of Sorrows", 1415 },
    [1436] = { 10, 20, "Westfall", 1415 },
    [1437] = { 20, 30, "Wetlands", 1415 },
    [1453] = { nil, nil, "Stormwind City", 1415 },
    [1455] = { nil, nil, "Ironforge", 1415 },
    [1458] = { nil, nil, "Undercity", 1415 },
    -- Kalimdor
    [1411] = { 1, 10, "Durotar", 1414 },
    [1412] = { 1, 10, "Mulgore", 1414 },
    [1413] = { 10, 25, "The Barrens", 1414 },
    [1438] = { 1, 10, "Teldrassil", 1414 },
    [1439] = { 10, 20, "Darkshore", 1414 },
    [1440] = { 18, 30, "Ashenvale", 1414 },
    [1441] = { 25, 35, "Thousand Needles", 1414 },
    [1442] = { 15, 27, "Stonetalon Mountains", 1414 },
    [1443] = { 30, 40, "Desolace", 1414 },
    [1444] = { 40, 50, "Feralas", 1414 },
    [1445] = { 35, 45, "Dustwallow Marsh", 1414 },
    [1446] = { 40, 50, "Tanaris", 1414 },
    [1447] = { 45, 55, "Azshara", 1414 },
    [1448] = { 48, 55, "Felwood", 1414 },
    [1449] = { 48, 55, "Un'Goro Crater", 1414 },
    [1450] = { 55, 60, "Moonglade", 1414 },
    [1451] = { 55, 60, "Silithus", 1414 },
    [1452] = { 55, 60, "Winterspring", 1414 },
    [1454] = { nil, nil, "Orgrimmar", 1414 },
    [1456] = { nil, nil, "Thunder Bluff", 1414 },
    [1457] = { nil, nil, "Darnassus", 1414 },
    -- Zonas novas do Forever
    [2521] = { 1, 12, "Zephras Isle", nil },
    [2548] = { 35, 45, "Riverglades", nil },
}

ns.CONTINENT_NAMES = {
    [1414] = "Kalimdor",
    [1415] = "Reinos do Leste",
}

----------------------------------------------------------------------
-- A cidade de cada raça e os barcos, zepelins e dirigíveis
----------------------------------------------------------------------

-- Para onde mandar cada raça primeiro (uiMapID, na ordem). A raça vem do
-- nome interno do jogo (UnitRace) ou do número dela: os Skyborne têm um
-- número por facção.
ns.RACE_HOMES = {
    Human = { 1453 }, Dwarf = { 1455 }, Gnome = { 1455 }, NightElf = { 1457 },
    Orc = { 1454 }, Troll = { 1454 }, Tauren = { 1456 }, Scourge = { 1458 },
    [95] = { 2521, 1453 }, -- Skyborne da Aliança: Zephras Isle, depois Stormwind
    [96] = { 2521, 1456 }, -- Skyborne da Horda: Zephras Isle, depois Thunder Bluff
}
-- Raça desconhecida: a capital da facção.
ns.FACTION_HOMES = { Horde = { 1454 }, Alliance = { 1453 } }

ns.CAPITALS = { [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true }

-- Zonas de Kalimdor em que só se chega de barco (nome da "terra" delas).
ns.ISLANDS = { [1438] = "teldrassil", [1457] = "teldrassil" }

-- { tipo, facção (false: as duas), ponta, ponta }, ida e volta, a não ser com
-- oneway. Ponta: { nome, instância do mundo, x (norte), y (oeste), zona }.
-- Posições: tabelas do jogo, do addon OpenMap (Copyright (c) 2026 OpenMap
-- contributors, licença MIT).
ns.TRANSPORTS = {
    { "zepelim", "Horde", { "Orgrimmar", 1, 1318.1, -4658.0, 1411 }, { "Undercity", 0, 2062.4, 293.0, 1420 } },
    { "zepelim", "Horde", { "Orgrimmar", 1, 1360.9, -4631.3, 1411 }, { "Grom'gol", 0, -12464.0, 231.6, 1434 } },
    { "zepelim", "Horde", { "Undercity", 0, 2062.6, 235.3, 1420 }, { "Grom'gol", 0, -12406.9, 211.8, 1434 } },
    { "dirigível", "Horde", { "Mulgore", 1, -802.0, 366.5, 1412 }, { "Zephras Isle", 2991, 1952.5, 1019.1, 2521 } },
    { "barco", "Alliance", { "Menethil Harbor", 0, -3905.2, -585.8, 1437 }, { "Theramore", 1, -4016.4, -4740.6, 1445 } },
    { "barco", "Alliance", { "Menethil Harbor", 0, -3709.5, -575.1, 1437 }, { "Auberdine", 1, 6406.2, 823.1, 1439 } },
    { "barco", "Alliance", { "Southshore", 0, -1102.6, -554.7, 1424 }, { "Auberdine", 1, 6406.2, 823.1, 1439 }, oneway = true },
    { "barco", "Alliance", { "Stormwind", 0, -8654.5, 1344.4, 1453 }, { "Auberdine", 1, 6548.3, 942.2, 1439 } },
    { "barco", "Alliance", { "Auberdine", 1, 6594.4, 759.8, 1439 }, { "Rut'theran Village", 1, 8532.0, 1023.7, 1438 } },
    { "dirigível", "Alliance", { "Alterac Mountains", 0, 544.8, 424.2, 1416 }, { "Zephras Isle", 2991, 1848.3, 569.1, 2521 } },
    { "barco", false, { "Booty Bay", 0, -14277.7, 582.9, 1434 }, { "Ratchet", 1, -1005.6, -3841.6, 1413 } },
    { "barco", false, { "Steamwheedle Port", 1, -6932.6, -4950.8, 1446 }, { "Powderfuse Port", 0, -8232.3, -5800.8, 2548 } },
}
