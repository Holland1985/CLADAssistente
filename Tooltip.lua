-- CLAD Assistente: linhas nos tooltips.
--
-- Poucas e curtas, sem o nome do addon: a cor diz a dificuldade e os detalhes
-- (media de precos, cores, usos, todos os lugares) ficam na janela.
--   * Ponto dourado do minimapa (rastrear ervas / minerais) e no no mundo:
--     "Herborismo 150", na cor da dificuldade, e quanto falta. O jogo mostra o
--     nome do no do minimapa (GameTooltip:SetMinimapMouseover, a cada quadro
--     enquanto o mouse esta no minimapa). No mundo, tambem o preco do item
--     principal.
--   * Criatura esfolavel (cadaver com "Skinnable", ou fera viva se voce
--     esfola): a pericia de Esfolamento exigida pelo nivel dela.
--   * Itens de coleta, panos e peixes: preco no leilao e de onde vem.
-- Tudo pelo TooltipDataProcessor do jogo; textos secretos sao ignorados.

local _, ns = ...

local Safe, Text, Plain = ns.Safe, ns.Text, ns.Plain

local TYPES = Enum and Enum.TooltipDataType or {}
local T_ITEM = TYPES.Item or 0
local T_UNIT = TYPES.Unit or 2
local T_CORPSE = TYPES.Corpse or 3
local T_OBJECT = TYPES.Object or 4
local T_MINIMAP = TYPES.MinimapMouseover or 21

-- "Beast" no cliente de cada idioma.
local BEAST = {
    ["Beast"] = true, ["Fera"] = true, ["Wildtier"] = true, ["Bête"] = true,
    ["Bestia"] = true, ["Животное"] = true, ["야수"] = true, ["野兽"] = true, ["野獸"] = true,
}

local function Strip(s)
    s = s:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    s = s:gsub("%s*%(%d+%)%s*$", "")
    return s
end

