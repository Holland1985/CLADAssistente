-- CLAD Assistente: diagnostico e autoteste (resultado no log em disco).
--
-- Diagnose: retrato do cliente e do addon - APIs que existem, tipos de
-- tooltip, profissoes como o jogo as entrega, mapa atual, quantidade de
-- dados, opcoes e addons relacionados carregados.
-- SelfTest: exercita o addon como um jogador faria, sem mostrar nada: monta
-- a janela escondida e passa por todas as abas, profissoes, filtros e
-- recursos; testa o reconhecimento de nos e as linhas de tooltip num tooltip
-- de teste; confere os dados. Cada passo roda protegido: um erro vai para o
-- log com a pilha e o teste continua.
-- Os dois rodam sozinhos alguns segundos depois de entrar no jogo (opcao
-- autoTest) e com /clad diag e /clad teste.

local ADDON, ns = ...

local Safe, Text = ns.Safe, ns.Text

local API_PATHS = {
    "C_TooltipInfo.GetMinimapMouseover", "C_TooltipInfo.GetWorldCursor",
    "TooltipDataProcessor.AddTooltipPostCall", "TooltipDataProcessor.AllTypes",
    "C_AuctionHouse.SearchForItemKeys", "C_AuctionHouse.MakeItemKey", "C_AuctionHouse.GetBrowseResults",
    "C_AuctionHouse.GetCommoditySearchResultInfo", "C_AuctionHouse.GetItemSearchResultInfo",
    "C_AuctionHouse.ReplicateItems", "C_AuctionHouse.GetReplicateItemInfo",
    "C_AuctionHouse.IsThrottledMessageSystemReady",
    "C_TradeSkillUI.GetAllRecipeIDs", "C_TradeSkillUI.GetFilteredRecipeIDs",
    "C_TradeSkillUI.GetRecipeSchematic", "C_TradeSkillUI.GetRecipeInfo", "C_TradeSkillUI.GetBaseProfessionInfo",
    "GetProfessions", "GetProfessionInfo", "GetNumSkillLines", "GetSkillLineInfo",
    "GetLootSourceInfo", "GetLootSlotLink", "GetLootSlotInfo",
    "C_Map.GetBestMapForUnit", "C_Map.GetMapInfo", "OpenWorldMap", "ToggleWorldMap", "WorldMapFrame",
    "C_Item.GetItemNameByID", "C_Item.GetItemIconByID", "C_Item.GetItemQualityByID",
    "C_Item.RequestLoadItemDataByID", "C_Item.GetItemInfo", "GetItemInfo",
    "C_Spell.GetSpellName", "issecretvalue", "debugstack", "debuglocals", "seterrorhandler",
    "LibStub", "UNIT_SKINNABLE_LEATHER", "Enum.AuctionHouseSortOrder.Price", "Enum.UIMapType.Zone",
    "C_Minimap.GetViewRadius", "C_Minimap.GetNumTrackingTypes", "C_Minimap.GetTrackingInfo",
    "C_Map.GetPlayerMapPosition", "C_Map.GetWorldPosFromMapPos", "C_Map.GetMapWorldSize",
    "CreateVector2D", "GetPlayerFacing", "GetCursorPosition", "IsIndoors", "GetMinimapShape",
    "GetMerchantNumItems", "GetMerchantItemID", "GetMerchantItemInfo", "GetMerchantItemLink", "C_MerchantFrame.GetItemInfo",
    "UnitGUID", "UnitFactionGroup", "C_Map.GetMapChildrenInfo", "C_Item.GetItemCount", "GetItemCount",
    "UnitRace", "UnitPosition", "UiMapPoint.CreateFromCoordinates", "C_Map.SetUserWaypoint",
    "C_Map.CanSetUserWaypointOnMap", "C_SuperTrack.SetSuperTrackedUserWaypoint",
    "TomTom.AddWaypoint", "TomTom.RemoveWaypoint", "TomTom.IsValidWaypoint", "TomTom.SetCrazyArrow",
    "TomTom.IsCrazyArrowEmpty", "TomTom.RegisterCallback",
    "IsFishingLoot", "GetWeaponEnchantInfo", "GetInventoryItemID", "C_Item.GetItemInfoInstant", "GetGameTime",
    "C_DateAndTime.GetCurrentCalendarTime",
}

local function Resolve(path)
    local value = _G
    for part in path:gmatch("[^%.]+") do
        if type(value) ~= "table" then return nil end
        value = value[part]
    end
    return value
end

local function Count(t)
    local n = 0
    for _ in pairs(t or {}) do n = n + 1 end
    return n
end

----------------------------------------------------------------------
-- Diagnostico
----------------------------------------------------------------------

