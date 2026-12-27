-- CLAD Assistente: Alfaiataria - rota para subir barato, treinadores e
-- vendedores com o lugar de cada um, preços de vendedor e o que dá dinheiro.
--
-- Rota: o consenso dos guias de Alfaiataria do WoW Forever (Wowhead,
-- novembro de 2026; Method, Timesaver e Conquest Capped, dezembro de 2026),
-- trocando os passos caros (elementais) por receitas de treinador com rolos
-- que você mesmo faz. Os passos foram conferidos com as cores das receitas
-- (Data/Recipes2.lua): cada um fica laranja ou amarelo na faixa indicada.
-- A aba Alfaiataria mostra o custo de cada passo com os preços do seu reino
-- e, em "Barato", o que sobe a perícia mais barato agora.

local _, ns = ...

-- Preço no vendedor (cobre) dos materiais vendidos por NPC (Warcraft Wiki e
-- guias). O addon troca pelo preço que você vir no vendedor (Prices.lua).
ns.VENDOR_PRICES = {
    [2320] = 10,     -- Coarse Thread
    [2321] = 100,    -- Fine Thread
    [4291] = 500,    -- Silken Thread
    [8343] = 2000,   -- Heavy Silken Thread
    [14341] = 5000,  -- Rune Thread
    [2324] = 25,     -- Bleach
    [2604] = 50,     -- Red Dye
    [6260] = 50,     -- Blue Dye
    [2605] = 100,    -- Green Dye
    [4340] = 350,    -- Gray Dye
    [4341] = 500,    -- Yellow Dye
    [2325] = 1000,   -- Black Dye
    [6261] = 1000,   -- Orange Dye
    [4342] = 2500,   -- Purple Dye
    [10290] = 2500,  -- Pink Dye
}

-- Níveis da profissão: a partir de que perícia se treina, o novo máximo,
-- o nível do personagem, o custo (cobre, do Wowhead Forever) e o nível de
-- treinador que ensina (ns.TAILOR_TRAINERS).
ns.TAILOR_TRAINING = {
    { skill = 50, cap = 150, level = 10, cost = 500, name = "Artífice (Journeyman)", tier = 2 },
    { skill = 125, cap = 225, level = 20, cost = 5000, name = "Especialista (Expert)", tier = 3 },
    { skill = 200, cap = 300, level = 35, cost = 50000, name = "Artesão (Artisan)", tier = 4 },
}

-- Rota: { de, até, feitiço, nota }.
ns.TAILOR_ROUTE = {
    { 1, 45, 2963, "Receita inicial. Guarde os rolos: os dois próximos passos usam todos." },
    { 45, 70, 8776, "Usa os rolos de linho que você já fez." },
    { 70, 75, 2397 },
    { 75, 80, 2964, "Depois de 80 o rolo fica verde: continue fazendo rolos de lã só para os próximos passos (Woolen Cape usa 1, Double-stitched Woolen Shoulders usa 3)." },
    { 80, 100, 2402 },
    { 100, 110, 3839, "Guarde os rolos de seda: Azure Silk Hood, Formal White Shirt e Crimson Silk Vest usam." },
    { 110, 125, 3848 },
    { 125, 135, 8760, "Blue Dye: vendedor de materiais de Alfaiataria." },
    { 135, 150, 3871, "Bleach: vendedor de materiais. Entre 140 e 145, Bolt of Mageweave também é laranja, e os rolos servem mais à frente." },
    { 150, 170, 8791, "Red Dye: vendedor de materiais." },
    { 170, 185, 12048, "Black Mageweave Leggings tem os mesmos materiais e as mesmas cores." },
    { 185, 205, 12053, "Aos 200 já dá para treinar Artesão (sem ele a perícia para em 225). O mesmo treinador é o único que ensina Bolt of Runecloth (205) e Runecloth Belt (210): indo com 210 você faz uma viagem só." },
    { 205, 210, 18401, "Guarde os rolos: tudo daqui até 300 usa Bolt of Runecloth." },
    { 210, 235, 18402, "Última receita de treinador. Daqui em diante os padrões vêm de vendedores, missões ou do leilão." },
    { 235, 250, 18409, "Padrão: Darnall, em Nighthaven (Moonglade), cerca de 1g 20s, estoque limitado." },
    { 250, 260, 18423, "Padrão: Darnall, em Nighthaven (Moonglade)." },
    { 260, 280, 1257487, "Padrão: Aliança - Pexmit (Mount Hyjal, 10g); Horda - missão Threading A Solution (Mount Hyjal)." },
    { 280, 285, 23662, "Padrão: Meilosh, em Timbermaw Hold (Felwood); pede reputação Amigável com Timbermaw Hold." },
    { 285, 292, 1297120, "Padrão: Mishta, em Cenarion Hold (Silithus), 7g 50s." },
    { 292, 299, 1297121, "Padrão: Mishta, em Cenarion Hold (Silithus), 7g 50s." },
    { 299, 300, 1297122, "Padrão: Mishta, em Cenarion Hold (Silithus)." },
}

