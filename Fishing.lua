-- CLAD Assistente: Pesca - as contas da aba Pesca.
--
--   * a pericia que vale na agua: base + vara + isca + comida (FishState);
--   * a chance de o peixe nao escapar numa zona e a isca mais barata que
--     resolve (FishChance, FishBestLure);
--   * em que passo da rota o personagem esta e que treino falta (Data/
--     Fishing.lua), com o treinador, o livro ou a missao certos;
--   * os lugares e vendedores na ordem do que serve ao personagem: a cidade
--     da raca primeiro, depois o mais perto (ns.RankNpcs, Tailoring.lua);
--   * os peixes pelo preco no seu reino, a hora em que mordem e o que voce ja
--     pescou.

local _, ns = ...

local Safe = ns.Safe
local FISHING = ns.FISHING or 356

----------------------------------------------------------------------
-- A pericia do personagem
----------------------------------------------------------------------

local MAIN_HAND = 16

local function Count(itemID)
    local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
    return fn and tonumber((Safe(fn, itemID))) or 0
end

local WEAPON, FISHING_POLE = 2, 20 -- classe e subclasse do item

local function IsPole(itemID)
    if ns.FISH_POLES[itemID] then return true end
    local fn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not fn then return false end
    local _, _, _, _, _, class, sub = Safe(fn, itemID)
    return class == WEAPON and sub == FISHING_POLE
end

local function PoleBonus(itemID)
    local p = ns.FISH_POLES[itemID or 0]
    return p and p[1] or 0
end
ns.FishPoleBonus = PoleBonus

-- A vara na mao (item) e a melhor que o personagem tem e ja pode usar
-- ({ id, bonus }).
function ns.FishPole(rank, level)
    local hand = GetInventoryItemID and tonumber((Safe(GetInventoryItemID, "player", MAIN_HAND)))
    local best
    for id, p in pairs(ns.FISH_POLES) do
        if (rank or 1) >= p[2] and (level or 60) >= p[3] and (not best or p[1] > best.bonus) and Count(id) > 0 then
            best = { id = id, bonus = p[1] }
        end
    end
    return hand and IsPole(hand) and hand or nil, best
end

-- O bonus da isca que esta na vara e os segundos que faltam. nil: sem isca.
-- pole: a vara na mao; mod: o bonus total de Pesca.
local function LureNow(pole, mod)
    if not GetWeaponEnchantInfo then return nil end
    local has, left, _, enchant = Safe(GetWeaponEnchantInfo)
    if not has then return nil end
    left = tonumber(left) and left / 1000 or nil
    local bonus = ns.FISH_LURE_ENCHANTS[tonumber(enchant) or 0]
    if bonus then return bonus, left end
    if not pole then return nil end
    -- (encanto que o jogo nao disse qual e: a maior isca que cabe no bonus)
    local rest = (mod or 0) - PoleBonus(pole)
    for _, b in pairs(ns.FISH_LURE_ENCHANTS) do
        if b <= rest and (not bonus or b > bonus) then bonus = b end
    end
    return bonus, left
end

-- A Pesca do personagem: { level, rank, max, eff, mod, lure, left, pole,
-- owned, base }. rank nil: nao tem Pesca (base 1, a de quem comeca). base: a
-- pericia sem a isca, ja com a vara (a da mao; sem vara na mao, a melhor da
-- bolsa).
function ns.FishState()
    local eff, rank, max, mod = ns.Skill(FISHING)
    local s = { level = ns.PlayerLevel(), base = 1, max = 0 }
    s.pole, s.owned = ns.FishPole(rank or 1, s.level)
    if not rank then return s end
    s.rank, s.max, s.eff, s.mod = rank, max or 0, eff, mod or 0
    s.lure, s.left = LureNow(s.pole, s.mod)
    s.base = rank + math.max(0, s.mod - (s.lure or 0))
    if not s.pole and s.owned then s.base = s.base + s.owned.bonus end
    return s
end

----------------------------------------------------------------------
-- Zonas: chance e isca
----------------------------------------------------------------------

