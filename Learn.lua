-- CLAD Assistente: o que o addon aprende jogando.
--
-- Coleta: quando voce comeca a colher uma erva, minerar um veio ou esfolar
-- (UNIT_SPELLCAST_SENT traz o nome do alvo) e a janela de saque abre, o addon
-- anota que itens vieram (GetLootSourceInfo diz de que objeto, pelo id, em
-- qualquer idioma) e em que mapa. Com isso:
--   * os nos novos do Forever (sem lista de itens) ganham a lista real;
--   * os mapas onde voce coletou entram na aba "Onde farmar";
--   * nomes de nos em outro idioma passam a ser reconhecidos no tooltip.
-- Panos: ao saquear uma criatura que deu pano, o addon anota o mapa e a
-- criatura (pelo id no GUID; o nome, se ela for o seu alvo), para a aba Panos.
-- Pesca: o que veio no anzol em cada mapa e quantas pescarias cada ponto da
-- pericia levou, para a aba Pesca.
-- Profissao: ao abrir a janela de uma profissao, as receitas que o addon
-- ainda nao conhece entram no indice (C_TradeSkillUI) se usarem material de
-- coleta (a regra de Recipes.lua), e as que o personagem sabe ficam marcadas.

local _, ns = ...

local Safe, Text = ns.Safe, ns.Text

local GATHER_WINDOW = 10 -- s entre o inicio da coleta e a janela de saque

-- Feiticos de coleta do Classic (todas as patentes); o nome tambem vale.
local GATHER_SPELLS = {
    [2366] = "herb", [2368] = "herb", [3570] = "herb", [11993] = "herb",
    [2575] = "ore", [2576] = "ore", [3564] = "ore", [10248] = "ore",
    [8613] = "skin", [8617] = "skin", [8618] = "skin", [10768] = "skin",
}
local gatherNames -- [nome do feitico] = tipo

local function GatherType(spellID)
    spellID = tonumber(spellID)
    if not spellID then return nil end
    if GATHER_SPELLS[spellID] then return GATHER_SPELLS[spellID] end
    if not gatherNames then
        gatherNames = {}
        for id, kind in pairs(GATHER_SPELLS) do
            local name = C_Spell and C_Spell.GetSpellName and Text(Safe(C_Spell.GetSpellName, id))
            if name then gatherNames[name] = kind end
        end
    end
    local name = C_Spell and C_Spell.GetSpellName and Text(Safe(C_Spell.GetSpellName, spellID))
    return name and gatherNames[name] or nil
end

local pendingGather -- { kind, type, target, t, map }
local lastLootKey, lastLootAt = nil, 0

ns.On("UNIT_SPELLCAST_SENT", function(unit, target, castGUID, spellID)
    if unit ~= "player" then return end
    spellID = ns.Plain(spellID)
    local gtype = GatherType(spellID)
    target = Text(target)
    if not gtype then
        -- (rastro: feitico que o addon nao conta como coleta, lancado num no
        -- conhecido; mostra ids de coleta que faltem neste cliente)
        if target and ns.TraceLimit and ns.NodeKeyByName(target) then
            local spellName = C_Spell and C_Spell.GetSpellName and Text(Safe(C_Spell.GetSpellName, spellID))
            ns.TraceLimit("cast-node", 10, "CAST", "feitiço %s '%s' no nó '%s' não conta como coleta",
                tostring(spellID), tostring(spellName), target)
        end
        return
    end
    if ns.Count then ns.Count("coleta iniciada: " .. gtype) end
    local map = ns.CurrentMapID()
    -- (onde voce esta: a poucos passos do no, para aprender o ponto de spawn)
    local px, py
    if map and gtype ~= "skin" and ns.PlayerMapPosition then px, py = ns.PlayerMapPosition(map) end
    pendingGather = {
        type = gtype,
        target = target,
        kind = gtype ~= "skin" and target and ns.NodeKeyByName(target) or nil,
        t = GetTime(),
        map = map,
        px = px,
        py = py,
    }
    ns.Trace("GATHER", "início: %s (feitiço %s) em '%s' -> nó %s, mapa %s", gtype, tostring(spellID),
        tostring(target), tostring(pendingGather.kind), tostring(pendingGather.map))
end)

local function Bump(tbl, key, sub, n)
    local t = tbl[key]
    if type(t) ~= "table" then
        t = {}
        tbl[key] = t
    end
    t[sub] = (t[sub] or 0) + (n or 1)
end

local function SlotItem(slot)
    local link = GetLootSlotLink and Safe(GetLootSlotLink, slot)
    local itemID = ns.ItemIDFromLink(link)
    if not itemID then return nil end
    local _, _, qty = Safe(GetLootSlotInfo, slot)
    return itemID, tonumber(qty) or 1
end