-- Dicas por receita (aparecem no detalhe da receita).
ns.TAILOR_NOTES = {
    [18560] = "O que mais rende na Alfaiataria do Forever. Padrão: Qia, em Everlook (Winterspring). Só num Poço da Lua: Nighthaven (Moonglade) e Cenarion Hold (Silithus) servem às duas facções. Recarga de 4 dias; também sobe a perícia (laranja até 270).",
    [1257443] = "Padrão por 60 Merchant's Favor (pede reputação Amigável): Jim'bek (Horda, Durotar Supply and Logistics, The Barrens) ou Mivin Shadowweave (Aliança). Merchant's Favor vem das Waylaid Crates.",
    [1257465] = "Padrão por 60 Merchant's Favor (pede reputação Amigável): Jim'bek (Horda, Durotar Supply and Logistics, The Barrens) ou Mivin Shadowweave (Aliança). Merchant's Favor vem das Waylaid Crates.",
    [3757] = "Os guias avisam: costuma vender por menos que os materiais.",
    [6688] = "Os guias avisam: costuma vender por menos que os materiais.",
    [3758] = "Os guias avisam: costuma vender por menos que os materiais.",
    [1306545] = "Bolsa nova do Forever, procurada por bruxos.",
    [18436] = "Robe procurado por quem cura e lança feitiços: costuma vender bem.",
    [27724] = "Bolsa de ervas: herbalistas compram.",
    [1257492] = "Bolsa de reagentes grande: costuma vender bem.",
    [18445] = "Bolsa grande: costuma vender bem.",
}

-- O que os guias apontam como lucrativo (a aba mostra o lucro com os preços
-- do seu reino, quando o addon os tiver).
ns.TAILOR_GOLD = {
    18560,   -- Mooncloth
    1306545, -- Felblood Soul Bag
    18436,   -- Robe of Winter Night
    23662,   -- Wisdom of the Timbermaw
    27724,   -- Cenarion Herb Bag
    3862,    -- Icy Cloak
    1257436, -- Gilded Handwraps
    22870,   -- Cloak of Warding
    18454,   -- Gloves of Spell Mastery
    1301532, -- Cloudy Stormsewn Cowl
    1301533, -- Cloudy Stormsewn Epaulets
    1301540, -- Azure Stormsewn Cowl
    1301541, -- Azure Stormsewn Epaulets
    1257443, -- Mageweave Reagent Bag
    1257465, -- Runecloth Reagent Bag
    27658,   -- Enchanted Mageweave Pouch
    18445,   -- Mooncloth Bag
    1257492, -- Mooncloth Reagent Bag
    26085,   -- Soul Pouch
}

----------------------------------------------------------------------
-- Onde aprender: treinadores, vendedores e missões
----------------------------------------------------------------------

