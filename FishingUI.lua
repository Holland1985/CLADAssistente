-- CLAD Assistente: a aba Pesca.
--
-- Quatro listas a esquerda e a ficha do escolhido a direita:
--   Rota         como a Pesca funciona, os treinos e os passos de 1 a 300 (e
--                depois): isca, lugares na ordem do que serve ao personagem,
--                peixes esperados e dicas;
--   Zonas        a pericia que cada zona pede, na cor do personagem, com os
--                pontos e os peixes;
--   Peixes       os peixes pelo preco no seu reino, onde e quando mordem e
--                para que servem;
--   Vara e isca  varas, iscas, comidas, acampamento e o concurso.
-- Clique num NPC ou lugar: rota no TomTom. As contas ficam em Fishing.lua e os
-- dados em Data/Fishing.lua; as pecas da janela vem de UI.lua (ns.UI).

local _, ns = ...

local UI = ns.UI
if not (UI and ns.FISH_ROUTE and ns.FishState) then return end

local L, Header, Sub, Para = UI.L, UI.Header, UI.Sub, UI.Para

local ICON = "Interface\\Icons\\Trade_Fishing"
local FISHING = ns.FISHING or 356
local GOLD = { 1, 0.82, 0 }
local WHITE, GRAY = { 1, 1, 1 }, { 0.75, 0.75, 0.75 }

local MODES = {
    { key = "route", label = "Rota", width = 64,
        tip = "Como treinar e onde pescar em cada faixa de perícia, de 1 a 300 e depois, com a isca certa e o lugar mais prático para o seu personagem." },
    { key = "zones", label = "Zonas", width = 64,
        tip = "A perícia que cada zona pede.\nVerde: nada escapa com a sua perícia.\nAmarelo: nada escapa com uma isca.\nLaranja: com a melhor isca ainda escapa peixe.\nVermelho: você ainda não pesca ali." },
    { key = "fish", label = "Peixes", width = 64,
        tip = "Os peixes pelo preço na Casa de Leilões do seu reino, onde e quando mordem e para que servem.\nO número é a perícia em que nada escapa na zona mais fácil do peixe. Nome em cinza: não morde agora (hora ou época do ano)." },
    { key = "gear", label = "Vara e isca", width = 112,
        tip = "Varas, iscas, comidas e outros bônus de Pesca, onde conseguir cada um, e o concurso de domingo." },
}

----------------------------------------------------------------------
-- Pecas
----------------------------------------------------------------------

-- Abre outra ficha da aba.
local function Go(mode, sel)
    return function()
        ns.db.options.fishMode, ns.db.options.fishSel = mode, sel
        ns.Refresh()
    end
end

-- Verde: nada escapa sem isca. Amarelo: nada escapa com isca. Laranja: escapa
-- mesmo com a melhor. Vermelho: abaixo do minimo.
local COLORS = {
    free = { "ff40c040", { 0.25, 0.75, 0.25 } }, lure = { "ffffd200", GOLD },
    some = { "ffff9040", { 1, 0.56, 0.25 } }, no = { "ffff6060", { 1, 0.38, 0.38 } },
}

-- Como o personagem pesca onde nada escapa com 'free': a cor, a isca (nil: sem
-- isca) e quantos de cada 100 peixes nao escapam com ela.
local function Fit(free, s)
    local lure, chance = ns.FishBestLure(free, s.base, s.rank)
    local kind = chance >= 100 and (lure and "lure" or "free") or chance > 0 and "some" or "no"
    return COLORS[kind], lure, chance
end

local function Colored(color, text) return "|c" .. color[1] .. text .. "|r" end

local function LureName(lure) return format("%s (+%d)", ns.ItemName(lure.id), lure.bonus) end

-- A frase da ficha: como o personagem pesca ali. where: "aqui" ou "la".
local function AddFit(lines, free, s, indent, where)
    where = where or "aqui"
    local color, lure, chance = Fit(free, s)
    local alone = ns.FishChance(free, s.base)
    local you = s.rank and format("Com a sua Pesca (%d%s)", s.base, s.base > s.rank and ", contando a vara" or "")
        or "Para quem começa (Pesca 1)"
    local text
    if chance <= 0 then
        local top = 0
        for _, l in ipairs(ns.FISH_LURES) do
            if (s.rank or 1) >= l.skill then top = math.max(top, l.bonus) end
        end
        text = format("%s ainda não dá para pescar %s: mesmo com isca faltam %d.", you, where, ns.FishMin(free) - s.base - top)
    elseif not lure then
        text = chance >= 100 and you .. ", nada escapa: não precisa de isca."
            or format("%s, %d de cada 100 peixes não escapam.", you, chance)
    else
        local with = chance >= 100 and "nada escapa" or format("%d de cada 100 não escapam", chance)
        if alone <= 0 then
            text = format("%s só dá para pescar %s com isca. Com %s, %s.", you, where, LureName(lure), with)
        else
            text = format("%s, %d de cada 100 peixes não escapam sem isca. Com %s, %s.", you, alone, LureName(lure), with)
        end
    end
    Para(lines, text, { color = color[2], indent = indent })
end

-- { nome, mapa, x, y, lugar } -> linha clicavel.
local function AddWay(lines, w, color)
    local npc = { w[1], w[2], w[3], w[4], false, w[5] }
    L(lines, UI.NpcLine({ npc = npc }, color))
    UI.AddRouteState(lines, ns.NpcWay(npc), 2)