-- Primeiro objeto de onde vem o saque (GUID) ou nil.
local function LootSourceGUID(slot)
    if not GetLootSourceInfo then return nil end
    local guid = Safe(GetLootSourceInfo, slot)
    return Text(guid)
end

local function OnLoot()
    local g = pendingGather
    if not g or GetTime() - g.t > GATHER_WINDOW then return end
    local n = tonumber((Safe(GetNumLootItems))) or 0
    if n <= 0 then return end
    local learned = ns.db.learned

    -- de que no veio (pelo id do objeto, se o jogo disser)
    local sourceGUID = LootSourceGUID(1)
    local kind = g.kind
    if g.type ~= "skin" then
        local byObject = ns.NodeKeyByGUID(sourceGUID)
        if byObject then
            kind = byObject
            -- nome do alvo em outro idioma: passa a ser reconhecido
            local lower = ns.Lower(g.target)
            if lower and not ns.NodeByName[lower] then learned.names[lower] = byObject end
        end
    end

    -- a mesma janela de saque pode abrir duas vezes (saque automatico)
    local key = tostring(sourceGUID or g.target) .. ":" .. tostring(g.t)
    if key == lastLootKey and GetTime() - lastLootAt < 5 then return end
    lastLootKey, lastLootAt = key, GetTime()

    local items = {}
    for slot = 1, n do
        local itemID, qty = SlotItem(slot)
        if itemID then items[itemID] = (items[itemID] or 0) + qty end
    end
    if not next(items) then return end

    local parts = {}
    for itemID, qty in pairs(items) do parts[#parts + 1] = itemID .. "x" .. qty end
    if ns.Count then ns.Count("saque anotado: " .. g.type .. (kind and "" or " (nó não reconhecido)")) end
    ns.Trace("LOOT", "%s '%s' (nó %s, objeto %s): %s", g.type, tostring(g.target), tostring(kind),
        tostring(ns.ObjectEntry(sourceGUID)), table.concat(parts, " "))

    if g.type == "skin" then
        learned.skinLoots[g.map or 0] = (learned.skinLoots[g.map or 0] or 0) + 1
        for itemID in pairs(items) do Bump(learned.skinItems, itemID, g.map or 0) end
    elseif kind then
        learned.nodeLoots[kind] = (learned.nodeLoots[kind] or 0) + 1
        for itemID in pairs(items) do Bump(learned.nodeItems, kind, itemID) end
        if g.map then Bump(learned.zones, kind, g.map) end
        -- (um ponto que a base nao tinha: o minimapa passa a reconhecer)
        if g.map and g.px and ns.LearnSpot then
            local new, near = ns.LearnSpot(g.map, kind, g.px, g.py)
            if new then
                if ns.Count then ns.Count("ponto de spawn novo aprendido") end
                ns.TraceLimit("spot-new", 30, "SPOT", "ponto novo de %s no mapa %s: %.3f, %.3f", kind, tostring(g.map),
                    g.px, g.py)
            elseif near then
                if ns.Count then ns.Count("coleta num ponto de spawn conhecido") end
                ns.TraceLimit("spot-known", 8, "SPOT", "coleta de %s a %.0f jardas de um ponto conhecido", kind, near)
            end
        else
            ns.TraceLimit("spot-nopos", 3, "SPOT", "coleta de %s sem a sua posição (mapa %s)", kind, tostring(g.map))
        end
    end
    pendingGather = nil
    ns.Debounce("learned", 1, function() ns.Send("LEARNED") end)
end

ns.On("LOOT_READY", OnLoot)
ns.On("LOOT_OPENED", OnLoot)

----------------------------------------------------------------------
-- Panos
----------------------------------------------------------------------

-- "Creature-0-<servidor>-<instancia>-<zona>-<id>-<spawn>" -> id da criatura.
function ns.CreatureID(guid)
    guid = Text(guid)
    if not guid then return nil end
    local kind, id = guid:match("^(%a+)%-[^%-]*%-[^%-]*%-[^%-]*%-[^%-]*%-(%d+)%-")
    if kind ~= "Creature" and kind ~= "Vehicle" then return nil end
    return tonumber(id)
end

local lastClothKey, lastClothAt = nil, 0

local function OnClothLoot()
    if not ns.db or not next(ns.CLOTH_BY_ID) then return end
    local n = tonumber((Safe(GetNumLootItems))) or 0
    if n <= 0 then return end
    local found, parts = {}, {}
    local hidden = false
    for slot = 1, n do
        local itemID, qty = SlotItem(slot)
        if itemID and ns.CLOTH_BY_ID[itemID] then
            local guid = LootSourceGUID(slot)
            local npc = ns.CreatureID(guid)
            -- (sem GUID legivel: anota so o mapa; GUID de objeto ou item: nao e criatura)
            if npc or not guid then
                if not guid then hidden = true end
                found[#found + 1] = { itemID, qty, npc, guid }
                parts[#parts + 1] = format("%dx%d<%s", itemID, qty, tostring(npc or "?"))
            end
        end
    end
    if #found == 0 then return end
    -- (a mesma janela de saque avisa duas vezes)
    local key = table.concat(parts, " ") .. tostring(found[1][4] or Text(Safe(UnitGUID, "target")))
    if key == lastClothKey and GetTime() - lastClothAt < 5 then return end
    lastClothKey, lastClothAt = key, GetTime()

    local learned = ns.db.learned
    local map = ns.CurrentMapID() or 0
    local targetGUID = Text(Safe(UnitGUID, "target"))
    local targetName = Text(Safe(UnitName, "target"))
    for _, f in ipairs(found) do
        local itemID, qty, npc, guid = f[1], f[2], f[3], f[4]
        Bump(learned.cloth, itemID, map, qty)
        if npc then
            Bump(learned.clothMobs, itemID, npc, qty)
            if targetName and targetGUID and targetGUID == guid and not learned.mobNames[npc] then
                learned.mobNames[npc] = targetName
            end
        end
    end
    if ns.Count then
        ns.Count("saque com pano anotado")
        if hidden then ns.Count("saque com pano sem GUID") end
    end
    ns.TraceLimit("loot-cloth", 20, "LOOT", "pano no mapa %s: %s", tostring(map), table.concat(parts, " "))
    ns.Debounce("learned", 1, function() ns.Send("LEARNED") end)
end

ns.On("LOOT_READY", OnClothLoot)
ns.On("LOOT_OPENED", OnClothLoot)

----------------------------------------------------------------------
-- Pesca
----------------------------------------------------------------------

local FISHING = 356
local WINDOW_MAX = 10 -- segundos; so se o jogo nao avisar que a janela fechou
local fishWindow, lastBobber

local function OnFishLoot()
    if not ns.db or not Safe(IsFishingLoot) then return end
    -- (a mesma janela de saque avisa duas vezes, e na segunda parte ja saiu)
    if fishWindow and GetTime() - fishWindow < WINDOW_MAX then return end
    local n = tonumber((Safe(GetNumLootItems))) or 0
    local items, parts = {}, {}
    for slot = 1, n do
        local itemID, qty = SlotItem(slot)
        if itemID then
            items[#items + 1] = { itemID, qty }
            parts[#parts + 1] = itemID .. "x" .. qty
        end
    end
    if #items == 0 then return end
    local bobber = LootSourceGUID(1) -- (cada lance tem a sua boia)
    if bobber and bobber == lastBobber then return end
    fishWindow, lastBobber = GetTime(), bobber or lastBobber

    local map = ns.CurrentMapID() or 0
    for _, it in ipairs(items) do Bump(ns.db.learned.fish, it[1], map, it[2]) end
    -- (parado no maximo a pericia nao sobe: nao conta para o ritmo)
    local _, rank, max = ns.Skill(FISHING)
    if rank and max and rank < max then
        local fishRank = ns.CharDB().fishRank
        fishRank[rank] = (fishRank[rank] or 0) + 1
    end
    if ns.Count then ns.Count("pescaria anotada") end
    ns.TraceLimit("loot-fish", 20, "LOOT", "pesca no mapa %s com %s/%s: %s", tostring(map), tostring(rank), tostring(max),
        table.concat(parts, " "))
    ns.Debounce("learned", 1, function() ns.Send("LEARNED") end)
end

ns.On("LOOT_READY", OnFishLoot)
ns.On("LOOT_OPENED", OnFishLoot)
ns.On("LOOT_CLOSED", function() fishWindow = nil end)

-- O que o jogador ja tirou de um no: { { itemID, % das coletas }, ... } e o
-- numero de coletas.
function ns.LearnedNodeItems(kind)
    local learned = ns.db and ns.db.learned
    if not learned then return {}, 0 end
    local loots = learned.nodeLoots[kind] or 0
    local items = learned.nodeItems[kind]
    local list = {}
    if type(items) == "table" and loots > 0 then
        for itemID, times in pairs(items) do
            list[#list + 1] = { itemID, math.floor(times / loots * 1000 + 0.5) / 10 }
        end
        table.sort(list, function(a, b) return a[2] > b[2] end)
    end
    return list, loots
end

-- Mapas onde o jogador coletou o no: { [mapID] = vezes }.
function ns.LearnedZones(kind)
    local learned = ns.db and ns.db.learned
    local z = learned and learned.zones[kind]
    return type(z) == "table" and z or {}
end

-- Mapas onde o jogador esfolou o item: { [mapID] = vezes }.
function ns.LearnedSkinZones(itemID)
    local learned = ns.db and ns.db.learned
    local z = learned and learned.skinItems[itemID]
    return type(z) == "table" and z or {}
end

----------------------------------------------------------------------
-- Janela de profissao: receitas
----------------------------------------------------------------------

local scannedThisSession = {}

local function RecipeIDs()
    local T = C_TradeSkillUI
    if not T then return nil end
    local fn = T.GetAllRecipeIDs or T.GetFilteredRecipeIDs
    if not fn then return nil end
    local ids = Safe(fn)
    return type(ids) == "table" and ids or nil
end

local function ScanTradeSkill()
    local T = C_TradeSkillUI
    if not T or not T.GetRecipeSchematic then
        ns.TraceLimit("trade-api", 1, "TRADE", "sem C_TradeSkillUI.GetRecipeSchematic")
        return
    end
    if T.IsTradeSkillReady and Safe(T.IsTradeSkillReady) == false then return end
    if T.IsTradeSkillLinked and Safe(T.IsTradeSkillLinked) then return end
    if T.IsTradeSkillGuild and Safe(T.IsTradeSkillGuild) then return end
    if T.IsNPCCrafting and Safe(T.IsNPCCrafting) then return end
    local base = T.GetBaseProfessionInfo and Safe(T.GetBaseProfessionInfo)
    local prof = type(base) == "table" and tonumber(base.professionID or base.skillLineID)
    ns.TraceLimit("trade-prof" .. tostring(prof), 1, "TRADE", "janela de profissão: id %s (%s), pai %s",
        tostring(prof), tostring(type(base) == "table" and Text(base.professionName) or nil),
        tostring(type(base) == "table" and base.parentProfessionID or nil))
    if not prof then return end
    if not ns.PROF_NAMES[prof] then return end -- so as profissoes do jogo classico
    local ids = RecipeIDs()
    if not ids then
        ns.TraceLimit("trade-ids", 1, "TRADE", "sem GetAllRecipeIDs/GetFilteredRecipeIDs")
        return
    end

    local char = ns.CharDB()
    local added, known, other = 0, 0, 0
    for _, recipeID in ipairs(ids) do
        recipeID = tonumber(recipeID)
        if recipeID then
            local info = T.GetRecipeInfo and Safe(T.GetRecipeInfo, recipeID)
            if type(info) == "table" and info.learned then
                char.known[recipeID] = true
                known = known + 1
            end
            if not scannedThisSession[recipeID] and not ns.HasRecipe(recipeID) then
                scannedThisSession[recipeID] = true
                local s = Safe(T.GetRecipeSchematic, recipeID, false)
                if type(s) == "table" and type(s.reagentSlotSchematics) == "table" then
                    -- mesmo formato de Data/Recipes1.lua, sem as cores (0)
                    local function token(id, n)
                        if n and n > 1 then return id .. "*" .. n end
                        return tostring(id)
                    end
                    local out = tonumber(s.outputItemID) or 0
                    local parts = { tostring(recipeID), "0", "0", "0", "0", token(out, tonumber(s.quantityMin)) }
                    for _, slot in ipairs(s.reagentSlotSchematics) do
                        local first = type(slot.reagents) == "table" and slot.reagents[1]
                        local itemID = type(first) == "table" and tonumber(first.itemID)
                        local qty = tonumber(slot.quantityRequired)
                        -- (reagentType 1 = obrigatorio; opcionais ficam de fora)
                        if itemID and qty and (slot.reagentType == nil or slot.reagentType == 1) then
                            parts[#parts + 1] = token(itemID, qty)
                        end
                    end
                    if #parts > 6 then
                        local line = table.concat(parts, " ")
                        -- (so as que usam material de coleta, como as da base)
                        if ns.AddLearnedRecipe(prof, line) then
                            ns.db.learned.recipes[recipeID] = prof .. " " .. line
                            added = added + 1
                        else
                            other = other + 1
                        end
                    end
                end
            end
        end
    end
    if added > 0 then
        ns.Debug(format("%s: %d receitas novas aprendidas da janela de profissão", ns.ProfName(prof), added))
    end
    ns.TraceLimit("trade-scan" .. prof, 3, "TRADE",
        "%s: %d receitas na janela, %d conhecidas, %d novas no índice, %d sem material de coleta",
        ns.ProfName(prof), #ids, known, added, other)
    if added > 0 or known > 0 then ns.Send("LEARNED") end
end

ns.On("TRADE_SKILL_LIST_UPDATE", function()
    ns.Debounce("tradeskill", 1, ScanTradeSkill)
end)
ns.On("TRADE_SKILL_SHOW", function()
    ns.Debounce("tradeskill", 1.5, ScanTradeSkill)
end)

-- O personagem conhece a receita?
function ns.KnowsRecipe(spellID)
    local char = ns.db and ns.CharDB()
    return char and char.known[spellID] == true or false
end