function ns.Diagnose(reason)
    local session = ns.LogSession and ns.LogSession()
    if not session or not ns.db then return end
    if ns.RefreshProfessions then ns.RefreshProfessions() end
    local d = { at = date("%Y-%m-%d %H:%M:%S"), reason = reason }

    d.api = {}
    for _, path in ipairs(API_PATHS) do
        local v = Resolve(path)
        d.api[path] = v == nil and "AUSENTE" or type(v)
    end
    local E = Enum and Enum.TooltipDataType or {}
    d.tooltipTypes = {
        Item = E.Item, Unit = E.Unit, Corpse = E.Corpse, Object = E.Object, MinimapMouseover = E.MinimapMouseover,
    }
    d.errorHandler = (ns.LogHandlerActive and ns.LogHandlerActive()) and "ativo" or "substituído por outro addon"
    d.skinnableText = Text(UNIT_SKINNABLE_LEATHER)
    d.gatherSpells = {}
    for _, id in ipairs({ 2366, 2575, 8613 }) do
        d.gatherSpells[tostring(id)] = C_Spell and C_Spell.GetSpellName and Text(Safe(C_Spell.GetSpellName, id)) or "?"
    end

    -- profissoes como o jogo entrega
    d.professions = {}
    if type(GetProfessions) == "function" and type(GetProfessionInfo) == "function" then
        local a, b, c, e, f = Safe(GetProfessions)
        for slot, index in ipairs({ a or false, b or false, c or false, e or false, f or false }) do
            if index then
                local name, _, rank, max, _, _, skillLine, mod = Safe(GetProfessionInfo, index)
                d.professions[#d.professions + 1] = format("posição %d: %s (linha %s) %s/%s bônus %s", slot,
                    tostring(name), tostring(skillLine), tostring(rank), tostring(max), tostring(mod))
            end
        end
    end
    d.skills = {}
    for prof in pairs(ns.PROF_NAMES) do
        local eff, rank, max, mod = ns.Skill(prof)
        if eff then d.skills[ns.ProfName(prof)] = format("%d (%d/%s, bônus %d)", eff, rank, tostring(max), mod or 0) end
    end

    local who = ns.Who()
    local homes = {}
    for i, home in ipairs(who.homes) do homes[i] = ns.MapName(home) end
    d.who = format("%s (%s, raça %s), %s, nível %s, cidade %s", tostring(who.race), tostring(who.file), tostring(who.id),
        tostring(who.faction), tostring(who.level), #homes > 0 and table.concat(homes, " ou ") or "?")
    d.route = ns.RouteProbe()
    if ns.FishProbe then
        local okFish, fish = pcall(ns.FishProbe)
        d.fishing = okFish and fish or ("erro: " .. tostring(fish))
    else
        d.fishing = "arquivos da Pesca não carregados (falta fechar e abrir o jogo)"
    end

    local mapID = ns.CurrentMapID()
    d.map = mapID and format("%d %s", mapID, ns.MapName(mapID)) or "?"
    if ns.MinimapProbe then
        local okProbe, probe = pcall(ns.MinimapProbe)
        d.minimap = okProbe and probe or ("erro: " .. tostring(probe))
    end
    local learned = ns.db.learned
    d.data = {
        nodes = Count(ns.NODES), objectIds = Count(ns.NodeByObject), spawnKinds = Count(ns.SPAWNS),
        recipes = ns.RecipeCount(), leather = #(ns.LEATHER or {}), prices = Count(ns.PriceTable()),
        learnedNodes = Count(learned.nodeLoots), learnedRecipes = Count(learned.recipes),
        learnedNames = Count(learned.names), knownRecipes = Count(ns.CharDB().known),
        cloth = #(ns.CLOTH or {}), learnedCloth = Count(learned.cloth), learnedClothMobs = Count(learned.mobNames),
        vendorPrices = Count(ns.db.vendor), tailorRecipes = #ns.RecipesOf(197), tailorNpcs = Count(ns.TAILOR_NPCS),
        alchemyRecipes = #ns.RecipesOf(171), alchemyNpcs = Count(ns.ALCHEMY_NPCS or {}),
        smithRecipes = #ns.RecipesOf(164), smithNpcs = Count(ns.BLACKSMITH_NPCS or {}),
        fishNpcs = Count(ns.FISH_NPCS), learnedFish = Count(learned.fish), fishRanks = Count(ns.CharDB().fishRank),
        learnedSpots = (function()
            local n = 0
            for _, byKind in pairs(type(learned.spots) == "table" and learned.spots or {}) do
                for _, s in pairs(byKind) do n = n + math.floor(#tostring(s) / 4) end
            end
            return n
        end)(),
    }
    d.options = {}
    for k, v in pairs(ns.db.options) do
        if type(v) ~= "table" then d.options[k] = v end
    end
    d.addons = {}
    local isLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if isLoaded then
        for _, name in ipairs({ "ControllerForever", "ControllerForever_AuctionHouse", "ControllerForever_Gathering",
            "ElvUI", "Questie", "TomTom", "GatherMate2", "GatherLite", "Auctionator", "TradeSkillMaster" }) do
            d.addons[name] = isLoaded(name) and true or false
        end
    end
    d.auctionHouse = ns.AuctionHouseOpen and ns.AuctionHouseOpen() or false
    session.diag = d
    ns.Trace("DIAG", "diagnóstico (%s): %d receitas, %d preços, mapa %s, manipulador de erros %s",
        tostring(reason), d.data.recipes, d.data.prices, d.map, d.errorHandler)
end

----------------------------------------------------------------------
-- Autoteste
----------------------------------------------------------------------

local running, afterCombat = false, false
local testTip

-- As opcoes que os passos mudam. O autoteste usa a propria janela, fechada:
-- quando o jogador a abre, elas voltam ao que eram (ns.PauseSelfTest) e o teste
-- espera a janela fechar.
local KEEP = { "tab", "farmProf", "filter", "selected", "onlyMine", "clothSel", "tailMode", "tailSel", "tailOnlyKnown",
    "alchMode", "alchSel", "alchOnlyKnown", "smithMode", "smithSel", "smithOnlyKnown", "fishMode", "fishSel", "fishAuto" }
local giveBack

function ns.PauseSelfTest()
    if running and giveBack then giveBack() end
end

local function TestTooltip()
    if not testTip then
        testTip = CreateFrame("GameTooltip", "CLADAssistenteTestTooltip", UIParent, "GameTooltipTemplate")
    end
    testTip:SetOwner(UIParent, "ANCHOR_NONE")
    testTip:ClearLines()
    testTip:AddLine("teste")
    return testTip
end

function ns.SelfTest(manual)
    if running then
        if manual then ns.Print("o autoteste já está rodando.") end
        return
    end
    if InCombatLockdown and InCombatLockdown() then
        afterCombat = true
        if manual then ns.Print("o autoteste roda quando o combate acabar.") end
        return
    end
    local session = ns.LogSession and ns.LogSession()
    if not session or not ns.db then return end
    running = true
    if manual then ns.Print("autoteste rodando...") end

    local o = ns.db.options
    local saved = {}
    local function Keep() for _, k in ipairs(KEEP) do saved[k] = o[k] end end
    local function Restore() for _, k in ipairs(KEEP) do o[k] = saved[k] end end
    local function WindowOpen()
        local f = ns.EnsureFrame()
        return f and f:IsShown()
    end
    Keep()
    -- (o que roda sozinho nao mexe numa janela aberta)
    local waiting = not manual and WindowOpen()
    giveBack = function()
        if not waiting then Restore() end
        waiting = true
    end
    local steps, results, ok, fail = {}, {}, 0, 0
    local note
    local function Note(text) note = text end
    local function step(name, fn) steps[#steps + 1] = { name, fn } end
    local function expect(cond, msg)
        if not cond then error(msg or "condição falhou", 2) end
    end

    -- dados
    step("dados: receitas carregadas", function()
        local n = ns.RecipeCount()
        Note(n .. " receitas")
        expect(n > 1000, "poucas receitas: " .. n)
    end)
    step("dados: usos do Peacebloom", function()
        local n = #ns.UsesOf(2447)
        Note(n .. " receitas")
        expect(n > 0, "nenhuma receita usa Peacebloom")
    end)
    step("dados: Copper Bar vem da fundição", function()
        expect(#ns.MadeBy(2840) > 0, "nada cria Copper Bar")
    end)
    step("dados: spawns batem com os nós", function()
        for key in pairs(ns.SPAWNS) do expect(ns.NODES[key], "spawn sem nó: " .. key) end
    end)
    step("nós: nome e variantes", function()
        expect(ns.NodeKeyByName("Liferoot") == "liferoot", "Liferoot")
        expect(ns.NodeKeyByName("ooze covered silver vein") == "silver_vein", "Ooze Covered Silver Vein")
        expect(ns.NodeKeyByName("  Copper Vein ") == "copper_vein", "Copper Vein com espaços")
    end)
    step("nós: GUID de objeto", function()
        expect(ns.NodeKeyByGUID("GameObject-0-4170-0-12-2040-000012AB34") == "mithril_deposit", "Mithril pelo GUID")
        expect(ns.NodeKeyByGUID("Creature-0-4170-0-12-2040-000012AB34") == nil, "criatura não é nó")
    end)

    -- profissoes e onde farmar
    step("profissões: leitura", function()
        ns.RefreshProfessions()
        local parts = {}
        for _, prof in ipairs(ns.GATHER_PROFS) do
            parts[#parts + 1] = ns.ProfName(prof) .. "=" .. tostring(ns.Skill(prof))
        end
        Note(table.concat(parts, ", "))
    end)
    for _, prof in ipairs(ns.GATHER_PROFS) do
        step("onde farmar: " .. ns.ProfName(prof), function()
            local skill = ns.Skill(prof) or 1
            local list
            if prof == ns.SKINNING then
                list = ns.FarmZonesForSkinning(skill)
            else
                list = ns.FarmZonesForNodes(prof == ns.HERBALISM and "herb" or "ore", skill)
            end
            local top = {}
            for i = 1, math.min(3, #list) do top[#top + 1] = ns.MapName(list[i].mapID) end
            Note(format("perícia %d: %d mapas; %s", skill, #list, table.concat(top, ", ")))
            expect(#list > 0, "nenhum mapa")
        end)
    end

    -- tooltips num tooltip de teste
    if o.tooltip then
        local T = ns.TooltipTest
        step("tooltip: minimapa, um nó", function()
            local tip = TestTooltip()
            local added = T.minimap(tip, { type = 21, lines = { { leftText = "Liferoot" } } })
            expect(added and tip:NumLines() >= 2, "nenhuma linha acrescentada")
            Note(tostring(_G["CLADAssistenteTestTooltipTextLeft2"]:GetText()))
        end)
        step("tooltip: minimapa, dois nós", function()
            local tip = TestTooltip()
            local added = T.minimap(tip, { type = 21, lines = { { leftText = "Peacebloom\nCopper Vein" } } })
            expect(added and tip:NumLines() >= 3, "esperava duas linhas")
        end)
        step("tooltip: minimapa, nome com ícone", function()
            local tip = TestTooltip()
            local added = T.minimap(tip, { type = 21, lines = { { leftText = "|TInterface\\Icons\\INV_Misc_Herb_07:0|t Kingsblood" } } })
            expect(added, "não reconheceu o nome com ícone")
        end)
        step("tooltip: sem o nome do addon", function()
            for _, id in ipairs({ 2447, 4306, 6358 }) do
                local tip = TestTooltip()
                ns.TooltipTest.item(tip, { type = 0, id = id })
                expect(tip:NumLines() <= 3, "linhas demais no item " .. id)
                for i = 1, tip:NumLines() do
                    local text = tostring(_G["CLADAssistenteTestTooltipTextLeft" .. i]:GetText())
                    expect(not text:find("CLAD", 1, true), "nome do addon na linha: " .. text)
                end
            end
        end)
        step("tooltip: objeto pelo nome", function()
            local tip = TestTooltip()
            expect(T.object(tip, { type = 4, lines = { { leftText = "Mithril Deposit" } } }), "não reconheceu")
        end)
        step("tooltip: objeto pelo GUID", function()
            local tip = TestTooltip()
            expect(T.object(tip, { type = 4, guid = "GameObject-0-4170-0-12-2041-000012AB34", lines = { { leftText = "?" } } }),
                "não reconheceu")
        end)
        step("tooltip: objeto que não é nó", function()
            local tip = TestTooltip()
            expect(not T.object(tip, { type = 4, lines = { { leftText = "Mailbox" } } }), "reconheceu o que não é nó")
        end)
    end
    -- minimapa pela posicao (o nome do ponto vem secreto no Forever)
    step("minimapa: conta da posição", function()
        local size = { we = 3000, ns = 2000 }
        -- 30 px a direita, minimapa fixo: 100 jardas a leste
        local x, y = ns.MinimapToMap(30, 0, 70, 233.33, nil, 0.5, 0.5, size)
        expect(math.abs(x - (0.5 + 100 / 3000)) < 1e-4 and math.abs(y - 0.5) < 1e-4, format("fixo: %.4f, %.4f", x, y))
        -- 30 px para cima olhando para o oeste: 100 jardas a oeste
        x, y = ns.MinimapToMap(0, 30, 70, 233.33, math.pi / 2, 0.5, 0.5, size)
        expect(math.abs(x - (0.5 - 100 / 3000)) < 1e-4 and math.abs(y - 0.5) < 1e-4, format("girando: %.4f, %.4f", x, y))
        -- 30 px para cima olhando para o norte: 100 jardas ao norte
        x, y = ns.MinimapToMap(0, 30, 70, 233.33, 0, 0.5, 0.5, size)
        expect(math.abs(x - 0.5) < 1e-4 and math.abs(y - (0.5 - 100 / 2000)) < 1e-4, format("norte: %.4f, %.4f", x, y))
    end)
    step("minimapa: pontos de spawn perto", function()
        local s = ns.SPOTS and ns.SPOTS[1434] and ns.SPOTS[1434].liferoot
        expect(type(s) == "string" and #s >= 4, "sem pontos de Liferoot em Stranglethorn")
        local x, y = tonumber(s:sub(1, 2), 32) / 1000, tonumber(s:sub(3, 4), 32) / 1000
        local size = { we = 6000, ns = 9000 }
        local list = ns.SpotsNear(1434, x, y, size, 10, { herb = true, ore = false }, 99)
        local hit = false
        for _, e in ipairs(list) do if e.key == "liferoot" then hit = true end end
        expect(hit, "Liferoot não achado no próprio ponto")
        local none = ns.SpotsNear(1434, x, y, size, 10, { herb = false, ore = true })
        for _, e in ipairs(none) do expect(ns.NODES[e.key].t == "ore", "erva com só minérios rastreados") end
        Note(#list .. " tipo(s) no ponto")
    end)
    step("minimapa: código dos pontos aprendidos", function()
        local s = ns.EncodeSpot(0.5, 0.25)
        local x, y = tonumber(s:sub(1, 2), 32) / 1000, tonumber(s:sub(3, 4), 32) / 1000
        expect(#s == 4 and x == 0.5 and y == 0.25, "ida e volta: " .. s)
        expect(ns.EncodeSpot(1, 0) == "v800", "extremos: " .. ns.EncodeSpot(1, 0))
    end)
    step("minimapa: leitura ao vivo", function()
        Note(ns.MinimapProbe())
    end)
    if o.tooltipItems then
        step("tooltip: item de coleta", function()
            local tip = TestTooltip()
            expect(ns.TooltipTest.item(tip, { type = 0, id = 2447 }), "nenhuma linha no Peacebloom")
            Note(tip:NumLines() .. " linhas")
        end)
        step("tooltip: pano", function()
            local tip = TestTooltip()
            expect(ns.TooltipTest.item(tip, { type = 0, id = 4306 }), "nenhuma linha no Silk Cloth")
            Note(tip:NumLines() .. " linhas")
        end)
        if ns.FISH then
            step("tooltip: peixe", function()
                local tip = TestTooltip()
                expect(ns.TooltipTest.item(tip, { type = 0, id = 6358 }), "nenhuma linha no Oily Blackmouth")
                Note(tostring(_G["CLADAssistenteTestTooltipTextLeft" .. tip:NumLines()]:GetText()))
            end)
        end
    end
    step("tooltip: fechar o de teste", function()
        if testTip then testTip:Hide() end
    end)

    -- janela, montada escondida
    step("janela: criar", function()
        expect(ns.EnsureFrame(), "a janela não foi criada")
    end)
    step("janela: artes do jogo", function()
        local bad, n = ns.Art.Check()
        Note(n .. " artes")
        expect(#bad == 0, "o jogo não tem: " .. table.concat(bad, ", "))
    end)
    for _, prof in ipairs(ns.GATHER_PROFS) do
        step("janela: onde farmar, " .. ns.ProfName(prof), function()
            o.tab, o.farmProf = "farm", prof
            ns.Refresh(true)
            local p = ns.EnsureFrame().farmPanel
            Note(format("%s, %d pontos no mapa", tostring(p.title:GetText()), p.dots.count or 0))
            expect(not p:IsShown() or p.map.drawn, "mapa sem desenho: " .. tostring(p.map.mapID))
        end)
    end
    for _, filter in ipairs({ "all", "herb", "ore", "skin" }) do
        step("janela: recursos, filtro " .. filter, function()
            o.tab, o.filter, o.onlyMine = "res", filter, false
            ns.Refresh(true)
        end)
    end
    step("janela: só o que eu já coleto", function()
        o.tab, o.filter, o.onlyMine = "res", "all", true
        ns.Refresh(true)
    end)
    local keys = {}
    for key in pairs(ns.NODES) do keys[#keys + 1] = key end
    table.sort(keys)
    for _, key in ipairs(keys) do
        step("detalhe: " .. key, function()
            o.tab, o.filter, o.onlyMine, o.selected = "res", "all", false, "node:" .. key
            ns.Refresh(true)
        end)
    end
    for index = 1, #ns.LEATHER do
        step("detalhe: couro " .. index .. " (" .. ns.LEATHER[index][1] .. ")", function()
            o.tab, o.filter, o.onlyMine, o.selected = "res", "all", false, "leather:" .. index
            ns.Refresh(true)
        end)
    end

    -- panos
    step("dados: panos", function()
        expect(#ns.CLOTH >= 10, "panos: " .. #ns.CLOTH)
        for index, c in ipairs(ns.CLOTH) do
            expect(ns.CLOTH_BY_ID[c.id] == index, "índice do pano " .. c.id)
            expect(ns.ItemSources[c.id], "pano sem origem: " .. c.id)
            expect(c.kind == "craft" or (c.zones and #c.zones > 0), "pano sem zonas: " .. c.id)
        end
        expect(ns.BOLT_FROM[14048] and ns.BOLT_FROM[14048].cloth == 14047, "Bolt of Runecloth")
        Note(#ns.CLOTH .. " panos, " .. Count(ns.BOLT_FROM) .. " rolos")
    end)
    step("panos: GUID de criatura", function()
        expect(ns.CreatureID("Creature-0-5250-0-1-2953-0000ABCDEF") == 2953, "id da criatura")
        expect(ns.CreatureID("GameObject-0-1-0-1-1731-0000ABCDEF") == nil, "objeto lido como criatura")
        expect(ns.CreatureID(nil) == nil, "nil")
    end)
    step("panos: zonas pelo nome", function()
        local id = ns.MapByName("Mount Hyjal")
        Note("Mount Hyjal = " .. tostring(id))
    end)

    -- alfaiataria
    step("alfaiataria: receitas", function()
        local n = #ns.CraftRecipes(ns.CRAFTS.tail)
        Note(n .. " receitas")
        expect(n >= 400, "receitas de Alfaiataria: " .. n)
        expect(#ns.MadeBy(14048) > 0, "ninguém faz Bolt of Runecloth")
        expect(ns.RecipeSource(18560), "sem origem para Mooncloth")
        expect(ns.FromTrainer(2963), "Bolt of Linen Cloth devia vir com a profissão")
        expect(not ns.FromTrainer(22759), "Flarecore Wraps não é de treinador")
    end)
    step("alfaiataria: chance de subir", function()
        local r = { skill = 100, steps = { 100, 110, 115, 120 } }
        expect(ns.SkillUpChance(r, 105) == 1, "laranja")
        expect(math.abs(ns.SkillUpChance(r, 112) - 0.8) < 1e-9, "amarelo")
        expect(ns.SkillUpChance(r, 120) == 0, "cinza")
        expect(ns.SkillUpChance(r, 99) == 0, "abaixo da receita")
        local crafts = ns.ExpectedCrafts(r, 100, 115)
        expect(crafts and crafts > 15 and crafts < 18, "criações: " .. tostring(crafts))
    end)
    for _, key in ipairs(ns.CRAFT_ORDER) do
        local c = ns.CRAFTS[key]
        local label = ns.Lower(c.name)
        step(label .. ": rota de 1 a 300", function()
            local route = c.route
            expect(route[1][1] == 1 and route[#route][2] == 300, "começo ou fim")
            for i, s in ipairs(route) do
                if i > 1 then expect(s[1] == route[i - 1][2], "buraco antes do passo " .. i) end
                local r = ns.Recipe(s[3])
                expect(r and r.prof == c.prof, "receita do passo " .. i .. ": " .. s[3])
                expect(ns.SkillUpChance(r, s[1]) > 0, "passo " .. i .. " não sobe no começo")
                expect(ns.SkillUpChance(r, s[2] - 1) > 0, "passo " .. i .. " não sobe no fim")
            end
            Note(#route .. " passos")
        end)
        step(label .. ": listas", function()
            local skill = ns.CraftSkill(c) or 150
            local cheap = ns.CraftCheapest(c, skill)
            local profits = ns.CraftProfits(c)
            Note(format("perícia %d: %d receitas que sobem, %d na lista de lucro, %d itens para atualizar preço",
                skill, #cheap, #profits, #ns.CraftScanItems(c)))
            for _, id in ipairs(c.gold) do expect(ns.Recipe(id), "receita indicada sem dados: " .. id) end
        end)
        step(label .. ": dados por receita", function()
            for _, t in ipairs({ c.notes or {}, c.quests or {}, c.prices or {}, c.drops or {}, c.needs or {} }) do
                for id in pairs(t) do
                    local r = ns.Recipe(id)
                    expect(r and r.prof == c.prof, "dado de uma receita que não existe: " .. id)
                end
            end
            for tier, ids in pairs(c.tiers) do
                for _, id in ipairs(ids) do expect(ns.Recipe(id), "nível " .. tostring(tier) .. ": receita " .. id) end
            end
        end)
    end
    if ns.CRAFTS.alch then
        step("alquimia: receitas", function()
            local c = ns.CRAFTS.alch
            local n, unknown = #ns.CraftRecipes(c), 0
            for _, r in ipairs(ns.CraftRecipes(c)) do
                local s = ns.RecipeSource(r.id)
                expect(s or (ns.db.learned.recipes or {})[r.id], "sem origem: " .. r.id)
                if s and next(s.codes) == nil and r.skill > 1 then unknown = unknown + 1 end
            end
            Note(format("%d receitas, %d de origem desconhecida", n, unknown))
            expect(n >= 170, "receitas de Alquimia: " .. n)
            expect(ns.FromTrainer(1245250), "Elixir of Minor Force devia vir com a profissão")
            expect(not ns.FromTrainer(17187), "Transmute: Arcanite não é de treinador")
        end)
    end
    if ns.CRAFTS.smith then
        step("ferraria: receitas", function()
            local c = ns.CRAFTS.smith
            local n, unknown = #ns.CraftRecipes(c), 0
            for _, r in ipairs(ns.CraftRecipes(c)) do
                local s = ns.RecipeSource(r.id)
                expect(s or (ns.db.learned.recipes or {})[r.id], "sem origem: " .. r.id)
                if s and next(s.codes) == nil and r.skill > 1 then unknown = unknown + 1 end
            end
            Note(format("%d receitas, %d de origem desconhecida", n, unknown))
            expect(n >= 431, "receitas de Ferraria: " .. n)
            expect(ns.FromTrainer(2660), "Rough Sharpening Stone devia vir com a profissão")
            expect(not ns.FromTrainer(16729), "Lionheart Helm não é de treinador")
        end)
        step("ferraria: pedras de amolar pelo custo de fazer", function()
            for stone, spell in pairs({ [3470] = 3320, [3478] = 3326, [3486] = 3337, [7966] = 9920, [12644] = 16639 }) do
                local r = ns.Recipe(spell)
                expect(ns.OIL_FROM[stone] == spell and r and r.out == stone, "pedra " .. stone)
            end
        end)
    end

    -- onde aprender e rota
    step("onde aprender: o seu personagem", function()
        local who = ns.Who()
        expect(who.race and who.faction, "raça ou facção desconhecida")
        expect(#who.homes > 0, "raça sem cidade: " .. tostring(who.file) .. ", " .. tostring(who.id))
        for _, key in ipairs(ns.CRAFT_ORDER) do
            local c, parts = ns.CRAFTS[key], {}
            for tier = 1, 4 do
                local o = ns.WhereToTrain(c, tier, who).list[1]
                expect(o, c.name .. ": ninguém treina o nível " .. tier)
                parts[tier] = format("%s (%s)", o.npc[1], ns.MapName(o.npc[2]))
            end
            Note(format("%s, %s, %s: %s", who.race, who.faction, c.name, table.concat(parts, "; ")))
        end
    end)
    step("onde aprender: cada raça na sua cidade", function()
        local races = { Human = "Alliance", Dwarf = "Alliance", NightElf = "Alliance", Gnome = "Alliance",
            Orc = "Horde", Scourge = "Horde", Tauren = "Horde", Troll = "Horde" }
        for race, faction in pairs(races) do
            for _, c in pairs(ns.CRAFTS) do
                local homes, there = ns.RACE_HOMES[race] or {}, false
                for id in pairs(c.trainers) do
                    local npc = c.npcs[id]
                    for _, home in ipairs(homes) do there = there or npc and npc[2] == home end
                end
                -- (Darnassus nao tem treinador de Ferraria)
                local o = ns.WhereToTrain(c, 1, { faction = faction, homes = homes, level = 10 }).list[1]
                expect(o and (o.home or not there), c.name .. ": " .. race .. " não ficou na cidade dela")
            end
        end
    end)
    for _, faction in ipairs({ "Horde", "Alliance" }) do
        step("onde aprender: receitas de treinador, " .. faction, function()
            local who = { faction = faction, homes = ns.FACTION_HOMES[faction], level = 60 }
            local n = 0
            for _, c in pairs(ns.CRAFTS) do
                for _, r in ipairs(ns.CraftRecipes(c)) do
                    local source, only = ns.RecipeSource(r.id), ns.RecipeFaction(r.id)
                    if source and source.codes[6] and (not only or only == faction) then
                        local group = ns.WhereToLearn(r.id, who)[1]
                        expect(group and group.kind == "trainer", "ninguém ensina a receita " .. r.id)
                        n = n + 1
                    end
                end
            end
            Note(n .. " receitas")
        end)
    end
    step("onde aprender: posição dos NPCs", function()
        local bad, n = {}, 0
        for _, c in pairs(ns.CRAFTS) do
            for id, npc in pairs(c.npcs) do
                if npc[2] then
                    n = n + 1
                    local place = ns.WorldPlace(npc[2], npc[3] / 100, npc[4] / 100)
                    if not (place and place.x) then bad[#bad + 1] = format("%d (mapa %d)", id, npc[2]) end
                end
            end
        end
        Note(n .. " NPCs com posição")
        expect(#bad == 0, "sem lugar no mundo: " .. table.concat(bad, ", "))
    end)
    step("rota: cais e torres nos mapas", function()
        local bad, parts, seen = {}, {}, {}
        for _, t in ipairs(ns.TRANSPORTS) do
            for i = 3, 4 do
                local s = t[i]
                local x, y = ns.MapPoint(s[5], { i = s[2], x = s[3], y = s[4] })
                local key = format("%s %s", t[1], s[1])
                if not x then
                    bad[#bad + 1] = format("%s (mapa %s)", key, tostring(s[5]))
                elseif not seen[key] then
                    seen[key] = true
                    parts[#parts + 1] = format("%s %.1f %.1f", key, x * 100, y * 100)
                end
            end
        end
        Note(table.concat(parts, "; "))
        expect(#bad == 0, "fora do mapa: " .. table.concat(bad, ", "))
    end)
    step("rota: de Orgrimmar a Tarren Mill", function()
        local npc = ns.WhereToTrain(ns.CRAFTS.tail, 4, { faction = "Horde", homes = { 1454 }, level = 60 }).list[1].npc
        local goal = ns.WorldPlace(npc[2], npc[3] / 100, npc[4] / 100)
        local plan, cost = ns.TravelPlan(ns.WorldPlace(1454, 0.5, 0.5), goal, "Horde")
        expect(plan and #plan == 1, "esperava uma viagem")
        Note(format("%s de %s para %s, depois %s; custo %.0f", plan[1].kind, plan[1].from.name, plan[1].to.name, npc[1], cost))
    end)
    step("rota: de Grom'gol a Undercity", function()
        local from, to = ns.WorldPlace(1434, 0.32, 0.28), ns.WorldPlace(1458, 0.5, 0.5)
        local plan = ns.TravelPlan(from, to, "Horde")
        expect(plan and #plan == 1 and plan[1].kind == "zepelim", "esperava o zepelim: " .. (plan and #plan or "nil"))
        plan = ns.TravelPlan(from, ns.WorldPlace(1434, 0.27, 0.77), "Horde")
        expect(plan and #plan == 0, "de Grom'gol a Booty Bay é só andar")
    end)
    step("rota: onde você está", function()
        local me = ns.PlayerPlace()
        Note(me and format("terra %s, norte %.0f, oeste %.0f", tostring(me.r), me.x, me.y) or "o jogo não diz")
    end)
    step("rota: ponto de teste no TomTom", function()
        local t = ns.TomTom()
        if t then
            -- (sem marcador, sem seta e sem gravar: o jogador nao ve)
            local uid = t:AddWaypoint(1424, 0.5, 0.5, { title = "CLAD Assistente (teste)", from = "CLAD Assistente (autoteste)",
                persistent = false, minimap = false, world = false, crazy = false, silent = true, cleardistance = 0 })
            expect(type(uid) == "table", "AddWaypoint não devolveu o ponto")
            local valid = not t.IsValidWaypoint or t:IsValidWaypoint(uid)
            t:RemoveWaypoint(uid)
            expect(valid, "o ponto não entrou no TomTom")
            expect(not t.IsValidWaypoint or not t:IsValidWaypoint(uid), "o ponto não saiu do TomTom")
        end
        Note(ns.RouteProbe())
    end)

    for index = 1, #ns.CLOTH do
        step("janela: pano " .. index .. " (" .. ns.CLOTH[index].id .. ")", function()
            o.tab, o.clothSel = "cloth", index
            ns.Refresh(true)
        end)
    end
    -- (as fichas de receita: um exemplo de cada jeito de aprender e as que dao ouro)
    local samples = {
        tail = { 2385, 18401, 1257013, 435610, 26403, 3869, 1301532, 1301540, 1229504, 1263425 },
        alch = { 1245250, 2329, 7837, 3452, 15833, 1244645, 4508, 1230564, 7259, 17554, 11459, 1250777, 17559, 25146, 17632,
            17635, 17571, 17557, 11452, 11456, 3454, 1293559, 24266, 1277779 },
        smith = { 2660, 2662, 3320, 9961, 9974, 10003, 3321, 9957, 9980, 16649, 1302598, 1252357, 27586, 1252355, 11643,
            7224, 16742, 21161, 1301421, 1317963, 28242, 11454, 1263041, 1252347 },
    }
    for _, key in ipairs(ns.CRAFT_ORDER) do
        local c = ns.CRAFTS[key]
        local label = ns.Lower(c.name)
        local function open(mode, sel, onlyKnown)
            o.tab, o[key .. "Mode"], o[key .. "Sel"], o[key .. "OnlyKnown"] = key, mode, sel, onlyKnown or false
            ns.Refresh(true)
            expect(sel == nil or o[key .. "Sel"] == sel, "a ficha não abriu")
        end
        for _, mode in ipairs({ "route", "cheap", "sell", "all" }) do
            step("janela: " .. label .. ", " .. mode, function() open(mode) end)
        end
        step("janela: " .. label .. ", só as que conheço", function() open("all", nil, true) end)
        for i = 1, #c.route do
            step("detalhe: " .. label .. ", passo " .. i .. " da rota", function() open("route", "step:" .. i) end)
        end
        for i = 1, #c.training do
            step("detalhe: " .. label .. ", treinar " .. i, function() open("route", "train:" .. i) end)
        end
        for _, list in ipairs({ samples[key] or {}, c.gold }) do
            for _, id in ipairs(list) do
                step("detalhe: receita " .. id, function()
                    expect(ns.Recipe(id), "receita sem dados")
                    open("all", id)
                end)
            end
        end
    end
    for key, name in pairs({ alch = "alquimia", smith = "ferraria" }) do
        if not ns.CRAFTS[key] then
            step(name .. ": arquivo novo", function()
                Note("ainda não carregado: falta fechar e abrir o jogo")
                o.tab = key
                ns.Refresh(true)
            end)
        end
    end

    -- pesca
    if ns.CreateFishPage and ns.FISH_ROUTE and ns.FishState then
        step("pesca: o seu personagem", function()
            Note(ns.FishProbe())
        end)
        step("pesca: conta de chance e isca", function()
            expect(ns.FishChance(225, 150) == 25 and ns.FishChance(225, 225) == 100, "150 e 225 numa zona de 225")
            expect(ns.FishChance(225, 129) == 0 and ns.FishChance(225, 130) == 5, "mínimo de 130")
            local lure, chance = ns.FishBestLure(225, 150, 150)
            expect(lure and lure.id == 6532 and chance == 100, "Bright Baubles com 150")
            lure = ns.FishBestLure(225, 175, 150)
            expect(lure and lure.id == 6530, "Nightcrawlers com 150 e vara +25")
            expect(ns.FishBestLure(75, 75, 75) == nil, "75 na capital não pede isca")
        end)
        step("pesca: rota de 1 a 300", function()
            local route = ns.FISH_ROUTE
            expect(route[1].from == 1 and route[#route].from == 300, "começo ou fim")
            for i, s in ipairs(route) do
                if i > 1 then expect(s.from == route[i - 1].to, "buraco antes do passo " .. i) end
                if s.to then
                    for _, p in ipairs(ns.FishLurePlan(s.free, s.from, s.to, 0)) do
                        expect(p.chance == 100, format("passo %d: escapa peixe com %d", i, p.from))
                    end
                end
                for _, faction in ipairs({ "Horde", "Alliance" }) do
                    local who = { faction = faction, homes = ns.FACTION_HOMES[faction], level = 60 }
                    expect(#ns.FishPlaces(s.places, who) > 0, format("passo %d sem lugar para %s", i, faction))
                end
            end
            Note(format("%d passos, cerca de %d peixes", #route, ns.FishCatches(1, 300)))
        end)
        step("pesca: cada raça na sua zona inicial e cidade", function()
            local races = { Human = "Alliance", Dwarf = "Alliance", NightElf = "Alliance", Gnome = "Alliance",
                Orc = "Horde", Scourge = "Horde", Tauren = "Horde", Troll = "Horde", [95] = "Alliance", [96] = "Horde" }
            for race, faction in pairs(races) do
                local who = { faction = faction, homes = ns.RACE_HOMES[race] or {}, level = 10 }
                expect(ns.FishPlaces(ns.FISH_ROUTE[1].places, who)[1].home, race .. ": passo 1 longe de casa")
                expect(ns.FishPlaces(ns.FISH_ROUTE[2].places, who)[1].home, race .. ": passo 2 longe de casa")
                expect(ns.WhereToFishTrain(1, who).list[1].home, race .. ": treinador longe de casa")
                expect(ns.WhereToFishTrain(3, who).list[1].id == 2626, race .. ": o livro é do Old Man Heming")
                expect(ns.WhereToFishTrain(4, who).list[1].id == 12919, race .. ": a missão é do Nat Pagle")
            end
        end)
        step("pesca: posição dos lugares e NPCs", function()
            local bad, n = {}, 0
            for _, t in ipairs({ ns.FISH_NPCS, ns.FISH_PLACES }) do
                for key, npc in pairs(t) do
                    n = n + 1
                    local place = ns.WorldPlace(npc[2], npc[3] / 100, npc[4] / 100)
                    if not (place and place.x) then bad[#bad + 1] = format("%s (mapa %s)", tostring(key), tostring(npc[2])) end
                end
            end
            Note(n .. " posições")
            expect(#bad == 0, "sem lugar no mundo: " .. table.concat(bad, ", "))
        end)
        step("pesca: peixes e zonas", function()
            local who, n, missing = ns.FishWho(), 0, {}
            for id in pairs(ns.FISH) do
                local spots, zones = ns.FishSpots(id, who)
                if #spots == 0 and #zones == 0 then missing[#missing + 1] = id end
                n = n + 1
            end
            for mapID in pairs(ns.FISH_ZONES) do expect(ns.FishZoneName(mapID) ~= "mapa " .. mapID, "zona sem nome: " .. mapID) end
            Note(format("%d peixes; sem lugar para a sua facção: %s", n, table.concat(missing, ", ")))
        end)
        for _, mode in ipairs({ "route", "zones", "fish", "gear" }) do
            step("janela: pesca, " .. mode, function()
                o.tab, o.fishMode, o.fishSel = "fish", mode, nil
                ns.Refresh(true)
                expect(o.fishSel, "nada escolhido")
            end)
        end
        local pages = {}
        ns.Protected("pesca: fichas", function() pages = ns.FishPages() end)
        step("pesca: fichas", function() expect(#pages > 100, "só " .. #pages .. " fichas") end)
        for _, d in ipairs(pages) do
            step("detalhe: pesca, " .. d[2], function()
                o.tab, o.fishMode, o.fishSel = "fish", d[1], d[2]
                ns.Refresh(true)
                expect(o.fishSel == d[2], "a ficha não abriu")
            end)
        end
    else
        step("pesca: arquivos novos", function()
            Note("ainda não carregados: falta fechar e abrir o jogo")
            o.tab = "fish"
            ns.Refresh(true)
        end)
    end

    step("janela: opções", function()
        o.tab = "opt"
        ns.Refresh(true)
    end)

    -- precos
    step("preços: lista para atualizar", function()
        local n = #ns.ScanList()
        Note(n .. " materiais")
        expect(n > 50, "lista curta: " .. n)
    end)
    step("preços: leitura", function()
        ns.PriceInfo(2447)
        ns.PriceValue(2770)
    end)

    local function Finish()
        Restore()
        ns.Refresh()
        session.selftest = {
            at = date("%Y-%m-%d %H:%M:%S"), ok = ok, fail = fail, steps = #steps,
            manual = manual or nil, results = results,
        }
        ns.Trace("TEST", "autoteste: %d ok, %d com erro, de %d passos", ok, fail, #steps)
        running = false
        if manual or fail > 0 then
            ns.Print(format("autoteste: %d ok, %d com erro. Resultado no log (/clad salvar grava no disco).", ok, fail))
        end
    end

    -- alguns passos por quadro, para nao travar o jogo
    ns.Trace("TEST", "autoteste iniciado (%d passos; as linhas TIP marcadas (teste) são sintéticas)", #steps)
    local index = 0
    local ticker
    ticker = C_Timer.NewTicker(0.05, function()
        if waiting then
            if WindowOpen() then return end
            waiting = false
            Keep() -- (o jogador pode ter trocado de ficha)
        end
        local start = debugprofilestop()
        while index < #steps and debugprofilestop() - start < 8 do
            index = index + 1
            local s = steps[index]
            note = nil
            local t0 = debugprofilestop()
            local passed = ns.Protected("autoteste: " .. s[1], s[2])
            local ms = debugprofilestop() - t0
            if passed then ok = ok + 1 else fail = fail + 1 end
            results[#results + 1] = format("%s %s (%.1f ms)%s", passed and "ok  " or "ERRO", s[1], ms,
                note and (" - " .. tostring(note)) or "")
        end
        if index >= #steps then
            ticker:Cancel()
            ns.Protected("autoteste: fim", Finish)
            running = false
        end
    end)
end

----------------------------------------------------------------------
-- Ao entrar no jogo
----------------------------------------------------------------------

local started = false
ns.On("PLAYER_ENTERING_WORLD", function()
    if started then return end
    started = true
    C_Timer.After(8, function()
        ns.Protected("diagnóstico", ns.Diagnose, "entrada no jogo")
        if ns.db and ns.db.options.autoTest then ns.SelfTest(false) end
    end)
end)

-- (o /reload no meio do autoteste nao grava as opcoes dele)
ns.On("PLAYER_LOGOUT", ns.PauseSelfTest)

ns.On("PLAYER_REGEN_ENABLED", function()
    if afterCombat then
        afterCombat = false
        C_Timer.After(2, function() ns.SelfTest(false) end)
    end
end)