-- Cada NPC: { nome, mapa, x, y (0 a 100), facção (false: as duas), lugar }.
-- inside: fica dentro da masmorra (x, y são a entrada); min: nível da zona,
-- quando Data/Zones.lua não tem; note: o que ele pede ou cobra.
-- Quem ensina o quê: a página de cada treinador no Wowhead Forever (22 de
-- dezembro de 2026). Posições, vendedores e missões: QuestieDB (GPLv3, ver CREDITOS.md),
-- conferidos com o Wowhead onde ele tem a lista.
ns.TAILOR_NPCS = {
    -- treinadores da Horda
    [2399] = { "Daryl Stack", 1424, 63.8, 20.8, "Horde", "Tarren Mill" },
    [2855] = { "Snang", 1454, 62.9, 49.2, "Horde" },
    [3004] = { "Tepa", 1456, 44.5, 45.4, "Horde" },
    [3363] = { "Magar", 1454, 63.6, 49.9, "Horde" },
    [3484] = { "Kil'hala", 1413, 52.2, 31.7, "Horde", "The Crossroads" },
    [3523] = { "Bowen Brisboise", 1420, 52.6, 55.5, "Horde", "Cold Hearth Manor" },
    [3704] = { "Mahani", 1413, 44.9, 59.4, "Horde", "Camp Taurajo" },
    [4576] = { "Josef Gregorian", 1458, 70.8, 30.7, "Horde" },
    [4578] = { "Josephine Lister", 1458, 86.7, 22.1, "Horde" },
    [11048] = { "Victor Ward", 1458, 70.1, 29.8, "Horde" },
    [11049] = { "Rhiannon Davis", 1458, 70.0, 30.6, "Horde" },
    [11051] = { "Vhan", 1456, 44.3, 44.3, "Horde" },
    -- treinadores da Aliança
    [1103] = { "Eldrin", 1429, 79.2, 69.0, "Alliance" },
    [1300] = { "Lawrence Schneider", 1453, 53.5, 81.5, "Alliance" },
    [1346] = { "Georgio Bolero", 1453, 53.1, 81.3, "Alliance" },
    [1703] = { "Uthrar Threx", 1455, 43.8, 27.9, "Alliance" },
    [4159] = { "Me'lynn", 1457, 63.4, 22.4, "Alliance" },
    [4193] = { "Grondal Moonbreeze", 1439, 38.2, 40.5, "Alliance", "Auberdine" },
    [5153] = { "Jormund Stonebrow", 1455, 43.1, 29.4, "Alliance" },
    [5567] = { "Sellandus", 1453, 52.2, 83.1, "Alliance" },
    [9584] = { "Jalane Ayrole", 1453, 40.4, 84.6, "Alliance" },
    [11050] = { "Trianna", 1457, 63.5, 21.2, "Alliance" },
    [11052] = { "Timothy Worthington", 1445, 66.2, 51.8, "Alliance", "Theramore" },
    [251972] = { "Charles Worth", 1416, 17.7, 60.3, "Alliance" },
    -- treinadores das duas facções
    [2627] = { "Grarnik Goodstitch", 1434, 28.8, 76.8, false, "Booty Bay" },
    [251991] = { "Taleen Shimmerthread", 2521, 44.9, 44.2, false },
    [252380] = { "Othesia Evengale", 2521, 64.4, 81.2, false },
    [255724] = { "Melanori", 2652, 43.4, 77.8, false, min = 55 },
    -- quem dá missões
    [8439] = { "Nilith Lokrav", 1427, 41.0, 75.0, false, note = "Pede Alfaiataria 230. É uma série de missões: a última termina com Vizzklick, em Gadgetzan." },
    [15909] = { "Fariel Starsong", 1450, 53.8, 35.3, false, "Nighthaven", note = "Só durante o Lunar Festival." },
    [265788] = { "Kal'tinzan", 2482, 13.8, 53.1, "Horde", "Elderwild", note = "Pede nível 54, Alfaiataria 225 e 6 Bolt of Runecloth." },
    -- vendedores
    [66] = { "Tharynn Bouden", 1429, 41.8, 67.2, "Alliance", "Goldshire" },
    [777] = { "Amy Davenport", 1433, 24.0, 47.3, "Alliance", "Lakeshire" },
    [843] = { "Gina MacGregor", 1436, 57.6, 54.0, "Alliance", "Sentinel Hill" },
    [1250] = { "Drake Lindgren", 1429, 83.3, 66.7, "Alliance" },
    [1318] = { "Jessara Cordell", 1453, 52.8, 74.3, "Alliance" },
    [1347] = { "Alexandra Bolero", 1453, 53.1, 81.8, "Alliance" },
    [1454] = { "Jennabink Powerseam", 1437, 8.1, 55.8, "Alliance", "Menethil Harbor" },
    [1474] = { "Rann Flamespinner", 1432, 36.0, 45.9, "Alliance", "Thelsamar" },
    [1672] = { "Lohgan Eva", 1431, 75.7, 44.6, "Alliance", "Darkshire" },
    [2381] = { "Micha Yance", 1424, 48.9, 55.0, "Alliance", "Southshore" },
    [2394] = { "Mallen Swain", 1424, 61.9, 21.0, "Horde", "Tarren Mill" },
    [2663] = { "Narkk", 1434, 28.1, 74.4, false, "Booty Bay" },
    [2668] = { "Danielle Zipstitch", 1431, 75.9, 45.6, "Alliance", "Darkshire" },
    [2669] = { "Sheri Zipstitch", 1431, 75.7, 45.6, "Alliance", "Darkshire" },
    [2670] = { "Xizk Goodstitch", 1434, 28.7, 76.9, false, "Booty Bay" },
    [2672] = { "Cowardly Crosby", 1434, 27.0, 82.5, false },
    [2679] = { "Wenna Silkbeard", 1437, 25.6, 25.8, "Alliance" },
    [3005] = { "Mahu", 1456, 43.8, 45.1, "Horde" },
    [3012] = { "Nata Dawnstrider", 1456, 45.0, 38.8, "Horde" },
    [3091] = { "Franklin Hamar", 1433, 22.1, 45.5, "Alliance", "Lakeshire" },
    [3096] = { "Captured Servant of Azora", 1433, 69.4, 79.5, false },
    [3346] = { "Kithas", 1454, 53.9, 38.0, "Horde" },
    [3364] = { "Borya", 1454, 63.1, 51.5, "Horde" },
    [3485] = { "Wrahk", 1413, 52.2, 31.7, "Horde", "The Crossroads" },
    [3499] = { "Ranik", 1413, 61.9, 38.7, false, "Ratchet" },
    [3522] = { "Constance Brisboise", 1420, 52.6, 55.8, "Horde", "Cold Hearth Manor" },
    [3537] = { "Zixil", 1424, 55.4, 34.7, false },
    [3556] = { "Andrew Hilbert", 1421, 43.2, 40.7, "Horde", "The Sepulcher" },
    [3683] = { "Kiknikle", 1413, 41.8, 38.7, false },
    [4168] = { "Elynna", 1457, 64.6, 21.6, "Alliance" },
    [4189] = { "Valdaron", 1439, 38.1, 40.6, "Alliance", "Auberdine" },
    [4228] = { "Vaean", 1457, 58.6, 14.7, "Alliance" },
    [4577] = { "Millie Gregorian", 1458, 70.6, 30.1, "Horde" },
    [4617] = { "Thaddeus Webb", 1458, 62.4, 61.0, "Horde" },
    [5154] = { "Poranna Snowbraid", 1455, 42.9, 28.3, "Alliance" },
    [5158] = { "Tilli Thistlefuzz", 1455, 61.0, 44.0, "Alliance" },
    [5757] = { "Lilly", 1421, 43.0, 50.8, "Horde" },
    [5758] = { "Leo Sarn", 1421, 53.9, 82.2, "Horde" },
    [5944] = { "Yonada", 1413, 45.0, 59.3, "Horde", "Camp Taurajo" },
    [6567] = { "Ghok'kah", 1445, 35.1, 30.8, "Horde", "Brackenwall Village" },
    [6568] = { "Vizzklick", 1446, 51.0, 27.4, false, "Gadgetzan" },
    [6574] = { "Jun'ha", 1417, 72.7, 36.5, "Horde", "Hammerfall" },
    [6576] = { "Brienna Starglow", 1444, 89.0, 46.0, "Alliance", "Thalanaar" },
    [7940] = { "Darnall", 1450, 51.5, 33.2, false, "Nighthaven" },
    [8681] = { "Outfitter Eric", 1455, 43.4, 29.3, "Alliance" },
    [9636] = { "Kireena", 1443, 51.0, 53.5, "Horde" },
    [10856] = { "Argent Quartermaster Hasana", 1420, 83.3, 68.1, false, "The Bulwark", note = "Pede reputação com Argent Dawn." },
    [10857] = { "Argent Quartermaster Lightspark", 1422, 42.8, 83.7, false, "Chillwind Camp", note = "Pede reputação com Argent Dawn." },
    [11189] = { "Qia", 1452, 61.2, 37.2, false, "Everlook" },
    [11536] = { "Quartermaster Miranda Breechlock", 1423, 71.8, 50.2, false, note = "Pede reputação com Argent Dawn." },
    [11557] = { "Meilosh", 1448, 65.7, 2.8, false, "Timbermaw Hold", note = "Pede reputação com Timbermaw Hold." },
    [12022] = { "Lorelae Wintersong", 1450, 48.2, 40.1, false, "Nighthaven" },
    [12246] = { "Super-Seller 680", 1443, 40.5, 79.3, false },
    [12944] = { "Lokhtos Darkbargainer", 1427, 27.1, 72.5, false, inside = "Blackrock Depths", note = "Pede reputação com Thorium Brotherhood." },
    [14371] = { "Shen'dralar Provisioner", 1444, 62.0, 33.3, false, inside = "Dire Maul" },
    [14921] = { "Rin'wosho the Trader", 1434, 15.1, 16.0, false, "Yojamba Isle", note = "Pede reputação com Zandalar Tribe." },
    [15179] = { "Mishta", 1451, 49.9, 36.3, false, "Cenarion Hold" },
    [15419] = { "Kania", 1451, 52.0, 39.7, false, "Cenarion Hold" },
    [32287] = { "Archmage Alvareaux", 1416, 14.0, 63.3, "Alliance" },
    [217689] = { "Ziri \"The Wrench\" Littlesprocket", nil, nil, nil, false },
    [248202] = { "Jim'bek", 1413, 49.6, 29.5, "Horde", "Durotar Supply and Logistics", note = "Cobra em Merchant's Favor e pede reputação." },
    [251973] = { "Dominique Stefano", 1416, 17.6, 60.2, "Alliance" },
    [253139] = { "Gorhak", 1443, 66.2, 79.4, false, note = "Pede reputação com o Magram Clan." },
    [254151] = { "Vayn Moongaze", 2521, 63.8, 36.0, false },
    [256629] = { "Dala Fairmaw", 2482, 21.1, 78.5, false, note = "Cobra 10 Deadwood Tribal Beads e pede reputação." },
    [256735] = { "Mivin Shadowweave", 1433, 10.1, 72.8, "Alliance", note = "Cobra em Merchant's Favor e pede reputação." },
    [257020] = { "Nasalanna Windsinger", 2521, 43.2, 43.1, false },
    [258415] = { "Angela Ward", 1458, 70.5, 29.7, "Horde" },
    [258463] = { "Darah", 1454, 63.5, 50.5, "Horde" },
    [258466] = { "Boramu", 1456, 44.1, 44.9, "Horde" },
    [258548] = { "Ellie Stonebrow", 1455, 43.5, 27.9, "Alliance" },
    [258568] = { "Antonio Bolero", 1453, 53.5, 81.9, "Alliance" },
    [258572] = { "Dani'ill", 1457, 63.9, 21.3, "Alliance" },
    [260570] = { "Stitch Pinwizzle", 2548, 77.3, 51.4, false },
    [264078] = { "Sutara Plainstalker", 1412, 34.6, 23.0, "Horde" },
    [264797] = { "Aisarra Nightmeadow", 2482, 71.0, 51.2, false, note = "Cobra em Malleable Essence of Nature ou Seal of Armorcrafting." },
    [266901] = { "Pexmit", 2482, 58.8, 34.0, false, note = "Aparece em lugares diferentes de Mount Hyjal e nem sempre está lá." },
}