-- Pericia minima e a pericia em que nada escapa; nil: zona sem dados.
function ns.FishNeed(mapID)
    local z = ns.FISH_ZONES[mapID or 0]
    if z then return z[1], z[2] end
    return nil
end

function ns.FishZoneName(mapID)
    local z = ns.FISH_ZONES[mapID]
    local name = ns.MapName(mapID)
    if z and z.name and name == "mapa " .. mapID then return z.name end
    return name
end

-- A minima de um lugar em que nada escapa com 'free' (sempre 95 abaixo; nas
-- zonas faceis, 1).
function ns.FishMin(free)
    return free <= 75 and 1 or free - 95
end

-- De cada 100 peixes, quantos nao escapam (conta do Classic). 0: nem da para
-- pescar.
function ns.FishChance(free, skill)
    if skill < ns.FishMin(free) then return 0 end
    return math.max(0, math.min(100, 100 - (free - skill)))
end

-- A isca de vendedor mais barata com que nada escapa e a chance com ela. nil,
-- 100: nem precisa de isca. Se nenhuma basta, a melhor. rank: a pericia base,
-- que diz que iscas o personagem ja usa.
function ns.FishBestLure(free, base, rank)
    if base >= free then return nil, 100 end
    local best, chance = nil, ns.FishChance(free, base)
    for _, lure in ipairs(ns.FISH_LURES) do
        if (rank or 1) >= lure.skill then
            local c = ns.FishChance(free, base + lure.bonus)
            if c >= 100 then return lure, 100 end
            if c > chance then best, chance = lure, c end
        end
    end
    return best, chance
end