end

-- Quem vende o item: o do lugar (se houver um perto) ou o mais indicado.
local function AddSeller(lines, itemID, who, place)
    local near = place and ns.FishSellerAt(itemID, place, who)
    local o = near and { npc = near } or (ns.FishSellers(itemID, who) or { list = {} }).list[1]
    if not o then return end
    local line = UI.NpcLine(o, WHITE)
    line.text = "Vende: " .. line.text
    if near and not ns.IsRouteTo(line.way) then line.right = "perto do lugar" end
    L(lines, line)
    UI.AddRouteState(lines, line.way, 2)
end

local function AddPlaces(lines, list, who)
    UI.AddNpcs(lines, { kind = "place", list = list, total = #list }, who)
end

-- O preco do peixe para uma linha: o do reino ou, em cinza, o de um guia.
local function FishPrice(itemID)
    local v = ns.PriceValue(itemID)
    if v then return ns.Money(v) end
    local ref = ns.FISH[itemID] and ns.FISH[itemID].ref
    return ref and "|cff888888~" .. ns.Money(ref) .. "|r" or ""
end

local function FishName(itemID)
    local text = ns.ItemName(itemID)
    if ns.FishBiting(itemID) == false then text = text .. " |cff888888(agora não morde)|r" end
    return text
end

-- Os peixes de uma zona, do mais caro ao mais barato.
local function AddZoneFish(lines, mapID, max)
    local list = ns.FishInZone(mapID)
    if #list == 0 then return end
    Header(lines, "Peixes de " .. ns.FishZoneName(mapID))
    local guide = false
    for i = 1, math.min(max, #list) do
        local id = list[i].id
        if not list[i].value and ns.FISH[id].ref then guide = true end
        L(lines, { text = FishName(id), icon = ns.ItemIcon(id), item = id, indent = 1, right = FishPrice(id),
            go = Go("fish", "fish:" .. id) })
    end
    if #list > max then Sub(lines, format("e mais %d: veja a lista Zonas.", #list - max), 1) end
    if guide then Sub(lines, "~: preço de um guia, em outros reinos. Atualize os preços na Casa de Leilões.", 1) end
end

----------------------------------------------------------------------
-- Estado do personagem
----------------------------------------------------------------------

local function StepName(step)
    return step.to and format("%d a %d", step.from, step.to) or step.from .. "+"
end

-- Linha embaixo dos botoes.
local function StatusShort(s)
    if not s.rank then return "|cff999999Sem Pesca: a rota vale para quem começa.|r" end
    local text = format("Pesca |cffffffff%d/%d|r", s.rank, s.max)
    if s.mod > 0 then text = text .. format(" |cff40c040(+%d)|r", s.mod) end
    local _, t = ns.FishTrainingDue(s)
    if t then
        text = text .. "  |cffffd200treine " .. t.name:match("^(%S+)") .. "|r"
    elseif s.rank >= s.max and s.max < 300 then
        text = text .. "  |cffffd200no máximo|r"
    end
    return text
end

-- Estado no topo da ficha. sel: a ficha aberta.
local function AddState(lines, s, sel)
    local who = ns.FishWho()
    if s.rank then
        local _, step = ns.FishRouteStep(s.rank)
        local text = format("Você: Pesca %d/%d", s.rank, s.max)
        if s.mod > 0 then text = text .. format(" (+%d)", s.mod) end
        text = text .. format("  ·  passo atual: %s, %s", StepName(step), step.title)
        L(lines, { text = text, color = UI.ACCENT })
    else
        Sub(lines, "Você ainda não tem Pesca. A rota começa na perícia 1.")
    end
    local i, t, stuck = ns.FishTrainingDue(s)
    if i and sel ~= "train:" .. i then
        local o = ns.WhereToFishTrain(i, who).list[1]
        if o then
            local start = not s.rank and "Primeiro aprenda" or stuck and format("A Pesca parou em %d: falta", s.max) or "Já dá para treinar"
            Para(lines, format("%s %s (%s) com %s, %s. Clique para criar a rota.", start, t.name,
                t.cost > 0 and ns.Money(t.cost) or "missão", o.npc[1], ns.NpcPlace(o.npc)),
                { color = GOLD, way = ns.NpcWay(o.npc), tipTitle = o.npc[1], tip = UI.RouteTip() })
        end
    elseif not i and s.rank and s.rank >= s.max then
        local _, nextT = ns.FishNextTraining(s.max)
        if nextT then
            Para(lines, format("A Pesca parou em %d: o próximo treino, %s, pede nível %d.", s.max, nextT.name, nextT.level or 1),
                { color = GOLD })
        end
    end
    if not s.pole and not s.owned then
        local o = ns.FishSellers(6256, who).list[1]
        if o then
            Para(lines, format("Não achei vara de pescar com você. A Fishing Pole custa %s: %s, %s. Clique para criar a rota.",
                ns.Money(ns.VendorPrice(6256) or 23), o.npc[1], ns.NpcPlace(o.npc)),
                { color = GOLD, way = ns.NpcWay(o.npc), tipTitle = o.npc[1], tip = UI.RouteTip() })
        end
    elseif s.pole and s.owned and s.owned.bonus > ns.FishPoleBonus(s.pole) then
        L(lines, { text = format("Você tem uma vara melhor: %s (+%d).", ns.ItemName(s.owned.id), s.owned.bonus), color = GOLD,
            item = s.owned.id })
    end
end

----------------------------------------------------------------------
-- Rota
----------------------------------------------------------------------

-- A pericia usada nas contas de um passo e o bonus da vara: a do personagem,
-- se ele esta no passo; senao, a do comeco dele.
local function StepSkill(step, s)
    local bonus = s.rank and s.base - s.rank or 0
    local rank = s.rank or 1
    if rank < step.from or (step.to and rank >= step.to) then rank = step.from end
    return rank, bonus
end

local function StepPlan(step, s)
    local rank, bonus = StepSkill(step, s)
    return ns.FishLurePlan(step.free, rank, step.to or rank + 1, bonus), rank, bonus
end

local function RouteData(s)
    local data = { { key = "how", icon = ICON, lead = "", name = "Como a Pesca funciona", right = "" } }
    local current = ns.FishRouteStep(s.rank or 1)
    local due = ns.FishTrainingDue(s)
    local ti = 1
    local function addTrainings(limit)
        while ns.FISH_TRAINING[ti] and ns.FISH_TRAINING[ti].skill <= limit do
            local t = ns.FISH_TRAINING[ti]
            local done = s.max >= t.cap
            local hex = done and "ff888888" or ti == due and "ffffd200" or "ffffffff"
            data[#data + 1] = {
                key = "train:" .. ti, icon = t.item and ns.ItemIcon(t.item) or ICON, lead = "|c" .. hex .. t.skill .. "|r",
                name = "|c" .. hex .. "Treinar " .. t.name .. "|r",
                right = done and UI.CHECK or t.cost > 0 and ns.Money(t.cost) or "missão",
            }
            ti = ti + 1
        end
    end
    for i, step in ipairs(ns.FISH_ROUTE) do
        addTrainings(step.from)
        local done = step.to and s.rank and s.rank >= step.to
        local hex = done and "ff888888" or i == current and "ff40c040" or "ffffffff"
        local lure = StepPlan(step, s)[1].lure
        data[#data + 1] = {
            key = "step:" .. i, icon = lure and ns.ItemIcon(lure.id) or ICON,
            lead = "|c" .. hex .. (step.to and step.from .. "-" .. step.to or step.from .. "+") .. "|r",
            name = done and "|cff888888" .. step.title .. "|r" or step.title,
            right = "|c" .. (done and "ff888888" or "ffffffff") .. (lure and "isca +" .. lure.bonus or "sem isca") .. "|r",
        }
    end
    addTrainings(math.huge)
    -- (o treino pendente vem antes quando a pericia parou no maximo)
    local _, _, stuck = ns.FishTrainingDue(s)
    return data, due and stuck and "train:" .. due or "step:" .. current
end

local function BuildHow(lines, s, who)
    Header(lines, "Como a Pesca funciona", { big = true, header = false, icon = ICON })
    for i, text in ipairs(ns.FISH_HOW) do Para(lines, i .. ". " .. text, { indent = 1 }) end
    Header(lines, "O que a perícia da zona quer dizer")
    for _, text in ipairs(ns.FISH_HOW_SKILL) do Para(lines, text, { indent = 1 }) end
    Header(lines, "Seu próximo passo")
    local i, t, stuck = ns.FishTrainingDue(s)
    if i then
        L(lines, { text = "Treinar " .. t.name, icon = ICON, indent = 1, color = GOLD, go = Go("route", "train:" .. i),
            tipTitle = "Treinar " .. t.name, tip = "Clique para ver com quem e onde." })
    end
    if not (i and stuck) then
        local n, step = ns.FishRouteStep(s.rank or 1)
        L(lines, { text = format("Pescar de %s: %s", StepName(step), step.title), icon = ICON, indent = 1, color = WHITE,
            go = Go("route", "step:" .. n), tipTitle = step.title, tip = "Clique para ver onde e com que isca." })
    end
end

-- Os 4 peixes do Nat Pagle.
local function AddQuestFish(lines, s, who)
    Header(lines, "Os 4 peixes, na ordem que poupa viagem")
    for i, f in ipairs(ns.FISH_QUEST_FISH) do
        for _, spot in ipairs(f.spots) do
            if not spot[1] or not who.faction or spot[1] == who.faction then
                local npc = { ns.ItemName(f.id), spot[2], spot[3], spot[4], spot[1], spot[5] }
                local line = UI.NpcLine({ npc = npc }, WHITE)
                line.text = i .. ". " .. line.text
                if (UI.ItemCount(f.id) or 0) > 0 then line.right = UI.CHECK .. " |cff40c040você já tem|r" end
                L(lines, line)
                UI.AddRouteState(lines, line.way, 2)
            end
        end
        local base = math.max(s.base, 225)
        local lure = ns.FishBestLure(f.free, base, math.max(s.rank or 1, 225))
        Sub(lines, lure and format("Com %s, nada escapa.", LureName(lure)) or "Nada escapa, sem isca.", 2)
    end
end

local TRAIN_TITLES = { trainer = "Onde treinar", book = "Quem vende o livro", quest = "Quem dá a missão" }

local function BuildTraining(lines, i, s, who)
    local t = ns.FISH_TRAINING[i]
    local done = s.max >= t.cap
    Header(lines, "Treinar " .. t.name, { big = true, header = false, icon = t.item and ns.ItemIcon(t.item) or ICON })
    L(lines, { text = t.skill > 1 and format("A partir da Pesca %d e do nível %d", t.skill, t.level or 1) or "Para começar: não pede perícia nem nível",
        right = t.cost > 0 and ns.Money(t.cost) or "missão" })
    Sub(lines, format("A perícia máxima passa para %d.", t.cap))
    if done then
        L(lines, { text = "|cff888888Você já treinou.|r" })
    else
        local lacks = {}
        if (s.rank or 1) < t.skill then lacks[1] = format("%d de Pesca", t.skill - (s.rank or 1)) end
        if s.level < (t.level or 1) then lacks[#lacks + 1] = format("chegar ao nível %d", t.level) end
        local ready = #lacks == 0 and ns.FishTrainingDue(s) == i
        L(lines, { text = ready and "|cff40c040Você já pode treinar.|r"
            or #lacks > 0 and "|cffffd200Falta: " .. table.concat(lacks, " e ") .. ".|r"
            or "|cffffd200Faça antes o treino anterior.|r" })
    end
    if t.item then
        L(lines, { text = ns.ItemText(t.item), item = t.item, indent = 1,
            right = format("%s no vendedor", ns.Money(ns.VendorPrice(t.item) or t.cost)) })
        local ah = ns.PriceValue(t.item)
        if ah then L(lines, { text = "Na Casa de Leilões do seu reino", right = ns.Money(ah), indent = 1 }) end
    end
    local group = ns.WhereToFishTrain(i, who)
    if t.quest then group.quest = t.questName end
    UI.WhereHeader(lines, TRAIN_TITLES[t.kind], who, { group })
    UI.AddNpcs(lines, group, who, "este nível", done)
    if t.quest and not done then AddQuestFish(lines, s, who) end
    Header(lines, "Dicas")
    for _, text in ipairs(t.tips) do Para(lines, text, { indent = 1 }) end
end

local function AddLures(lines, step, s, who, place)
    local plan = StepPlan(step, s)
    Header(lines, "Isca, para nada escapar (Pesca " .. step.free .. ")")
    local first
    for _, p in ipairs(plan) do
        local when = step.to and format("Pesca %d a %d: ", p.from, p.to) or format("Pesca %d: ", p.from)
        if p.lure then
            first = first or p.lure
            local text = when .. LureName(p.lure)
            if p.chance <= 0 then
                text = text .. ", ainda não basta"
            elseif p.chance < 100 then
                text = text .. format(", %d de cada 100", p.chance)
            end
            L(lines, { text = text, icon = ns.ItemIcon(p.lure.id), item = p.lure.id, indent = 1,
                right = format("%s, %d min", ns.Money(p.lure.price), p.lure.minutes), go = Go("gear", "gear:" .. p.lure.id) })
        else
            L(lines, { text = when .. (p.chance >= 100 and "sem isca" or "nem com isca ainda"), icon = ICON, indent = 1 })
        end
    end
    if first then AddSeller(lines, first.id, who, place) end
end

local function BuildStep(lines, i, s, who)
    local step = ns.FISH_ROUTE[i]
    Header(lines, format("Pesca %s: %s", StepName(step), step.title), { big = true, header = false, icon = ICON })
    if step.to then
        if s.rank and s.rank >= step.to then
            Sub(lines, "Você já passou deste passo.")
        else
            local rank = StepSkill(step, s)
            L(lines, { text = format("Peixes esperados de %d a %d", rank, step.to), right = format("cerca de %d", ns.FishCatches(rank, step.to)),
                tipTitle = "Peixes esperados",
                tip = "Média do Classic: 1 peixe por ponto até 75, 2 até 145, 3 até 190, 4 até 225, 5 até 265 e 6 até 300. É uma estimativa: a sorte muda bastante." })
            local rate, points = ns.FishRate()
            if rate and i == ns.FishRouteStep(s.rank) then
                L(lines, { text = format("Seu ritmo nos últimos %d pontos", points), indent = 1,
                    right = (format("%.1f peixes por ponto", rate):gsub("%.", ",")) })
            end
        end
    end

    local places = ns.FishPlaces(step.places, who)
    AddLures(lines, step, s, who, places[1] and places[1].npc)
    UI.WhereHeader(lines, "Onde pescar", who, { { list = places } })
    AddPlaces(lines, places, who)
    if step.other then
        Header(lines, step.other.title)
        Para(lines, step.other.text, { sub = true, indent = 1 })
        for n, o in ipairs(ns.FishPlaces(step.other.places, who)) do
            if n > 3 then break end
            L(lines, UI.NpcLine(o, n == 1 and WHITE or GRAY))
            UI.AddRouteState(lines, ns.NpcWay(o.npc), 2)
        end
    end
    Header(lines, "Dicas")
    for _, text in ipairs(step.tips) do Para(lines, text, { indent = 1 }) end
    if places[1] then AddZoneFish(lines, places[1].npc[2], 6) end
end

----------------------------------------------------------------------
-- Zonas
----------------------------------------------------------------------

local function ZoneData(s)
    local groups, order = {}, {}
    for mapID, z in pairs(ns.FISH_ZONES) do
        if not groups[z[2]] then
            groups[z[2]] = {}
            order[#order + 1] = z[2]
        end
        table.insert(groups[z[2]], { mapID = mapID, name = ns.FishZoneName(mapID) })
    end
    table.sort(order)
    local data = {}
    for _, free in ipairs(order) do
        data[#data + 1] = { header = format("Nada escapa com %d (mínimo %d)", free, ns.FISH_ZONES[groups[free][1].mapID][1]) }
        table.sort(groups[free], function(a, b) return a.name < b.name end)
        local color, lure, chance = Fit(free, s)
        local alone = ns.FishChance(free, s.base)
        for _, z in ipairs(groups[free]) do
            data[#data + 1] = {
                key = "zone:" .. z.mapID, lead = Colored(color, alone > 0 and alone .. "%" or "-"), name = z.name,
                right = chance <= 0 and Colored(color, "ainda não") or lure and Colored(color, "isca +" .. lure.bonus)
                    or Colored(color, "sem isca"),
                tipTitle = z.name, tip = format("%s\nCom isca: %d de cada 100.", alone > 0 and format("Sem isca, %d de cada 100 peixes não escapam.", alone)
                    or "Sem isca você não pesca aqui.", chance),
            }
        end
    end
    local here = ns.CurrentMapID()
    local _, step = ns.FishRouteStep(s.rank or 1)
    local place = ns.FishPlaces(step.places, ns.FishWho())[1]
    return data, "zone:" .. (ns.FISH_ZONES[here or 0] and here or place and place.npc[2] or 1434)
end

local function BuildZone(lines, mapID, s, who)
    local z = ns.FISH_ZONES[mapID]
    local title, extra = UI.ZoneTitle(mapID)
    Header(lines, ns.FishZoneName(mapID), { big = true, header = false, icon = ICON,
        right = extra ~= "" and "|cff888888" .. extra .. "|r" or nil })
    L(lines, { text = "Mínimo para pescar", right = tostring(z[1]), indent = 1 })
    L(lines, { text = "Nada escapa a partir de", right = tostring(z[2]), indent = 1 })
    AddFit(lines, z[2], s, 1)
    local part = ns.FISH_PARTS[mapID]
    if part then
        Para(lines, format("%s pede mais: mínimo %d, nada escapa com %d.", part[1], part[2], part[3]), { color = GOLD, indent = 1 })
        AddFit(lines, part[3], s, 1, "lá")
    end
    local spots = ns.FishZoneSpots(mapID, who)
    if #spots > 0 then
        UI.WhereHeader(lines, "Onde pescar", who, { { list = spots } })
        for i, o in ipairs(spots) do
            local spot = o.npc.spot
            local line = UI.NpcLine(o, i == 1 and WHITE or GRAY)
            if not ns.IsRouteTo(line.way) and spot.n > 0 then line.right = format("%d capturas perto", spot.n) end
            if spot.free and spot.free ~= z[2] then line.text = line.text .. format(" |cffffd200(pede %d)|r", spot.free) end
            L(lines, line)
            UI.AddRouteState(lines, line.way, 2)
        end
        Para(lines, "Capturas anotadas por jogadores do Forever (GatherLite): bons lugares, não garantias.", { sub = true, indent = 1 })
    else
        Header(lines, "Onde pescar")
        Sub(lines, "Ainda sem pontos anotados: qualquer água funda da zona serve.", 1)
    end
    local _, lure = Fit(z[2], s)
    if lure then
        Header(lines, "Isca")
        L(lines, { text = LureName(lure), icon = ns.ItemIcon(lure.id), item = lure.id, indent = 1, right = ns.Money(lure.price),
            go = Go("gear", "gear:" .. lure.id) })
        AddSeller(lines, lure.id, who, spots[1] and spots[1].npc)
    end
    AddZoneFish(lines, mapID, 30)
    L(lines, { text = " " })
    L(lines, { text = "Abrir o mapa da zona", color = UI.ACCENT, map = mapID, tipTitle = title,
        tip = "Clique para abrir o mapa." })
end

----------------------------------------------------------------------
-- Peixes
----------------------------------------------------------------------

local function FishData(s)
    local data = {}
    local priced, rest = ns.FishByPrice()
    local function add(list)
        for _, e in ipairs(list) do
            local free = ns.FishFree(e.id)
            local name = ns.ItemName(e.id)
            data[#data + 1] = {
                key = "fish:" .. e.id, icon = ns.ItemIcon(e.id), lead = free and Colored(Fit(free, s), tostring(free)) or "",
                name = ns.FishBiting(e.id) == false and "|cff888888" .. name .. "|r" or name, right = FishPrice(e.id), item = e.id,
            }
        end
    end
    if #priced > 0 then
        data[1] = { header = "Preço no seu reino" }
        add(priced)
    end
    if #rest > 0 then
        data[#data + 1] = { header = #priced > 0 and "Sem preço no seu reino (~: um guia)" or "Preços de um guia (~): atualize os seus" }
        add(rest)
    end
    data[#data + 1] = { header = "Também vem no anzol" }
    for i, e in ipairs(ns.FISH_EXTRAS) do
        data[#data + 1] = { key = "extra:" .. i, icon = ns.ItemIcon(e.id), lead = "", name = ns.ItemName(e.id),
            right = UI.PriceShort(e.id), item = e.id }
    end
    return data
end

-- Preco do leilao, o de um guia (se faltar) e o que o vendedor paga.
local function AddWorth(lines, itemID, ref)
    UI.AddPrice(lines, itemID)
    if ref and not ns.PriceValue(itemID) then
        L(lines, { text = "Preço de um guia, em outros reinos", right = "|cff888888~" .. ns.Money(ref) .. "|r", indent = 1 })
    end
    local sell, bop = ns.ItemSaleInfo(itemID)
    if bop then Sub(lines, "Vincula ao pegar: não vai para a Casa de Leilões.", 1) end
    if sell and sell > 0 then L(lines, { text = "O vendedor paga", right = ns.Money(sell), indent = 1 }) end
end

local function AddLearned(lines, itemID)
    local zones, total = ns.LearnedFish(itemID)
    if total == 0 then return end
    Header(lines, format("Você já pescou %d", total))
    for i = 1, math.min(6, #zones) do
        local known = zones[i][1] ~= 0
        L(lines, { text = known and ns.FishZoneName(zones[i][1]) or "mapa desconhecido", right = tostring(zones[i][2]),
            map = known and zones[i][1] or nil, indent = 1 })
    end
end

-- A receita de um prato: Cozinha que pede, preco e quem vende.
local function AddRecipe(lines, recipe, who)
    local r = ns.FISH_RECIPES[recipe]
    if not r then return end
    local need = r[1] and "Cozinha " .. r[1] or nil
    L(lines, { text = ns.ItemName(recipe), icon = ns.ItemIcon(recipe), item = recipe, indent = 2,
        right = (need or "") .. (r[2] and (need and ", " or "") .. ns.Money(r[2]) or "") })
    if r.text then Para(lines, r.text, { sub = true, indent = 2 }) end
    for _, w in ipairs(r.ways or {}) do AddWay(lines, w, GRAY) end
    local group = ns.FishSellers(recipe, who)
    local o = group and group.list[1]
    if o then
        local line = UI.NpcLine(o, GRAY)
        line.indent = 2
        L(lines, line)
        UI.AddRouteState(lines, line.way, 3)
    elseif group then
        Sub(lines, "Só a outra facção tem vendedor desta receita: procure no leilão.", 2)
    end
end

local function BuildFish(lines, id, s, who)
    local f = ns.FISH[id]
    Header(lines, ns.ItemName(id), { big = true, header = false, icon = ns.ItemIcon(id), item = id })
    if f.when then Para(lines, f.when) end
    local biting = ns.FishBiting(id)
    if biting ~= nil then
        local now = ns.FishClock()
        local when = f.season and "nesta época do ano" or format("agora (%02d:%02d no reino)", now.hour or 0, now.minute or 0)
        L(lines, { text = biting and "|cff40c040Morde " .. when .. ".|r" or "|cffff6060Não morde " .. when .. ".|r" })
    end
    local free = ns.FishFree(id)
    if free then
        L(lines, { text = "Nada escapa, na zona mais fácil dele, com Pesca", right = tostring(free) })
        AddFit(lines, free, s, nil, "lá")
    end
    if f.tip then Para(lines, f.tip, { sub = true }) end

    local spots, zones = ns.FishSpots(id, who, s)
    if #spots > 0 then
        UI.WhereHeader(lines, "Onde pescar (e a perícia em que nada escapa)", who, { { list = spots } })
        for i = 1, math.min(6, #spots) do
            local o = spots[i]
            local spot = o.npc.spot
            local line = UI.NpcLine(o, i == 1 and WHITE or GRAY)
            if spot.free then line.text = line.text .. "  " .. Colored(Fit(spot.free, s), tostring(spot.free)) end
            if spot.n > 0 then line.tip = format("%d capturas deste peixe anotadas perto daqui.\n", spot.n) .. line.tip end
            L(lines, line)
            UI.AddRouteState(lines, line.way, 2)
        end
        if #spots > 6 then Sub(lines, #spots == 7 and "e em mais 1 lugar." or format("e em mais %d lugares.", #spots - 6), 1) end
    end
    if #zones > 0 then
        if #spots == 0 then Header(lines, "Onde pescar") end
        local names = {}
        for i, m in ipairs(zones) do names[i] = ns.FishZoneName(m) end
        Para(lines, (#spots > 0 and "Também em " or "Em ") .. table.concat(names, ", ") .. ", sem ponto anotado.", { sub = true, indent = 1 })
    end

    if f.makes then
        Header(lines, "Serve para")
        for _, m in ipairs(f.makes) do
            L(lines, { text = ns.ItemText(m[1]), item = m[1], indent = 1, right = UI.PriceShort(m[1]) })
            Sub(lines, m[2]:gsub("^%l", string.upper) .. ".", 2)
            if m[3] then AddRecipe(lines, m[3], who) end
        end
    end
    AddWorth(lines, id, f.ref)
    AddLearned(lines, id)
end

local function BuildExtra(lines, i, s, who)
    local e = ns.FISH_EXTRAS[i]
    Header(lines, ns.ItemName(e.id), { big = true, header = false, icon = ns.ItemIcon(e.id), item = e.id })
    Para(lines, e.text)
    if e.ways then
        Header(lines, "Onde pescar")
        for _, w in ipairs(e.ways) do AddWay(lines, w, WHITE) end
        if e.free then AddFit(lines, e.free, s, 1, "lá") end
    end
    AddWorth(lines, e.id)
    AddLearned(lines, e.id)
end

----------------------------------------------------------------------
-- Vara e isca
----------------------------------------------------------------------

local function GearKey(g) return "gear:" .. tostring(g.key or g.id) end

local function GearFor(g, who) return not (g.faction and who.faction and g.faction ~= who.faction) end

-- Da para usar? true ou o que falta ("nível 35", "Pesca 100").
local function GearNeeds(g, s)
    local lacks = {}
    if g.level and s.level < g.level then lacks[1] = "nível " .. g.level end
    if g.skill and (s.rank or 1) < g.skill then lacks[#lacks + 1] = "Pesca " .. g.skill end
    return #lacks == 0 or table.concat(lacks, " e ")
end

local CONTEST_NOW = { now = "agora!", turnin = "só entrega", today = "hoje" }

local function ContestShort()
    local c = ns.FishContest()
    if type(c) == "number" then return c == 1 and "amanhã" or format("em %d dias", c) end
    return CONTEST_NOW[c or ""] or "domingo"
end

local function GearData(s)
    local who = ns.FishWho()
    local data, header = {}, nil
    for _, g in ipairs(ns.FISH_GEAR) do
        if g.header then
            header = g.header
        elseif GearFor(g, who) then
            if header then
                data[#data + 1] = { header = header }
                header = nil
            end
            local ok = GearNeeds(g, s) == true
            local right
            if g.id and g.id == s.pole then
                right = "|cff40c040na mão|r"
            elseif g.key == "contest" then
                right = ContestShort()
            elseif g.id and (UI.ItemCount(g.id) or 0) > 0 then
                right = "|cff40c040você tem|r"
            elseif g.seller then
                right = ns.Money(ns.VendorPrice(g.id) or 0)
            elseif g.contest then
                right = "concurso"
            elseif g.quest then
                right = "missão"
            else
                right = g.id and UI.PriceShort(g.id) or ""
            end
            data[#data + 1] = {
                key = GearKey(g), icon = g.id and ns.ItemIcon(g.id) or ICON,
                lead = g.bonus and Colored(ok and COLORS.free or COLORS.no, "+" .. g.bonus) or "",
                name = g.short or g.name or ns.ItemName(g.id), right = right, item = g.id,
            }
        end
    end
    return data
end

local function AddContest(lines, s)
    local c = ns.FISH_CONTEST
    local now = ns.FishContest()
    local text
    if now == "now" then
        text = format("|cff40c040Está valendo agora: até as %dh.|r", c.to)
    elseif now == "turnin" then
        text = format("|cffffd200A pesca acabou; a entrega vai até as %dh.|r", c.turnin)
    elseif now == "today" then
        text = format("|cffffd200É hoje, às %dh no horário do reino.|r", c.from)
    elseif now then
        text = format("O próximo é %s, às %dh no horário do reino.", now == 1 and "amanhã" or format("em %d dias", now), c.from)
    end
    if text then L(lines, { text = text }) end
    Header(lines, "Lugares do concurso")
    for _, w in ipairs(c.ways) do AddWay(lines, w, WHITE) end
    AddFit(lines, 225, s, 1, "lá")
end

local function BuildGear(lines, g, s, who)
    Header(lines, g.name or ns.ItemName(g.id), { big = true, header = false, icon = g.id and ns.ItemIcon(g.id) or ICON, item = g.id })
    if g.bonus then
        local needs = {}
        if g.skill then needs[1] = "Pesca " .. g.skill end
        if g.level then needs[#needs + 1] = "nível " .. g.level end
        local lacks = GearNeeds(g, s)
        L(lines, { text = g.bonus > 0 and format("+%d de Pesca", g.bonus) or "Sem bônus de Pesca",
            right = #needs == 0 and "" or lacks == true and "|cff40c040" .. table.concat(needs, " e ") .. "|r"
                or "|cffff6060falta " .. lacks .. "|r" })
    elseif g.skill then
        local ok = (s.rank or 1) >= g.skill
        L(lines, { text = "Pede Pesca " .. g.skill, right = ok and "|cff40c040você já tem|r" or "|cffff6060ainda não|r" })
    end
    if g.id and g.id == s.pole then
        L(lines, { text = "|cff40c040É a vara na sua mão.|r" })
    elseif s.lure and s.lure == g.bonus and g.minutes then
        L(lines, { text = format("|cff40c040Há uma isca de +%d na sua vara: faltam %d min.|r", s.lure, math.ceil((s.left or 0) / 60)) })
    end
    for _, text in ipairs(g.text) do Para(lines, text) end

    if g.contest and g.key ~= "contest" then
        L(lines, { text = "Ver o concurso de domingo (" .. ContestShort() .. ")", icon = ICON, indent = 1, color = GOLD,
            go = Go("gear", "gear:contest"), tipTitle = "Concurso de domingo", tip = "Clique para ver como funciona e onde." })
    elseif g.key == "contest" then
        AddContest(lines, s)
    end
    local q = g.quest and ns.FISH_QUESTS[g.quest]
    if q then
        Header(lines, "Missão: " .. q.name)
        local npc = ns.FISH_NPCS[q.npc]
        if npc then
            local line = UI.NpcLine({ npc = npc }, WHITE)
            L(lines, line)
            UI.AddRouteState(lines, line.way, 2)
        end
        local ok = s.level >= q.level and (s.rank or 1) >= (q.skill or 1)
        L(lines, { text = format("Pede nível %d%s", q.level, q.skill and " e Pesca " .. q.skill or ""), indent = 1,
            right = ok and "|cff40c040você já pode|r" or "|cffff6060ainda não|r" })
        Para(lines, q.text, { indent = 1 })
        for _, w in ipairs(q.ways) do AddWay(lines, w, GRAY) end
    end
    if g.ways then
        Header(lines, "Onde")
        for _, w in ipairs(g.ways) do AddWay(lines, w, WHITE) end
    end
    if g.seller then
        local group = ns.FishSellers(g.id, who)
        UI.WhereHeader(lines, format("Onde comprar (%s)", ns.Money(ns.VendorPrice(g.id) or 0)), who, { group })
        UI.AddNpcs(lines, group, who, "")
    end
    if g.fish then
        Header(lines, "O peixe")
        L(lines, { text = ns.ItemText(g.fish), item = g.fish, indent = 1, right = FishPrice(g.fish), go = Go("fish", "fish:" .. g.fish) })
    end
    if g.plan then
        Header(lines, "A planta")
        L(lines, { text = ns.ItemText(g.plan), item = g.plan, indent = 1, right = UI.PriceShort(g.plan) })
    end
    if g.id and not g.seller and ns.FISH_TRACK[g.id] then UI.AddPrice(lines, g.id) end
end

----------------------------------------------------------------------
-- A pagina
----------------------------------------------------------------------

local function BuildDetail(sel, s)
    local lines = {}
    local who = ns.FishWho()
    local kind, id = tostring(sel or ""):match("^(%a+):?(.*)$")
    local n = tonumber(id)
    AddState(lines, s, sel)
    if kind == "how" then
        BuildHow(lines, s, who)
    elseif kind == "train" and ns.FISH_TRAINING[n] then
        BuildTraining(lines, n, s, who)
    elseif kind == "step" and ns.FISH_ROUTE[n] then
        BuildStep(lines, n, s, who)
    elseif kind == "zone" and ns.FISH_ZONES[n] then
        BuildZone(lines, n, s, who)
    elseif kind == "fish" and ns.FISH[n] then
        BuildFish(lines, n, s, who)
    elseif kind == "extra" and ns.FISH_EXTRAS[n] then
        BuildExtra(lines, n, s, who)
    elseif kind == "gear" then
        for _, g in ipairs(ns.FISH_GEAR) do
            if not g.header and GearKey(g) == sel then BuildGear(lines, g, s, who) end
        end
    end
    return lines
end

function ns.CreateFishPage(f)
    local page = UI.Page(f)
    f.fish = page
    f.fishButtons = {}
    local x = UI.PAD
    for i, def in ipairs(MODES) do
        local b = UI.Button(page, def.label, def.width, 24)
        b:SetPoint("TOPLEFT", page, "TOPLEFT", x, UI.CONTENT_TOP)
        b.key = def.key
        b:SetScript("OnClick", function()
            ns.db.options.fishMode = def.key
            ns.Refresh()
        end)
        b:SetScript("OnEnter", function(self) UI.ShowTip(self, def.label, def.tip) end)
        b:SetScript("OnLeave", UI.HideTip)
        f.fishButtons[i] = b
        x = x + def.width + 5
    end
    f.fishStatus = UI.StatusBar(page)
    local top = UI.LIST_TOP
    UI.ListPanel(page, top)
    f.fishList = UI.CreateScrollList(page, UI.LIST_W, UI.FRAME_H + top - UI.FOOTER_H - 6, 22, UI.CreateListRow, UI.UpdateListRow)
    f.fishList:SetPoint("TOPLEFT", page, "TOPLEFT", UI.PAD, top)
    f.fishDetail = UI.DetailPanel(page, FISHING)
    return page
end

-- Rola a lista ate a linha escolhida, se ela esta fora da vista.
local function Reveal(list, index)
    if not index or (index > list.offset and index <= list.offset + list.visible) then return end
    list.offset = math.max(0, index - math.floor(list.visible / 2))
    list:Refresh()
end

local DATA = { route = RouteData, zones = ZoneData, fish = FishData, gear = GearData }

-- Todas as fichas que o personagem pode abrir: { { lista, ficha }, ... } (para o
-- autoteste).
function ns.FishPages()
    local pages, s = {}, ns.FishState()
    for _, def in ipairs(MODES) do
        for _, d in ipairs((DATA[def.key](s))) do
            if d.key then pages[#pages + 1] = { def.key, d.key } end
        end
    end
    return pages
end

function ns.RefreshFishing(f)
    if not f.fishList then return end
    local o = ns.db.options
    local mode = o.fishMode
    if not DATA[mode or ""] then
        mode = "route"
        o.fishMode = mode
    end
    for _, b in ipairs(f.fishButtons) do
        b:SetSelected(b.key == mode)
    end
    local s = ns.FishState()
    f.fishStatus:SetText(StatusShort(s))
    f.fishStatus:SetSkill(FISHING, s.rank, s.max)

    local data, default = DATA[mode](s)
    -- (a rota anda sozinha quando o personagem treina ou passa de passo)
    if mode == "route" and o.fishAuto ~= default then
        o.fishAuto, o.fishSel = default, default
    end
    local index, first
    for i, d in ipairs(data) do
        if d.key then
            first = first or d.key
            if d.key == o.fishSel then index = i end
        end
    end
    if not index then
        o.fishSel = default or first
        for i, d in ipairs(data) do
            if d.key and d.key == o.fishSel then index = i end
        end
    end
    for _, d in ipairs(data) do
        if d.key then
            d.selected = d.key == o.fishSel
            d.onClick = Go(mode, d.key)
        end
    end
    local sel = tostring(o.fishSel)
    local newSel = f.fishDetailShown ~= sel
    f.fishList:SetData(data, f.fishShownMode == mode)
    if newSel or f.fishShownMode ~= mode then Reveal(f.fishList, index) end
    f.fishShownMode = mode
    f.fishDetail:SetData(BuildDetail(o.fishSel, s), not newSel)
    f.fishDetailShown = sel
end
