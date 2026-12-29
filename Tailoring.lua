-- CLAD Assistente: os oficios com guia proprio, Alfaiataria, Alquimia e
-- Ferraria - custo das receitas, chance de subir a pericia, lucro na Casa de Leiloes, a rota e o
-- NPC que ensina cada receita ao personagem.
--
-- Cada oficio e uma ficha de ns.CRAFTS com os dados de Data/Tailoring.lua,
-- Data/Alchemy.lua ou Data/Blacksmithing.lua; as funcoes recebem a ficha (c) ou a acham pela receita.
--
-- Custo de um material: o menor entre a Casa de Leiloes (media de mercado
-- ou dos ultimos dias), o vendedor (linhas, tinturas, frascos) e, nos rolos,
-- oleos e pedras de amolar, fazer com os panos, peixes ou pedras.
-- Chance de subir a pericia (a conta usada pelos guias do Classic): laranja
-- 100%; do amarelo ao cinza cai em linha reta,
--   chance = (cinza - pericia) / (cinza - amarelo).
-- Lucro no leilao: preco do item criado menos 5% (a parte da Casa de
-- Leiloes) menos o custo dos materiais.

local _, ns = ...

local Safe = ns.Safe

local AH_CUT = 0.05

----------------------------------------------------------------------
-- Os oficios
----------------------------------------------------------------------

