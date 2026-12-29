-- CLAD Assistente: precos da Casa de Leiloes.
--
-- O addon guarda precos sempre que voce usa a Casa de Leiloes:
--   * busca de um item (commodity ou nao): todas as ofertas carregadas, entao
--     da o minimo e a media de mercado (media ponderada dos 25% mais baratos,
--     no minimo 20 unidades);
--   * listas de resultados (navegar, favoritos, "Atualizar precos"): o minimo
--     de cada item;
--   * varredura completa (ReplicateItems) feita por qualquer addon: minimo e
--     media de mercado de cada material.
-- "Atualizar precos" (botao, /clad precos ou automatico ao abrir a Casa de
-- Leiloes, no maximo a cada 15 min) pede ao jogo os materiais de coleta em
-- listas de 50 itens (C_AuctionHouse.SearchForItemKeys).
-- Precos por reino e faccao; historico diario de 14 dias; "media 7d" e a
-- media dos ultimos 7 dias com preco.
-- Vendedores: ao abrir um vendedor, o addon anota o preco dos materiais que
-- ele vende (linhas, tinturas...), usados no custo das receitas.

local _, ns = ...

local Safe = ns.Safe

local HISTORY_DAYS = 14
local AVERAGE_DAYS = 7
local MARKET_SHARE = 0.25
local MARKET_MIN_UNITS = 20
local BATCH = 50
local BATCH_TIMEOUT = 12
local AUTO_DELAY = 2.5
local REPLICATE_SETTLE = 3
local REPLICATE_BUDGET_MS = 4

local AH = C_AuctionHouse
local ahOpen = false

----------------------------------------------------------------------
-- Tabela de precos
----------------------------------------------------------------------

local function RealmKey()
    local realm = Safe(GetRealmName) or "?"
    local faction = Safe(UnitFactionGroup, "player") or "?"
    return tostring(realm) .. "-" .. tostring(faction)
end

function ns.PriceTable()
    if not ns.db then return {} end
    local key = RealmKey()
    local t = ns.db.prices[key]
    if type(t) ~= "table" then
        t = {}
        ns.db.prices[key] = t
    end
    return t
end

function ns.ResetPrices()
    if not ns.db then return end
    ns.db.prices[RealmKey()] = {}
    ns.Send("PRICES")
end

local function DayKey(t)
    return tonumber(date("%Y%m%d", t or time()))
end

local function Prune(rec)
    local cutoff = DayKey(time() - HISTORY_DAYS * 86400)
    for day in pairs(rec.d) do
        if type(day) ~= "number" or day < cutoff then rec.d[day] = nil end
    end
end

-- Guarda um preco. market e qty podem ser nil.
function ns.RecordPrice(itemID, minPrice, qty, market, source)
    itemID, minPrice = tonumber(itemID), tonumber(minPrice)
    if not itemID or not minPrice or minPrice <= 0 or not ns.db then return end
    local P = ns.PriceTable()
    local rec = P[itemID]
    if type(rec) ~= "table" then
        rec = {}
        P[itemID] = rec
    end
    local now = time()
    rec.t, rec.min, rec.qty, rec.src, rec.none = now, minPrice, tonumber(qty), source, nil
    market = tonumber(market)
    if market and market > 0 then rec.mkt, rec.mktT = market, now end
    if type(rec.d) ~= "table" then rec.d = {} end
    local day = DayKey(now)
    local h = rec.d[day]
    if type(h) ~= "table" then
        h = {}
        rec.d[day] = h
    end
    h[1] = minPrice
    if market and market > 0 then h[2] = market end
    if qty then h[3] = tonumber(qty) end
    Prune(rec)
    ns.Debounce("prices", 0.5, function() ns.Send("PRICES") end)
end

-- O item nao tinha nenhuma oferta na ultima consulta.
local function RecordNone(itemID)
    local P = ns.PriceTable()
    local rec = P[itemID]
    if type(rec) ~= "table" then
        rec = {}
        P[itemID] = rec
    end
    rec.none = time()
end