-- Os nomes de nos em um texto do tooltip (pode ter varios, um por linha).
local function NodesInText(text, out, seen)
    text = Text(text)
    if not text then return end
    for part in (text:gsub("|n", "\n") .. "\n"):gmatch("(.-)\n") do
        local name = Strip(part)
        local key = ns.NodeKeyByName(name)
        if key and not seen[key] then
            seen[key] = true
            out[#out + 1] = { key = key, name = name }
        end
    end
end

local function DataLines(data)
    local lines = type(data) == "table" and data.lines
    return type(lines) == "table" and lines or {}
end

-- Rastro para o log: so textos novos, no maximo `max` por tipo de rastro
-- (o tooltip do minimapa e refeito a cada quadro). Os tooltips do autoteste
-- sao sinteticos: entram no rastro marcados "(teste)" e nao gastam o limite
-- nem a lista de textos ja vistos, para nao esconder os de verdade.
local traced, tracedCount = {}, {}
local testing = false
local function TraceNew(kind, max, text, fmt, ...)
    if not ns.Trace then return end
    if testing then
        ns.Trace("TIP", "(teste) " .. fmt, ...)
        return
    end
    local key = kind .. ":" .. tostring(text)
    if traced[key] then return end
    traced[key] = true
    tracedCount[kind] = (tracedCount[kind] or 0) + 1
    if tracedCount[kind] > max then return end
    ns.Trace("TIP", fmt, ...)
end

-- Contador do log, so quando o texto muda (o minimapa chama a cada quadro).
local lastSample = {}
local function CountChange(kind, sample, key)
    if testing or not ns.Count then return end
    if lastSample[kind] == sample then return end
    lastSample[kind] = sample
    ns.Count(key)
end

local function IsSecret(v)
    if not issecretvalue then return false end
    local ok, secret = pcall(issecretvalue, v)
    return ok and secret == true
end

local function FirstLine(data, tooltip)
    local lines = DataLines(data)
    local first = lines[1] and Text(lines[1].leftText)
    if not first and tooltip and tooltip.GetName then
        local name = tooltip:GetName()
        local fs = name and _G[name .. "TextLeft1"]
        first = fs and fs.GetText and Text(fs:GetText())
    end
    return first and Strip(first):sub(1, 80) or nil
end

----------------------------------------------------------------------
-- Linhas
----------------------------------------------------------------------

-- "Herborismo 150" na cor da dificuldade; se ainda nao da, quanto falta.
-- name: o no, quando ha mais de um possivel.
local function AddReqLine(tooltip, prof, req, name)
    local skill = ns.Skill(prof)
    local text = format("%s %d", ns.ProfName(prof), req)
    if name then text = name .. ": " .. text end
    if skill and skill < req then
        text = text .. format(req - skill == 1 and " (falta %d)" or " (faltam %d)", req - skill)
    end
    local d = ns.DIFF[ns.GatherColor(req, skill)]
    tooltip:AddLine(text, d.r, d.g, d.b)
end

local function AddNodeLine(tooltip, key, withName)
    local node = ns.NODES[key]
    if node then AddReqLine(tooltip, node.prof, node.skill, withName) end
end

-- Rotulo apagado a esquerda, valor a direita.
local function AddInfo(tooltip, label, value)
    tooltip:AddDoubleLine(label, value, 0.6, 0.6, 0.6, 1, 1, 1)
end

local function MainItem(key)
    local node = ns.NODES[key]
    local first = node and node.items and node.items[1]
    if first then return first[1] end
    local learned = ns.LearnedNodeItems(key)
    return learned[1] and learned[1][1] or nil
end

-- O menor preco no leilao; a idade so aparece quando passa de um dia.
local OLD_PRICE = 86400
local function AddPriceLine(tooltip, itemID)
    local p = itemID and ns.PriceInfo(itemID)
    if not p or not p.min then return false end
    local old = p.t and time() - p.t >= OLD_PRICE
    AddInfo(tooltip, old and format("Leilão (%s)", ns.Ago(p.t)) or "Leilão", ns.Money(p.min))
    return true
end

----------------------------------------------------------------------
-- Minimapa pela posicao
----------------------------------------------------------------------
-- No Forever o nome do ponto do minimapa chega como texto secreto: o jogo
-- mostra, mas nenhum addon consegue ler. Entao o addon descobre o no pela
-- posicao: calcula onde o mouse esta no mundo (centro do minimapa, raio de
-- visao em jardas, a sua posicao no mapa e, com o minimapa girando, para
-- onde voce olha) e procura ali os pontos de spawn conhecidos
-- (Data/Spawns.lua), so do tipo que voce rastreia (Find Herbs / Find
-- Minerals). Varios tipos nascem no mesmo lugar (estanho, prata e ferro, por
-- exemplo): ai aparecem todos, o mais perto primeiro.

local VIEW_OUTDOOR = { [0] = 233.33, 200, 166.67, 133.33, 100, 66.67 } -- jardas do centro a borda
local VIEW_INDOOR = { [0] = 150, 120, 90, 60, 40, 25 }
-- (medido no jogo em 29/11: num minimapa de 398 px, o mouse sobre o ponto
-- ficava a 10-22 jardas do ponto de spawn - o ponto e largo e o spawn
-- guardado nao e o lugar exato do no)
local DOT_PX = 10       -- raio de um ponto no minimapa, em pixels
local SLACK_YARDS = 12  -- folga: coordenadas arredondadas, no um pouco fora do ponto
local SAME_YARDS = 4    -- outro tipo a ate tanto do mais perto tambem pode ser
local MAX_SHOWN = 3
local FIND = { [2383] = "herb", [2580] = "ore" } -- Find Herbs, Find Minerals

local function ViewRadius()
    local r = C_Minimap and C_Minimap.GetViewRadius and tonumber((Safe(C_Minimap.GetViewRadius)))
    if r and r > 0 then return r, true end
    local zoom = Minimap and Minimap.GetZoom and tonumber((Safe(Minimap.GetZoom, Minimap))) or 0
    local indoors = IsIndoors and Safe(IsIndoors)
    local list = (indoors and indoors ~= 0) and VIEW_INDOOR or VIEW_OUTDOOR
    return list[math.max(0, math.min(5, math.floor(zoom)))] or 150, false
end

-- O que o minimapa rastreia: { herb = ligado, ore = ligado }, ou nil se nao
-- deu para ler (ai vale tudo). Lido no maximo uma vez por segundo.
local trackingAt, trackingCache = -10, nil
local function Tracking()
    local now = GetTime()
    if now - trackingAt < 1 then return trackingCache end
    trackingAt, trackingCache = now, nil
    local C = C_Minimap
    if not (C and C.GetNumTrackingTypes and C.GetTrackingInfo) then return nil end
    local n = tonumber((Safe(C.GetNumTrackingTypes))) or 0
    if n <= 0 then return nil end
    local names = {}
    for id, kind in pairs(FIND) do
        local name = C_Spell and C_Spell.GetSpellName and Text(Safe(C_Spell.GetSpellName, id))
        if name then names[name] = kind end
    end
    local out = { herb = false, ore = false }
    for i = 1, n do
        local a, _, c, _, _, f = Safe(C.GetTrackingInfo, i)
        local name, active, spellID
        if type(a) == "table" then
            name, active, spellID = Text(a.name), Plain(a.active), tonumber(Plain(a.spellID))
        else
            name, active, spellID = Text(a), c, tonumber(f)
        end
        local kind = (spellID and FIND[spellID]) or (name and names[name])
        if kind and active and active ~= 0 then out[kind] = true end
    end
    trackingCache = out
    return out
end

-- Tamanho do mapa no mundo, em jardas: { we = leste-oeste, ns = norte-sul }.
local mapSizes = {}
local function MapSize(mapID)
    local cached = mapSizes[mapID]
    if cached ~= nil then return cached or nil end
    local size = false
    if C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D then
        local c1, a = Safe(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(0, 0))
        local c2, b = Safe(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(1, 1))
        if c1 and c1 == c2 and type(a) == "table" and type(b) == "table" and a.GetXY and b.GetXY then
            local okA, ax, ay = pcall(a.GetXY, a)
            local okB, bx, by = pcall(b.GetXY, b)
            if okA and okB then
                ax, ay, bx, by = tonumber(Plain(ax)), tonumber(Plain(ay)), tonumber(Plain(bx)), tonumber(Plain(by))
                -- (o x do mundo aponta para o norte e o y para o oeste)
                if ax and ay and bx and by and ax ~= bx and ay ~= by then
                    size = { we = math.abs(by - ay), ns = math.abs(bx - ax) }
                end
            end
        end
    end
    if not size and C_Map and C_Map.GetMapWorldSize then
        local w, h = Safe(C_Map.GetMapWorldSize, mapID)
        w, h = tonumber(w), tonumber(h)
        if w and h and w > 0 and h > 0 then size = { we = w, ns = h } end
    end
    mapSizes[mapID] = size
    return size or nil
end

-- Voce no mapa (0..1), ou nil.
local function PlayerPos(mapID)
    if not (C_Map and C_Map.GetPlayerMapPosition) then return nil end
    local v = Safe(C_Map.GetPlayerMapPosition, mapID, "player")
    if type(v) ~= "table" then return nil end
    local x, y
    if v.GetXY then
        local ok, a, b = pcall(v.GetXY, v)
        if ok then x, y = a, b end
    else
        x, y = v.x, v.y
    end
    x, y = tonumber(Plain(x)), tonumber(Plain(y))
    if not (x and y) or (x == 0 and y == 0) then return nil end
    return x, y
end

-- Os pontos de spawn de um mapa (os da base e os que voce aprendeu
-- colhendo), decodificados uma vez.
local zoneSpots = {} -- [mapID] = { x = {}, y = {}, key = {} } ou false
local function ZoneSpots(mapID)
    local cached = zoneSpots[mapID]
    if cached ~= nil then return cached or nil end
    local out = { x = {}, y = {}, key = {} }
    local function AddAll(byKind)
        if type(byKind) ~= "table" then return end
        for key, s in pairs(byKind) do
            if ns.NODES[key] and type(s) == "string" then
                for i = 1, #s - 3, 4 do
                    local x, y = tonumber(s:sub(i, i + 1), 32), tonumber(s:sub(i + 2, i + 3), 32)
                    if x and y then
                        local n = #out.x + 1
                        out.x[n], out.y[n], out.key[n] = x / 1000, y / 1000, key
                    end
                end
            end
        end
    end
    AddAll(ns.SPOTS and ns.SPOTS[mapID])
    local learned = ns.db and ns.db.learned and ns.db.learned.spots
    AddAll(type(learned) == "table" and learned[mapID] or nil)
    if #out.x == 0 then out = false end
    zoneSpots[mapID] = out
    return out or nil
end

ns.ZoneSpots = ZoneSpots

-- 0..1 em dois digitos de base 32 (milesimos), como em Data/Spawns.lua.
local B32 = "0123456789abcdefghijklmnopqrstuv"
local function Encode(v)
    v = math.max(0, math.min(1000, math.floor(v * 1000 + 0.5)))
    local hi, lo = math.floor(v / 32), v % 32
    return B32:sub(hi + 1, hi + 1) .. B32:sub(lo + 1, lo + 1)
end
function ns.EncodeSpot(x, y) return Encode(x) .. Encode(y) end

-- Um lugar onde voce colheu um no (Learn.lua): vira ponto de spawn do mapa
-- se nao houver outro do mesmo tipo a menos de LEARN_YARDS jardas. Fica em
-- ns.db.learned.spots[mapID][tipo], no formato de Data/Spawns.lua.
local LEARN_YARDS = 15
function ns.LearnSpot(mapID, kind, x, y)
    if not (mapID and kind and x and y and ns.NODES[kind] and ns.db) then return false end
    local size = MapSize(mapID)
    if not size then return false end
    local spots = ZoneSpots(mapID)
    if spots then
        -- (ja conhecido: devolve tambem a distancia ate ele, para o log)
        local best2
        for i = 1, #spots.x do
            if spots.key[i] == kind then
                local de, dn = (spots.x[i] - x) * size.we, (spots.y[i] - y) * size.ns
                local d2 = de * de + dn * dn
                if not best2 or d2 < best2 then best2 = d2 end
            end
        end
        if best2 and best2 <= LEARN_YARDS * LEARN_YARDS then return false, math.sqrt(best2) end
    end
    local learned = ns.db.learned
    if type(learned.spots) ~= "table" then learned.spots = {} end
    local byKind = learned.spots[mapID]
    if type(byKind) ~= "table" then
        byKind = {}
        learned.spots[mapID] = byKind
    end
    byKind[kind] = (byKind[kind] or "") .. ns.EncodeSpot(x, y)
    zoneSpots[mapID] = nil
    return true
end

-- Para Learn.lua: voce no mapa.
function ns.PlayerMapPosition(mapID) return PlayerPos(mapID) end

-- (pura) O lugar do mapa sob o mouse. dx, dy: pixels do mouse a partir do
-- centro do minimapa (direita, cima); half: metade da largura do minimapa;
-- radius: jardas do centro a borda; facing: para onde voce olha (radianos,
-- 0 = norte, cresce para o oeste), so com o minimapa girando; px, py: voce no
-- mapa; size: jardas do mapa. Devolve x, y no mapa e jardas por pixel.
function ns.MinimapToMap(dx, dy, half, radius, facing, px, py, size)
    local ypp = radius / half
    local east, north = dx * ypp, dy * ypp
    if facing then
        local c, s = math.cos(facing), math.sin(facing)
        east, north = east * c - north * s, east * s + north * c
    end
    return px + east / size.we, py - north / size.ns, ypp
end

-- Os tipos de no com ponto de spawn a ate `tolerance` jardas de (x, y) no
-- mapa, o mais perto primeiro: { { key =, d = jardas }, ... }; e o tipo e a
-- distancia do ponto mais perto de todos, mesmo longe (para o log).
-- types: { herb =, ore = } ou nil (todos); maxShown: quantos tipos no maximo.
function ns.SpotsNear(mapID, x, y, size, tolerance, types, maxShown)
    local spots = ZoneSpots(mapID)
    if not spots then return {}, nil, nil end
    local best = {}
    local nearKey, nearD2
    local tol2 = tolerance * tolerance
    for i = 1, #spots.x do
        local key = spots.key[i]
        if not types or types[ns.NODES[key].t] then
            local de = (spots.x[i] - x) * size.we
            local dn = (spots.y[i] - y) * size.ns
            local d2 = de * de + dn * dn
            if not nearD2 or d2 < nearD2 then nearKey, nearD2 = key, d2 end
            if d2 <= tol2 and (not best[key] or d2 < best[key]) then best[key] = d2 end
        end
    end
    local list = {}
    for key, d2 in pairs(best) do list[#list + 1] = { key = key, d = math.sqrt(d2) } end
    table.sort(list, function(a, b)
        if a.d ~= b.d then return a.d < b.d end
        return ns.NODES[a.key].skill < ns.NODES[b.key].skill
    end)
    local out = {}
    for _, e in ipairs(list) do
        if e.d <= list[1].d + SAME_YARDS and #out < (maxShown or MAX_SHOWN) then out[#out + 1] = e end
    end
    return out, nearKey, nearD2 and math.sqrt(nearD2) or nil
end

-- O que esta sob o mouse no minimapa, pela posicao: { list = (como
-- SpotsNear), nearKey, nearD, tolerance, mapID, x, y }, ou nil e o motivo.
local lastIn, lastOut = {}, nil
local function MinimapByPosition()
    local mm = Minimap
    if not (mm and mm.GetCenter and mm.GetWidth and mm.GetEffectiveScale and GetCursorPosition) then
        return nil, "sem minimapa"
    end
    if IsInInstance and Safe(IsInInstance) == true then return nil, "dentro de instância" end
    local types = Tracking()
    if types and not types.herb and not types.ore then return nil, "sem rastrear ervas nem minérios" end
    local mapID = ns.CurrentMapID()
    if not mapID then return nil, "sem mapa" end
    local size = MapSize(mapID)
    if not size then return nil, "sem o tamanho do mapa " .. mapID end
    local px, py = PlayerPos(mapID)
    if not px then return nil, "sem a sua posição" end
    local scale = mm:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    local mx, my = mm:GetCenter()
    local w = mm:GetWidth()
    if not (scale and scale > 0 and cx and cy and mx and my and w and w > 0) then
        return nil, "sem as medidas do minimapa"
    end
    local radius = ViewRadius()
    local facing
    if GetCVarBool and GetCVarBool("rotateMinimap") then
        facing = GetPlayerFacing and tonumber((Safe(GetPlayerFacing)))
        if not facing then return nil, "minimapa girando sem a sua direção" end
    end
    local dx, dy = cx / scale - mx, cy / scale - my
    -- (a mesma entrada do quadro anterior: a mesma resposta)
    if lastOut and lastIn[1] == dx and lastIn[2] == dy and lastIn[3] == px and lastIn[4] == py
        and lastIn[5] == radius and lastIn[6] == facing and lastIn[7] == mapID then
        return lastOut
    end
    local x, y, ypp = ns.MinimapToMap(dx, dy, w / 2, radius, facing, px, py, size)
    local tolerance = DOT_PX * ypp + SLACK_YARDS
    local list, nearKey, nearD = ns.SpotsNear(mapID, x, y, size, tolerance, types)
    local used = mapID
    -- (pontos de caverna ou subzona podem estar no mapa menor)
    if #list == 0 and C_Map and C_Map.GetBestMapForUnit then
        local best = Safe(C_Map.GetBestMapForUnit, "player")
        if best and best ~= mapID and ZoneSpots(best) then
            local bsize = MapSize(best)
            local bx, by = PlayerPos(best)
            if bsize and bx then
                local x2, y2, ypp2 = ns.MinimapToMap(dx, dy, w / 2, radius, facing, bx, by, bsize)
                local l2, k2, d2 = ns.SpotsNear(best, x2, y2, bsize, DOT_PX * ypp2 + SLACK_YARDS, types)
                if #l2 > 0 then list, nearKey, nearD, used, x, y = l2, k2, d2, best, x2, y2 end
            end
        end
    end
    lastIn = { dx, dy, px, py, radius, facing, mapID }
    lastOut = {
        list = list, nearKey = nearKey, nearD = nearD, tolerance = tolerance, mapID = used, x = x, y = y,
        px = px, py = py, radius = radius,
    }
    return lastOut
end

-- Retrato para o log (Diag.lua e /clad diag): o que a conta da posicao usa.
function ns.MinimapProbe()
    local t = Tracking()
    local mapID = ns.CurrentMapID()
    local size = mapID and MapSize(mapID)
    local px, py
    if mapID then px, py = PlayerPos(mapID) end
    local radius, fromGame = ViewRadius()
    local spots = mapID and ZoneSpots(mapID)
    local mm = Minimap
    return format("raio %.0f jardas (%s); minimapa %s px; rastreio: ervas %s, minérios %s; mapa %s %s; você %s; "
        .. "pontos de spawn no mapa: %d; girando: %s",
        radius, fromGame and "C_Minimap" or "pelo zoom",
        mm and mm.GetWidth and format("%.0f", mm:GetWidth()) or "?",
        t and tostring(t.herb) or "?", t and tostring(t.ore) or "?",
        tostring(mapID), size and format("%.0f x %.0f jardas", size.we, size.ns) or "sem tamanho",
        px and format("%.3f, %.3f", px, py) or "sem posição",
        spots and #spots.x or 0, tostring(GetCVarBool and GetCVarBool("rotateMinimap") or false))
end

-- Linhas pela posicao (o nome do ponto nao pode ser lido).
local function OnMinimapByPosition(tooltip)
    local res, why = MinimapByPosition()
    if res and #res.list > 0 then
        local parts = {}
        for _, e in ipairs(res.list) do
            AddNodeLine(tooltip, e.key, #res.list > 1 and ns.NODES[e.key].name or nil)
            parts[#parts + 1] = format("%s a %.0f", e.key, e.d)
        end
        CountChange("minimap-pos", res.list[1].key, "minimapa: nó pela posição")
        TraceNew("minimap-pos", 30, res.list[1].key .. "#" .. #res.list,
            "minimapa pela posição: %s jardas (tolerância %.0f; mapa %s em %.3f, %.3f; você %.3f, %.3f; raio %.0f)",
            table.concat(parts, ", "), res.tolerance, tostring(res.mapID), res.x, res.y, res.px, res.py, res.radius)
        return true
    end
    local reason = why
    if not reason then
        reason = format("nenhum ponto a menos de %.0f jardas (mais perto: %s a %s jardas; mapa %s em %.3f, %.3f; "
            .. "você %.3f, %.3f; raio %.0f)", res.tolerance, tostring(res.nearKey),
            res.nearD and format("%.0f", res.nearD) or "?", tostring(res.mapID), res.x, res.y, res.px, res.py, res.radius)
    end
    CountChange("minimap-pos", why or ("longe:" .. tostring(res.nearKey)),
        why and ("minimapa: posição não deu (" .. why .. ")") or "minimapa: sem ponto de spawn sob o mouse")
    TraceNew("minimap-nopos", 20, why or (tostring(res.nearKey) .. ":" .. math.floor((res.nearD or 0) / 10)),
        "minimapa sem nó pela posição: %s", reason)
    return false
end

-- Minimapa: um ou mais nos.
local function OnMinimap(tooltip, data)
    if not ns.db.options.tooltip then return false end
    local lines = DataLines(data)
    local found, seen = {}, {}
    local secret = false
    for _, line in ipairs(lines) do
        if IsSecret(line.leftText) then secret = true end
        NodesInText(line.leftText, found, seen)
    end
    local raw = lines[1] and Text(lines[1].leftText)
    if #found == 0 then
        -- (sem dados: le as linhas do proprio tooltip)
        local name = tooltip.GetName and tooltip:GetName()
        local fs = name and _G[name .. "TextLeft1"]
        if fs and fs.GetText then
            local text = fs:GetText()
            if IsSecret(text) then secret = true end
            raw = raw or Text(text)
            NodesInText(text, found, seen)
        end
    end
    local sample = raw and raw:gsub("\n", " | "):sub(1, 120) or (secret and "<secreto>" or "?")
    if #found == 0 then
        CountChange("minimap", sample, raw and "minimapa: texto sem nó" or (secret and "minimapa: texto secreto" or "minimapa: vazio"))
        TraceNew("minimap-none", 20, sample .. "#" .. #lines, "minimapa sem nó reconhecido: '%s' (%d linhas%s)",
            sample, #lines, secret and ", secreto" or "")
        -- (ha um ponto sob o mouse, mas o nome nao pode ser lido: pela posicao)
        if #lines > 0 and not raw and not testing then return OnMinimapByPosition(tooltip) end
        return false
    end
    CountChange("minimap", sample, "minimapa: com nó")
    local keys = {}
    for _, f in ipairs(found) do
        AddNodeLine(tooltip, f.key, #found > 1 and f.name or nil)
        keys[#keys + 1] = f.key
    end
    TraceNew("minimap", 40, sample, "minimapa: '%s' -> %s", sample, table.concat(keys, ", "))
    return true
end

-- No no mundo.
local function OnObject(tooltip, data)
    if not ns.db.options.tooltip then return false end
    local guid = type(data) == "table" and Text(data.guid) or nil
    local key = ns.NodeKeyByGUID(guid)
    local how = key and "guid" or nil
    local first = FirstLine(data, tooltip)
    if not key then
        key = first and ns.NodeKeyByName(first)
        how = key and "nome" or nil
    end
    if not key then
        if type(data) == "table" and Plain(data.type) == T_OBJECT then
            CountChange("object", tostring(first), "objeto: sem nó")
            TraceNew("object-none", 20, first, "objeto sem nó: '%s' guid=%s", tostring(first), tostring(guid))
        end
        return false
    end
    CountChange("object", tostring(first), "objeto: nó por " .. how)
    TraceNew("object", 30, first, "objeto: '%s' -> %s (por %s, guid=%s)", tostring(first), key, how, tostring(guid))
    AddNodeLine(tooltip, key)
    AddPriceLine(tooltip, MainItem(key))
    return true
end

-- Criatura: Esfolamento.
local function OnUnit(tooltip, data)
    if not ns.db.options.tooltip then return false end
    local unit
    if tooltip.GetUnit then
        local ok, _, u = pcall(tooltip.GetUnit, tooltip)
        unit = ok and Text(u) or nil
    end
    unit = unit or "mouseover"
    if Safe(UnitExists, unit) ~= true then return false end
    if Safe(UnitIsPlayer, unit) == true then return false end

    local skinnable = false
    local mark = Text(UNIT_SKINNABLE_LEATHER)
    if mark then
        for _, line in ipairs(DataLines(data)) do
            if Text(line.leftText) == mark then
                skinnable = true
                break
            end
        end
    end
    local skill = ns.Skill(ns.SKINNING)
    if not skinnable then
        if not skill then return false end
        if Safe(UnitIsDead, unit) == true then return false end
        local creature = Text(Safe(UnitCreatureType, unit))
        if not creature or not BEAST[creature] then return false end
    end
    local level = tonumber(Safe(UnitLevel, unit))
    if not level then return false end
    if level <= 0 then level = 63 end -- caveira: chefe
    local req = ns.SkinReq(level)
    local color = ns.GatherColor(req, skill)
    CountChange("unit", tostring(Text(Safe(UnitName, unit))) .. level,
        skinnable and "criatura: esfolável" or "criatura: fera viva")
    TraceNew("unit", 15, tostring(level) .. tostring(skinnable), "criatura nível %d (esfolável: %s) -> Esfolamento %d, %s",
        level, tostring(skinnable), req, color)
    AddReqLine(tooltip, ns.SKINNING, req)
    return true
end

local CLOTH_FROM = { spider = "aranhas", demon = "sátiros e demônios" } -- (os outros: humanoides)

-- De onde o item vem: rotulo e valor de uma linha; nil se nao e de coleta.
local function SourceInfo(itemID)
    local s = ns.ItemSources[itemID] and ns.ItemSources[itemID][1]
    if s and s.node then
        local node = ns.NODES[s.node]
        local value = ns.Colored(ns.GatherColor(node.skill, ns.Skill(node.prof)), node.skill)
        -- (o que vem de brinde diz de que no: Swiftthistle, as gemas)
        if not s.main then value = node.name .. " " .. value end
        return ns.ProfName(node.prof), value
    elseif s and s.leather then
        local l = ns.LEATHER[s.leather]
        return ns.ProfName(ns.SKINNING), format("nível %d a %d", l[2], l[3])
    elseif s and s.cloth then
        local c = ns.CLOTH[s.cloth]
        if c.kind == "craft" then return "Alfaiataria", "2 Felcloth" end
        return "Cai de", format("%s, nível %d a %d", CLOTH_FROM[c.kind] or "humanoides", c.min, c.max)
    end
    if ns.FISH and ns.FISH[itemID] and ns.FishZones then
        local best = ns.FishZones(itemID)[1]
        if ns.FishBiting(itemID) == false then return "Pesca", "não morde agora" end
        if best then return "Pesca", ns.FishZoneName(best.map) end
    end
    return nil
end

-- Item: preco e origem (coleta, pano ou pesca).
local function OnItem(tooltip, data)
    if not ns.db.options.tooltipItems then return false end
    local itemID = type(data) == "table" and tonumber(Plain(data.id)) or nil
    if not itemID and tooltip.GetItem then
        local ok, _, link = pcall(tooltip.GetItem, tooltip)
        itemID = ok and ns.ItemIDFromLink(link) or nil
    end
    if not itemID or not ns.IsTracked(itemID) then return false end
    TraceNew("item", 10, itemID, "item %d: preço %s, usado em %d receitas", itemID,
        tostring(ns.PriceValue(itemID)), #ns.UsesOf(itemID))
    local added = AddPriceLine(tooltip, itemID)
    local label, value = SourceInfo(itemID)
    if label then AddInfo(tooltip, label, value) end
    return added or label ~= nil
end

----------------------------------------------------------------------
-- Instalacao
----------------------------------------------------------------------

local function Allowed(tooltip)
    if not tooltip or not tooltip.AddLine then return false end
    if tooltip.IsForbidden and tooltip:IsForbidden() then return false end
    return tooltip == GameTooltip or tooltip == ItemRefTooltip
end

-- Os campos de um TooltipData, para o rastro ("guid=... id=... lines=#2").
local function Fields(data)
    local parts = {}
    for k, v in pairs(data) do
        local shown
        if IsSecret(v) then
            shown = "<secreto>"
        elseif type(v) == "table" then
            shown = k == "lines" and ("#" .. #v) or "{}"
        else
            shown = tostring(v):sub(1, 60)
        end
        parts[#parts + 1] = tostring(k) .. "=" .. shown
    end
    table.sort(parts)
    return table.concat(parts, " ")
end

local fieldsTraced = {}

local function PostCall(tooltip, data)
    testing = false -- (um autoteste que parou no meio nao deixa a marca ligada)
    if not ns.db or not Allowed(tooltip) then return end
    local kind = type(data) == "table" and Plain(data.type) or nil
    if kind ~= nil then
        TraceNew("type", 30, kind, "primeiro tooltip do tipo %s: '%s'", tostring(kind), tostring(FirstLine(data, tooltip)))
        -- (os campos dos primeiros tooltips de no com texto: o jogo pode dar o
        -- id do objeto, que vale em qualquer idioma)
        if (kind == T_OBJECT or kind == T_MINIMAP) and (fieldsTraced[kind] or 0) < 2 and #DataLines(data) > 0 then
            fieldsTraced[kind] = (fieldsTraced[kind] or 0) + 1
            ns.Trace("TIP", "campos do tooltip tipo %s: %s", tostring(kind), Fields(data))
        end
    end
    local added
    if kind == T_MINIMAP then
        added = OnMinimap(tooltip, data)
    elseif kind == T_ITEM then
        added = OnItem(tooltip, data)
    elseif kind == T_UNIT then
        added = OnUnit(tooltip, data)
    elseif kind == T_OBJECT or kind == T_CORPSE or kind == nil then
        added = OnObject(tooltip, data)
    end
    if added and tooltip.Show then tooltip:Show() end
end

local function SafePostCall(tooltip, data)
    ns.Protected("tooltip", PostCall, tooltip, data)
end

-- Para o autoteste (Diag.lua): as funcoes de cada tipo de tooltip, com o
-- rastro marcado "(teste)".
local function AsTest(fn)
    return function(...)
        testing = true
        local a, b = fn(...)
        testing = false
        return a, b
    end
end
ns.TooltipTest = { minimap = AsTest(OnMinimap), object = AsTest(OnObject), item = AsTest(OnItem), unit = AsTest(OnUnit) }

local installed = false

function ns.InstallTooltip()
    if installed then return end
    installed = true
    local P = TooltipDataProcessor
    if P and P.AddTooltipPostCall then
        if P.AllTypes then
            if pcall(P.AddTooltipPostCall, P.AllTypes, SafePostCall) then
                ns.Trace("LOAD", "tooltip: TooltipDataProcessor (todos os tipos); MinimapMouseover=%s Object=%s",
                    tostring(T_MINIMAP), tostring(T_OBJECT))
                return
            end
        end
        for _, t in ipairs({ T_ITEM, T_UNIT, T_CORPSE, T_OBJECT, T_MINIMAP }) do
            pcall(P.AddTooltipPostCall, t, SafePostCall)
        end
        ns.Trace("LOAD", "tooltip: TooltipDataProcessor por tipo")
        return
    end
    ns.Trace("LOAD", "tooltip: sem TooltipDataProcessor, usando ganchos do GameTooltip")
    -- clientes sem TooltipDataProcessor
    if GameTooltip and GameTooltip.HookScript then
        pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetItem", function(self) SafePostCall(self, { type = T_ITEM }) end)
        pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetUnit", function(self) SafePostCall(self, { type = T_UNIT }) end)
        pcall(GameTooltip.HookScript, GameTooltip, "OnShow", function(self)
            local owner = self.GetOwner and self:GetOwner()
            if owner == Minimap then
                SafePostCall(self, { type = T_MINIMAP })
            elseif not (self.GetItem and select(2, self:GetItem())) and not (self.GetUnit and select(2, self:GetUnit())) then
                SafePostCall(self, nil)
            end
        end)
    end
end