-- key: a aba e o comeco das opcoes (tailMode, alchSel, ...); this: como o texto
-- chama o que o vendedor vende; sources: como se aprende cada receita.
ns.CRAFTS = {
    tail = {
        key = "tail", prof = 197, name = "Alfaiataria", icon = "Interface\\Icons\\Trade_Tailoring", this = "este padrão",
        route = ns.TAILOR_ROUTE, training = ns.TAILOR_TRAINING, notes = ns.TAILOR_NOTES, gold = ns.TAILOR_GOLD,
        npcs = ns.TAILOR_NPCS, trainers = ns.TAILOR_TRAINERS, tiers = ns.TAILOR_TIERS, skips = ns.TAILOR_TRAINER_SKIPS,
        factions = ns.TAILOR_FACTION_RECIPES, quests = ns.TAILOR_QUESTS, vendors = ns.TAILOR_VENDORS,
        sources = ns.TAILOR_SOURCES,
    },
}
ns.CRAFT_ORDER = { "tail" }
-- (Data/Alchemy.lua e novo na 1.4.0: antes de reiniciar o jogo ele nao existe)
if ns.ALCHEMY_ROUTE then
    ns.CRAFTS.alch = {
        key = "alch", prof = 171, name = "Alquimia", icon = "Interface\\Icons\\Trade_Alchemy", this = "esta receita",
        route = ns.ALCHEMY_ROUTE, training = ns.ALCHEMY_TRAINING, notes = ns.ALCHEMY_NOTES, gold = ns.ALCHEMY_GOLD,
        npcs = ns.ALCHEMY_NPCS, trainers = ns.ALCHEMY_TRAINERS, trainerFrom = ns.ALCHEMY_TRAINER_FROM,
        tiers = ns.ALCHEMY_TIERS, skips = {}, factions = {},
        quests = ns.ALCHEMY_QUESTS, vendors = ns.ALCHEMY_VENDORS, sources = ns.ALCHEMY_SOURCES,
        prices = ns.ALCHEMY_RECIPE_PRICES, drops = ns.ALCHEMY_DROPS, needs = ns.ALCHEMY_NEEDS,
    }
    ns.CRAFT_ORDER[#ns.CRAFT_ORDER + 1] = "alch"
end
-- (Data/Blacksmithing.lua, o mesmo na 1.6.0)
if ns.BLACKSMITH_ROUTE then
    ns.CRAFTS.smith = {
        key = "smith", prof = 164, name = "Ferraria", icon = "Interface\\Icons\\Trade_BlackSmithing", this = "este plano",
        route = ns.BLACKSMITH_ROUTE, training = ns.BLACKSMITH_TRAINING, notes = ns.BLACKSMITH_NOTES, gold = ns.BLACKSMITH_GOLD,
        npcs = ns.BLACKSMITH_NPCS, trainers = ns.BLACKSMITH_TRAINERS, trainerFrom = ns.BLACKSMITH_TRAINER_FROM,
        tiers = ns.BLACKSMITH_TIERS, skips = {}, factions = ns.BLACKSMITH_FACTION_RECIPES,
        quests = ns.BLACKSMITH_QUESTS, vendors = ns.BLACKSMITH_VENDORS, sources = ns.BLACKSMITH_SOURCES,
        prices = ns.BLACKSMITH_RECIPE_PRICES, drops = ns.BLACKSMITH_DROPS, needs = ns.BLACKSMITH_NEEDS,
        bound = ns.BLACKSMITH_BOUND,
    }
    ns.CRAFT_ORDER[#ns.CRAFT_ORDER + 1] = "smith"
end

local craftOfProf = {}
for _, c in pairs(ns.CRAFTS) do craftOfProf[c.prof] = c end

-- A ficha do oficio da receita; nil se a profissao nao tem guia.
function ns.CraftOf(spellID)
    local r = ns.Recipe(spellID)
    return r and craftOfProf[r.prof] or nil
end

----------------------------------------------------------------------
-- Como se aprende cada receita (Data/Recipes5.lua, Alchemy.lua e Blacksmithing.lua)
----------------------------------------------------------------------

local sources -- [feitico] = { codes = { [codigo] = true }, cost = cobre }

local function LoadSources()
    sources = {}
    for _, c in pairs(ns.CRAFTS) do
        for line in tostring(c.sources or ""):gmatch("[^\r\n]+") do
            local id, codes, cost = line:match("^(%d+)%s+(%S+)%s+(%d+)")
            if id then
                local set = {}
                for code in codes:gmatch("%d+") do set[tonumber(code)] = true end
                sources[tonumber(id)] = { codes = set, cost = tonumber(cost) }
            end
        end
    end
end

function ns.RecipeSource(spellID)
    if not sources then LoadSources() end
    return sources[spellID]
end

local SOURCE_NAMES = {
    [6] = "treinador", [5] = "vendedor", [4] = "missão", [2] = "drop (Casa de Leilões)", [16] = "pesca", [21] = "punga",
    [1] = "feita por outra profissão",
}
local SOURCE_ORDER = { 6, 5, 4, 2, 1, 16, 21 }

-- Receita que ja vem com a profissao (sem fonte e aprendida na pericia 1).
local function Starter(spellID, s)
    if next(s.codes) ~= nil then return false end
    local r = ns.Recipe(spellID)
    return r ~= nil and (r.skill or 0) <= 1
end

-- "treinador (50s)", "vendedor, drop", "receita inicial" ou nil (sem dados).
function ns.RecipeSourceText(spellID)
    local s = ns.RecipeSource(spellID)
    if not s then return nil end
    local parts = {}
    local c = ns.CraftOf(spellID)
    for _, code in ipairs(SOURCE_ORDER) do
        if s.codes[code] then
            local text = SOURCE_NAMES[code]
            if code == 2 and c and c.bound and c.bound[spellID] then text = "drop (vincula: não vai ao leilão)" end
            if code == 6 and s.cost and s.cost > 0 then text = text .. " (" .. ns.Money(s.cost) .. ")" end
            parts[#parts + 1] = text
        end
    end
    if #parts == 0 then
        return Starter(spellID, s) and "receita inicial" or "fonte desconhecida (evento, missão ou drop raro)"
    end
    return table.concat(parts, ", ")
end

-- A receita se aprende no treinador (ou ja vem com a profissao)? As que so a
-- outra faccao aprende nao contam.
function ns.FromTrainer(spellID)
    local s = ns.RecipeSource(spellID)
    if not s then return false end
    local only, mine = ns.RecipeFaction(spellID), ns.PlayerFaction()
    if only and mine and only ~= mine then return false end
    return s.codes[6] == true or Starter(spellID, s)
end

----------------------------------------------------------------------
-- Receitas e pericia
----------------------------------------------------------------------

function ns.CraftRecipes(c)
    return ns.RecipesOf(c.prof)
end

-- Pericia do oficio (sem bonus), maximo; nil sem a profissao.
function ns.CraftSkill(c)
    local _, rank, max = ns.Skill(c.prof)
    return rank, max
end

-- Chance (0 a 1) de a pericia subir ao criar a receita com a pericia dada.
function ns.SkillUpChance(r, skill)
    skill = tonumber(skill)
    if not skill or not r or not r.steps then return 0 end
    if skill < (r.skill or 0) then return 0 end
    local yellow, green, gray = r.steps[2] or 0, r.steps[3] or 0, r.steps[4] or 0
    if gray <= 0 then return 0 end
    if yellow <= 0 then
        -- (receita que ja nasce verde: a queda comeca antes)
        if green <= 0 then return 0 end
        yellow = green - (gray - green)
    end
    if skill < yellow then return 1 end
    if skill >= gray then return 0 end
    return (gray - skill) / (gray - yellow)
end

-- Criacoes esperadas para ir de 'from' ate 'to'; nil se a receita fica
-- cinza (ou vermelha) no caminho.
function ns.ExpectedCrafts(r, from, to)
    if not from or not to or to <= from then return 0 end
    local n = 0
    for s = from, to - 1 do
        local c = ns.SkillUpChance(r, s)
        if c <= 0 then return nil end
        n = n + 1 / c
    end
    return n
end

----------------------------------------------------------------------
-- Custo e valor
----------------------------------------------------------------------

-- Quanto custa um material para quem vai criar e de onde vem o numero:
-- "leilão", "vendedor", "rolo" (feito com os panos) ou "feito" (oleo feito com
-- os peixes). noCraft: so o preco de comprar.
function ns.UnitCost(itemID, noCraft)
    local best, from
    local ah = ns.PriceValue(itemID)
    if ah then best, from = ah, "leilão" end
    local vendor = ns.VendorPrice and ns.VendorPrice(itemID)
    if vendor and (not best or vendor < best) then best, from = vendor, "vendedor" end
    local bolt = not noCraft and ns.BOLT_FROM[itemID]
    if bolt then
        local cloth = ns.UnitCost(bolt.cloth, true)
        if cloth and (not best or cloth * bolt.per < best) then best, from = cloth * bolt.per, "rolo" end
    end
    local oil = not noCraft and ns.OIL_FROM and ns.Recipe(ns.OIL_FROM[itemID])
    if oil then
        local cost, _, missing = ns.RecipeCost(oil, true)
        cost = cost / (oil.qty or 1)
        if missing == 0 and (not best or cost < best) then best, from = cost, "feito" end
    end
    return best, from
end

-- Custo de uma criacao: total (dos materiais com preco), as partes
-- { { itemID, qtd, custo unitario, de onde }, ... } e quantos materiais
-- estao sem preco.
function ns.RecipeCost(r, noCraft)
    local total, parts, missing = 0, {}, 0
    for _, rg in ipairs(r.reagents) do
        local unit, from = ns.UnitCost(rg[1], noCraft)
        parts[#parts + 1] = { rg[1], rg[2], unit, from }
        if unit then
            total = total + unit * rg[2]
        else
            missing = missing + 1
        end
    end
    return total, parts, missing
end

-- Preco que o vendedor paga pelo item (cobre) e se ele se vincula ao pegar
-- (nao vai para o leilao). nil enquanto o jogo nao carregou o item.
function ns.ItemSaleInfo(itemID)
    local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not getInfo or not itemID then return nil end
    local res = { pcall(getInfo, itemID) }
    if not res[1] or ns.Plain(res[2]) == nil then
        ns.RequestItem(itemID)
        return nil
    end
    -- (nome, link, qualidade, nivel, nivel minimo, tipo, subtipo, pilha,
    -- encaixe, icone, preco de venda, classe, subclasse, vinculo, ...)
    local sell = tonumber(ns.Plain(res[12]))
    local bind = tonumber(ns.Plain(res[15]))
    return sell, bind == 1
end

-- Valor de uma criacao: o que vale no leilao (por criacao, ja sem os 5%),
-- o que o vendedor paga e se e vinculado ao pegar.
function ns.RecipeValue(r)
    if not r.out then return nil, nil, false end
    local qty = r.qty or 1
    local sell, bop = ns.ItemSaleInfo(r.out)
    local ah = not bop and ns.PriceValue(r.out) or nil
    return ah and ah * qty * (1 - AH_CUT) or nil, sell and sell * qty or nil, bop
end

-- O que sobra de uma criacao, em cobre: rolos, oleos e pedras pelo preco do leilao
-- (voce vai usar ou vender), o resto pelo que o vendedor paga.
function ns.RecipeResale(r)
    if not r.out then return 0 end
    local qty = r.qty or 1
    if ns.BOLT_FROM[r.out] or (ns.OIL_FROM and ns.OIL_FROM[r.out]) then
        local v = ns.PriceValue(r.out)
        if v then return v * qty * (1 - AH_CUT) end
    end
    local sell = ns.ItemSaleInfo(r.out)
    return (sell or 0) * qty
end

----------------------------------------------------------------------
-- O que sobe a pericia mais barato agora
----------------------------------------------------------------------

-- Receitas que o personagem sabe ou aprende no treinador e que ainda sobem a
-- pericia, da mais barata por ponto para a mais cara. O que sobra de cada
-- criacao conta a favor (ns.RecipeResale).
-- Cada item: { r, chance, cost, missing, resale, net, perPoint, known, trainer }
function ns.CraftCheapest(c, skill)
    local out = {}
    if not skill then return out end
    local known = ns.CharDB().known
    for _, r in ipairs(ns.CraftRecipes(c)) do
        local chance = ns.SkillUpChance(r, skill)
        if chance > 0 then
            local isKnown = known[r.id] == true
            local trainer = ns.FromTrainer(r.id)
            if isKnown or trainer then
                local cost, _, missing = ns.RecipeCost(r)
                local resale = ns.RecipeResale(r)
                local net = cost - resale
                out[#out + 1] = {
                    r = r, chance = chance, cost = cost, missing = missing, resale = resale, net = net,
                    perPoint = net / chance, known = isKnown, trainer = trainer,
                }
            end
        end
    end
    table.sort(out, function(a, b)
        local ma, mb = a.missing > 0 and 1 or 0, b.missing > 0 and 1 or 0
        if ma ~= mb then return ma < mb end
        if a.perPoint ~= b.perPoint then return a.perPoint < b.perPoint end
        return a.r.id < b.r.id
    end)
    return out
end

----------------------------------------------------------------------
-- O que da lucro no leilao
----------------------------------------------------------------------

local function GoldSet(c)
    if not c.goldSet then
        c.goldSet = {}
        for _, id in ipairs(c.gold or {}) do c.goldSet[id] = true end
    end
    return c.goldSet
end

function ns.IsCraftGold(c, spellID)
    return GoldSet(c)[spellID] == true
end

-- Receitas com lucro no leilao (do maior para o menor) e, no fim (tail),
-- as que os guias apontam e ainda nao tem preco ou ficaram sem lucro.
-- Cada item: { r, value, cost, missing, profit, known, gold, tail }
function ns.CraftProfits(c)
    local out, listed = {}, {}
    local known = ns.CharDB().known
    local gold = GoldSet(c)
    for _, r in ipairs(ns.CraftRecipes(c)) do
        if r.out then
            local value = ns.RecipeValue(r)
            if value then
                local cost, _, missing = ns.RecipeCost(r)
                if missing == 0 and value - cost > 0 then
                    out[#out + 1] = { r = r, value = value, cost = cost, missing = 0, profit = value - cost,
                        known = known[r.id] == true, gold = gold[r.id] }
                    listed[r.id] = true
                end
            end
        end
    end
    table.sort(out, function(a, b)
        if a.profit ~= b.profit then return a.profit > b.profit end
        return a.r.id < b.r.id
    end)
    for _, id in ipairs(c.gold or {}) do
        local r = ns.Recipe(id)
        if r and not listed[id] then
            local value = ns.RecipeValue(r)
            local cost, _, missing = ns.RecipeCost(r)
            out[#out + 1] = { r = r, value = value, cost = cost, missing = missing,
                profit = (value and missing == 0) and (value - cost) or nil, known = known[id] == true, gold = true,
                tail = true }
        end
    end
    return out
end

----------------------------------------------------------------------
-- Rota e treinamento
----------------------------------------------------------------------

-- Indice do passo da rota para a pericia (nil: 300).
function ns.CraftRouteStep(c, skill)
    skill = tonumber(skill) or 1
    for i, step in ipairs(c.route) do
        if skill < step[2] then return i end
    end
    return nil
end

-- Custo estimado de um passo da rota a partir da pericia dada: criacoes,
-- custo total e se faltam precos.
function ns.CraftStepCost(c, i, skill)
    local step = c.route[i]
    local r = step and ns.Recipe(step[3])
    if not r then return nil end
    local from = math.max(step[1], tonumber(skill) or step[1])
    if from >= step[2] then return 0, 0, false end
    local crafts = ns.ExpectedCrafts(r, from, step[2])
    if not crafts then return nil end
    local cost, _, missing = ns.RecipeCost(r)
    return crafts, crafts * cost, missing > 0
end

-- O proximo nivel da profissao a treinar (o primeiro acima do maximo atual).
function ns.CraftNextTraining(c, max)
    for _, t in ipairs(c.training) do
        if not max or max < t.cap then return t end
    end
    return nil
end

-- Treinamento que ja da para fazer (pericia alcancou o minimo) ou nil.
function ns.CraftTrainingDue(c, skill, max)
    local t = ns.CraftNextTraining(c, max)
    if t and skill and skill >= t.skill then return t end
    return nil
end

----------------------------------------------------------------------
-- Itens para "Atualizar precos"
----------------------------------------------------------------------

-- Materiais das receitas ate um pouco acima do maximo atual e o que da para
-- vender: receitas recentes que o personagem sabe e as que os guias apontam.
function ns.CraftScanItems(c)
    local list, seen = {}, {}
    local function add(id)
        if id and not seen[id] then
            seen[id] = true
            list[#list + 1] = id
        end
    end
    local skill, max = ns.CraftSkill(c)
    if not skill then return list end
    local known = ns.CharDB().known
    local gold = GoldSet(c)
    for _, r in ipairs(ns.CraftRecipes(c)) do
        if r.skill <= (max or skill) + 25 then
            for _, rg in ipairs(r.reagents) do add(rg[1]) end
        end
        if r.out and (gold[r.id] or (known[r.id] and r.skill >= skill - 60)) then add(r.out) end
    end
    return list
end

----------------------------------------------------------------------
-- Panos: o que o jogador ja pegou
----------------------------------------------------------------------

-- Mapas e criaturas de onde o jogador ja tirou o pano: { { mapID, n } },
-- { { npcID, n, nome } } e o total de panos.
function ns.LearnedCloth(itemID)
    local learned = ns.db and ns.db.learned
    local zones, mobs, total = {}, {}, 0
    if not learned then return zones, mobs, total end
    for mapID, n in pairs(type(learned.cloth[itemID]) == "table" and learned.cloth[itemID] or {}) do
        zones[#zones + 1] = { mapID, n }
        total = total + n
    end
    for npc, n in pairs(type(learned.clothMobs[itemID]) == "table" and learned.clothMobs[itemID] or {}) do
        mobs[#mobs + 1] = { npc, n, learned.mobNames[npc] }
    end
    table.sort(zones, function(a, b) return a[2] > b[2] end)
    table.sort(mobs, function(a, b) return a[2] > b[2] end)
    return zones, mobs, total
end

-- Cor de uma faixa de nivel para o nivel do personagem: "in" (a sua faixa),
-- "low" (ja passou) ou "high" (ainda acima).
function ns.LevelFit(min, max, level)
    if not min or not level then return nil end
    max = max or min
    if level < min - 3 then return "high" end
    if level > max + 3 then return "low" end
    return "in"
end

function ns.PlayerLevel()
    return tonumber((Safe(UnitLevel, "player"))) or 1
end

-- "Horde", "Alliance" ou nil (ainda sem faccao).
function ns.PlayerFaction()
    local faction = Safe(UnitFactionGroup, "player")
    if faction == "Horde" or faction == "Alliance" then return faction end
    return nil
end

----------------------------------------------------------------------
-- Onde aprender: o NPC certo para o personagem
----------------------------------------------------------------------

-- Quem esta jogando: raca, faccao, cidade da raca, nivel e onde esta.
function ns.Who()
    local race, file, id = Safe(UnitRace, "player")
    local faction = ns.PlayerFaction()
    return {
        race = race or file, file = file, id = id, faction = faction,
        homes = ns.RACE_HOMES[id or 0] or ns.RACE_HOMES[file or ""] or ns.FACTION_HOMES[faction or ""] or {},
        level = ns.PlayerLevel(), place = ns.PlayerPlace(),
    }
end

-- "Tarren Mill (Hillsbrad Foothills)", "Undercity" ou
-- "dentro de Blackrock Depths (Searing Gorge)".
function ns.NpcPlace(npc)
    if not npc[2] then return "lugar ainda não confirmado" end
    local zone = ns.MapName(npc[2])
    if npc.inside then return format("dentro de %s (%s)", npc.inside, zone) end
    if npc[6] then return format("%s (%s)", npc[6], zone) end
    return zone
end

-- O destino da rota (ns.CreateRoute) ate o NPC; nil sem posicao.
function ns.NpcWay(npc)
    if not npc[2] then return nil end
    return { m = npc[2], x = npc[3], y = npc[4], title = npc[1], place = ns.NpcPlace(npc) }
end

-- Na conta do mais perto, uma capital vale o desvio (todo mundo tem o voo
-- ou a pedra de regresso) e uma zona alta demais para o personagem, nao.
local CAPITAL, HIGH_ZONE, FAR = 0.6, 4, 1e9

-- Os NPCs que servem ao personagem, um por lugar, do mais indicado ao menos:
-- primeiro a cidade da raca, depois o mais perto. No mesmo lugar fica quem
-- ensina mais (tierOf). O segundo valor e quantos NPCs servem ao todo.
-- Cada opcao: { id, npc, home, tier, rides = viagens ate la, yards = jardas }
-- npcs: de que tabela sao os ids. npc.key: o que conta como o mesmo lugar, se
-- nao for o mapa com o nome do lugar.
local function RankNpcs(ids, who, tierOf, npcs)
    local origin = who.place or (who.homes[1] and ns.WorldPlace(who.homes[1], 0.5, 0.5)) or nil
    local reach = origin and ns.Reach(origin, who.faction)
    local best, total = {}, 0
    for _, id in ipairs(ids) do
        local npc = npcs[id]
        if npc and (not npc[5] or not who.faction or npc[5] == who.faction) then
            total = total + 1
            local goal = npc[2] and ns.WorldPlace(npc[2], npc[3] / 100, npc[4] / 100) or nil
            local plan, cost = ns.TravelPlan(origin, goal, who.faction, reach)
            local o = { id = id, npc = npc, tier = tierOf and tierOf(id) or 0 }
            for _, home in ipairs(who.homes) do
                if home == npc[2] then o.home = true end
            end
            if who.place then
                o.rides = plan
                o.yards = ns.Yards(who.place, goal)
            end
            local weight = ns.CAPITALS[npc[2] or 0] and CAPITAL or 1
            local zoneLevel = npc.min or (ns.ZONES[npc[2] or 0] or {})[1]
            if zoneLevel and zoneLevel > (who.level or 60) + 5 then weight = weight * HIGH_ZONE end
            o.score = (cost or FAR) * weight
            local key = npc.key or format("%s:%s", tostring(npc[2]), tostring(npc[6] or npc.inside or ""))
            local old = best[key]
            if not old or o.tier > old.tier
                or (o.tier == old.tier and (o.score < old.score or (o.score == old.score and id < old.id))) then
                best[key] = o
            end
        end
    end
    local list = {}
    for _, o in pairs(best) do list[#list + 1] = o end
    table.sort(list, function(a, b)
        if a.home ~= b.home then return a.home == true end
        if a.score ~= b.score then return a.score < b.score end
        return a.id < b.id
    end)
    return list, total
end
ns.RankNpcs = RankNpcs

-- O nivel de treinador da receita: 1 a 4 ou o nome de um grupo a parte
-- ("shadow", "discolored").
local function RecipeTier(c, spellID)
    if not c.tierOf then
        c.tierOf = {}
        for tier, ids in pairs(c.tiers or {}) do
            for _, id in ipairs(ids) do c.tierOf[id] = tier end
        end
    end
    return c.tierOf[spellID] or 1
end

local function Teaches(c, npcID, spellID)
    local has, need = c.trainers[npcID], RecipeTier(c, spellID)
    local skips = c.skips[npcID]
    if skips and skips[spellID] then return false end
    if type(has) == "string" or type(need) == "string" then return has == need end
    return has >= need and need >= (c.trainerFrom and c.trainerFrom[npcID] or 1)
end

-- Quanto o treinador ensina, para escolher entre os do mesmo lugar.
local function TrainerTier(c)
    return function(npcID)
        local tier = c.trainers[npcID]
        if type(tier) ~= "number" then return 0 end
        return c.skips[npcID] and tier - 0.5 or tier
    end
end

local function RecipeVendors(c, spellID)
    if not c.vendorsOf then
        c.vendorsOf = {} -- [feitico] = { npc, ... }
        for line in tostring(c.vendors or ""):gmatch("[^\r\n]+") do
            local npcs, spells = line:match("^(.-):(.*)$")
            local ids = {}
            for id in tostring(npcs):gmatch("%d+") do ids[#ids + 1] = tonumber(id) end
            for spell in tostring(spells):gmatch("%d+") do c.vendorsOf[tonumber(spell)] = ids end
        end
    end
    return c.vendorsOf[spellID]
end

-- So uma faccao aprende a receita? Devolve a faccao.
function ns.RecipeFaction(spellID)
    local c = ns.CraftOf(spellID)
    return c and c.factions and c.factions[spellID] or nil
end

-- As missoes que ensinam a receita: { { npcs = ids, quest = nome, faction }, ... }
-- (a Alfaiataria tem uma por receita, com um npc so).
local function RecipeQuests(c, spellID)
    local q = c.quests and c.quests[spellID]
    if not q then return {} end
    if q.npc then return { { npcs = { q.npc }, quest = q.quest, faction = q.faction } } end
    return q
end

-- Onde o personagem (who, padrao: o que esta jogando) aprende a receita:
-- { { kind = "trainer", "quest" ou "vendor", list = opcoes, total, quest }, ... }
-- (RankNpcs; list[1] e a recomendada). Vazio: nenhum NPC conhecido.
function ns.WhereToLearn(spellID, who)
    who = who or ns.Who()
    local groups = {}
    local c = ns.CraftOf(spellID)
    if not c then return groups end
    local only = ns.RecipeFaction(spellID)
    if only and who.faction and only ~= who.faction then return groups end
    local function add(kind, ids, tierOf, quest)
        local list, total = RankNpcs(ids, who, tierOf, c.npcs)
        if #list > 0 then
            groups[#groups + 1] = { kind = kind, list = list, total = total, quest = quest, this = c.this }
        end
    end
    local source = ns.RecipeSource(spellID)
    if source and source.codes[6] then
        local ids = {}
        for id in pairs(c.trainers) do
            if Teaches(c, id, spellID) then ids[#ids + 1] = id end
        end
        add("trainer", ids, TrainerTier(c))
    end
    for _, q in ipairs(RecipeQuests(c, spellID)) do
        if not q.faction or not who.faction or q.faction == who.faction then add("quest", q.npcs, nil, q.quest) end
    end
    local vendors = RecipeVendors(c, spellID)
    if vendors then add("vendor", vendors) end
    return groups
end

-- O vendedor da outra faccao que tem a receita; nil se nao ha.
function ns.OtherFactionVendor(spellID, who)
    local c = ns.CraftOf(spellID)
    for _, id in ipairs(c and RecipeVendors(c, spellID) or {}) do
        local npc = c.npcs[id]
        if npc and npc[5] and who.faction and npc[5] ~= who.faction then return npc end
    end
    return nil
end

-- A outra faccao, quando so ela tem a missao que da a receita; nil se nao e o caso.
function ns.OtherFactionQuest(spellID, who)
    local c = ns.CraftOf(spellID)
    for _, q in ipairs(c and RecipeQuests(c, spellID) or {}) do
        if q.faction and who.faction and q.faction ~= who.faction then return q.faction end
    end
    return nil
end

-- Onde treinar o nivel da profissao: 1 Aprendiz, 2 Artifice, 3 Especialista,
-- 4 Artesao.
function ns.WhereToTrain(c, tier, who)
    local ids = {}
    for id, has in pairs(c.trainers) do
        if type(has) == "number" and has >= tier and tier >= (c.trainerFrom and c.trainerFrom[id] or 1) then
            ids[#ids + 1] = id
        end
    end
    local list, total = RankNpcs(ids, who or ns.Who(), TrainerTier(c), c.npcs)
    return { kind = "trainer", list = list, total = total }
end