-- { min, mkt, qty, t, avg, days, none, src } ou nil.
function ns.PriceInfo(itemID)
    if not ns.db or not itemID then return nil end
    local rec = ns.PriceTable()[itemID]
    if type(rec) ~= "table" then return nil end
    local cutoff = DayKey(time() - AVERAGE_DAYS * 86400)
    local sum, n = 0, 0
    for day, h in pairs(rec.d or {}) do
        if type(day) == "number" and day >= cutoff and type(h) == "table" then
            local v = h[2] or h[1]
            if v then
                sum, n = sum + v, n + 1
            end
        end
    end
    return {
        min = rec.min, mkt = rec.mkt, mktT = rec.mktT, qty = rec.qty, t = rec.t, src = rec.src,
        avg = n > 0 and math.floor(sum / n + 0.5) or nil, days = n,
        none = rec.none and (not rec.t or rec.none > rec.t) and rec.none or nil,
    }
end

-- Melhor numero para "quanto vale": media de mercado recente, media de 7
-- dias ou o minimo.
function ns.PriceValue(itemID)
    local p = ns.PriceInfo(itemID)
    if not p then return nil end
    if p.mkt and p.mktT and time() - p.mktT < 3 * 86400 then return p.mkt end
    return p.avg or p.min
end

-- Itens cujo preco interessa: materiais de coleta, reagentes, itens criados com
-- eles e os da Pesca.
function ns.IsTracked(itemID)
    if not itemID then return false end
    if ns.ItemSources[itemID] then return true end
    if ns.FISH_TRACK and ns.FISH_TRACK[itemID] then return true end
    if ns.UsesOf and #ns.UsesOf(itemID) > 0 then return true end
    if ns.MadeBy and #ns.MadeBy(itemID) > 0 then return true end
    return false
end

----------------------------------------------------------------------
-- Leitura das respostas da Casa de Leiloes
----------------------------------------------------------------------

-- rows = { { preco unitario, quantidade }, ... }
local function Market(rows)
    table.sort(rows, function(a, b) return a[1] < b[1] end)
    local total = 0
    for _, r in ipairs(rows) do total = total + r[2] end
    if total <= 0 then return nil, nil, 0 end
    local want = math.max(MARKET_MIN_UNITS, math.ceil(total * MARKET_SHARE))
    local got, sum = 0, 0
    for _, r in ipairs(rows) do
        local take = math.min(r[2], want - got)
        sum, got = sum + take * r[1], got + take
        if got >= want then break end
    end
    return rows[1][1], got > 0 and math.floor(sum / got + 0.5) or nil, total
end

-- (o jogo avisa duas vezes da mesma resposta: a repetida nao vai para o rastro)
local lastRead, lastReadAt = nil, 0

