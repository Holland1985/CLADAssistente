-- CLAD Assistente: assistente de coleta (ervas, minerios, couro e panos), de
-- Alfaiataria, Alquimia, Ferraria e Pesca para o WoW Forever. Criado por CLAD Holland.
--
-- O que faz:
--   * le as profissoes de coleta do personagem (Herborismo, Mineracao,
--     Esfolamento) e mostra os mapas onde ha recursos que ainda sobem a
--     pericia (aba "Onde farmar");
--   * catalogo de recursos com onde nascem, o que dao, o preco na Casa de
--     Leiloes e o que se cria com eles (aba "Recursos");
--   * panos: de que criaturas caem, as melhores zonas e as taxas de drop
--     (aba "Panos");
--   * Alfaiataria: a rota mais barata para subir a pericia, o custo com os
--     precos do seu reino e o que da lucro na Casa de Leiloes (aba
--     "Alfaiataria"), com o NPC certo para o personagem em cada receita e a
--     rota ate ele na seta do TomTom;
--   * Alquimia: o mesmo guia, com as recargas das transmutacoes e o que cada
--     receita pede (aba "Alquimia");
--   * Ferraria: o mesmo guia, com quem ensina ou vende cada plano (aba
--     "Ferraria");
--   * Pesca: como treinar cada nivel, onde pescar e com que isca em cada
--     pericia, os peixes (preco, uso e hora) e as varas (aba "Pesca");
--   * no tooltip do ponto dourado do minimapa, do no no mundo e da criatura
--     esfolavel, a pericia exigida e a cor (laranja, amarelo, verde, cinza);
--   * guarda os precos da Casa de Leiloes sempre que voce a usa.
--
-- Este arquivo: utilidades, eventos, mapas, viagens e a rota no TomTom, banco
-- salvo e comandos.

local ADDON, ns = ...

ns.NAME = "CLAD Assistente"
ns.BRAND = "4fc08a"
ns.PREFIX = "|cff" .. ns.BRAND .. "CLAD Assistente|r: "
ns.IS_FOREVER = WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT

local DB_VERSION = 1

local DEFAULTS = {
    tooltip = true,       -- linhas do addon no tooltip de nos (minimapa e mundo) e criaturas
    tooltipItems = true,  -- preco e origem no tooltip de itens
    autoScan = true,      -- atualizar os precos ao abrir a Casa de Leiloes
    scanEvery = 900,      -- s: intervalo minimo entre atualizacoes automaticas
    tab = "farm",         -- aba aberta: farm (Onde farmar), res (Recursos), cloth (Panos), tail (Alfaiataria), alch (Alquimia), smith (Ferraria), fish (Pesca), opt
    farmProf = nil,       -- profissao escolhida em "Onde farmar"
    filter = "all",       -- filtro da lista de recursos: all, herb, ore, skin
    onlyMine = false,     -- lista so com o que o personagem ja coleta
    selected = nil,       -- recurso selecionado na lista
    clothSel = nil,       -- pano selecionado na aba Panos (indice em ns.CLOTH)
    tailMode = "route",   -- lista da aba Alfaiataria: route, cheap, sell, all
    tailSel = nil,        -- receita (feitico) ou "step:n"/"train:n" selecionado na aba Alfaiataria
    tailOnlyKnown = false, -- lista de receitas so com as que o personagem conhece
    alchMode = "route",   -- o mesmo da aba Alquimia
    alchSel = nil,
    alchOnlyKnown = false,
    smithMode = "route",  -- o mesmo da aba Ferraria
    smithSel = nil,
    smithOnlyKnown = false,
    fishMode = "route",   -- lista da aba Pesca: route, zones, fish, gear
    fishSel = nil,        -- ficha aberta na aba Pesca ("step:n", "train:n", "zone:mapa", "fish:item", "gear:item"...)
    fishAuto = nil,       -- o passo ou treino que a rota de Pesca escolheu sozinha por ultimo
    trace = true,         -- rastro do que o addon ve, no log em disco (Log.lua)
    autoTest = true,      -- autoteste a cada entrada no jogo (Diag.lua)
    debug = false,
}

----------------------------------------------------------------------
-- Valores secretos e chamadas seguras
----------------------------------------------------------------------

local issecret = type(issecretvalue) == "function" and issecretvalue or nil

local function Plain(v)
    if issecret and issecret(v) then return nil end
    return v
end
ns.Plain = Plain