-- Quem ensina o quê (a lista de cada NPC no Wowhead Forever). Os níveis se
-- encaixam: quem é 3 ensina também tudo do 1 e do 2.
--   1: Aprendiz, 2: Artífice (até 150), 3: Especialista (até 225),
--   4: Artesão (até 300), "shadow": as receitas de Shadoweave.
ns.TAILOR_TRAINERS = {
    [1103] = 1, [1703] = 1, [2855] = 1, [3484] = 1, [3523] = 1, [4193] = 1, [11048] = 1, [11050] = 1, [11051] = 1,
    [2627] = 2, [3004] = 2, [3363] = 2, [3704] = 2, [4159] = 2, [5153] = 2, [5567] = 2, [11049] = 2, [251991] = 2, [252380] = 2,
    [1300] = 3, [1346] = 3, [4576] = 3, [251972] = 3, [255724] = 3,
    [2399] = 4, [11052] = 4,
    [4578] = "shadow", [9584] = "shadow",
}

-- Receitas de cada nível de treinador; as outras receitas de treinador são do 1.
ns.TAILOR_TIERS = {
    [2] = {
        2399, 2401, 2406, 3757, 3813, 3839, 3843, 3845, 3848, 3850, 3852, 3855,
        3859, 3866, 6521, 6690, 8467, 8758, 8760, 1257426, 1257427, 1257428, 1257429, 1257430,
        1257431,
    },
    [3] = {
        3861, 3865, 3871, 8483, 8489, 8762, 8764, 8766, 8770, 8772, 8774, 8791,
        8799, 8804, 12048, 12049, 12050, 12053, 12061, 12065, 12067, 12069, 12070,
    },
    [4] = {
        12072, 12073, 12074, 12077, 12079, 12088, 12092, 18401, 18402,
    },
    ["shadow"] = {
        12052, 12055, 12071, 12076, 12082,
    },
}