local function ReadCommodity(itemID)
    if not AH or not itemID then return end
    local n = tonumber((Safe(AH.GetNumCommoditySearchResults, itemID))) or 0
    if n <= 0 then return end
    local rows = {}
    for i = 1, n do
        local r = Safe(AH.GetCommoditySearchResultInfo, itemID, i)
        if type(r) == "table" then
            local unit, qty = tonumber(r.unitPrice), tonumber(r.quantity)
            if unit and qty and unit > 0 and qty > 0 then rows[#rows + 1] = { unit, qty } end
        end
    end
    if #rows == 0 then return end
    local minPrice, market, loaded = Market(rows)
    local total = tonumber((Safe(AH.GetCommoditySearchResultsQuantity, itemID))) or loaded
    ns.RecordPrice(itemID, minPrice, total, market, "busca")
    local key = format("%d:%d:%d:%s", itemID, #rows, minPrice, tostring(total))
    if key == lastRead and GetTime() - lastReadAt < 3 then return end
    lastRead, lastReadAt = key, GetTime()
    ns.TraceLimit("ah-commodity", 15, "AH", "busca commodity %d: %d ofertas, mínimo %d, mercado %s, total %s",
        itemID, #rows, minPrice, tostring(market), tostring(total))
end

local function ReadItemSearch(itemKey)
    if not AH or type(itemKey) ~= "table" then return end
    local itemID = tonumber(ns.Plain(itemKey.itemID))
    if not itemID then return end
    local n = tonumber((Safe(AH.GetNumItemSearchResults, itemKey))) or 0
    local rows = {}
    for i = 1, n do
        local r = Safe(AH.GetItemSearchResultInfo, itemKey, i)
        if type(r) == "table" then
            local buyout, qty = tonumber(r.buyoutAmount), tonumber(r.quantity) or 1
            if buyout and buyout > 0 and qty > 0 then rows[#rows + 1] = { buyout / qty, qty } end
        end
    end
    if #rows == 0 then return end
    local minPrice, market, total = Market(rows)
    ns.RecordPrice(itemID, minPrice, total, market, "busca")
    ns.TraceLimit("ah-item", 10, "AH", "busca item %d: %d ofertas, mínimo %d", itemID, #rows, minPrice)
end

local scan -- atualizacao em andamento

local function ReadBrowse(list)
    if type(list) ~= "table" then return end
    ns.TraceLimit("ah-browse", 20, "AH", "lista de resultados: %d itens%s", #list, scan and " (atualização do addon)" or "")
    for _, r in ipairs(list) do
        if type(r) == "table" and type(r.itemKey) == "table" then
            local itemID = tonumber(ns.Plain(r.itemKey.itemID))
            local minPrice = tonumber(ns.Plain(r.minPrice))
            if itemID and minPrice and (ns.IsTracked(itemID) or (scan and scan.want[itemID])) then
                ns.RecordPrice(itemID, minPrice, tonumber(ns.Plain(r.totalQuantity)), nil, "lista")
                if scan then scan.got[itemID] = true end
            end
        end
    end
end

----------------------------------------------------------------------
-- "Atualizar precos": os materiais em listas de 50
----------------------------------------------------------------------

local function SortOrder()
    local order = Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Price or 0
    return { { sortOrder = order, reverseSort = false } }
end

-- Os materiais de coleta (com os panos), as barras fundidas deles, os rolos
-- de pano e, para quem tem Alfaiataria, Alquimia, Ferraria ou Pesca, os
-- materiais, peixes e produtos delas.
function ns.ScanList()
    local list, seen = {}, {}
    local function add(id)
        if id and not seen[id] then
            seen[id] = true
            list[#list + 1] = id
        end
    end
    for itemID in pairs(ns.ItemSources) do add(itemID) end
    for itemID in pairs(ns.ItemSources) do
        for _, r in ipairs(ns.UsesOf(itemID)) do
            if r.prof == ns.MINING and r.out then add(r.out) end
        end
    end
    for bolt in pairs(ns.BOLT_FROM or {}) do add(bolt) end
    for _, c in pairs(ns.CRAFTS or {}) do
        for _, id in ipairs(ns.CraftScanItems(c)) do add(id) end
    end
    if ns.FishScanItems then
        for _, id in ipairs(ns.FishScanItems()) do add(id) end
    end
    table.sort(list)
    return list
end

local function Ready()
    if not AH or not AH.IsThrottledMessageSystemReady then return true end
    return Safe(AH.IsThrottledMessageSystemReady) ~= false
end

local SendNext

local function Finish(interrupted)
    if not scan then return end
    local s = scan
    scan = nil
    local found = 0
    for _ in pairs(s.got) do found = found + 1 end
    ns.Trace("AH", "atualização %s: %d de %d materiais com oferta, %d listas pedidas",
        interrupted and "interrompida" or "concluída", found, #s.list, s.batch)
    if not interrupted then
        for _, id in ipairs(s.list) do
            if not s.got[id] then RecordNone(id) end
        end
        ns.CharDB().lastScan = time()
    end
    if s.manual or interrupted then
        if interrupted then
            ns.Print(format("atualização de preços interrompida (%d de %d materiais com oferta).", found, #s.list))
        else
            ns.Print(format("preços atualizados: %d de %d materiais têm ofertas.", found, #s.list))
        end
    end
    ns.Send("PRICES")
    ns.Send("SCAN")
end

SendNext = function()
    local s = scan
    if not s then return end
    if not ahOpen then
        Finish(true)
        return
    end
    if s.pos > #s.list then
        Finish(false)
        return
    end
    if not Ready() then
        C_Timer.After(0.5, SendNext)
        return
    end
    local keys = {}
    local last = math.min(s.pos + BATCH - 1, #s.list)
    for i = s.pos, last do
        local ok, key = pcall(AH.MakeItemKey, s.list[i])
        if ok and key then keys[#keys + 1] = key end
    end
    s.pos = last + 1
    s.batch = s.batch + 1
    s.waiting = true
    local ok, err = pcall(AH.SearchForItemKeys, keys, SortOrder())
    if not ok then
        ns.ReportError("SearchForItemKeys", err)
        Finish(true)
        return
    end
    ns.TraceLimit("ah-batch", 10, "AH", "lista %d pedida: %d chaves", s.batch, #keys)
    ns.Send("SCAN")
    local ticket = s.batch
    C_Timer.After(BATCH_TIMEOUT, function()
        if scan == s and s.waiting and s.batch == ticket then
            s.waiting = false
            SendNext()
        end
    end)
end

-- Progresso: nil ou { feitos, total }.
function ns.ScanProgress()
    if not scan then return nil end
    return math.min(scan.pos - 1, #scan.list), #scan.list
end

function ns.AuctionHouseOpen()
    return ahOpen
end

function ns.ScanPrices(manual)
    if not ahOpen or not AH or not AH.SearchForItemKeys or not AH.MakeItemKey then
        if manual then ns.Print("abra a Casa de Leilões primeiro (fale com um leiloeiro).") end
        return false
    end
    if scan then
        if manual then ns.Print("já estou atualizando os preços...") end
        return false
    end
    local list = ns.ScanList()
    local want = {}
    for _, id in ipairs(list) do want[id] = true end
    scan = { list = list, want = want, got = {}, pos = 1, batch = 0, waiting = false, manual = manual }
    if manual then ns.Print(format("atualizando os preços de %d materiais...", #list)) end
    SendNext()
    return true
end

----------------------------------------------------------------------
-- Precos de vendedor
----------------------------------------------------------------------

-- Preco de compra no vendedor (cobre, por unidade): o que voce viu num
-- vendedor ou o da tabela (Data/Tailoring.lua, Alchemy.lua e Blacksmithing.lua);
-- nil se nao e vendido.
function ns.VendorPrice(itemID)
    local seen = ns.db and ns.db.vendor and tonumber(ns.db.vendor[itemID])
    if seen then return seen end
    return ns.VENDOR_PRICES and ns.VENDOR_PRICES[itemID] or nil
end

local function MerchantItem(index)
    local itemID = GetMerchantItemID and tonumber((Safe(GetMerchantItemID, index)))
    if not itemID and GetMerchantItemLink then itemID = ns.ItemIDFromLink(Safe(GetMerchantItemLink, index)) end
    local price, stack, extended
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local info = Safe(C_MerchantFrame.GetItemInfo, index)
        if type(info) == "table" then
            price, stack, extended = ns.Plain(info.price), ns.Plain(info.stackCount), ns.Plain(info.hasExtendedCost)
        end
    end
    if price == nil and GetMerchantItemInfo then
        local _, _, p, q, _, _, _, ext = Safe(GetMerchantItemInfo, index)
        price, stack, extended = p, q, ext
    end
    return itemID, tonumber(price), tonumber(stack) or 1, extended
end

local function ReadMerchant()
    if not ns.db or not GetMerchantNumItems then return end
    local n = tonumber((Safe(GetMerchantNumItems))) or 0
    local noted = 0
    for i = 1, n do
        local itemID, price, stack, extended = MerchantItem(i)
        if itemID and price and price > 0 and stack > 0 and not extended
            and ((ns.VENDOR_PRICES and ns.VENDOR_PRICES[itemID]) or ns.IsTracked(itemID)) then
            local unit = price / stack
            if ns.db.vendor[itemID] ~= unit then
                ns.db.vendor[itemID] = unit
                noted = noted + 1
            end
        end
    end
    ns.TraceLimit("vendor", 10, "VENDOR", "vendedor com %d itens: %d preços de materiais novos", n, noted)
    if noted > 0 then ns.Send("PRICES") end
end

ns.On("MERCHANT_SHOW", function() ns.Debounce("merchant", 0.5, ReadMerchant) end)
ns.On("MERCHANT_UPDATE", function() ns.Debounce("merchant", 0.5, ReadMerchant) end)

----------------------------------------------------------------------
-- Varredura completa (ReplicateItems de qualquer addon): lida aos poucos
----------------------------------------------------------------------

local rep
local repFrame = CreateFrame("Frame")
repFrame:Hide()

local function FinishReplicate()
    local groups, rows = rep.groups, rep.n
    rep = nil
    repFrame:Hide()
    local n = 0
    for itemID, rows in pairs(groups) do
        local minPrice, market, total = Market(rows)
        if minPrice then
            ns.RecordPrice(itemID, minPrice, total, market, "varredura")
            n = n + 1
        end
    end
    ns.Debug(format("varredura completa lida: %d materiais", n))
    ns.Trace("AH", "varredura completa lida: %d linhas, %d materiais com preço", rows, n)
end

local function ReplicateStep()
    if not rep then
        repFrame:Hide()
        return
    end
    local start = debugprofilestop()
    while rep.i < rep.n do
        local index = rep.i
        rep.i = rep.i + 1
        -- name, texture, count, quality, usable, level, levelType, minBid,
        -- minIncrement, buyoutPrice, bidAmount, highBidder, bidderFullName,
        -- owner, ownerFullName, saleStatus, itemID, hasAllInfo
        local ok, _, _, count, _, _, _, _, _, _, buyout, _, _, _, _, _, _, itemID =
            pcall(AH.GetReplicateItemInfo, index)
        if not ok then count, buyout, itemID = nil, nil, nil end
        itemID = tonumber(ns.Plain(itemID))
        count = tonumber(ns.Plain(count)) or 1
        buyout = tonumber(ns.Plain(buyout))
        if itemID and buyout and buyout > 0 and count > 0 and ns.IsTracked(itemID) then
            local rows = rep.groups[itemID] or {}
            -- (no Forever o buyout de uma linha e o da pilha inteira)
            rows[#rows + 1] = { buyout / count, count }
            rep.groups[itemID] = rows
        end
        if debugprofilestop() - start > REPLICATE_BUDGET_MS then return end
    end
    FinishReplicate()
end

repFrame:SetScript("OnUpdate", function()
    -- (um erro para a leitura, em vez de se repetir a cada quadro)
    if not ns.Protected("varredura completa", ReplicateStep) then
        rep = nil
        repFrame:Hide()
    end
end)

local function StartReplicate()
    if not AH or not AH.GetNumReplicateItems then return end
    local n = tonumber((Safe(AH.GetNumReplicateItems))) or 0
    if n <= 0 then return end
    rep = { i = 0, n = n, groups = {} }
    repFrame:Show()
end

----------------------------------------------------------------------
-- Eventos
----------------------------------------------------------------------

ns.On("AUCTION_HOUSE_SHOW", function()
    ahOpen = true
    ns.Send("AH")
    local o = ns.db and ns.db.options
    local last = ns.CharDB().lastScan or 0
    local wait = (o and o.scanEvery or 900) - (time() - last)
    ns.Trace("AH", "Casa de Leilões aberta; atualização automática %s",
        not (o and o.autoScan) and "desligada" or wait > 0 and format("em espera (%d s)", wait) or "agendada")
    if not o or not o.autoScan or wait > 0 then return end
    C_Timer.After(AUTO_DELAY, function()
        if ahOpen and not scan then ns.ScanPrices(false) end
    end)
end)

ns.On("AUCTION_HOUSE_CLOSED", function()
    ahOpen = false
    if scan then Finish(true) end
    ns.Trace("AH", "Casa de Leilões fechada")
    ns.Send("AH")
end)

ns.On("COMMODITY_SEARCH_RESULTS_UPDATED", function(itemID)
    itemID = tonumber(ns.Plain(itemID))
    if itemID then ns.Debounce("commodity" .. itemID, 0.3, function() ReadCommodity(itemID) end) end
end)

ns.On("ITEM_SEARCH_RESULTS_UPDATED", function(itemKey)
    if type(itemKey) == "table" then
        local key = itemKey
        ns.Debounce("itemsearch", 0.3, function() ReadItemSearch(key) end)
    end
end)

ns.On("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", function()
    if AH and AH.GetBrowseResults then ReadBrowse(Safe(AH.GetBrowseResults)) end
    if scan and scan.waiting then
        scan.waiting = false
        C_Timer.After(0.6, SendNext)
    end
end)

ns.On("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", function(added)
    ReadBrowse(added)
end)

ns.On("REPLICATE_ITEM_LIST_UPDATE", function()
    -- as paginas chegam aos poucos: le tudo depois que param de chegar
    ns.Debounce("replicate", REPLICATE_SETTLE, StartReplicate)
end)