-- Chama fn sem deixar erro escapar e devolve so valores legiveis.
function ns.Safe(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e, f, g, h, i, j = pcall(fn, ...)
    if not ok then return nil end
    return Plain(a), Plain(b), Plain(c), Plain(d), Plain(e), Plain(f), Plain(g), Plain(h), Plain(i), Plain(j)
end
local Safe = ns.Safe

-- Texto legivel (nem secreto, nem vazio) ou nil.
function ns.Text(v)
    v = Plain(v)
    if type(v) ~= "string" or v == "" then return nil end
    return v
end

function ns.Print(msg)
    print(ns.PREFIX .. tostring(msg))
end

function ns.Debug(msg)
    if ns.db and ns.db.options.debug then
        print(ns.PREFIX .. "|cff888888[debug] " .. tostring(msg) .. "|r")
    end
end

-- Erros pegos pelo addon: vao sempre para o log em disco (Log.lua, com a
-- pilha); o primeiro de cada tipo tambem aparece no chat, os repetidos so
-- com /clad debug.
local shownErrors, shownCount = {}, 0
function ns.ReportError(where, err, stack)
    if ns.LogError then pcall(ns.LogError, "addon", err, stack, nil, where) end
    local key = tostring(where) .. ":" .. tostring(err)
    if shownErrors[key] then
        ns.Debug("erro em " .. tostring(where) .. ": " .. tostring(err))
        return
    end
    shownErrors[key] = true
    shownCount = shownCount + 1
    if shownCount <= 5 or (ns.db and ns.db.options.debug) then
        print(ns.PREFIX .. "|cffff6060erro em " .. tostring(where) .. ":|r " .. tostring(err))
        if shownCount == 1 then
            print(ns.PREFIX .. "|cff888888detalhes gravados no log; use /clad salvar para gravar no disco.|r")
        end
    end
end

----------------------------------------------------------------------
-- Eventos do jogo e mensagens internas
----------------------------------------------------------------------

local eventFrame = CreateFrame("Frame")
local handlers = {}

-- ns.On("EVENTO", fn): fn(...) recebe os argumentos do evento.
function ns.On(event, fn)
    local list = handlers[event]
    if not list then
        local ok = pcall(eventFrame.RegisterEvent, eventFrame, event)
        if not ok then
            ns.Debug("evento indisponivel neste cliente: " .. event)
            return false
        end
        list = {}
        handlers[event] = list
    end
    list[#list + 1] = fn
    return true
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    local list = handlers[event]
    if not list then return end
    for i = 1, #list do
        ns.Protected(event, list[i], ...)
    end
end)

-- Mensagens entre os arquivos do addon ("PROFESSIONS", "PRICES", "ITEMS", "LEARNED").
local listeners = {}
function ns.Listen(message, fn)
    listeners[message] = listeners[message] or {}
    table.insert(listeners[message], fn)
end

function ns.Send(message, ...)
    local list = listeners[message]
    if not list then return end
    for i = 1, #list do
        ns.Protected(message, list[i], ...)
    end
end

-- Agenda fn para daqui a delay segundos (uma vez por chave: chamar de novo
-- antes de disparar so adia).
local pending = {}
function ns.Debounce(key, delay, fn)
    pending[key] = (pending[key] or 0) + 1
    local ticket = pending[key]
    C_Timer.After(delay, function()
        if pending[key] ~= ticket then return end
        pending[key] = nil
        ns.Protected(key, fn)
    end)
end

----------------------------------------------------------------------
-- Itens
----------------------------------------------------------------------

ns.ITEM_NAMES = ns.ITEM_NAMES or {}

local requested = {}

-- Pede ao jogo os dados de um item ainda nao carregado; quando chegam, a
-- janela e atualizada (mensagem "ITEMS").
function ns.RequestItem(itemID)
    if not itemID or requested[itemID] then return end
    requested[itemID] = true
    if C_Item and C_Item.RequestLoadItemDataByID then
        pcall(C_Item.RequestLoadItemDataByID, itemID)
    end
end

ns.On("GET_ITEM_INFO_RECEIVED", function(itemID, success)
    if itemID and requested[itemID] then
        ns.Debounce("items", 0.3, function() ns.Send("ITEMS") end)
    end
end)

function ns.ItemName(itemID)
    if not itemID then return "?" end
    local name
    if C_Item and C_Item.GetItemNameByID then name = ns.Text(Safe(C_Item.GetItemNameByID, itemID)) end
    if not name and GetItemInfo then name = ns.Text(Safe(GetItemInfo, itemID)) end
    if name then return name end
    ns.RequestItem(itemID)
    return ns.ITEM_NAMES[itemID] or ("item " .. itemID)
end

function ns.ItemIcon(itemID)
    if not itemID then return 134400 end
    local icon
    if C_Item and C_Item.GetItemIconByID then icon = Safe(C_Item.GetItemIconByID, itemID) end
    if not icon and GetItemIcon then icon = Safe(GetItemIcon, itemID) end
    return icon or 134400 -- ponto de interrogacao
end

function ns.ItemQuality(itemID)
    local q
    if C_Item and C_Item.GetItemQualityByID then q = Safe(C_Item.GetItemQualityByID, itemID) end
    return tonumber(q) or 1
end

-- Codigo de cor (sem |c) da qualidade do item.
function ns.QualityHex(quality)
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality or 1]
    if c and c.hex then
        local hex = c.hex:gsub("|c", "")
        if #hex == 8 then return hex end
    end
    if c and c.r then return format("ff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255) end
    return "ffffffff"
end

function ns.ItemText(itemID, size)
    return format("|T%s:%d|t |c%s%s|r", tostring(ns.ItemIcon(itemID)), size or 14,
        ns.QualityHex(ns.ItemQuality(itemID)), ns.ItemName(itemID))
end

-- O id de um link de item ("|Hitem:2447:...").
function ns.ItemIDFromLink(link)
    link = ns.Text(link)
    if not link then return nil end
    return tonumber(link:match("item:(%d+)"))
end

----------------------------------------------------------------------
-- Dinheiro, tempo e coordenadas
----------------------------------------------------------------------

-- 12345 -> "1g 23s 45c" com as letras nas cores das moedas.
function ns.Money(copper)
    copper = tonumber(copper)
    if not copper then return "?" end
    copper = math.floor(copper + 0.5)
    local g = math.floor(copper / 10000)
    local s = math.floor(copper / 100) % 100
    local c = copper % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = (BreakUpLargeNumbers and BreakUpLargeNumbers(g) or g) .. "|cffffd700g|r" end
    if s > 0 then parts[#parts + 1] = s .. "|cffc7c7cfs|r" end
    if c > 0 or #parts == 0 then
        if g == 0 then parts[#parts + 1] = c .. "|cffeda55fc|r" end
    end
    return table.concat(parts, " ")
end

-- Coordenada do mapa: 46.4 -> "46,4"
function ns.CoordText(v)
    return (format("%.1f", v):gsub("%.", ","))
end

function ns.Ago(t)
    if not t then return "nunca" end
    local d = time() - t
    if d < 90 then return "agora" end
    if d < 3600 then return format("há %d min", math.floor(d / 60)) end
    if d < 86400 then return format("há %d h", math.floor(d / 3600)) end
    return format("há %d d", math.floor(d / 86400))
end

----------------------------------------------------------------------
-- Mapas
----------------------------------------------------------------------

function ns.MapName(mapID)
    if not mapID then return "?" end
    if C_Map and C_Map.GetMapInfo then
        local info = Safe(C_Map.GetMapInfo, mapID)
        local name = type(info) == "table" and ns.Text(info.name)
        if name then return name end
    end
    local z = ns.ZONES and ns.ZONES[mapID]
    return z and z[3] or ("mapa " .. mapID)
end

-- O mapa de zona em que o jogador esta (sobe de cavernas e subzonas ate uma
-- zona conhecida ou um mapa do tipo zona).
function ns.CurrentMapID()
    if not (C_Map and C_Map.GetBestMapForUnit) then return nil end
    local mapID = Safe(C_Map.GetBestMapForUnit, "player")
    local guard = 0
    while mapID and guard < 6 do
        if ns.ZONES and ns.ZONES[mapID] then return mapID end
        local info = Safe(C_Map.GetMapInfo, mapID)
        if type(info) ~= "table" then break end
        local zoneType = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
        if info.mapType == zoneType then return mapID end
        mapID = info.parentMapID
        guard = guard + 1
    end
    return Safe(C_Map.GetBestMapForUnit, "player")
end

function ns.ContinentOf(mapID)
    local z = ns.ZONES and ns.ZONES[mapID]
    if z and z[4] then return z[4] end
    if C_Map and C_Map.GetMapInfo then
        local guard, id = 0, mapID
        while id and guard < 6 do
            local info = Safe(C_Map.GetMapInfo, id)
            if type(info) ~= "table" then return nil end
            local continentType = Enum and Enum.UIMapType and Enum.UIMapType.Continent or 2
            if info.mapType == continentType then return id end
            id = info.parentMapID
            guard = guard + 1
        end
    end
    return nil
end

-- O uiMapID de uma zona pelo nome em ingles (zonas novas do Forever que a
-- base so conhece pelo nome), procurado nos mapas do jogo.
local mapByName
function ns.MapByName(name)
    local key = ns.Lower(ns.Text(name))
    if not key then return nil end
    if not mapByName then
        mapByName = {}
        if C_Map and C_Map.GetMapChildrenInfo then
            local zoneType = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
            for _, parent in ipairs({ 947, ns.KALIMDOR, ns.EASTERN_KINGDOMS }) do
                local children = Safe(C_Map.GetMapChildrenInfo, parent, zoneType, true)
                if type(children) == "table" then
                    for _, info in ipairs(children) do
                        if type(info) == "table" then
                            local n = ns.Lower(ns.Text(info.name))
                            local id = tonumber(Plain(info.mapID))
                            if n and id and not mapByName[n] then mapByName[n] = id end
                        end
                    end
                end
            end
        end
    end
    return mapByName[key]
end

-- Abre o mapa-mundi na zona.
function ns.OpenMap(mapID)
    if not mapID then return end
    if InCombatLockdown and InCombatLockdown() then
        ns.Print("Não dá para abrir o mapa em combate.")
        return
    end
    if OpenWorldMap then
        local ok = pcall(OpenWorldMap, mapID)
        if ok then return end
    end
    if WorldMapFrame then
        if not WorldMapFrame:IsShown() and ToggleWorldMap then pcall(ToggleWorldMap) end
        if WorldMapFrame.SetMapID then pcall(WorldMapFrame.SetMapID, WorldMapFrame, mapID) end
    end
end

----------------------------------------------------------------------
-- Lugares no mundo e viagens
----------------------------------------------------------------------

-- Um "lugar" e { i = instancia do mundo, x = norte, y = oeste (jardas),
-- r = terra }. Na mesma terra da para ir a pe; entre terras diferentes e
-- preciso um barco, zepelim ou dirigivel (ns.TRANSPORTS, Data/Zones.lua).

local CONTINENT_INSTANCE = { [1414] = 1, [1415] = 0 }
local INSTANCE_CONTINENT = { [0] = 1415, [1] = 1414 }

local function Land(instance, mapID)
    return ns.ISLANDS and ns.ISLANDS[mapID or 0] or instance
end

-- Os cantos de um mapa no mundo (todo mapa e um retangulo alinhado com o
-- norte). So guarda o que o jogo respondeu.
local rects = {}
local function MapRect(mapID)
    if rects[mapID] then return rects[mapID] end
    if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return nil end
    local function corner(x, y)
        local instance, v = Safe(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(x, y))
        if not instance or type(v) ~= "table" or not v.GetXY then return nil end
        local ok, a, b = pcall(v.GetXY, v)
        if not ok then return nil end
        return instance, tonumber(Plain(a)), tonumber(Plain(b))
    end
    -- (o canto e o centro: em alguns mapas o jogo erra a conta do canto 1, 1)
    local i, top, left = corner(0, 0)
    local j, midX, midY = corner(0.5, 0.5)
    if not (i and i == j and top and left and midX and midY) or top == midX or left == midY then return nil end
    rects[mapID] = { i = i, top = top, left = left, bottom = 2 * midX - top, right = 2 * midY - left }
    return rects[mapID]
end

-- O lugar de um ponto do mapa (x, y de 0 a 1). Se o jogo nao diz onde o mapa
-- fica no mundo, so a terra, pelo continente.
function ns.WorldPlace(mapID, x, y)
    if not (mapID and x and y) then return nil end
    local rect = MapRect(mapID)
    if rect then
        return {
            i = rect.i, r = Land(rect.i, mapID),
            x = rect.top + (rect.bottom - rect.top) * y, y = rect.left + (rect.right - rect.left) * x,
        }
    end
    local instance = CONTINENT_INSTANCE[ns.ContinentOf(mapID) or 0]
    return instance and { i = instance, r = Land(instance, mapID) } or nil
end

-- O contrario: o ponto do mapa (0 a 1) de um lugar; nil fora do mapa.
function ns.MapPoint(mapID, place)
    local rect = mapID and MapRect(mapID)
    if not rect or not place or rect.i ~= place.i or not place.x then return nil end
    local x = (rect.left - place.y) / (rect.left - rect.right)
    local y = (rect.top - place.x) / (rect.top - rect.bottom)
    if x < 0 or x > 1 or y < 0 or y > 1 then return nil end
    return x, y
end

-- Onde o personagem esta; nil onde o jogo nao diz (masmorras).
function ns.PlayerPlace()
    local zone = ns.CurrentMapID()
    local wx, wy, _, instance = Safe(UnitPosition, "player")
    wx, wy = tonumber(wx), tonumber(wy)
    if wx and wy and instance then return { i = instance, r = Land(instance, zone), x = wx, y = wy } end
    local best = C_Map and C_Map.GetBestMapForUnit and Safe(C_Map.GetBestMapForUnit, "player")
    for _, mapID in ipairs({ best or false, zone or false }) do
        local x, y
        if mapID and ns.PlayerMapPosition then x, y = ns.PlayerMapPosition(mapID) end
        local place = x and ns.WorldPlace(mapID, x, y)
        if place and place.x then
            place.r = Land(place.i, zone)
            return place
        end
    end
    return nil
end

-- Jardas em linha reta; nil entre terras diferentes ou sem coordenadas.
function ns.Yards(a, b)
    if not (a and b and a.r == b.r and a.x and b.x) then return nil end
    return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
end

-- 12534 -> "12.500" (arredonda: ninguem precisa das jardas exatas).
function ns.YardsText(yards)
    local step = yards < 100 and 1 or yards < 1000 and 10 or 100
    local text = format("%d", math.floor(yards / step + 0.5) * step)
    local n
    repeat
        text, n = text:gsub("^(%d+)(%d%d%d)", "%1.%2")
    until n == 0
    return text
end

-- Quanto vale, em jardas de caminhada, esperar o barco e fazer a viagem.
local RIDE = 2500

local rides -- { { kind, faction, from = ponta, to = ponta }, ... }
local function Rides()
    if rides then return rides end
    rides = {}
    local function stop(t)
        return { name = t[1], i = t[2], x = t[3], y = t[4], m = t[5], r = Land(t[2], t[5]) }
    end
    for _, t in ipairs(ns.TRANSPORTS or {}) do
        local a, b = stop(t[3]), stop(t[4])
        rides[#rides + 1] = { kind = t[1], faction = t[2], from = a, to = b }
        if not t.oneway then rides[#rides + 1] = { kind = t[1], faction = t[2], from = b, to = a } end
    end
    return rides
end

-- Todas as viagens que da para fazer saindo de 'a', com o custo ate descer
-- de cada uma (o caminho mais curto entre os barcos e zepelins).
function ns.Reach(a, faction)
    local list, cost, prev = {}, {}, {}
    for _, e in ipairs(Rides()) do
        if not e.faction or not faction or e.faction == faction then list[#list + 1] = e end
    end
    for _, e in ipairs(list) do
        if a and e.from.r == a.r then cost[e] = (ns.Yards(a, e.from) or 0) + RIDE end
    end
    for _ = 1, 4 do -- (cinco viagens seguidas ja atravessam o mundo todo)
        local changed = false
        for _, e in ipairs(list) do
            if cost[e] then
                for _, n in ipairs(list) do
                    if n.from.r == e.to.r then
                        local c = cost[e] + ns.Yards(e.to, n.from) + RIDE
                        if not cost[n] or c < cost[n] - 0.01 then
                            cost[n], prev[n], changed = c, e, true
                        end
                    end
                end
            end
        end
        if not changed then break end
    end
    return { list = list, cost = cost, prev = prev }
end

-- As viagens, na ordem, para chegar a 'b', e o custo total em jardas; nil
-- quando o addon nao conhece caminho. reach: ns.Reach(a, faccao).
function ns.BestRide(reach, b)
    local best, total
    for _, e in ipairs(reach.list) do
        if reach.cost[e] and b and e.to.r == b.r then
            local c = reach.cost[e] + (ns.Yards(e.to, b) or 0)
            if not total or c < total then best, total = e, c end
        end
    end
    if not best then return nil end
    local out = {}
    while best do
        table.insert(out, 1, best)
        best = reach.prev[best]
    end
    return out, total
end

-- Na mesma terra, a viagem so compensa se custar menos que isto da caminhada
-- (de Grom'gol a Undercity, por exemplo).
local SHORTCUT = 0.6

-- Como ir de 'a' ate 'b': lista de viagens (vazia: e so andar) e o custo em
-- jardas; nil sem caminho conhecido.
function ns.TravelPlan(a, b, faction, reach)
    if not (a and b) then return nil end
    local walk = ns.Yards(a, b)
    if a.r == b.r and (not walk or walk * SHORTCUT <= RIDE) then return {}, walk or 0 end
    local plan, cost = ns.BestRide(reach or ns.Reach(a, faction), b)
    if walk and not (plan and cost < walk * SHORTCUT) then return {}, walk end
    return plan, cost
end

----------------------------------------------------------------------
-- Rota com a seta do TomTom
----------------------------------------------------------------------

-- A seta do TomTom some quando o destino esta em outro continente. Por isso
-- a rota tem ate dois pontos: o destino ("npc") e, se for preciso (ou bem mais
-- curto), o barco ou zepelim a pegar ("stop"). Ao desembarcar, a seta passa
-- para a proxima viagem ou para o destino.
-- Pelo TomTom, so funcoes e avisos publicos (o README dele lista quais sao).

local ROUTE_FROM = "CLAD Assistente"
-- npc, stop: pontos do TomTom; land, ride: a terra e a viagem da ultima conta;
-- arrow: o alvo da seta
local route = {}

-- O TomTom de verdade, ou nil (outros addons criam uma tabela TomTom so com
-- AddWaypoint).
function ns.TomTom()
    local t = TomTom
    if type(t) == "table" and type(t.AddWaypoint) == "function" and type(t.RemoveWaypoint) == "function"
        and type(t.SetCrazyArrow) == "function" and type(t.IsCrazyArrowEmpty) == "function" then
        return t
    end
    return nil
end

local function DropStop(t)
    local stop = route.stop
    route.stop = nil
    if stop and t then t:RemoveWaypoint(stop) end
end

-- O destino da rota ativa; nil sem rota (ou se o ponto ja saiu do TomTom).
local function RouteTarget()
    local t, npc = ns.TomTom(), route.npc
    if not (t and npc) then return nil end
    if type(t.IsValidWaypoint) == "function" and not t:IsValidWaypoint(npc) then
        route.npc = nil
        return nil
    end
    return npc
end

-- Acompanha os pontos e a seta do TomTom: reencontra a rota que ele guardou
-- da ultima vez, sabe quando voce chegou e para onde a seta aponta.
function ns.WatchTomTom()
    local t = ns.TomTom()
    if route.watching or not t or type(t.RegisterCallback) ~= "function" then return end
    route.watching = pcall(function()
        t.RegisterCallback(route, "WaypointAdded", function(_, uid)
            if type(uid) ~= "table" or uid.from ~= ROUTE_FROM then return end
            if uid.cladRole == "npc" or uid.cladRole == "stop" then
                route[uid.cladRole] = uid
                ns.Send("ROUTE")
            end
        end)
        t.RegisterCallback(route, "WaypointRemoved", function(_, uid)
            if uid == nil then return end
            if uid == route.npc then
                ns.Trace("ROUTE", "fim da rota: %s", tostring(uid.title))
                route.npc, route.land, route.ride = nil, nil, nil
                DropStop(t)
                ns.Send("ROUTE")
            elseif uid == route.stop then
                route.stop = nil
                ns.Send("ROUTE")
            end
        end)
        t.RegisterCallback(route, "ArrowTargetChanged", function(_, uid) route.arrow = uid end)
    end)
end

-- A seta esta livre para esta rota: sem alvo ou ja num ponto dela. (Num
-- TomTom sem os avisos nao da para saber: conta como livre.)
local function ArrowIsOurs(t)
    if t:IsCrazyArrowEmpty() or not route.watching then return true end
    return route.arrow ~= nil and (route.arrow == route.npc or route.arrow == route.stop)
end

local function ArrowSettings(t)
    local profile = type(t.profile) == "table" and t.profile.arrow
    return type(profile) == "table" and profile or {}
end

local function AddPoint(t, role, mapID, x, y, title, opts)
    opts.title, opts.from, opts.silent, opts.cladRole = title, ROUTE_FROM, true, role
    route[role] = t:AddWaypoint(mapID, x, y, opts)
    return route[role]
end

-- O mapa e o ponto de onde sai o barco: a zona ou, se a conta cair fora
-- dela, o continente.
local function StopPoint(stop)
    for _, mapID in ipairs({ stop.m or false, INSTANCE_CONTINENT[stop.i] or false }) do
        if mapID then
            local x, y = ns.MapPoint(mapID, stop)
            if x then return mapID, x, y end
        end
    end
    return nil
end

local function Capitalized(kind)
    return (kind:gsub("^%l", string.upper))
end

local function RideText(ride)
    return format("%s de %s para %s", ride.kind, ride.from.name, ride.to.name)
end

-- As viagens de 'me' ate o destino da rota, e o lugar dele.
local function PlanTo(npc, me)
    local goal = ns.WorldPlace(npc[1], npc[2], npc[3])
    return ns.TravelPlan(me, goal, ns.PlayerFaction()), goal
end

-- A viagem a fazer agora, em texto, para saber quando ela muda.
local function NextRide(plan)
    return plan and plan[1] and RideText(plan[1]) or "andar"
end

-- Aponta para onde ir agora: o barco ou zepelim a pegar ou, sem viagem, o
-- destino.
local function Steer(t, me, npc, plan, moveArrow)
    DropStop(t)
    local ride = plan and plan[1]
    if ride then
        local mapID, x, y = StopPoint(ride.from)
        if mapID then
            -- (nao se guarda entre sessoes nem some ao chegar perto: voce
            -- ainda tem de subir na torre e esperar)
            AddPoint(t, "stop", mapID, x, y, Capitalized(ride.kind) .. " para " .. ride.to.name,
                { persistent = false, crazy = false, cleardistance = 0 })
        end
    end
    route.land, route.ride = me and me.r or nil, NextRide(plan)
    if moveArrow then
        local uid = route.stop or npc
        t:SetCrazyArrow(uid, uid.arrivaldistance or ArrowSettings(t).arrival or 15, uid.title)
    end
end

-- Tira a rota do addon (e so ela) do TomTom.
function ns.CancelRoute(silent)
    local t, npc = ns.TomTom(), route.npc
    route.npc, route.land, route.ride = nil, nil, nil
    if t then
        DropStop(t)
        if npc then t:RemoveWaypoint(npc) end
    end
    if npc and not silent then
        ns.Trace("ROUTE", "rota cancelada: %s", tostring(npc.title))
        ns.Print("rota cancelada.")
    end
    ns.Send("ROUTE")
end

local function BuildRoute(t, way)
    ns.CancelRoute(true)
    local npc = AddPoint(t, "npc", way.m, way.x / 100, way.y / 100, way.title, {})
    local me = ns.PlayerPlace()
    local plan, goal = PlanTo(npc, me)
    Steer(t, me, npc, plan, true)
    local text = format("rota criada para %s: %s, %s %s", way.title, way.place or ns.MapName(way.m),
        ns.CoordText(way.x), ns.CoordText(way.y))
    local yards = ns.Yards(me, goal)
    if yards then text = text .. format(", a %s jardas", ns.YardsText(yards)) end
    if not me then
        text = text .. ". Daqui o jogo não diz onde você está: a seta aparece quando você sair."
    elseif plan and plan[1] then
        if #plan == 1 then
            text = text .. format(". Primeiro pegue o %s: a seta aponta para ele e, do outro lado, muda sozinha para %s.",
                RideText(plan[1]), way.title)
        else
            local list = {}
            for i, ride in ipairs(plan) do list[i] = RideText(ride) end
            text = text .. format(". São %d viagens: %s. A seta aponta para a primeira e muda sozinha a cada desembarque.",
                #plan, table.concat(list, "; "))
        end
    elseif plan then
        text = text .. ". Siga a seta do TomTom."
    else
        text = text .. ". Fica em outra parte do mundo: a seta aparece quando você chegar lá."
    end
    if ArrowSettings(t).enable == false then
        text = text .. " |cffffd200A seta do TomTom está desligada: ligue em /tomtom.|r"
    end
    ns.Print(text)
    ns.Count("rotas criadas")
    ns.Trace("ROUTE", "criada: %s (mapa %s, %.1f %.1f); você em %s; %s; seta em %s", way.title, tostring(way.m), way.x, way.y,
        me and format("%s %.0f %.0f", tostring(me.r), me.x, me.y) or "?",
        plan and format("%s, %s jardas", NextRide(plan), yards and format("%.0f", yards) or "?") or "sem caminho",
        tostring((route.stop or npc).title))
    ns.Send("ROUTE")
end

-- Sem o TomTom: o ponto do proprio mapa do jogo, que tambem tem marcador.
local function GameWaypoint(way)
    local placed = false
    if C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates
        and (not C_Map.CanSetUserWaypointOnMap or Safe(C_Map.CanSetUserWaypointOnMap, way.m)) then
        placed = pcall(function()
            C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(way.m, way.x / 100, way.y / 100))
            if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
                C_SuperTrack.SetSuperTrackedUserWaypoint(true)
            end
        end)
    end
    ns.Trace("ROUTE", "sem TomTom: %s, marcador do jogo %s", way.title, tostring(placed))
    ns.Print(format("%s: %s, %s %s. O TomTom não está ligado%s.", way.title, way.place or ns.MapName(way.m),
        ns.CoordText(way.x), ns.CoordText(way.y),
        placed and ": marquei o lugar no mapa do jogo" or ", então só abri o mapa"))
    ns.OpenMap(way.m)
end

-- Cria a rota ate way = { m = mapa, x, y (0 a 100), title, place }.
function ns.CreateRoute(way)
    if type(way) ~= "table" or not (way.m and way.x and way.y) then return false end
    local t = ns.TomTom()
    if t then return ns.Protected("rota no TomTom", BuildRoute, t, way) end
    GameWaypoint(way)
    return true
end

-- A rota ativa e a deste lugar? Devolve tambem o barco ou zepelim que a seta
-- mostra antes.
function ns.IsRouteTo(way)
    local npc = way and RouteTarget()
    if not npc or npc[1] ~= way.m or npc.title ~= way.title then return false end
    -- (dois pontos de pesca da mesma zona podem ter o mesmo nome)
    local x, y = tonumber(npc[2]), tonumber(npc[3])
    if x and y and (math.abs(x * 100 - way.x) > 0.5 or math.abs(y * 100 - way.y) > 0.5) then return false end
    return true, route.stop and route.stop.title or nil
end

-- Mudou de zona: se a viagem a fazer agora e outra (desceu do barco, usou a
-- pedra de regresso, foi voando...), a seta passa para o proximo ponto. So mexe
-- nela se estiver livre ou nesta rota.
local function FollowRoute()
    local t, npc = ns.TomTom(), RouteTarget()
    if not (t and npc) then return end
    local me = ns.PlayerPlace()
    local plan = me and PlanTo(npc, me)
    -- (sem caminho: masmorra ou campo de batalha; a rota espera voce voltar)
    if not plan or (me.r == route.land and NextRide(plan) == route.ride) then return end
    local first = route.land == nil
    local ours = ArrowIsOurs(t)
    Steer(t, me, npc, plan, ours)
    local target = route.stop and "o " .. NextRide(plan) or tostring(npc.title)
    ns.Trace("ROUTE", "agora em %s: %s para %s", tostring(me.r), ours and "seta" or "ponto (seta em outro lugar)", target)
    if ours and not first then ns.Print("a seta agora aponta para " .. target .. ".") end
    ns.Send("ROUTE")
end

-- O TomTom e a rota numa linha, para o diagnostico.
function ns.RouteProbe()
    local t = ns.TomTom()
    if not t then return type(TomTom) == "table" and "tabela TomTom sem as funções esperadas" or "sem TomTom" end
    local npc = RouteTarget()
    return format("TomTom %s; avisos %s; seta %s, %s; rota %s", tostring(t.version), route.watching and "ligados" or "sem",
        ArrowSettings(t).enable == false and "desligada" or "ligada", t:IsCrazyArrowEmpty() and "sem alvo" or "com alvo",
        npc and tostring(npc.title) .. (route.stop and " por " .. tostring(route.stop.title) or "") or "nenhuma")
end

local function LaterFollow() ns.Debounce("rota", 2, FollowRoute) end
ns.On("ZONE_CHANGED_NEW_AREA", LaterFollow)
ns.On("PLAYER_ENTERING_WORLD", LaterFollow)
ns.On("ADDON_LOADED", function() ns.WatchTomTom() end)

----------------------------------------------------------------------
-- Indices dos dados (montados uma vez, no carregamento)
----------------------------------------------------------------------

ns.NodeByName = {}     -- [nome em minusculas] = chave do no
ns.NodeByObject = {}   -- [id de objeto] = chave do no
ns.ItemSources = {}    -- [itemID] = { { node = chave, pct = n, main = o item principal do no } ou { leather = indice } ou { cloth = indice } }
ns.CLOTH_BY_ID = {}    -- [itemID] = indice em ns.CLOTH
ns.BOLT_FROM = {}      -- [rolo] = { cloth = pano, per = panos por rolo }

local function Lower(s)
    if type(s) ~= "string" then return nil end
    return (s:lower():gsub("^%s+", ""):gsub("%s+$", ""))
end
ns.Lower = Lower

function ns.AddNodeName(name, key)
    local k = Lower(ns.Text(name))
    if k and k ~= "" and ns.NODES[key] then ns.NodeByName[k] = key end
end

-- O melhor no primeiro: onde o item e o principal, depois a maior chance de vir.
local function BetterNode(a, b)
    if a.main ~= b.main then return a.main end
    local pa, pb = math.floor((a.pct or 0) + 0.5), math.floor((b.pct or 0) + 0.5) -- (menos de 1% nao conta)
    if pa ~= pb then return pa > pb end
    local na, nb = ns.NODES[a.node], ns.NODES[b.node]
    if na.skill ~= nb.skill then return na.skill < nb.skill end
    return a.node < b.node
end

local function BuildIndexes()
    for key, node in pairs(ns.NODES) do
        node.key = key
        node.prof = node.t == "herb" and 182 or 186
        ns.AddNodeName(node.name, key)
        for _, alt in ipairs(node.alt or {}) do ns.AddNodeName(alt, key) end
        for _, id in ipairs(node.obj or {}) do ns.NodeByObject[id] = key end
        for i, it in ipairs(node.items or {}) do
            local list = ns.ItemSources[it[1]] or {}
            list[#list + 1] = { node = key, pct = it[2], main = i == 1 }
            ns.ItemSources[it[1]] = list
        end
    end
    for _, list in pairs(ns.ItemSources) do table.sort(list, BetterNode) end
    for index, l in ipairs(ns.LEATHER or {}) do
        local list = ns.ItemSources[l[1]] or {}
        list[#list + 1] = { leather = index }
        ns.ItemSources[l[1]] = list
    end
    for index, c in ipairs(ns.CLOTH or {}) do
        local list = ns.ItemSources[c.id] or {}
        list[#list + 1] = { cloth = index }
        ns.ItemSources[c.id] = list
        ns.CLOTH_BY_ID[c.id] = index
        if c.bolt then ns.BOLT_FROM[c.bolt] = { cloth = c.id, per = c.per } end
    end
end

-- O no de um nome (como o jogo escreve) ou nil.
function ns.NodeKeyByName(name)
    local k = Lower(ns.Text(name))
    if not k then return nil end
    local key = ns.NodeByName[k]
    if key then return key end
    -- nomes aprendidos em outros idiomas
    local learned = ns.db and ns.db.learned and ns.db.learned.names
    return learned and learned[k] or nil
end

-- "GameObject-0-<servidor>-<instancia>-<zona>-<entry>-<spawn>" -> entry.
function ns.ObjectEntry(guid)
    guid = ns.Text(guid)
    if not guid then return nil end
    local kind, entry = guid:match("^(%a+)%-[^%-]*%-[^%-]*%-[^%-]*%-[^%-]*%-(%d+)%-")
    if kind ~= "GameObject" then return nil end
    return tonumber(entry)
end

function ns.NodeKeyByGUID(guid)
    local entry = ns.ObjectEntry(guid)
    return entry and ns.NodeByObject[entry] or nil
end

----------------------------------------------------------------------
-- Banco salvo
----------------------------------------------------------------------

local function InitDB()
    if type(CLADAssistenteDB) ~= "table" then CLADAssistenteDB = {} end
    local db = CLADAssistenteDB
    db.version = db.version or DB_VERSION
    if type(db.options) ~= "table" then db.options = {} end
    for k, v in pairs(DEFAULTS) do
        if db.options[k] == nil then db.options[k] = v end
    end
    if type(db.options.minimap) ~= "table" then db.options.minimap = {} end
    if type(db.prices) ~= "table" then db.prices = {} end
    if type(db.learned) ~= "table" then db.learned = {} end
    local l = db.learned
    for _, k in ipairs({ "nodeItems", "nodeLoots", "zones", "skinItems", "skinLoots", "names", "recipes",
        "cloth", "clothMobs", "mobNames", "fish" }) do
        if type(l[k]) ~= "table" then l[k] = {} end
    end
    if type(db.vendor) ~= "table" then db.vendor = {} end -- [itemID] = preco no vendedor (cobre)
    if type(db.chars) ~= "table" then db.chars = {} end
    db.version = DB_VERSION
    ns.db = db
end

function ns.CharKey()
    local name, realm = Safe(UnitFullName, "player")
    if not name then name = Safe(UnitName, "player") end
    realm = realm or Safe(GetRealmName) or "?"
    return tostring(name or "?") .. "-" .. tostring(realm)
end

function ns.CharDB()
    local key = ns.CharKey()
    local c = ns.db.chars[key]
    if type(c) ~= "table" then
        c = {}
        ns.db.chars[key] = c
    end
    if type(c.known) ~= "table" then c.known = {} end
    if type(c.fishRank) ~= "table" then c.fishRank = {} end -- [pericia] = quantas pescarias com ela
    return c
end

----------------------------------------------------------------------
-- Comandos
----------------------------------------------------------------------

local function OnOff(v) return v and "|cff40c040ligado|r" or "|cffe05050desligado|r" end

local function Toggle(option, label)
    ns.db.options[option] = not ns.db.options[option]
    ns.Print(label .. ": " .. OnOff(ns.db.options[option]))
    ns.Send("OPTIONS")
end

local function Help()
    ns.Print("comandos (Criado por CLAD Holland):")
    print("  /clad  -  abre ou fecha a janela")
    print("  /clad panos  -  abre a aba Panos (onde farmar cada pano)")
    print("  /clad alfaiataria  -  abre a aba Alfaiataria (rota, custo e lucro)")
    print("  /clad alquimia  -  abre a aba Alquimia (rota, custo e lucro)")
    print("  /clad ferraria  -  abre a aba Ferraria (rota, custo e lucro)")
    print("  /clad pesca  -  abre a aba Pesca (como treinar, onde pescar, peixes e iscas)")
    print("  /clad precos  -  atualiza os preços dos materiais (com a Casa de Leilões aberta)")
    print("  /clad auto  -  liga/desliga a atualização de preços ao abrir a Casa de Leilões")
    print("  /clad tooltip  -  liga/desliga as linhas nos nós e criaturas")
    print("  /clad itens  -  liga/desliga preço e origem no tooltip dos itens")
    print("  /clad minimap  -  mostra/esconde o botão do minimapa")
    print("  /clad status  -  profissões e dados que o addon tem")
    print("  /clad reset precos confirmar  -  apaga os preços guardados deste reino")
    print("  /clad log  -  resumo do log de erros (/clad log limpar apaga)")
    print("  /clad teste  -  roda o autoteste e grava o resultado no log")
    print("  /clad salvar  -  grava o log no disco agora (recarrega a interface)")
end

-- Resumo do log no chat.
local function LogSummary(rest)
    local s = ns.LogSession and ns.LogSession()
    if not s then
        ns.Print("log indisponível.")
        return
    end
    if rest == "limpar" then
        ns.LogClear()
        ns.Print("log apagado (fica só esta sessão, vazia).")
        return
    end
    local mine, other = 0, 0
    for _, e in ipairs(s.errors or {}) do
        if e.mine then mine = mine + 1 else other = other + 1 end
    end
    ns.Print(format("log desta sessão (desde %s): %d erros do addon, %d de outros addons, %d linhas de rastro.",
        tostring(s.start), mine, other, #(s.trace or {})))
    local shown = 0
    for i = #(s.errors or {}), 1, -1 do
        local e = s.errors[i]
        if e.mine and shown < 3 then
            shown = shown + 1
            print(format("  |cffff6060%s|r x%d  %s", tostring(e.at), e.n or 1, tostring(e.msg):sub(1, 160)))
        end
    end
    if s.selftest then
        print(format("  autoteste: %d ok, %d com erro (%s)", s.selftest.ok or 0, s.selftest.fail or 0, tostring(s.selftest.at)))
    end
    print("  O jogo grava o log no disco ao sair ou com /clad salvar (recarrega a interface).")
end

local function Status()
    ns.Print("status:")
    if ns.RefreshProfessions then ns.RefreshProfessions() end
    for _, id in ipairs({ 182, 186, 393, 197, 171, 356 }) do
        local eff, rank, max, mod = ns.Skill(id)
        if eff then
            print(format("  %s: %d/%d%s", ns.ProfName(id), rank, max or 0, (mod and mod > 0) and format(" (+%d)", mod) or ""))
        else
            print(format("  %s: não aprendida", ns.ProfName(id)))
        end
    end
    local prices = ns.PriceTable and ns.PriceTable() or {}
    local n = 0
    for _ in pairs(prices) do n = n + 1 end
    print(format("  preços guardados neste reino: %d itens", n))
    local recipes = ns.RecipeCount and ns.RecipeCount() or 0
    print(format("  receitas conhecidas pelo addon: %d", recipes))
    local learned = 0
    for _ in pairs(ns.db.learned.nodeLoots) do learned = learned + 1 end
    print(format("  tipos de nó já coletados por você: %d", learned))
    print("  tooltip: " .. OnOff(ns.db.options.tooltip) .. ", itens: " .. OnOff(ns.db.options.tooltipItems)
        .. ", preços ao abrir a Casa de Leilões: " .. OnOff(ns.db.options.autoScan))
end

local function Slash(msg)
    msg = Lower(msg or "") or ""
    local cmd, rest = msg:match("^(%S*)%s*(.-)$")
    if cmd == "" then
        if ns.Toggle then ns.Toggle() end
    elseif cmd == "ajuda" or cmd == "help" or cmd == "?" then
        Help()
    elseif cmd == "panos" or cmd == "pano" or cmd == "cloth" then
        if ns.ShowTab then ns.ShowTab("cloth") end
    elseif cmd == "alfaiataria" or cmd == "alfaiate" or cmd == "tailoring" then
        if ns.ShowTab then ns.ShowTab("tail") end
    elseif cmd == "alquimia" or cmd == "alquimista" or cmd == "alchemy" then
        if ns.ShowTab then ns.ShowTab("alch") end
    elseif cmd == "ferraria" or cmd == "ferreiro" or cmd == "blacksmithing" then
        if ns.ShowTab then ns.ShowTab("smith") end
    elseif cmd == "pesca" or cmd == "pescar" or cmd == "fishing" then
        if ns.ShowTab then ns.ShowTab("fish") end
    elseif cmd == "precos" or cmd == "preços" or cmd == "preco" or cmd == "preço" or cmd == "scan" then
        if ns.ScanPrices then ns.ScanPrices(true) end
    elseif cmd == "auto" then
        Toggle("autoScan", "Atualizar preços ao abrir a Casa de Leilões")
    elseif cmd == "tooltip" then
        Toggle("tooltip", "Linhas nos nós e criaturas")
    elseif cmd == "itens" or cmd == "items" then
        Toggle("tooltipItems", "Preço e origem no tooltip dos itens")
    elseif cmd == "minimap" or cmd == "minimapa" then
        local shown = ns.ToggleMinimapButton and ns.ToggleMinimapButton()
        if shown == nil then
            ns.Print("botão do minimapa indisponível.")
        else
            ns.Print("botão do minimapa: " .. (shown and "visível" or "oculto"))
        end
    elseif cmd == "status" then
        Status()
    elseif cmd == "log" then
        LogSummary(rest)
    elseif cmd == "diag" then
        if ns.Diagnose then
            ns.Diagnose("comando")
            ns.Print("diagnóstico gravado no log (/clad salvar para gravar no disco).")
        end
    elseif cmd == "teste" or cmd == "test" then
        if ns.SelfTest then ns.SelfTest(true) end
    elseif cmd == "salvar" or cmd == "save" then
        ns.Trace("LOG", "salvar pedido pelo jogador")
        ReloadUI()
    elseif cmd == "rastro" then
        Toggle("trace", "Rastro no log")
    elseif cmd == "debug" then
        Toggle("debug", "Modo de depuração")
    elseif cmd == "reset" then
        if rest == "precos confirmar" or rest == "preços confirmar" then
            if ns.ResetPrices then ns.ResetPrices() end
            ns.Print("preços deste reino apagados.")
        else
            ns.Print("para apagar os preços deste reino: /clad reset precos confirmar")
        end
    else
        Help()
    end
end

SLASH_CLADASSISTENTE1 = "/clad"
SLASH_CLADASSISTENTE2 = "/cladassistente"
SLASH_CLADASSISTENTE3 = "/assistente"
SlashCmdList.CLADASSISTENTE = Slash

-- Clique no icone do addon no compartimento de addons do minimapa.
function CLADAssistente_OnAddonCompartmentClick()
    if ns.Toggle then ns.Toggle() end
end

----------------------------------------------------------------------
-- Inicio
----------------------------------------------------------------------

ns.On("ADDON_LOADED", function(name)
    if name ~= ADDON then return end
    InitDB()
    BuildIndexes()
    local nodes, objects = 0, 0
    for _ in pairs(ns.NODES) do nodes = nodes + 1 end
    for _ in pairs(ns.NodeByObject) do objects = objects + 1 end
    ns.Trace("LOAD", "dados: %d nós, %d ids de objeto, %d couros, %d panos, %d itens com origem",
        nodes, objects, #(ns.LEATHER or {}), #(ns.CLOTH or {}),
        (function() local n = 0 for _ in pairs(ns.ItemSources) do n = n + 1 end return n end)())
    ns.Send("LOADED")
end)

ns.On("PLAYER_LOGIN", function()
    if not ns.db then
        InitDB()
        BuildIndexes()
    end
    if ns.InstallMinimapButton then
        ns.Trace("LOAD", "botão do minimapa: %s", tostring(ns.InstallMinimapButton()))
    end
    if ns.InstallTooltip then ns.InstallTooltip() end
    ns.Send("LOGIN")
end)