-- As iscas mais baratas com que nada escapa em cada faixa da pericia, de
-- 'from' ate antes de 'to': { { from, to, lure (nil: sem isca), chance }, ... }.
-- bonus: o que a vara e o resto somam.
function ns.FishLurePlan(free, from, to, bonus)
    local plan = {}
    for rank = from, math.max(from, to - 1) do
        local lure, chance = ns.FishBestLure(free, rank + bonus, rank)
        local last = plan[#plan]
        if last and last.lure == lure and (last.chance >= 100) == (chance >= 100) then
            last.to = rank
        else
            plan[#plan + 1] = { from = rank, to = rank, lure = lure, chance = chance }
        end
    end
    return plan
end

----------------------------------------------------------------------
-- Rota e treino
----------------------------------------------------------------------

-- O passo da rota para uma pericia (o ultimo nao termina).
function ns.FishRouteStep(rank)
    for i, step in ipairs(ns.FISH_ROUTE) do
        if not step.to or rank < step.to then return i, step end
    end
    return #ns.FISH_ROUTE, ns.FISH_ROUTE[#ns.FISH_ROUTE]
end

-- O proximo treino (indice e dados); nil: ja no maximo.
function ns.FishNextTraining(max)
    for i, t in ipairs(ns.FISH_TRAINING) do
        if t.cap > (max or 0) then return i, t end
    end
    return nil
end

-- O treino que ja da para fazer (s: ns.FishState). Terceiro valor: a pericia
-- parou no maximo e so sobe depois dele.
function ns.FishTrainingDue(s)
    local i, t = ns.FishNextTraining(s.max)
    if not t then return nil end
    if not s.rank then return i, t, true end
    if s.rank < t.skill or s.level < (t.level or 1) then return nil end
    return i, t, s.rank >= s.max
end

-- Quantos peixes ate subir de 'from' a 'to' (media do Classic).
function ns.FishCatches(from, to)
    local total, start = 0, 1
    for _, band in ipairs(ns.FISH_CATCHES) do
        local a, b = math.max(from, start), math.min(to, band[1])
        if b > a then total = total + (b - a) * band[2] end
        start = band[1]
    end
    return total
end

----------------------------------------------------------------------
-- Onde: treinadores, vendedores e lugares
----------------------------------------------------------------------

-- A zona inicial ao lado de cada capital.
local START = { [1458] = 1420, [1454] = 1411, [1456] = 1412, [1453] = 1429, [1455] = 1426, [1457] = 1438 }

-- ns.Who, contando como "casa" tambem a zona inicial da raca.
function ns.FishWho(who)
    who = who or ns.Who()
    if who.fishing then return who end
    local out = {}
    for k, v in pairs(who) do out[k] = v end
    out.homes, out.cities, out.fishing = {}, who.homes, true
    for _, home in ipairs(who.homes) do out.homes[#out.homes + 1] = home end
    local start = START[who.homes[1] or 0]
    if start then out.homes[#out.homes + 1] = start end
    return out
end

-- Um lugar de pesca na forma dos NPCs de ns.RankNpcs (only: a janela mostra so
-- o lugar). O primeiro campo e o nome da rota.
local function Place(mapID, x, y, faction, place, note)
    local where = place or ns.FishZoneName(mapID)
    local name = (where:find("^%l") and "Pesca: " or "Pesca em ") .. where
    return { name, mapID, x, y, faction, place, note = note, only = true,
        key = string.format("%d:%.1f:%.1f", mapID, x, y) }
end

for key, p in pairs(ns.FISH_PLACES) do
    ns.FISH_PLACES[key] = Place(p[1], p[2], p[3], p[4], p[5], p.note)
end

local sellersOf -- [item] = { npc, ... }
local function Sellers(itemID)
    if not sellersOf then
        sellersOf = {}
        for line in ns.FISH_SELLERS:gmatch("[^\r\n]+") do
            local npcs, items = line:match("^(.-):(.*)$")
            local ids = {}
            for id in tostring(npcs):gmatch("%d+") do ids[#ids + 1] = tonumber(id) end
            for item in tostring(items):gmatch("%d+") do
                item = tonumber(item)
                sellersOf[item] = sellersOf[item] or {}
                for _, id in ipairs(ids) do table.insert(sellersOf[item], id) end
            end
        end
    end
    return sellersOf[itemID]
end

local BOOK = 16083

-- Quem vende o item para o personagem, na forma de ns.WhereToTrain; nil se
-- nenhum vendedor conhecido tem.
function ns.FishSellers(itemID, who)
    local ids = Sellers(itemID)
    if not ids then return nil end
    local list, total = ns.RankNpcs(ids, ns.FishWho(who), nil, ns.FISH_NPCS)
    return { kind = "vendor", list = list, total = total, thing = itemID == BOOK and "livro" or "item" }
end

-- O vendedor do item mais perto de um lugar (mesma zona, ate 1.200 jardas).
function ns.FishSellerAt(itemID, npc, who)
    local here = npc[2] and ns.WorldPlace(npc[2], npc[3] / 100, npc[4] / 100)
    local best, bestYards
    for _, id in ipairs(here and Sellers(itemID) or {}) do
        local n = ns.FISH_NPCS[id]
        if n and n[2] == npc[2] and (not n[5] or not who.faction or n[5] == who.faction) then
            local yards = ns.Yards(here, ns.WorldPlace(n[2], n[3] / 100, n[4] / 100))
            if yards and yards <= 1200 and (not best or yards < bestYards) then best, bestYards = n, yards end
        end
    end
    return best, bestYards
end

-- Onde fazer um treino (indice em ns.FISH_TRAINING).
function ns.WhereToFishTrain(i, who)
    local t = ns.FISH_TRAINING[i]
    if t.kind == "book" then return ns.FishSellers(t.item, who) end
    local ids = t.kind == "quest" and { 12919 } or ns.FISH_TRAINERS
    local list, total = ns.RankNpcs(ids, ns.FishWho(who), nil, ns.FISH_NPCS)
    return { kind = t.kind, list = list, total = total }
end

-- Os lugares de um passo (chaves de ns.FISH_PLACES), do mais indicado ao
-- menos.
function ns.FishPlaces(keys, who)
    return (ns.RankNpcs(keys, ns.FishWho(who), nil, ns.FISH_PLACES))
end

----------------------------------------------------------------------
-- Pontos de pesca
----------------------------------------------------------------------

local spotsOf, fishIn -- [peixe] = { ponto, ... }; [mapa] = { [peixe] = capturas }

local FACTION_OF = { H = "Horde", A = "Alliance" }

local function ParseSpots()
    spotsOf, fishIn = {}, {}
    for line in ns.FISH_SPOTS:gmatch("[^\r\n]+") do
        local item, map, rest = line:match("^(%d+) (%d+) ?(.*)$")
        item, map = tonumber(item), tonumber(map)
        if item and map then
            spotsOf[item] = spotsOf[item] or {}
            local f, x, y, n, free, place = rest:match("^([%-HA]) ([%d%.]+) ([%d%.]+) (%d+) (%d+) ?(.*)$")
            n = tonumber(n) or 0
            if item > 0 then
                fishIn[map] = fishIn[map] or {}
                fishIn[map][item] = math.max(fishIn[map][item] or 0, n)
            end
            local _, zoneFree = ns.FishNeed(map)
            free = tonumber(free) or 0
            table.insert(spotsOf[item], {
                m = map, x = tonumber(x), y = tonumber(y), faction = FACTION_OF[f] or false, n = n,
                free = free > 0 and free or zoneFree, place = place ~= "" and place or nil,
            })
        end
    end
end

local function Spots(item)
    if not spotsOf then ParseSpots() end
    return spotsOf[item] or {}
end

local function SpotNpc(spot)
    if not spot.npc then
        spot.npc = Place(spot.m, spot.x, spot.y, spot.faction, spot.place)
        spot.npc.spot = spot
    end
    return spot.npc
end

-- Onde pescar o peixe: opcoes de ns.RankNpcs (o.npc.spot e o ponto) da
-- melhor para a pior, pesando a viagem, as capturas anotadas ali e quanto o
-- personagem perde (com a melhor isca); e as zonas conhecidas sem ponto. s:
-- ns.FishState.
function ns.FishSpots(itemID, who, s)
    who = ns.FishWho(who)
    local npcs, ids, seen, zones = {}, {}, {}, {}
    for _, spot in ipairs(Spots(itemID)) do
        if spot.x then
            ids[#ids + 1] = #ids + 1
            npcs[#ids] = SpotNpc(spot)
            if not spot.faction or not who.faction or spot.faction == who.faction then seen[spot.m] = true end
        end
    end
    for _, spot in ipairs(Spots(itemID)) do
        if not spot.x and not seen[spot.m] and ns.FISH_ZONES[spot.m] then
            seen[spot.m] = true
            zones[#zones + 1] = spot.m
        end
    end
    local list = ns.RankNpcs(ids, who, nil, npcs)
    for _, o in ipairs(list) do
        local spot = o.npc.spot
        o.worth = o.score / math.sqrt(math.max(1, spot.n))
        if s and s.base and spot.free then
            -- (lugar que o personagem ainda nao pesca vai para o fim)
            local _, chance = ns.FishBestLure(spot.free, s.base, s.rank)
            o.far = chance <= 0
            o.worth = o.worth * (100 / math.max(1, chance)) ^ 2
        end
    end
    table.sort(list, function(a, b)
        if (a.far or false) ~= (b.far or false) then return not a.far end
        if a.worth ~= b.worth then return a.worth < b.worth end
        return a.id < b.id
    end)
    table.sort(zones, function(a, b) return ns.FishZoneName(a) < ns.FishZoneName(b) end)
    return list, zones
end

-- Os melhores pontos da zona para a faccao do personagem, do que tem mais
-- capturas ao que tem menos; os que pedem mais pericia que a zona, no fim.
function ns.FishZoneSpots(mapID, who)
    local list = {}
    for _, spot in ipairs(Spots(0)) do
        if spot.m == mapID and (not spot.faction or not who.faction or spot.faction == who.faction) then
            list[#list + 1] = { npc = SpotNpc(spot) }
        end
    end
    table.sort(list, function(a, b)
        local x, y = a.npc.spot, b.npc.spot
        if x.free ~= y.free then return (x.free or 0) < (y.free or 0) end
        if x.n ~= y.n then return x.n > y.n end
        return x.x < y.x
    end)
    return list
end

-- Os peixes da zona: { { id, valor, capturas }, ... }, do mais caro ao mais
-- barato.
function ns.FishInZone(mapID)
    if not fishIn then ParseSpots() end
    local list = {}
    for id, n in pairs(fishIn[mapID] or {}) do
        if ns.FISH[id] then list[#list + 1] = { id = id, value = ns.PriceValue(id), n = n } end
    end
    table.sort(list, function(a, b)
        local x, y = a.value or ns.FISH[a.id].ref or 0, b.value or ns.FISH[b.id].ref or 0
        if x ~= y then return x > y end
        if a.n ~= b.n then return a.n > b.n end
        return a.id < b.id
    end)
    return list
end

-- A menor pericia em que o peixe nao escapa (a zona mais facil dele).
function ns.FishFree(itemID)
    local free
    for _, spot in ipairs(Spots(itemID)) do
        if spot.free and (not free or spot.free < free) then free = spot.free end
    end
    return free
end

-- As zonas do peixe, para o tooltip: { { map, free, n }, ... }. Primeiro as em
-- que nada escapa ao personagem (com a melhor isca), depois as com mais
-- capturas.
function ns.FishZones(itemID)
    local s, best, list = ns.FishState(), {}, {}
    for _, spot in ipairs(Spots(itemID)) do
        local z = best[spot.m]
        if not z then
            z = { map = spot.m, free = spot.free, n = spot.n }
            best[spot.m] = z
            list[#list + 1] = z
        end
        z.n = math.max(z.n, spot.n)
        if spot.free and spot.free < (z.free or 999) then z.free = spot.free end
    end
    for _, z in ipairs(list) do
        local _, chance = ns.FishBestLure(z.free or 425, s.base, s.rank)
        z.fits = chance >= 100
    end
    table.sort(list, function(a, b)
        if a.fits ~= b.fits then return a.fits end
        if a.n ~= b.n then return a.n > b.n end
        return a.map < b.map
    end)
    return list
end

----------------------------------------------------------------------
-- Hora, estacao e concurso (horario do reino)
----------------------------------------------------------------------

-- { hour, minute, day = 1 (domingo) a 7, month, monthDay }
local function RealmNow()
    local now = {}
    local hour, minute
    if GetGameTime then hour, minute = Safe(GetGameTime) end
    now.hour, now.minute = tonumber(hour), tonumber(minute) or 0
    local cal = C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime and Safe(C_DateAndTime.GetCurrentCalendarTime)
    if type(cal) == "table" then
        now.day, now.month, now.monthDay = tonumber(ns.Plain(cal.weekday)), tonumber(ns.Plain(cal.month)), tonumber(ns.Plain(cal.monthDay))
    end
    if not now.month then
        local t = date("*t")
        now.day, now.month, now.monthDay = t.wday, t.month, t.day
    end
    return now
end
ns.FishClock = RealmNow

-- O peixe morde agora? true, false ou nil (sem hora nem estacao).
function ns.FishBiting(itemID)
    local f = ns.FISH[itemID]
    if not f or not (f.hours or f.season) then return nil end
    local now = RealmNow()
    if f.season then
        local md = now.month * 100 + now.monthDay
        local winter = md >= 923 or md < 320
        return (f.season == "winter") == winter
    end
    if not now.hour then return nil end
    local from, to = f.hours[1], f.hours[2]
    if from < to then return now.hour >= from and now.hour < to end
    return now.hour >= from or now.hour < to
end

-- O concurso: "now" (esta valendo), "turnin" (so a entrega), "today" (mais
-- tarde) ou os dias que faltam ate domingo.
function ns.FishContest()
    local now, c = RealmNow(), ns.FISH_CONTEST
    if not now.day then return nil end
    local days = (c.day - now.day) % 7
    if days == 0 and now.hour then
        if now.hour < c.from then return "today" end
        if now.hour < c.to then return "now" end
        if now.hour < c.turnin then return "turnin" end
        return 7
    end
    return days
end

----------------------------------------------------------------------
-- Precos e o que voce ja pescou
----------------------------------------------------------------------

-- Itens da Pesca cujo preco interessa (Prices.lua e Tooltip.lua).
ns.FISH_TRACK = {}
do
    local track = ns.FISH_TRACK
    for id, f in pairs(ns.FISH) do
        track[id] = true
        for _, m in ipairs(f.makes or {}) do
            track[m[1]] = true
            if m[3] == 6661 or m[3] == 251526 then track[m[3]] = true end -- (receitas que so o leilao vende)
        end
    end
    for _, e in ipairs(ns.FISH_EXTRAS) do track[e.id] = true end
    for _, id in ipairs({ BOOK, 6367, 273141, 273119, 11152 }) do track[id] = true end
end

-- Para "Atualizar precos": so para quem tem Pesca.
function ns.FishScanItems()
    local list = {}
    if not ns.HasProfession(FISHING) then return list end
    for id in pairs(ns.FISH_TRACK) do list[#list + 1] = id end
    table.sort(list)
    return list
end

-- Os peixes: { { id, value, ref }, ... }: com preco no reino (do mais caro ao
-- mais barato) e sem preco (pela referencia dos guias).
function ns.FishByPrice()
    local priced, rest = {}, {}
    for id, f in pairs(ns.FISH) do
        local e = { id = id, value = ns.PriceValue(id), ref = f.ref }
        table.insert(e.value and priced or rest, e)
    end
    table.sort(priced, function(a, b)
        if a.value ~= b.value then return a.value > b.value end
        return a.id < b.id
    end)
    table.sort(rest, function(a, b)
        if (a.ref or 0) ~= (b.ref or 0) then return (a.ref or 0) > (b.ref or 0) end
        return a.id < b.id
    end)
    return priced, rest
end

-- Onde voce pescou o item: { { mapa, n }, ... } e o total.
function ns.LearnedFish(itemID)
    local learned = ns.db and ns.db.learned
    local zones, total = {}, 0
    local t = learned and type(learned.fish) == "table" and learned.fish[itemID]
    for mapID, n in pairs(type(t) == "table" and t or {}) do
        zones[#zones + 1] = { mapID, n }
        total = total + n
    end
    table.sort(zones, function(a, b)
        if a[2] ~= b[2] then return a[2] > b[2] end
        return a[1] < b[1]
    end)
    return zones, total
end

-- O seu ritmo: peixes por ponto nas ultimas 20 pericias completas, e em
-- quantas. nil enquanto forem menos de 5.
function ns.FishRate()
    local char = ns.db and ns.CharDB()
    local _, rank = ns.Skill(FISHING)
    if not char or not rank or type(char.fishRank) ~= "table" then return nil end
    local fish, points = 0, 0
    for r = rank - 1, math.max(1, rank - 20), -1 do
        local n = tonumber(char.fishRank[r])
        if n then fish, points = fish + n, points + 1 end
    end
    if points < 5 then return nil end
    return fish / points, points
end

-- A Pesca do personagem numa linha, para o diagnostico.
function ns.FishProbe()
    local s, now = ns.FishState(), ns.FishClock()
    local i = ns.FishRouteStep(s.rank or 1)
    local due, _, stuck = ns.FishTrainingDue(s)
    local rate, points = ns.FishRate()
    return string.format("Pesca %s/%s, bônus %s, base %s; vara na mão %s, melhor %s; isca %s (%s s); passo %d, treino %s%s; ritmo %s em %s pontos; reino %s:%s, dia %s, %s/%s; concurso %s",
        tostring(s.rank), tostring(s.max), tostring(s.mod), tostring(s.base), tostring(s.pole),
        s.owned and s.owned.id .. " +" .. s.owned.bonus or "nenhuma", tostring(s.lure), s.left and math.floor(s.left) or "-",
        i, tostring(due), stuck and " (parado)" or "", rate and string.format("%.1f", rate) or "-", tostring(points or 0),
        tostring(now.hour), tostring(now.minute), tostring(now.day), tostring(now.monthDay), tostring(now.month),
        tostring(ns.FishContest()))
end