-- Exceções: o que um treinador não ensina apesar do nível, e as receitas que
-- só uma facção aprende.
ns.TAILOR_TRAINER_SKIPS = {
    [1300] = { [1257426] = true, [1257427] = true, [1257428] = true, [1257429] = true, [1257430] = true, [1257431] = true },
}
ns.TAILOR_FACTION_RECIPES = { [1229504] = "Horde", [1263425] = "Alliance" } -- Faction Banner

-- Padrões de vendedor (QuestieDB): "npcs : receitas".
ns.TAILOR_VENDORS = [[
2679 9636 : 3854
2670 12246 : 3857
2381 6567 : 3862
2668 : 3869
2394 2669 : 3870
2663 : 3873
843 3005 3556 4189 : 6686
777 1454 1474 3005 3364 3485 3537 3683 4189 4577 5944 : 6688
66 3364 3522 4189 : 7630
1250 3485 3499 3556 4168 : 7633
843 1347 2394 3364 : 7639
1454 1474 2669 4168 4577 : 7643
6574 6576 : 8786
2670 : 8789
6568 260570 : 8802 26085
3005 4168 : 12064
3364 8681 : 12075 12080
2672 : 12081
4577 8681 : 12085 12089 12093
1347 3005 : 12091
11189 : 18405 18417 18560
7940 : 18406 18409 18423
12022 : 18419
12944 : 20848 20849 23666 23667
14371 : 22902
11557 : 23662 23663
10856 10857 11536 : 23664 23665
14921 : 24091 24092 24093
1318 3012 3346 4228 4617 5158 5757 5758 15419 257020 : 27658
15419 : 27659
15179 : 27724 27725 28210 28480 28481 28482 1297120 1297121 1297122 1297123 1297124 1297125
217689 : 435610 435827
1347 1454 1474 1672 2394 2668 2669 2670 3005 3091 3096 3364 3485 4168 4189 4577 5154 5944 6567 6568 6574 6576 7940 8681 251973 251991 252380 258415 258463 258466 258548 258568 258572 260570 : 1257013 1257017
248202 256735 : 1257370 1257371 1257372 1257373 1257374 1257375 1257382 1257383 1257384 1257385 1257386 1257387
248202 256735 : 1257388 1257389 1257390 1257391 1257392 1257393 1257400 1257401 1257402 1257403 1257404 1257405
248202 256735 : 1257406 1257407 1257408 1257409 1257410 1257411 1257419 1257420 1257421 1257422 1257423 1257424
248202 256735 : 1257437 1257438 1257439 1257440 1257441 1257443 1257450 1257451 1257452 1257453 1257454 1257455
248202 256735 : 1257456 1257457 1257458 1257459 1257460 1257461 1257465 1257466 1257467 1257468 1257469 1257470
248202 256735 : 1257471 1257479 1257480 1257481 1257482 1257483 1257484
253139 : 1257412
266901 : 1257487
256629 : 1257492
264797 : 1292941 1292942 1292943 1292944 1292957 1292958 1292959 1292960 1292961 1292962 1292963 1292964
264797 : 1292977 1292978 1292979 1292980
254151 : 1301439 1301440 1301441 1301442 1301443 1301444 1301463 1301464 1301465 1301466 1301468 1301469
264078 : 1301532 1301533
32287 : 1301540 1301541
]]

-- Padrões que são recompensa de missão.
ns.TAILOR_QUESTS = {
    [1257487] = { npc = 265788, quest = "Threading a Solution", faction = "Horde" }, -- Runecloth Cuffs
    [12086] = { npc = 8439, quest = "The Undermarket" },                             -- Shadoweave Mask
    [26403] = { npc = 15909, quest = "Festive Recipes" },                            -- Festival Dress
    [26407] = { npc = 15909, quest = "Festive Recipes" },                            -- Festival Suit
}
