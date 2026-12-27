-- CLAD Assistente: onde farmar.
--
-- Ervas e minerios: para cada mapa, soma os pontos de spawn dos nos que a
-- pericia atual ja coleta e que ainda sobem a pericia, pesados pela cor
-- (laranja 1, amarelo 0,6, verde 0,15; cinza e vermelho nao contam). Os mapas
-- com a maior soma vem primeiro. Mapas onde voce mesmo coletou o no tambem
-- entram (Learn.lua).
-- Esfolamento: para cada mapa, a parte da faixa de niveis do mapa em que as
-- criaturas ainda sobem a pericia, pesada pela cor.

local _, ns = ...

local W = ns.DIFF_WEIGHT

-- Pontos de spawn conhecidos de um no: { [mapID] = n } (com os aprendidos).
function ns.NodeSpawns(key)
    local out = {}
    for mapID, n in pairs(ns.SPAWNS and ns.SPAWNS[key] or {}) do out[mapID] = n end
    -- (um mapa so visto por voce conta como 1 ponto)
    for mapID in pairs(ns.LearnedZones(key)) do
        if not out[mapID] then out[mapID] = 1 end
    end
    return out
end

-- Mapas de um no, do mais cheio ao mais vazio: { { mapID, n, learned }, ... }
function ns.NodeZones(key)
    local list = {}
    local learned = ns.LearnedZones(key)
    for mapID, n in pairs(ns.NodeSpawns(key)) do
        list[#list + 1] = { mapID = mapID, n = n, learned = learned[mapID] }
    end
    table.sort(list, function(a, b)
        if a.n ~= b.n then return a.n > b.n end
        return a.mapID < b.mapID
    end)
    return list
end

-- Os nos de um tipo ("herb" ou "ore"), da menor para a maior pericia.
function ns.NodesOfType(t)
    local list = {}
    for key, node in pairs(ns.NODES) do
        if node.t == t then list[#list + 1] = key end
    end
    table.sort(list, function(a, b)
        local na, nb = ns.NODES[a], ns.NODES[b]
        if na.skill ~= nb.skill then return na.skill < nb.skill end
        return na.name < nb.name
    end)
    return list
end

-- O proximo no novo (pericia maior que a atual) de um tipo.
function ns.NextNode(t, skill)
    local best
    for _, key in ipairs(ns.NodesOfType(t)) do
        local node = ns.NODES[key]
        if node.skill > (skill or 0) and next(ns.NodeSpawns(key)) then
            if not best or node.skill < ns.NODES[best].skill then best = key end
        end
    end
    return best
end

-- Mapas para subir Herborismo ("herb") ou Mineracao ("ore").
-- Cada mapa: { mapID, score, total, nodes = { { key, color, n } }, soon = { ... } }
function ns.FarmZonesForNodes(t, skill)
    local zones = {}
    local function zone(mapID)
        local z = zones[mapID]
        if not z then
            z = { mapID = mapID, score = 0, total = 0, nodes = {}, soon = {} }
            zones[mapID] = z
        end
        return z
    end
    for _, key in ipairs(ns.NodesOfType(t)) do
        local node = ns.NODES[key]
        local color = ns.GatherColor(node.skill, skill)
        local weight = W[color] or 0
        for mapID, n in pairs(ns.NodeSpawns(key)) do
            if weight > 0 then
                local z = zone(mapID)
                z.score = z.score + n * weight
                z.total = z.total + n
                z.nodes[#z.nodes + 1] = { key = key, color = color, n = n }
            elseif color == "red" and skill and node.skill - skill <= 25 then
                local z = zone(mapID)
                z.soon[#z.soon + 1] = { key = key, color = color, n = n }
            end
        end
    end
    local list = {}
    for _, z in pairs(zones) do
        if z.score > 0 then
            table.sort(z.nodes, function(a, b)
                local oa, ob = ns.DIFF_ORDER[a.color], ns.DIFF_ORDER[b.color]
                if oa ~= ob then return oa < ob end
                return a.n > b.n
            end)
            list[#list + 1] = z
        end
    end
    table.sort(list, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return a.mapID < b.mapID
    end)
    return list
end

-- Couros que caem de criaturas entre os niveis low e high.
function ns.LeathersForLevels(low, high, includeSpecial)
    local list = {}
    for index, l in ipairs(ns.LEATHER) do
        if l[3] >= low and l[2] <= high and (includeSpecial or l[4] ~= "special") then
            list[#list + 1] = index
        end
    end
    return list
end

-- Mapas para subir Esfolamento.
-- Cada mapa: { mapID, score, low, high, best (cor da melhor criatura), leathers }
function ns.FarmZonesForSkinning(skill)
    local list = {}
    for mapID, z in pairs(ns.ZONES) do
        local zmin, zmax = z[1], z[2]
        if zmin and zmax then
            local sum, n, low, high, best = 0, 0, nil, nil, nil
            -- (as criaturas de um mapa vao um pouco alem da faixa do mapa)
            for level = zmin, zmax + 2 do
                local color = ns.SkinColor(level, skill)
                local weight = W[color] or 0
                n = n + 1
                if weight > 0 then
                    sum = sum + weight
                    low = low or level
                    high = level
                    if not best or ns.DIFF_ORDER[color] < ns.DIFF_ORDER[best] then best = color end
                end
            end
            if sum > 0 then
                list[#list + 1] = {
                    mapID = mapID, score = sum / n * 10 + sum * 0.2, low = low, high = high, best = best,
                    zmin = zmin, zmax = zmax, leathers = ns.LeathersForLevels(low, high, false),
                }
            end
        end
    end
    -- mapas onde voce ja esfolou algo
    local skinLoots = ns.db and ns.db.learned.skinLoots or {}
    for _, z in ipairs(list) do
        z.learned = skinLoots[z.mapID]
    end
    table.sort(list, function(a, b)
        if math.abs(a.score - b.score) > 0.001 then return a.score > b.score end
        return a.mapID < b.mapID
    end)
    return list
end

-- Mapas onde um couro cai: pela faixa de niveis e onde voce o esfolou.
function ns.LeatherZones(index)
    local l = ns.LEATHER[index]
    local list = {}
    if not l then return list end
    local learned = ns.LearnedSkinZones(l[1])
    local seen = {}
    if l[4] ~= "special" then
        for mapID, z in pairs(ns.ZONES) do
            local zmin, zmax = z[1], z[2]
            if zmin and zmax and zmax >= l[2] and zmin <= l[3] then
                local overlap = math.min(zmax, l[3]) - math.max(zmin, l[2]) + 1
                list[#list + 1] = { mapID = mapID, n = overlap, learned = learned[mapID] }
                seen[mapID] = true
            end
        end
    end
    for mapID, times in pairs(learned) do
        if not seen[mapID] and mapID ~= 0 then
            list[#list + 1] = { mapID = mapID, n = 0, learned = times }
        end
    end
    table.sort(list, function(a, b)
        if (a.learned or 0) ~= (b.learned or 0) then return (a.learned or 0) > (b.learned or 0) end
        if a.n ~= b.n then return a.n > b.n end
        return a.mapID < b.mapID
    end)
    return list
end
