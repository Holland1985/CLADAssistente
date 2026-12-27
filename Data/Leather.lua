-- CLAD Assistente: o que o Esfolamento da.
--
-- Couro nao vem de nos no mapa, vem de criaturas esfoladas. A pericia exigida
-- depende do nivel da criatura (ns.SkinReq em Professions.lua), e o tipo de
-- couro tambem. As faixas abaixo sao os niveis de criatura em que cada couro
-- costuma cair (aproximadas, do Classic); o addon aprende o que voce
-- realmente esfola e onde (Learn.lua).
--
-- { itemID, nivel minimo, nivel maximo, "tipo", dica de onde }

local _, ns = ...

ns.LEATHER = {
    { 2934, 1, 20, "leather" },   -- Ruined Leather Scraps
    { 2318, 5, 25, "leather" },   -- Light Leather
    { 783, 8, 25, "hide" },       -- Light Hide
    { 2319, 18, 35, "leather" },  -- Medium Leather
    { 4232, 20, 35, "hide" },     -- Medium Hide
    { 4234, 28, 45, "leather" },  -- Heavy Leather
    { 4235, 30, 45, "hide" },     -- Heavy Hide
    { 4304, 38, 52, "leather" },  -- Thick Leather
    { 8169, 40, 52, "hide" },     -- Thick Hide
    { 8170, 46, 63, "leather" },  -- Rugged Leather
    { 8171, 48, 63, "hide" },     -- Rugged Hide
    -- especiais: so de alguns tipos de criatura
    { 8154, 38, 50, "special", "Escorpiões de nível 40 a 50 (Tanaris, Badlands)" },               -- Scorpid Scale
    { 8167, 38, 50, "special", "Tartarugas de nível 40 a 50 (Tanaris, Feralas, The Hinterlands)" }, -- Turtle Scale
    { 8165, 40, 55, "special", "Dragonetes e dragões de nível 40 ou mais" },                       -- Worn Dragonscale
    { 15408, 50, 60, "special", "Escorpiões de nível 50 ou mais (Silithus, Burning Steppes)" },    -- Heavy Scorpid Scale
    { 15423, 45, 60, "special", "Quimeras de nível 45 ou mais (Feralas, Winterspring)" },          -- Chimera Leather
    { 15419, 50, 60, "special", "Ursos de nível 50 ou mais (Felwood, Winterspring)" },             -- Warbear Leather
    { 15422, 53, 60, "special", "Sabres-de-gelo de Winterspring" },                                -- Frostsaber Leather
    { 15417, 52, 55, "special", "Devilsaurs de Un'Goro Crater" },                                  -- Devilsaur Leather
    { 17012, 60, 63, "special", "Cães do Molten Core (raide)" },                                    -- Core Leather
    { 19767, 60, 63, "special", "Morcegos de Zul'Gurub (raide)" },                                  -- Primal Bat Leather
    { 19768, 60, 63, "special", "Tigres de Zul'Gurub (raide)" },                                    -- Primal Tiger Leather
}
