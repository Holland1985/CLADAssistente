-- CLAD Assistente: a janela.
--
-- Abas:
--   Onde farmar  as tres profissoes de coleta com a pericia do personagem e,
--                para a escolhida, os mapas com mais recursos que ainda sobem
--                a pericia (botao "Mapa" abre o mapa-mundi na zona);
--   Recursos     lista de ervas, minerios e couros (filtros) e, do escolhido:
--                pericia e cores, o que da, onde encontrar, preco na Casa de
--                Leiloes e o que se cria com ele;
--   Panos        os panos (humanoides, aranhas, demonios) e, do escolhido: as
--                melhores zonas e criaturas com a taxa de drop, o que voce ja
--                pegou, o rolo, o preco e o que se cria com ele;
--   Alfaiataria  a rota barata de 1 a 300, o que sobe a pericia mais barato
--                agora, o que da lucro no leilao e todas as receitas, com o
--                custo pelos precos do seu reino e onde o personagem aprende
--                cada uma (clique no NPC: rota no TomTom);
--   Alquimia     o mesmo para a Alquimia, com as recargas e o que cada receita
--                pede (usa o mesmo codigo da Alfaiataria: ns.CRAFTS);
--   Ferraria     o mesmo para a Ferraria, com quem ensina ou vende cada plano;
--   Pesca        como treinar e subir de 1 a 300, a pericia de cada zona, os
--                peixes e as varas e iscas (FishingUI.lua, com as pecas de
--                ns.UI);
--   Opcoes       liga/desliga as linhas de tooltip e a atualizacao de precos.
-- Rodape: estado da Casa de Leiloes e o botao "Atualizar precos".
-- A arte (pinturas, molduras, barras de pericia e mapas) e a do proprio jogo,
-- pedida pelo nome: nada dela vem com o addon (ns.Art).

local ADDON, ns = ...

-- A janela: a coluna das abas (RAIL_W) e, a direita dela, a pagina (FRAME_W) com
-- o quadro da aba no alto (BANNER_H). As medidas das paginas contam da pagina.
local RAIL_W = 164
local FRAME_W, FRAME_H = 900, 672
local BANNER_H = 92
local PAD = 16
local CONTENT_TOP = -(BANNER_H + 14)
local FOOTER_H = 44
local SURFACE = { 0.05, 0.043, 0.037 }
local ACCENT = { 0.31, 0.75, 0.54 }
local GOLD = { 1, 0.82, 0 }
local BRONZE = { 0.62, 0.46, 0.29 }

local CARD_GAP = 10
local CARD_W = math.floor((FRAME_W - 2 * PAD - 2 * CARD_GAP) / 3)
local CARD_H = 66

local LIST_W = 320
local DETAIL_X = PAD + LIST_W + 16
local DETAIL_W = FRAME_W - DETAIL_X - PAD
local DETAIL_H = FRAME_H + CONTENT_TOP - FOOTER_H - 6

local PROF_ICONS = {
    [182] = "Interface\\Icons\\Trade_Herbalism",
    [186] = "Interface\\Icons\\Trade_Mining",
    [393] = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01",
}
local TYPE_OF_PROF = { [182] = "herb", [186] = "ore", [393] = "skin" }
local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t"

local frame

----------------------------------------------------------------------
-- Pecas
----------------------------------------------------------------------

local function Label(parent, font, x, y, width)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    text:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    if width then
        text:SetWidth(width)
        text:SetJustifyH("LEFT")
    end
    return text
end

local function ShowTip(owner, title, text)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(title, 1, 1, 1, 1, true)
    if text then GameTooltip:AddLine(text, nil, nil, nil, true) end
    GameTooltip:Show()
end

local function HideTip()
    GameTooltip:Hide()
end

----------------------------------------------------------------------
-- Arte do jogo
----------------------------------------------------------------------

local Art = { missing = {} }
ns.Art = Art

-- As pecas ("atlas") que a janela usa. O jogo escolhe sozinho a versao do Forever
-- e a de alta resolucao.
local ATLAS = {
    border = "heavybronze-frame-basic", surface = "heavybronze-frame-background", emblem = "ui-legacy-tree-professions",
    cornerTL = "heavybronze-horz-cornerbracket-tl", cornerTR = "heavybronze-horz-cornerbracket-tr",
    cornerBL = "heavybronze-horz-cornerbracket-bl", cornerBR = "heavybronze-horz-cornerbracket-br",
    ring = "profession-ring-frame", slot = "legacy-rewards-tracker-icons-frame", panel = "options_frame_child",
    tab = "common-button-list-mid", tabHover = "common-button-list-mid-hover", tabSelected = "common-button-list-mid-selected",
    rowSelected = "common-button-list-small-selected", rowHover = "professions_recipe_hover",
    cardSelected = "legacy-challenge-cards-selected",
    button = "common-button-tertiary-normal-small", buttonHover = "common-button-tertiary-hover-small",
    buttonSelected = "common-button-tertiary-selected-small", buttonPressed = "common-button-tertiary-pressed-small",
    buttonDisabled = "common-button-tertiary-disabled-small",
    checkBox = "checkbox-minimal", checkMark = "checkmark-minimal",
    barBack = "professions-skillbar-bg", barFrame = "profession-progressbar-frame", coin = "coin-gold",
}

-- De cada profissao: o cartao, o fundo da ficha e a barra animada.
local PROF_ART = {
    [164] = { page = "professions-recipe-background-blacksmithing", fill = "skillbar_fill_flipbook_blacksmithing" },
    [171] = { page = "professions-recipe-background-alchemy", fill = "skillbar_fill_flipbook_alchemy" },
    [182] = { card = "profession-overview-card-herbalism", page = "professions-recipe-background-herbalism", fill = "skillbar_fill_flipbook_herbalism" },
    [186] = { card = "profession-overview-card-mining", page = "professions-recipe-background-mining", fill = "skillbar_fill_flipbook_mining" },
    [197] = { page = "professions-recipe-background-tailoring", fill = "skillbar_fill_flipbook_tailoring" },
    [356] = { page = "professions-recipe-background-fishing", fill = "skillbar_fill_flipbook_fishing" },
    [393] = { card = "profession-overview-card-skinning", page = "professions-recipe-background-skinning", fill = "skillbar_fill_flipbook_skinning" },
}

-- O quadro de cada aba: uma pintura das telas de carregamento do jogo (numero do
-- arquivo; todas tem 2992x1684) e a altura do recorte (0 = topo da pintura).
local PAINTINGS = {
    farm = { 7963777, 0.40 }, -- a escavacao
    res = { 7950679, 0.36 }, -- Zephras Isle
    cloth = { 7963782, 0.50 }, -- as ruinas de Lordaeron
    tail = { 7963775, 0.38 }, -- Dalaran
    alch = { 7963781, 0.42 }, -- a antiga Ironforge
    smith = { 4691725, 0.42 }, -- o metal derretido de Neltharus
    fish = { 7963776, 0.17 }, -- o mar dos Reinos do Leste
    opt = { 7963779, 0.36 }, -- Kalimdor
}
local PAINTING_RATIO = 2992 / 1684

local WHITE = "Interface\\Buttons\\WHITE8x8"
local DOT = "Interface\\CharacterFrame\\TempPortraitAlphaMask" -- um circulo branco

-- Poe um atlas numa textura. Sem ele no cliente: a cor dada, ou nada.
function Art.Set(tex, name, r, g, b, a)
    local info = C_Texture and C_Texture.GetAtlasInfo and ns.Safe(C_Texture.GetAtlasInfo, name)
    if info and tex.SetAtlas and pcall(tex.SetAtlas, tex, name) then return true end
    Art.missing[name] = true
    if r then tex:SetColorTexture(r, g, b, a) else tex:SetTexture(nil) end
    return false
end

function Art.New(parent, layer, name, r, g, b, a, sublevel)
    local tex = parent:CreateTexture(nil, layer, nil, sublevel)
    Art.Set(tex, name, r, g, b, a)
    return tex
end

-- Degrade de uma cor, da opacidade a1 para a2 ("HORIZONTAL": da esquerda para a
-- direita; "VERTICAL": de baixo para cima).
function Art.Fade(parent, layer, way, color, a1, a2, sublevel)
    local tex = parent:CreateTexture(nil, layer, nil, sublevel)
    tex:SetTexture(WHITE)
    local r, g, b = color[1], color[2], color[3]
    if not (CreateColor and tex.SetGradient and pcall(tex.SetGradient, tex, way, CreateColor(r, g, b, a1), CreateColor(r, g, b, a2))) then
        tex:SetColorTexture(r, g, b, math.min(a1, a2) + math.abs(a1 - a2) * 0.3)
    end
    return tex
end

-- Todos os nomes que o jogo nao tem (para o autoteste).
function Art.Check()
    local bad, n = {}, 0
    local function look(name)
        n = n + 1
        local info = C_Texture and C_Texture.GetAtlasInfo and ns.Safe(C_Texture.GetAtlasInfo, name)
        if not info then bad[#bad + 1] = name end
    end
    for _, name in pairs(ATLAS) do look(name) end
    for _, art in pairs(PROF_ART) do for _, name in pairs(art) do look(name) end end
    table.sort(bad)
    return bad, n
end

-- Icone com a moldura quadrada das profissoes.
function Art.Icon(parent, size, sublevel)
    local icon = parent:CreateTexture(nil, "ARTWORK", nil, sublevel or 0)
    icon:SetSize(size, size)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    icon.slot = Art.New(parent, "ARTWORK", ATLAS.slot, nil, nil, nil, nil, (sublevel or 0) + 1)
    local over = size * 0.24
    icon.slot:SetPoint("TOPLEFT", icon, "TOPLEFT", -over, over)
    icon.slot:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", over, -over)
    return icon
end

-- Fundo escuro com moldura fina, atras de uma lista ou ficha.
function Art.Panel(parent, x, y, width, height, alpha)
    local p = CreateFrame("Frame", nil, parent)
    p:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    p:SetSize(width, height)
    p.fill = p:CreateTexture(nil, "BACKGROUND")
    p.fill:SetPoint("TOPLEFT", p, "TOPLEFT", 2, -2)
    p.fill:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -2, 2)
    p.fill:SetColorTexture(0, 0, 0, alpha or 0.35)
    p.edge = Art.New(p, "BORDER", ATLAS.panel)
    p.edge:SetAllPoints()
    return p
end

-- A barra de pericia do jogo: o desenho animado da profissao, cheio ate a pericia.
-- Os 60 quadros da animacao estao num so arquivo (2 colunas x 30 linhas).
local BAR_COLUMNS, BAR_ROWS, BAR_FPS = 2, 30, 24
function Art.SkillBar(parent, width, height)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetSize(width, height)
    bar.back = Art.New(bar, "BACKGROUND", ATLAS.barBack, 0, 0, 0, 0.6)
    bar.back:SetAllPoints()
    bar.fill = bar:CreateTexture(nil, "ARTWORK")
    bar.fill:SetPoint("TOPLEFT", bar, "TOPLEFT", 3, -3)
    bar.fill:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 3, 3)
    bar.shade = Art.Fade(bar, "ARTWORK", "VERTICAL", { 0, 0, 0 }, 0.45, 0.1, 1)
    bar.shade:SetAllPoints(bar.fill)
    bar.edge = Art.New(bar, "OVERLAY", ATLAS.barFrame)
    bar.edge:SetAllPoints()
    bar.text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.text:SetPoint("CENTER", bar, "CENTER", 0, 0)
    if bar.text.SetShadowOffset then bar.text:SetShadowOffset(1, -1) end

    local full = width - 6
    function bar:Frame()
        local i = self.info
        if not i then return end
        local n = math.floor((GetTime and GetTime() or 0) * BAR_FPS) % (BAR_COLUMNS * BAR_ROWS)
        if n == self.shownFrame then return end
        self.shownFrame = n
        local w = (i.rightTexCoord - i.leftTexCoord) / BAR_COLUMNS
        local h = (i.bottomTexCoord - i.topTexCoord) / BAR_ROWS
        local left = i.leftTexCoord + (n % BAR_COLUMNS) * w
        local top = i.topTexCoord + math.floor(n / BAR_COLUMNS) * h
        self.fill:SetTexCoord(left, left + w * self.part, top, top + h)
    end
    -- prof: a profissao do desenho; rank nil = o personagem nao a tem
    function bar:SetSkill(prof, rank, max)
        local art = PROF_ART[prof]
        if prof ~= self.prof then
            self.prof, self.info = prof, nil
            local info = art and C_Texture and C_Texture.GetAtlasInfo and ns.Safe(C_Texture.GetAtlasInfo, art.fill)
            local file = type(info) == "table" and (info.file or info.filename)
            if file and info.leftTexCoord and info.width and info.height then
                self.info = info
                self.fill:SetTexture(file)
            else
                self.fill:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.6)
            end
        end
        local share = rank and max and max > 0 and math.max(0, math.min(1, rank / max)) or 0
        self.fill:SetWidth(math.max(1, full * share))
        self.fill:SetShown(share > 0)
        self.shade:SetShown(share > 0)
        if self.info then
            -- (o desenho nao estica: numa barra curta aparece so o comeco dele)
            local frameW, frameH = self.info.width / BAR_COLUMNS, self.info.height / BAR_ROWS
            self.part = math.min(1, full / (height - 6) * frameH / frameW) * share
            self.shownFrame = nil
            self:Frame()
        end
    end
    function bar:SetText(text) self.text:SetText(text or "") end
    function bar:GetText() return self.text:GetText() end
    bar:SetScript("OnUpdate", bar.Frame)
    return bar
end

-- O mapa de uma zona, desenhado com as pecas do mapa-mundi.
local MAX_TILES = 80
function Art.Map(parent, width, height, sublevel)
    local m = CreateFrame("Frame", nil, parent)
    m:SetSize(width, height)
    m.back = m:CreateTexture(nil, "BACKGROUND")
    m.back:SetAllPoints()
    m.back:SetColorTexture(0.12, 0.09, 0.06, 1)
    m.tiles = {}
    function m:SetMap(mapID)
        if mapID == self.mapID then return self.drawn end
        self.mapID, self.drawn = mapID, false
        local n = 0
        local layers = C_Map and C_Map.GetMapArtLayers and ns.Safe(C_Map.GetMapArtLayers, mapID)
        local files = C_Map and C_Map.GetMapArtLayerTextures and ns.Safe(C_Map.GetMapArtLayerTextures, mapID, 1)
        local layer = type(layers) == "table" and layers[1]
        if layer and type(files) == "table" and (layer.tileWidth or 0) > 0 and (layer.tileHeight or 0) > 0 then
            local columns, rows = math.ceil(layer.layerWidth / layer.tileWidth), math.ceil(layer.layerHeight / layer.tileHeight)
            local sx, sy = width / layer.layerWidth, height / layer.layerHeight
            if columns * rows <= MAX_TILES and #files >= columns * rows then
                for row = 0, rows - 1 do
                    for column = 0, columns - 1 do
                        n = n + 1
                        local tile = self.tiles[n]
                        if not tile then
                            tile = self:CreateTexture(nil, "BORDER", nil, sublevel or 0)
                            self.tiles[n] = tile
                        end
                        -- (as pecas da borda passam do mapa: corta a sobra)
                        local w = math.min(layer.tileWidth, layer.layerWidth - column * layer.tileWidth)
                        local h = math.min(layer.tileHeight, layer.layerHeight - row * layer.tileHeight)
                        tile:SetTexture(files[n], nil, nil, "TRILINEAR")
                        tile:SetTexCoord(0, w / layer.tileWidth, 0, h / layer.tileHeight)
                        tile:ClearAllPoints()
                        tile:SetPoint("TOPLEFT", self, "TOPLEFT", column * layer.tileWidth * sx, -row * layer.tileHeight * sy)
                        tile:SetSize(w * sx, h * sy)
                        tile:Show()
                    end
                end
                self.drawn = true
            end
        end
        for i = n + 1, #self.tiles do self.tiles[i]:Hide() end
        return self.drawn
    end
    return m
end

-- Pontos sobre um mapa: list = { { x, y, { r, g, b } }, ... } (x e y de 0 a 1).
local MAX_DOTS = 260
function Art.Dots(map, width, height, size)
    local d = CreateFrame("Frame", nil, map)
    d:SetAllPoints()
    d.pool = {}
    function d:SetDots(list)
        local n = math.min(#list, MAX_DOTS)
        for i = 1, n do
            local p, dot = list[i], self.pool[i]
            if not dot then
                dot = { self:CreateTexture(nil, "ARTWORK", nil, 0), self:CreateTexture(nil, "ARTWORK", nil, 1) }
                for k, tex in ipairs(dot) do
                    tex:SetTexture(DOT)
                    tex:SetSize(size + (k == 1 and 3 or 0), size + (k == 1 and 3 or 0))
                end
                dot[1]:SetVertexColor(0, 0, 0, 0.75)
                self.pool[i] = dot
            end
            dot[2]:SetVertexColor(p[3][1], p[3][2], p[3][3], 1)
            for _, tex in ipairs(dot) do
                tex:ClearAllPoints()
                tex:SetPoint("CENTER", self, "TOPLEFT", p[1] * width, -p[2] * height)
                tex:Show()
            end
        end
        for i = n + 1, #self.pool do
            self.pool[i][1]:Hide()
            self.pool[i][2]:Hide()
        end
        self.count = n
    end
    return d
end

-- Botao com as pecas do jogo. SetSelected(true) acende o escolhido.
local function Button(parent, text, width, height)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, height or 24)
    b.art = b:CreateTexture(nil, "BACKGROUND")
    -- (a sombra da peca fica fora do botao)
    b.art:SetPoint("TOPLEFT", b, "TOPLEFT", -3, 2)
    b.art:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 3, -2)
    local hover = Art.New(b, "HIGHLIGHT", ATLAS.buttonHover, 1, 1, 1, 0.08)
    hover:SetAllPoints(b.art)
    hover:SetBlendMode("ADD")
    hover:SetAlpha(0.6)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
    b:SetFontString(b.text)
    b:SetText(text)
    function b:Paint()
        local off = not self:IsEnabled()
        local name = off and ATLAS.buttonDisabled or self.down and ATLAS.buttonPressed or self.selected and ATLAS.buttonSelected or ATLAS.button
        if name ~= self.painted then
            self.painted = name
            Art.Set(self.art, name, 0.2, 0.17, 0.13, self.selected and 1 or 0.6)
            if self.selected and not off then self.art:SetVertexColor(1, 0.84, 0.5) else self.art:SetVertexColor(1, 1, 1) end
        end
        if off then
            self.text:SetTextColor(0.5, 0.5, 0.5)
        elseif self.selected then
            self.text:SetTextColor(1, 0.95, 0.8)
        else
            self.text:SetTextColor(0.93, 0.8, 0.55)
        end
    end
    function b:SetSelected(v)
        self.selected = v and true or false
        self:Paint()
    end
    function b:SetOn(v)
        if v then self:Enable() else self:Disable() end
        self:Paint()
    end
    b:SetScript("OnMouseDown", function(self) self.down = true self:Paint() end)
    b:SetScript("OnMouseUp", function(self) self.down = nil self:Paint() end)
    b:SetScript("OnHide", function(self) self.down = nil self:Paint() end)
    b:Paint()
    return b
end

local function CheckBox(parent, x, y, label, tip, get, set)
    local cb = CreateFrame("CheckButton", nil, parent)
    cb:SetSize(22, 22)
    cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    cb.box = Art.New(cb, "BACKGROUND", ATLAS.checkBox, 0, 0, 0, 0.6)
    cb.box:SetAllPoints()
    cb.mark = cb:CreateTexture(nil, "ARTWORK")
    cb.mark:SetPoint("CENTER", cb, "CENTER", 1, 1)
    cb.mark:SetSize(20, 20)
    if not Art.Set(cb.mark, ATLAS.checkMark) then cb.mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check") end
    cb.label = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    cb.label:SetPoint("LEFT", cb, "RIGHT", 6, 0)
    cb.label:SetText(label)
    if cb.SetHitRectInsets then cb:SetHitRectInsets(0, -math.ceil(cb.label:GetStringWidth() or 0) - 8, 0, 0) end
    cb:SetScript("OnClick", function(self)
        local on = self:GetChecked() and true or false
        self.mark:SetShown(on)
        set(on)
    end)
    if tip then
        cb:SetScript("OnEnter", function(self) ShowTip(self, label, tip) end)
        cb:SetScript("OnLeave", HideTip)
    end
    cb.Update = function(self)
        local on = get() and true or false
        self:SetChecked(on)
        self.mark:SetShown(on)
    end
    return cb
end

-- Fio de bronze que some para a direita (ou para os dois lados).
local function Rule(parent, x, y, width, both)
    if both then
        local half = width / 2
        for i = 1, 2 do
            local t = Art.Fade(parent, "ARTWORK", "HORIZONTAL", BRONZE, i == 1 and 0 or 0.9, i == 1 and 0.9 or 0, 2)
            t:SetPoint("TOPLEFT", parent, "TOPLEFT", x + (i - 1) * half, y)
            t:SetSize(half, 1)
        end
        return
    end
    local t = Art.Fade(parent, "ARTWORK", "HORIZONTAL", BRONZE, 0.9, 0, 2)
    t:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    t:SetSize(width, 1)
    return t
end

local function Background(frame_, alpha)
    local bg = frame_:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(1, 1, 1, alpha or 0.04)
    return bg
end

-- Fundo de linha: faixa clara nas linhas pares, brilho ao passar o mouse e o
-- dourado da linha escolhida (row.sel).
local function RowArt(row, i)
    if i % 2 == 0 then Background(row, 0.035) end
    row.sel = Art.New(row, "BORDER", ATLAS.rowSelected, GOLD[1], GOLD[2], GOLD[3], 0.2)
    row.sel:SetAllPoints()
    row.sel:Hide()
    row.hl = Art.New(row, "HIGHLIGHT", ATLAS.rowHover, 1, 1, 1, 0.06)
    row.hl:SetAllPoints()
    row.hl:SetAlpha(0.5)
end

-- Uma pagina ocupa a janela toda, menos a coluna das abas.
local function Page(f)
    local page = CreateFrame("Frame", nil, f)
    page:SetPoint("TOPLEFT", f, "TOPLEFT", RAIL_W, 0)
    page:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    return page
end

----------------------------------------------------------------------
-- Lista com rolagem (linhas fixas, dados trocaveis)
----------------------------------------------------------------------

local function CreateScrollList(parent, width, height, rowHeight, createRow, updateRow)
    local f = CreateFrame("Frame", nil, parent)
    f:SetFrameLevel(parent:GetFrameLevel() + 3) -- (acima do fundo, que tambem e filho da pagina)
    f:SetSize(width, height)
    f.rows, f.data, f.offset = {}, {}, 0
    f.visible = math.max(1, math.floor(height / rowHeight))

    local bar = CreateFrame("Slider", nil, f)
    bar:SetOrientation("VERTICAL")
    bar:EnableMouse(true)
    bar:SetWidth(8)
    bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
    bar:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    local track = bar:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints()
    track:SetColorTexture(0, 0, 0, 0.45)
    local thumb = bar:CreateTexture(nil, "OVERLAY")
    thumb:SetColorTexture(BRONZE[1], BRONZE[2], BRONZE[3], 0.9)
    thumb:SetSize(8, 32)
    bar:SetThumbTexture(thumb)
    bar:SetMinMaxValues(0, 0)
    bar:SetValueStep(1)
    if bar.SetObeyStepOnDrag then bar:SetObeyStepOnDrag(true) end
    bar:SetValue(0)
    f.bar = bar

    for i = 1, f.visible do
        local row = createRow(f, i)
        row:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(i - 1) * rowHeight)
        row:SetSize(width - 14, rowHeight)
        f.rows[i] = row
    end

    function f:Refresh()
        local maxOffset = math.max(0, #self.data - self.visible)
        if self.offset > maxOffset then self.offset = maxOffset end
        if self.offset < 0 then self.offset = 0 end
        self.bar:SetMinMaxValues(0, maxOffset)
        self.bar:SetValue(self.offset)
        self.bar:SetShown(maxOffset > 0)
        for i, row in ipairs(self.rows) do
            local item = self.data[self.offset + i]
            if item then
                updateRow(row, item, self.offset + i, self)
                row:Show()
            else
                row:Hide()
            end
        end
    end

    function f:SetData(data, keepOffset)
        self.data = data or {}
        if not keepOffset then self.offset = 0 end
        self:Refresh()
    end

    bar:SetScript("OnValueChanged", function(_, value)
        value = math.floor(value + 0.5)
        if value ~= f.offset then
            f.offset = value
            f:Refresh()
        end
    end)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(_, delta)
        local maxOffset = math.max(0, #f.data - f.visible)
        local value = math.max(0, math.min(maxOffset, f.offset - delta * 3))
        if value ~= f.offset then
            f.offset = value
            f:Refresh()
        end
    end)
    return f
end

----------------------------------------------------------------------
-- Textos comuns
----------------------------------------------------------------------

local function Pct(v)
    if not v then return "" end
    if v >= 10 then return format("%d%%", math.floor(v + 0.5)) end
    return (format("%.1f%%", v):gsub("%.", ","))
end

-- Icone de um no sem item conhecido.
local TYPE_ICONS = {
    herb = "Interface\\Icons\\INV_Misc_Herb_01",
    ore = "Interface\\Icons\\INV_Ore_Copper_01",
}

local function SkillStatus(req, skill, color)
    if not skill then return ns.Colored("none", "você não tem a profissão") end
    if color == "red" then return ns.Colored("red", format("você: %d (faltam %d)", skill, req - skill)) end
    return ns.Colored(color, format("você: %d, %s (%s)", skill, ns.DIFF[color].label, ns.DIFF[color].tip))
end

local function Levels(mapID)
    local z = ns.ZONES[mapID]
    if z and z[1] then return format("%d-%d", z[1], z[2]) end
    return nil
end

local function ZoneTitle(mapID)
    local name = ns.MapName(mapID)
    local levels = Levels(mapID)
    local cont = ns.ContinentOf(mapID)
    local contName = cont and (ns.CONTINENT_NAMES[cont] or ns.MapName(cont)) or nil
    local extra = {}
    if levels then extra[#extra + 1] = "nível " .. levels end
    if contName then extra[#extra + 1] = contName end
    return name, table.concat(extra, ", ")
end

local function PriceShort(itemID)
    local v = ns.PriceValue(itemID)
    return v and ns.Money(v) or ""
end

-- Item principal de um no (o primeiro da lista, ou o mais aprendido).
local function MainItem(key)
    local node = ns.NODES[key]
    local first = node and node.items and node.items[1]
    if first then return first[1] end
    local learned = ns.LearnedNodeItems(key)
    return learned[1] and learned[1][1] or nil
end

----------------------------------------------------------------------
-- Aba "Onde farmar"
----------------------------------------------------------------------

local function CardText(prof)
    local eff, rank, max, mod = ns.Skill(prof)
    if not eff then return "|cffaaaaaanão aprendida|r" end
    local text = format("%d / %d", rank, max or 0)
    if mod and mod > 0 then text = text .. format(" |cff40c040(+%d)|r", mod) end
    if max and rank >= max and max < 300 then text = text .. "  |cffffd200treine mais|r" end
    return text, rank, max
end

local function CreateCard(parent, prof, index)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(CARD_W, CARD_H)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", PAD + (index - 1) * (CARD_W + CARD_GAP), CONTENT_TOP)
    b.art = Art.New(b, "BACKGROUND", PROF_ART[prof].card, 1, 1, 1, 0.05)
    b.art:SetAllPoints()
    b.sel = Art.New(b, "OVERLAY", ATLAS.cardSelected, GOLD[1], GOLD[2], GOLD[3], 0.12)
    b.sel:SetAllPoints()
    b.sel:Hide()
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 0.9, 0.7, 0.05)
    b.icon = Art.Icon(b, 34)
    b.icon:SetPoint("LEFT", b, "LEFT", 16, 0)
    b.icon:SetTexture(PROF_ICONS[prof])
    b.name = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.name:SetPoint("TOPLEFT", b.icon, "TOPRIGHT", 18, 6)
    b.name:SetText(ns.ProfName(prof))
    b.bar = Art.SkillBar(b, CARD_W - 68 - 14, 22)
    b.bar:SetPoint("BOTTOMLEFT", b.icon, "BOTTOMRIGHT", 16, -6)
    b.value = b.bar.text
    b.prof = prof
    b:SetScript("OnClick", function(self)
        ns.db.options.farmProf = self.prof
        ns.Refresh()
    end)
    return b
end

local function NodeNamesText(nodes, limit)
    local parts = {}
    for i = 1, math.min(limit, #nodes) do
        local n = nodes[i]
        parts[#parts + 1] = ns.Colored(n.color, ns.NODES[n.key].name) .. format(" |cff888888%d|r", n.n)
    end
    if #nodes > limit then parts[#parts + 1] = format("|cff888888+%d|r", #nodes - limit) end
    return table.concat(parts, "  ")
end

local function LeatherNamesText(list, limit)
    local parts = {}
    for i = 1, math.min(limit, #list) do
        parts[#parts + 1] = ns.ItemName(ns.LEATHER[list[i]][1])
    end
    if #list > limit then parts[#parts + 1] = format("+%d", #list - limit) end
    return table.concat(parts, ", ")
end

-- A esquerda, a lista de mapas; a direita, o mapa escolhido com os pontos.
local ZONE_W, ZONE_ROW = 424, 58
local THUMB_W, THUMB_H = 66, 44
local MAP_X = PAD + ZONE_W + 16
local MAP_PANEL_W = FRAME_W - PAD - MAP_X
local MAP_W = MAP_PANEL_W - 10
local MAP_H = math.floor(MAP_W * 668 / 1002)
local LEGEND_ROWS = 5

local function CreateZoneRow(list, i)
    local row = CreateFrame("Button", nil, list)
    RowArt(row, i)
    row.map = Art.Map(row, THUMB_W, THUMB_H)
    row.map:SetPoint("LEFT", row, "LEFT", 9, 0)
    local edge = Art.New(row, "ARTWORK", ATLAS.panel) -- (por baixo do mapa, em volta dele)
    edge:SetPoint("TOPLEFT", row.map, "TOPLEFT", -4, 4)
    edge:SetPoint("BOTTOMRIGHT", row.map, "BOTTOMRIGHT", 4, -4)
    local x = 9 + THUMB_W + 12
    row.score = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.score:SetPoint("TOPRIGHT", row, "TOPRIGHT", -10, -7)
    row.score:SetJustifyH("RIGHT")
    row.title = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.title:SetPoint("TOPLEFT", row, "TOPLEFT", x, -4)
    row.title:SetPoint("RIGHT", row.score, "LEFT", -6, 0)
    row.title:SetJustifyH("LEFT")
    row.title:SetWordWrap(false)
    row.levels = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.levels:SetPoint("TOPLEFT", row, "TOPLEFT", x, -21)
    row.detail = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.detail:SetPoint("TOPLEFT", row, "TOPLEFT", x, -36)
    row.detail:SetWidth(ZONE_W - 14 - x - 6)
    row.detail:SetJustifyH("LEFT")
    row.detail:SetWordWrap(false)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", function(self, button)
        if button == "RightButton" then
            ns.OpenMap(self.mapID)
            return
        end
        frame.farmZone = self.mapID
        ns.Refresh()
    end)
    return row
end

local function UpdateZoneRow(row, z)
    row.mapID = z.mapID
    local name, extra = ZoneTitle(z.mapID)
    row.map:SetMap(z.mapID)
    row.levels:SetText(extra)
    row.sel:SetShown(frame and frame.farmZone == z.mapID)
    if z.nodes then
        row.score:SetText(format("|cffd8c8a0%d pontos|r", z.total))
        row.detail:SetText(NodeNamesText(z.nodes, 3))
    else
        row.score:SetText(ns.Colored(z.best, ns.DIFF[z.best].label))
        row.detail:SetText(LeatherNamesText(z.leathers, 2))
    end
    row.title:SetText(name)
end

-- O painel do mapa escolhido: o mapa, os pontos na cor da dificuldade e a legenda.
local function CreateZonePanel(parent, top, height)
    local p = Art.Panel(parent, MAP_X, top, MAP_PANEL_W, height, 0.35)
    p.map = Art.Map(p, MAP_W, MAP_H)
    p.map:SetPoint("TOPLEFT", p, "TOPLEFT", 5, -5)
    p.dots = Art.Dots(p.map, MAP_W, MAP_H, 5)
    -- o nome do mapa sobre uma faixa escura no pe do mapa
    local over = CreateFrame("Frame", nil, p.dots)
    over:SetAllPoints()
    local band = Art.Fade(over, "ARTWORK", "VERTICAL", { 0, 0, 0 }, 0.9, 0)
    band:SetPoint("BOTTOMLEFT", over, "BOTTOMLEFT", 0, 0)
    band:SetSize(MAP_W, 64)
    p.title = over:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    p.title:SetPoint("BOTTOMLEFT", over, "BOTTOMLEFT", 10, 24)
    p.levels = over:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    p.levels:SetPoint("BOTTOMLEFT", over, "BOTTOMLEFT", 10, 8)
    p.open = Button(over, "Abrir no mapa", 112, 24)
    p.open:SetPoint("BOTTOMRIGHT", over, "BOTTOMRIGHT", -8, 8)
    p.open:SetScript("OnClick", function() ns.OpenMap(frame.farmZone) end)
    p.legend = {}
    local half = math.floor(MAP_W / 2)
    for i = 1, LEGEND_ROWS * 2 do
        local column, line = math.floor((i - 1) / LEGEND_ROWS), (i - 1) % LEGEND_ROWS
        local x, y = 10 + column * half, -MAP_H - 14 - line * 18
        local l = { icon = p:CreateTexture(nil, "ARTWORK") }
        l.icon:SetSize(14, 14)
        l.icon:SetPoint("TOPLEFT", p, "TOPLEFT", x, y)
        l.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        l.right = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        l.right:SetPoint("TOPRIGHT", p, "TOPLEFT", x + half - 18, y)
        l.right:SetJustifyH("RIGHT")
        l.text = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        l.text:SetPoint("TOPLEFT", p, "TOPLEFT", x + 20, y)
        l.text:SetPoint("RIGHT", l.right, "LEFT", -4, 0)
        l.text:SetJustifyH("LEFT")
        l.text:SetWordWrap(false)
        p.legend[i] = l
    end
    return p
end

local function DiffColor(color)
    local d = ns.DIFF[color] or ns.DIFF.none
    return { d.r, d.g, d.b }
end

-- Os pontos do mapa dos nos escolhidos, um por quadradinho (os colados viram um).
local GRID = 90
local function ZoneDots(z)
    local list, seen, colors = {}, {}, {}
    if not z.nodes then return list end
    for _, n in ipairs(z.nodes) do colors[n.key] = DiffColor(n.color) end
    local spots = ns.ZoneSpots and ns.ZoneSpots(z.mapID)
    if not spots then return list end
    -- (na ordem da lista: o no que mais sobe a pericia fica com o quadradinho)
    for _, n in ipairs(z.nodes) do
        for i, key in ipairs(spots.key) do
            if key == n.key then
                local cell = math.floor(spots.x[i] * GRID) * 1000 + math.floor(spots.y[i] * GRID)
                if not seen[cell] then
                    seen[cell] = true
                    list[#list + 1] = { spots.x[i], spots.y[i], colors[key] }
                end
            end
        end
    end
    -- (mapa cheio: fica uma amostra espalhada)
    if #list > MAX_DOTS then
        local some = {}
        for i = 1, MAX_DOTS do some[i] = list[math.floor((i - 1) * #list / MAX_DOTS) + 1] end
        list = some
    end
    return list
end

local function RefreshZonePanel(p, z)
    p:SetShown(z ~= nil)
    if not z then return end
    local name, extra = ZoneTitle(z.mapID)
    p.title:SetText(name)
    p.levels:SetText("|cffd8c8a0" .. extra .. "|r")
    p.map:SetMap(z.mapID)
    p.dots:SetDots(ZoneDots(z))
    local lines = {}
    if z.nodes then
        for _, n in ipairs(z.nodes) do
            local node, item = ns.NODES[n.key], MainItem(n.key)
            lines[#lines + 1] = { item and ns.ItemIcon(item) or TYPE_ICONS[node.t], ns.Colored(n.color, node.name), tostring(n.n) }
        end
        for _, n in ipairs(z.soon) do
            local node, item = ns.NODES[n.key], MainItem(n.key)
            lines[#lines + 1] = { item and ns.ItemIcon(item) or TYPE_ICONS[node.t], ns.Colored("red", node.name),
                "|cff999999aos " .. node.skill .. "|r" }
        end
    else
        lines[1] = { PROF_ICONS[ns.SKINNING], "Criaturas boas agora", format("%d-%d", z.low, z.high) }
        for _, index in ipairs(z.leathers) do
            local l = ns.LEATHER[index]
            lines[#lines + 1] = { ns.ItemIcon(l[1]), ns.ItemName(l[1]), format("|cff999999%d-%d|r", l[2], l[3]) }
        end
        if z.learned then lines[#lines + 1] = { PROF_ICONS[ns.SKINNING], "Você já esfolou aqui", format("%dx", z.learned) } end
    end
    for i, l in ipairs(p.legend) do
        local line = lines[i]
        l.icon:SetShown(line ~= nil)
        if line then l.icon:SetTexture(line[1]) end
        l.text:SetText(line and line[2] or "")
        l.right:SetText(line and line[3] or "")
    end
end

local function FarmSummary(prof, skill)
    local name = ns.ProfName(prof)
    if prof == ns.SKINNING then
        if not skill then
            return format("Você não tem %s. Abaixo, os mapas para quem começa (perícia 1).", name)
        end
        local low, high, goodLow = ns.SkinBand(skill)
        local text = format("%s %d: você esfola criaturas até o nível %d.", name, skill, ns.MaxSkinLevel(skill))
        if goodLow and high then
            text = text .. format(" As que mais sobem a perícia: nível %d a %d.", goodLow, high)
        end
        return text
    end
    local t = TYPE_OF_PROF[prof]
    local base = skill or 1
    local text
    if skill then
        text = format("%s %d: você coleta tudo que pede até %d.", name, skill, skill)
    else
        text = format("Você não tem %s. Abaixo, os mapas para quem começa (perícia 1).", name)
    end
    local nextKey = ns.NextNode(t, base)
    if nextKey then
        local node = ns.NODES[nextKey]
        text = text .. format(" Próximo nó novo: |cffffffff%s|r aos %d (faltam %d).", node.name, node.skill, node.skill - base)
    end
    return text
end

local function RefreshFarm()
    local f = frame
    local options = ns.db.options
    local prof = options.farmProf
    if not prof or not PROF_ICONS[prof] then
        prof = nil
        for _, p in ipairs(ns.GATHER_PROFS) do
            if ns.HasProfession(p) then
                prof = p
                break
            end
        end
        prof = prof or ns.HERBALISM
    end
    for _, card in ipairs(f.cards) do
        local text, rank, max = CardText(card.prof)
        card.bar:SetText(text)
        card.bar:SetSkill(card.prof, rank, max)
        card.icon:SetDesaturated(rank == nil)
        card.sel:SetShown(card.prof == prof)
    end
    local skill = ns.Skill(prof)
    f.farmSummary:SetText(FarmSummary(prof, skill))
    local data
    if prof == ns.SKINNING then
        data = ns.FarmZonesForSkinning(skill or 1)
    else
        data = ns.FarmZonesForNodes(TYPE_OF_PROF[prof], skill or 1)
    end
    local keep = f.farmShownProf == prof
    f.farmShownProf = prof
    local zone
    for _, z in ipairs(data) do
        if z.mapID == f.farmZone then zone = z end
    end
    zone = zone or data[1]
    f.farmZone = zone and zone.mapID
    f.zoneList:SetData(data, keep)
    RefreshZonePanel(f.farmPanel, zone)
    f.farmEmpty:SetShown(#data == 0)
end

----------------------------------------------------------------------
-- Aba "Recursos"
----------------------------------------------------------------------

local FILTERS = {
    { key = "all", label = "Todos" },
    { key = "herb", label = "Ervas" },
    { key = "ore", label = "Minérios" },
    { key = "skin", label = "Couros" },
}

-- Todos os recursos: { id = "node:chave" ou "leather:indice", ... }
local function ResourceList()
    local options = ns.db.options
    local list = {}
    local filter = options.filter or "all"
    if filter == "all" or filter == "herb" or filter == "ore" then
        for key, node in pairs(ns.NODES) do
            if filter == "all" or filter == node.t then
                local skill = ns.Skill(node.prof)
                if not options.onlyMine or (skill and skill >= node.skill) then
                    list[#list + 1] = { id = "node:" .. key, node = key, prof = node.prof, skill = node.skill,
                        name = node.name, item = MainItem(key) }
                end
            end
        end
    end
    if filter == "all" or filter == "skin" then
        local skill = ns.Skill(ns.SKINNING)
        for index, l in ipairs(ns.LEATHER) do
            local req = ns.SkinReq(l[2])
            if not options.onlyMine or (skill and skill >= req) then
                list[#list + 1] = { id = "leather:" .. index, leather = index, prof = ns.SKINNING, skill = req,
                    name = ns.ItemName(l[1]), item = l[1] }
            end
        end
    end
    local profOrder = { [182] = 1, [186] = 2, [393] = 3 }
    table.sort(list, function(a, b)
        if a.prof ~= b.prof then return profOrder[a.prof] < profOrder[b.prof] end
        if a.skill ~= b.skill then return a.skill < b.skill end
        return a.name < b.name
    end)
    return list
end

local function CreateResourceRow(list, i)
    local row = CreateFrame("Button", nil, list)
    RowArt(row, i)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(16, 16)
    row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    row.skill = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.skill:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
    row.skill:SetWidth(30)
    row.skill:SetJustifyH("RIGHT")
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", row.skill, "RIGHT", 8, 0)
    row.name:SetPoint("RIGHT", row, "RIGHT", -86, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.price = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.price:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row.price:SetJustifyH("RIGHT")
    row:SetScript("OnClick", function(self)
        ns.db.options.selected = self.id
        ns.Refresh()
    end)
    row:SetScript("OnEnter", function(self)
        if self.item then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            local ok = GameTooltip.SetItemByID and pcall(GameTooltip.SetItemByID, GameTooltip, self.item)
            if not ok then GameTooltip:SetHyperlink("item:" .. self.item) end
            GameTooltip:Show()
        end
    end)
    row:SetScript("OnLeave", HideTip)
    return row
end

local function UpdateResourceRow(row, r)
    row.id = r.id
    row.item = r.item
    row.icon:SetTexture(r.item and ns.ItemIcon(r.item) or TYPE_ICONS[r.node and ns.NODES[r.node].t] or 134400)
    local skill = ns.Skill(r.prof)
    local color = ns.GatherColor(r.skill, skill)
    row.skill:SetText(ns.Colored(color, tostring(r.skill)))
    local name = r.name
    if r.node then
        name = ns.NODES[r.node].name
    elseif r.item then
        name = ns.ItemName(r.item)
    end
    row.name:SetText(name)
    row.price:SetText(r.item and PriceShort(r.item) or "")
    row.sel:SetShown(ns.db.options.selected == r.id)
end

-- Linhas do painel de detalhes. O titulo (line.big) usa a altura da linha dele e
-- da seguinte, que traz a pericia: as duas comecam depois do icone grande.
local DETAIL_ROW = 18
local HERO_ICON, HERO_X = 30, 50
local function CreateDetailRow(list, i)
    local row = CreateFrame("Button", nil, list)
    row.hl = Art.New(row, "HIGHLIGHT", ATLAS.rowHover, 1, 1, 1, 0.05)
    row.hl:SetAllPoints()
    row.hl:SetAlpha(0.45)
    -- (do titulo da ficha: faixa e icone emoldurado, da altura de duas linhas)
    row.band = Art.Fade(row, "BACKGROUND", "HORIZONTAL", { 0.85, 0.6, 0.25 }, 0.2, 0)
    row.band:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 3)
    row.band:SetSize(DETAIL_W - 14, 2 * DETAIL_ROW + 6)
    row.rule = Art.Fade(row, "ARTWORK", "HORIZONTAL", BRONZE, 0.8, 0)
    row.rule:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 2, -2)
    row.rule:SetSize(DETAIL_W - 40, 1)
    row.icon = Art.Icon(row, 14)
    row.left = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.left:SetJustifyH("LEFT")
    row.left:SetWordWrap(false)
    row.right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.right:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row.right:SetJustifyH("RIGHT")
    row:SetScript("OnEnter", function(self)
        local line = self.line
        if not line then return end
        if line.item then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            local ok = GameTooltip.SetItemByID and pcall(GameTooltip.SetItemByID, GameTooltip, line.item)
            if not ok then GameTooltip:SetHyperlink("item:" .. line.item) end
            GameTooltip:Show()
        elseif line.spell then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            local ok = GameTooltip.SetSpellByID and pcall(GameTooltip.SetSpellByID, GameTooltip, line.spell)
            if not ok then GameTooltip:SetHyperlink("spell:" .. line.spell) end
            GameTooltip:Show()
        elseif line.tip then
            ShowTip(self, line.tipTitle or "", line.tip)
        end
    end)
    row:SetScript("OnLeave", HideTip)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", function(self, button)
        local line = self.line
        if not line then return end
        if button == "RightButton" then
            if line.way then ns.OpenMap(line.way.m) end
            return
        end
        local chatLink = IsModifiedClick and IsModifiedClick("CHATLINK")
        if line.way then
            ns.CreateRoute(line.way)
        elseif line.cancelRoute then
            ns.CancelRoute()
        elseif line.go and not chatLink then
            line.go()
        elseif line.map then
            ns.OpenMap(line.map)
        elseif line.select then
            ns.db.options.selected = line.select
            ns.Refresh()
        elseif line.cloth and not chatLink then
            ns.db.options.clothSel = line.cloth
            ns.db.options.tab = "cloth"
            ns.Refresh()
        elseif line.item and chatLink then
            local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
            local link = getInfo and select(2, ns.Safe(getInfo, line.item))
            if link and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
        end
    end)
    return row
end

local function UpdateDetailRow(row, line, index, list)
    row.line = line
    local before = index and list and list.data[index - 1]
    local hero = line.big and line.icon
    local underHero = before and before.big and before.icon
    local font = line.big and "GameFontNormalLarge" or line.header and "GameFontNormal" or "GameFontHighlightSmall"
    row.left:SetFontObject(font)
    local x = underHero and HERO_X or 4 + (line.indent or 0) * 14
    row.icon:ClearAllPoints()
    row.left:ClearAllPoints()
    row.band:SetShown(hero and true or false)
    row.rule:SetShown(line.header and not line.big and true or false)
    row.icon.slot:SetShown(hero and true or false)
    row.icon:SetShown(line.icon and true or false)
    if hero then
        row.icon:SetTexture(line.icon)
        row.icon:SetSize(HERO_ICON, HERO_ICON)
        row.icon:SetPoint("TOPLEFT", row, "TOPLEFT", 10, -3)
        row.left:SetPoint("LEFT", row, "LEFT", HERO_X, 0)
    elseif line.icon then
        row.icon:SetTexture(line.icon)
        row.icon:SetSize(14, 14)
        row.icon:SetPoint("LEFT", row, "LEFT", x, 0)
        row.left:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
    else
        row.left:SetPoint("LEFT", row, "LEFT", x, 0)
    end
    -- (o texto da esquerda vai ate o da direita)
    local right = line.right or ""
    row.right:SetText(right)
    row.left:SetPoint("RIGHT", row, "RIGHT", right == "" and -4 or -math.ceil(row.right:GetStringWidth() or 158) - 12, 0)
    row.left:SetText(line.text or "")
    if line.color then
        row.left:SetTextColor(line.color[1], line.color[2], line.color[3])
    elseif line.header then
        row.left:SetTextColor(1, 0.82, 0)
    elseif line.sub then
        row.left:SetTextColor(0.6, 0.6, 0.6)
    else
        row.left:SetTextColor(0.9, 0.9, 0.9)
    end
    row.hl:SetShown((line.item or line.spell or line.map or line.select or line.tip or line.cloth or line.way or line.go)
        and true or false)
end

-- O painel de detalhes de uma aba, sobre o desenho da profissao (list:SetProf).
local function DetailPanel(parent, prof)
    local panel = Art.Panel(parent, DETAIL_X - 8, CONTENT_TOP + 2, DETAIL_W + 14, DETAIL_H + 4, 0.35)
    local art = panel:CreateTexture(nil, "BACKGROUND", nil, 1)
    art:SetPoint("TOPLEFT", panel, "TOPLEFT", 3, -3)
    art:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -3, 3)
    local list = CreateScrollList(panel, DETAIL_W, DETAIL_H - 12, DETAIL_ROW, CreateDetailRow, UpdateDetailRow)
    list:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -8)
    function list:SetProf(id)
        if id == self.prof then return end
        self.prof = id
        art:SetShown(PROF_ART[id] and Art.Set(art, PROF_ART[id].page) or false)
    end
    list:SetProf(prof)
    return list
end

-- O fundo de uma lista a esquerda.
local function ListPanel(parent, top)
    return Art.Panel(parent, PAD - 4, top + 4, LIST_W + 8, FRAME_H + top - FOOTER_H + 2, 0.35)
end

-- Construtores de linhas.
local function L(lines, t) lines[#lines + 1] = t end
local function Header(lines, text, extra)
    if #lines > 0 then L(lines, { text = " " }) end
    local t = { text = text, header = true }
    for k, v in pairs(extra or {}) do t[k] = v end
    L(lines, t)
end
local function Sub(lines, text, indent) L(lines, { text = text, sub = true, indent = indent }) end

local function AddPrice(lines, itemID)
    Header(lines, "Casa de Leilões: " .. ns.ItemName(itemID))
    local p = ns.PriceInfo(itemID)
    if not p or (not p.min and not p.none) then
        Sub(lines, "Sem preço ainda. Abra a Casa de Leilões: o addon atualiza os materiais sozinho.")
        return
    end
    if p.min then
        L(lines, { text = "Menor preço", right = ns.Money(p.min) .. " |cff888888" .. ns.Ago(p.t) .. "|r", indent = 1 })
        if p.mkt then
            L(lines, { text = "Média de mercado (25% mais baratos)", right = ns.Money(p.mkt) .. " |cff888888" .. ns.Ago(p.mktT) .. "|r", indent = 1,
                tip = "Média ponderada das ofertas mais baratas que somam 25% do que está à venda (pelo menos 20 unidades). Vem das buscas por item e das varreduras completas.",
                tipTitle = "Média de mercado" })
        end
        if p.avg then
            L(lines, { text = format("Média dos últimos 7 dias (%d %s com preço)", p.days, p.days == 1 and "dia" or "dias"), right = ns.Money(p.avg), indent = 1 })
        end
        if p.qty then L(lines, { text = "Unidades à venda", right = tostring(p.qty), indent = 1 }) end
    end
    if p.none then Sub(lines, "Sem ofertas na última consulta (" .. ns.Ago(p.none) .. ").", 1) end
end

local function RecipeLine(r, itemID)
    local qty = 0
    for _, rg in ipairs(r.reagents) do
        if rg[1] == itemID then qty = rg[2] end
    end
    local skill = ns.Skill(r.prof)
    local color = ns.RecipeColor(r, skill)
    local known = ns.KnowsRecipe(r.id) and (CHECK .. " ") or ""
    local name = ns.RecipeName(r)
    local icon = r.out and ns.ItemIcon(r.out) or 136243
    local nameText = r.out and ("|c" .. ns.QualityHex(ns.ItemQuality(r.out)) .. name .. "|r") or name
    if r.out and r.qty and r.qty > 1 then nameText = nameText .. format(" |cff888888x%d|r", r.qty) end
    local skillText = (r.skill and r.skill > 0) and tostring(r.skill) or "?"
    if color then skillText = ns.Colored(color, skillText) end
    local right = format("%s%s  |cffaaaaaa%dx|r", known, skillText, qty)
    return { text = nameText, right = right, icon = icon, indent = 1, item = r.out, spell = not r.out and r.id or nil }
end

local function AddUses(lines, itemID, depth)
    local uses = ns.UsesOf(itemID)
    if #uses == 0 and depth and depth > 0 then return end
    local title = depth and depth > 0 and ("Depois: " .. ns.ItemName(itemID) .. " é usado em") or "Usado para criar"
    Header(lines, format("%s (%d %s)", title, #uses, #uses == 1 and "receita" or "receitas"))
    if #uses == 0 then
        if ns.RecipeCount() == 0 then
            Sub(lines, "Receitas ainda não carregadas (abra a janela de uma profissão para o addon aprender).")
        else
            Sub(lines, "Nenhuma receita conhecida usa este item.")
        end
        return
    end
    local mine = ns.MyProfessions()
    local groups, order = {}, {}
    for _, r in ipairs(uses) do
        if not groups[r.prof] then
            groups[r.prof] = {}
            order[#order + 1] = r.prof
        end
        table.insert(groups[r.prof], r)
    end
    table.sort(order, function(a, b)
        local ma, mb = mine[a] and 1 or 0, mine[b] and 1 or 0
        if ma ~= mb then return ma > mb end
        return ns.ProfName(a) < ns.ProfName(b)
    end)
    local chained = {}
    for _, prof in ipairs(order) do
        local skill = ns.Skill(prof)
        local title = ns.ProfName(prof) .. format(" (%d)", #groups[prof])
        if skill then title = title .. format("  |cff40c040você: %d|r", skill) end
        L(lines, { text = title, color = { 0.95, 0.75, 0.3 } })
        for _, r in ipairs(groups[prof]) do
            L(lines, RecipeLine(r, itemID))
            local bolt = r.out and ns.BOLT_FROM[r.out]
            if r.out and not (depth and depth > 0) and (prof == ns.MINING or (bolt and bolt.cloth == itemID)) then
                chained[#chained + 1] = r.out
            end
        end
    end
    for _, out in ipairs(chained) do AddUses(lines, out, 1) end
end

local function BuildNodeDetail(key)
    local node = ns.NODES[key]
    local lines = {}
    local main = MainItem(key)
    L(lines, { text = node.name, big = true, icon = main and ns.ItemIcon(main) or TYPE_ICONS[node.t], item = main })
    local skill = ns.Skill(node.prof)
    local color = ns.GatherColor(node.skill, skill)
    L(lines, { text = ns.Colored(color, format("%s %d", ns.ProfName(node.prof), node.skill)), right = SkillStatus(node.skill, skill, color) })
    local o, y, g, gray = ns.GatherSteps(node.skill)
    L(lines, { text = format("%s %d    %s %d    %s %d    %s %d", ns.Colored("orange", "Laranja"), o, ns.Colored("yellow", "Amarelo"), y,
        ns.Colored("green", "Verde"), g, ns.Colored("gray", "Cinza"), gray), sub = true,
        tip = "Laranja: a perícia sempre sobe. Amarelo: quase sempre. Verde: às vezes. Cinza: não sobe mais.",
        tipTitle = "Cores da perícia" })

    Header(lines, "O que dá")
    for _, it in ipairs(node.items or {}) do
        L(lines, { text = ns.ItemText(it[1]), right = (it[2] and Pct(it[2]) or "") .. "   " .. PriceShort(it[1]), item = it[1], indent = 1 })
    end
    if node.approx then Sub(lines, "Lista do Classic, ainda não conferida no Forever.", 1) end
    local learned, loots = ns.LearnedNodeItems(key)
    if loots > 0 then
        Sub(lines, format("Nas suas %d %s:", loots, loots == 1 and "coleta" or "coletas"), 1)
        for _, it in ipairs(learned) do
            L(lines, { text = ns.ItemText(it[1]), right = Pct(it[2]) .. "   " .. PriceShort(it[1]), item = it[1], indent = 2 })
        end
    elseif not node.items or #node.items == 0 then
        Sub(lines, "Ainda sem dados: colete um e o addon anota o que veio.", 1)
    end

    Header(lines, "Onde encontrar")
    local zones = ns.NodeZones(key)
    if #zones == 0 then
        Sub(lines, node.where or "Sem pontos de spawn conhecidos ainda (o addon anota onde você coletar).", 1)
    else
        for i = 1, math.min(14, #zones) do
            local z = zones[i]
            local name, extra = ZoneTitle(z.mapID)
            local right = z.n > 0 and format("%d pontos", z.n) or ""
            if z.learned then right = right .. format("  |cff40c040você: %d|r", z.learned) end
            L(lines, { text = name .. "  |cff888888" .. extra .. "|r", right = right, map = z.mapID, indent = 1,
                tip = "Clique para abrir o mapa.", tipTitle = name })
        end
        if #zones > 14 then Sub(lines, format("e mais %d %s", #zones - 14, #zones == 15 and "mapa" or "mapas"), 1) end
    end

    if main then
        AddPrice(lines, main)
        AddUses(lines, main)
    end
    return lines
end

local function BuildLeatherDetail(index)
    local l = ns.LEATHER[index]
    local itemID = l[1]
    local lines = {}
    L(lines, { text = ns.ItemName(itemID), big = true, icon = ns.ItemIcon(itemID), item = itemID })
    local skill = ns.Skill(ns.SKINNING)
    local req = ns.SkinReq(l[2])
    local color = ns.GatherColor(req, skill)
    L(lines, { text = ns.Colored(color, format("%s %d", ns.ProfName(ns.SKINNING), req)), right = SkillStatus(req, skill, color) })
    L(lines, { text = format("Criaturas de nível %d a %d (perícia %d a %d)", l[2], l[3], req, ns.SkinReq(l[3])) })
    if skill then
        L(lines, { text = format("Você esfola criaturas até o nível %d.", ns.MaxSkinLevel(skill)), sub = true })
    end
    if l[5] then L(lines, { text = l[5] }) end
    Sub(lines, "A perícia para esfolar depende do nível da criatura: até 10, qualquer uma; de 11 a 20, (nível - 10) x 10; acima de 20, nível x 5.")

    Header(lines, "Onde encontrar")
    local zones = ns.LeatherZones(index)
    if #zones == 0 then
        Sub(lines, "Sem mapas conhecidos ainda (o addon anota onde você esfolar este item).", 1)
    else
        for i = 1, math.min(14, #zones) do
            local z = zones[i]
            local name, extra = ZoneTitle(z.mapID)
            local right = z.learned and format("|cff40c040você esfolou aqui: %d|r", z.learned) or ""
            L(lines, { text = name .. "  |cff888888" .. extra .. "|r", right = right, map = z.mapID, indent = 1,
                tip = "Clique para abrir o mapa.", tipTitle = name })
        end
        if #zones > 14 then Sub(lines, format("e mais %d %s", #zones - 14, #zones == 15 and "mapa" or "mapas"), 1) end
    end
    AddPrice(lines, itemID)
    AddUses(lines, itemID)
    return lines
end

local function RefreshResources()
    local f = frame
    local options = ns.db.options
    for _, b in ipairs(f.filterButtons) do
        b:SetSelected(b.key == (options.filter or "all"))
    end
    f.onlyMine:Update()
    local list = ResourceList()
    local keep = f.resShownFilter == (options.filter or "all") .. tostring(options.onlyMine)
    f.resShownFilter = (options.filter or "all") .. tostring(options.onlyMine)
    f.resList:SetData(list, keep)
    f.resEmpty:SetShown(#list == 0)

    local sel = options.selected
    local valid = false
    for _, r in ipairs(list) do
        if r.id == sel then valid = true end
    end
    if not valid and list[1] then
        sel = list[1].id
        options.selected = sel
        f.resList:Refresh()
    end
    local lines = {}
    local kind, id = tostring(sel or ""):match("^(%a+):(.+)$")
    if kind == "node" and ns.NODES[id] then
        lines = BuildNodeDetail(id)
    elseif kind == "leather" and ns.LEATHER[tonumber(id)] then
        lines = BuildLeatherDetail(tonumber(id))
    end
    f.detail:SetProf(kind == "node" and ns.NODES[id] and ns.NODES[id].prof or ns.SKINNING)
    local keepDetail = f.detailShown == sel
    f.detailShown = sel
    f.detail:SetData(lines, keepDetail)
end

----------------------------------------------------------------------
-- Textos longos e lista generica (abas Panos, Alfaiataria e Pesca)
----------------------------------------------------------------------

-- A largura de um texto na fonte das linhas (o ElvUI e outros addons trocam a
-- fonte e o tamanho dela).
local ruler
local function TextWidth(text)
    if not ruler then
        ruler = UIParent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        ruler:Hide()
    end
    ruler:SetText(text)
    return ruler:GetStringWidth() or 0
end

-- Quebra um texto em pedacos que cabem em 'width' pontos: as linhas do painel
-- de detalhes nao quebram sozinhas.
-- first: a largura da primeira linha, se for outra.
local function Wrap(text, width, first)
    local out, line = {}, ""
    for word in tostring(text or ""):gmatch("%S+") do
        local longer = line == "" and word or line .. " " .. word
        -- (40 letras cabem em qualquer fonte: nem mede)
        if line ~= "" and #longer > 40 and TextWidth(longer) > (#out == 0 and first or width) then
            out[#out + 1] = line
            line = word
        else
            line = longer
        end
    end
    if line ~= "" then out[#out + 1] = line end
    return out
end

-- Paragrafo: uma ou mais linhas do painel, com os mesmos campos em todas.
local function Para(lines, text, extra)
    local indent = extra and extra.indent or 0
    local last, width = lines[#lines], DETAIL_W - 24 - indent * 14
    for _, piece in ipairs(Wrap(text, width, last and last.big and last.icon and DETAIL_W - 20 - HERO_X)) do
        local t = { text = piece }
        for k, v in pairs(extra or {}) do t[k] = v end
        L(lines, t)
    end
end

-- "+1g 20s" (verde) ou "-35s" (vermelho).
local function MoneyDiff(v)
    if not v then return "?" end
    if v >= 0 then return "|cff40c040+|r" .. ns.Money(v) end
    return "|cffff6060-|r" .. ns.Money(-v)
end

local Coord = ns.CoordText

local function ItemCount(itemID)
    local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
    if not fn then return nil end
    return tonumber((ns.Safe(fn, itemID)))
end

----------------------------------------------------------------------
-- NPCs com rota: clique esquerdo cria a rota no TomTom, direito abre o mapa
----------------------------------------------------------------------

local MAP_ICON = "Interface\\Icons\\INV_Misc_Map_01"
local FACTION_NAMES = { Horde = "Horda", Alliance = "Aliança" }
local MAX_OTHERS = 4 -- outras opcoes mostradas, alem da recomendada

local function RouteTip()
    return (ns.TomTom() and "Clique: cria a rota e a seta do TomTom aponta o caminho."
        or "Clique: marca o lugar no mapa do jogo (com o TomTom ligado, a seta dele aponta o caminho).")
        .. "\nBotão direito: abre o mapa."
end

-- Rota ativa: para onde a seta aponta antes e como cancelar.
local function AddRouteState(lines, way, indent)
    local active, stop = ns.IsRouteTo(way)
    if not active then return end
    if stop then Sub(lines, "A seta aponta primeiro para: " .. stop .. ".", indent) end
    L(lines, { text = "Cancelar a rota", color = { 1, 0.5, 0.4 }, indent = indent, cancelRoute = true,
        tipTitle = "Cancelar a rota", tip = "Tira do TomTom os pontos desta rota." })
end

local ISLAND = 2521 -- Zephras Isle, onde os Skyborne comecam

-- "sua cidade, a 820 jardas", "de zepelim", "a 1.200 jardas"
local function WhereText(o)
    local parts = {}
    if o.home then
        local mapID = o.npc[2]
        parts[1] = "|cff40c040" .. (ns.CAPITALS[mapID] and "sua cidade" or mapID == ISLAND and "sua ilha"
            or "sua zona inicial") .. "|r"
    end
    if o.rides and o.rides[1] then
        parts[#parts + 1] = "de " .. o.rides[1].kind
    elseif o.yards then
        parts[#parts + 1] = o.yards < 15 and "aqui do lado" or format("a %s jardas", ns.YardsText(o.yards))
    end
    return table.concat(parts, ", ")
end

-- (npc.only: um lugar, sem NPC)
local function NpcLine(o, color)
    local npc = o.npc
    local way = ns.NpcWay(npc)
    local tip = ns.NpcPlace(npc)
    if way then tip = format("%s, %s %s%s", tip, Coord(npc[3]), Coord(npc[4]), npc.inside and " (a entrada)" or "") end
    if npc.note then tip = tip .. "\n" .. npc.note end
    return {
        text = (npc.only and "" or npc[1] .. ", ") .. ns.NpcPlace(npc), icon = MAP_ICON, indent = 1, color = color, way = way,
        right = ns.IsRouteTo(way) and "|cff40c040rota ativa|r" or WhereText(o),
        tipTitle = npc.only and (npc[6] or ns.MapName(npc[2])) or npc[1], tip = way and (tip .. "\n\n" .. RouteTip()) or tip,
    }
end

-- Por que a recomendacao nao e um NPC da cidade do personagem. group.this: o
-- que o vendedor vende ("este padrão", "esta receita"; padrao: "este " com
-- group.thing); kind "place": um lugar, sem porque.
local function WhyText(group, who, what)
    local first = group.list[1]
    if group.kind == "quest" or group.kind == "place" or first.home then return nil end
    local this = group.this or "este " .. (group.thing or "item")
    if group.kind == "vendor" and group.total == 1 then return format("É o único vendedor conhecido d%s.", this) end
    if #who.homes == 0 then return nil end
    local names = {}
    for i, home in ipairs(who.homes) do names[i] = ns.MapName(home) end
    local where = table.concat(names, " ou ")
    if group.kind == "vendor" then return format("Nenhum vendedor de %s tem %s.", where, this) end
    local text = format("Nenhum treinador de %s ensina %s", where, what)
    if group.total == 1 and who.faction then
        return text .. format(": %s é o único da %s.", first.npc[1], FACTION_NAMES[who.faction])
    end
    return text .. "."
end

-- O NPC recomendado para o personagem e, se nao for resumido, o porque e as
-- outras opcoes. what: "esta receita" ou "este nível".
local function AddNpcs(lines, group, who, what, brief)
    local first = group.list[1]
    if not first then return end
    L(lines, NpcLine(first, { 1, 1, 1 }))
    AddRouteState(lines, ns.NpcWay(first.npc), 2)
    if group.quest then Para(lines, "Missão: " .. group.quest .. ".", { sub = true, indent = 2 }) end
    if first.npc.note then Para(lines, first.npc.note, { sub = true, indent = 2 }) end
    if brief then return end
    local why = WhyText(group, who, what)
    if why then Para(lines, why, { sub = true, indent = 2 }) end
    local last = math.min(#group.list, 1 + MAX_OTHERS)
    if last < 2 then return end
    L(lines, { text = "Outras opções:", sub = true, indent = 1 })
    for i = 2, last do
        L(lines, NpcLine(group.list[i], { 0.75, 0.75, 0.75 }))
        AddRouteState(lines, ns.NpcWay(group.list[i].npc), 2)
    end
    if #group.list > last then Sub(lines, #group.list - last == 1 and "e em mais 1 lugar."
        or format("e em mais %d lugares.", #group.list - last), 2) end
end

-- Cabecalho com o personagem que o addon reconheceu. groups: ns.WhereToLearn.
local function WhereHeader(lines, title, who, groups)
    local parts = {}
    if who.race then parts[1] = who.race end
    if who.faction then parts[#parts + 1] = FACTION_NAMES[who.faction] end
    Header(lines, title, { right = #parts > 0 and ("|cff888888para " .. table.concat(parts, ", ") .. "|r") or nil })
    for _, group in ipairs(groups) do
        for _, o in ipairs(group.list) do
            if o.npc[2] then -- (ha para onde ir)
                local what = o.npc.only and "Clique no lugar" or "Clique no NPC"
                Sub(lines, what .. (ns.TomTom() and " para criar a rota no TomTom. Botão direito: abre o mapa."
                    or " para marcar no mapa. Com o TomTom ligado, a seta dele aponta o caminho."), 1)
                return
            end
        end
    end
end

local function AddWhereToLearn(lines, r, known)
    local who = ns.Who()
    local only = ns.RecipeFaction(r.id)
    if only and who.faction and only ~= who.faction then
        Sub(lines, format("Só a %s aprende esta receita.", FACTION_NAMES[only]))
        return
    end
    local groups = ns.WhereToLearn(r.id, who)
    if #groups == 0 then
        local npc = ns.OtherFactionVendor(r.id, who)
        if npc then
            Para(lines, format("Só a %s tem vendedor d%s: %s, %s.", FACTION_NAMES[npc[5]], ns.CraftOf(r.id).this, npc[1],
                ns.NpcPlace(npc)), { sub = true })
        end
        local other = not npc and ns.OtherFactionQuest(r.id, who)
        if other then
            Para(lines, format("A missão é só da %s. O plano não se vincula: procure na Casa de Leilões.", FACTION_NAMES[other]), { sub = true })
        end
        return
    end
    WhereHeader(lines, "Onde aprender", who, groups)
    for _, group in ipairs(groups) do AddNpcs(lines, group, who, "esta receita", known) end
end

local function CreateListRow(list, i)
    local row = CreateFrame("Button", nil, list)
    RowArt(row, i)
    row.rule = Art.Fade(row, "ARTWORK", "HORIZONTAL", BRONZE, 0.8, 0)
    row.rule:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 6, 0)
    row.rule:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -6, 0)
    row.rule:SetHeight(1)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(16, 16)
    row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    row.lead = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.lead:SetPoint("LEFT", row, "LEFT", 24, 0)
    row.lead:SetWidth(56)
    row.lead:SetJustifyH("RIGHT")
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", row.lead, "RIGHT", 8, 0)
    row.name:SetPoint("RIGHT", row, "RIGHT", -74, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.right:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row.right:SetJustifyH("RIGHT")
    row:SetScript("OnClick", function(self)
        if self.onClick then self.onClick(self) end
    end)
    row:SetScript("OnEnter", function(self)
        if self.item then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            local ok = GameTooltip.SetItemByID and pcall(GameTooltip.SetItemByID, GameTooltip, self.item)
            if not ok then GameTooltip:SetHyperlink("item:" .. self.item) end
            GameTooltip:Show()
        elseif self.tip then
            ShowTip(self, self.tipTitle or "", self.tip)
        end
    end)
    row:SetScript("OnLeave", HideTip)
    return row
end

-- d = { header = texto } ou { icon, lead, name, right, item, tip, tipTitle, selected, onClick }
local function UpdateListRow(row, d)
    row.onClick = not d.header and d.onClick or nil
    row.item, row.tip, row.tipTitle = d.item, d.tip, d.tipTitle
    row.right:SetText(d.right or "")
    row.rule:SetShown(d.header and true or false)
    -- (o titulo de um grupo usa a linha inteira; o nome, tudo ate o texto da direita)
    local used = d.header and 4 or math.min(74, math.ceil(row.right:GetStringWidth() or 64) + 12)
    row.name:ClearAllPoints()
    row.name:SetPoint("LEFT", d.header and row or row.lead, d.header and "LEFT" or "RIGHT", 8, 0)
    row.name:SetPoint("RIGHT", row, "RIGHT", -used, 0)
    if d.header then
        row.icon:Hide()
        row.lead:SetText("")
        row.name:SetText("|cffffd200" .. d.header .. "|r")
        row.sel:Hide()
        row.hl:SetAlpha(0)
        return
    end
    row.hl:SetAlpha(0.5)
    if d.icon then
        row.icon:SetTexture(d.icon)
        row.icon:Show()
    else
        row.icon:Hide()
    end
    row.lead:SetText(d.lead or "")
    row.name:SetText(d.name or "")
    row.sel:SetShown(d.selected and true or false)
end

-- A barra de pericia acima da lista de um oficio, e onde a lista comeca.
local LIST_TOP = CONTENT_TOP - 64
local function StatusBar(page)
    local bar = Art.SkillBar(page, LIST_W + 8, 24)
    bar:SetPoint("TOPLEFT", page, "TOPLEFT", PAD - 4, CONTENT_TOP - 30)
    return bar
end

-- As pecas que a aba Pesca usa (FishingUI.lua).
ns.UI = {
    Label = Label, ShowTip = ShowTip, HideTip = HideTip, Button = Button, CreateScrollList = CreateScrollList,
    CreateListRow = CreateListRow, UpdateListRow = UpdateListRow, DetailPanel = DetailPanel,
    L = L, Header = Header, Sub = Sub, Para = Para, AddPrice = AddPrice, PriceShort = PriceShort, ZoneTitle = ZoneTitle,
    ItemCount = ItemCount, RouteTip = RouteTip, NpcLine = NpcLine, AddNpcs = AddNpcs, AddRouteState = AddRouteState,
    WhereHeader = WhereHeader, FACTION_NAMES = FACTION_NAMES, ACCENT = ACCENT, CHECK = CHECK,
    PAD = PAD, CONTENT_TOP = CONTENT_TOP, FOOTER_H = FOOTER_H, FRAME_H = FRAME_H, LIST_W = LIST_W, LIST_TOP = LIST_TOP,
    Page = Page, ListPanel = ListPanel, StatusBar = StatusBar,
}

----------------------------------------------------------------------
-- Aba "Panos"
----------------------------------------------------------------------

local CLOTH_GROUPS = {
    { label = "Panos (humanoides)", kinds = { cloth = true } },
    { label = "Felcloth e Mooncloth", kinds = { demon = true, craft = true } },
    { label = "Sedas (aranhas)", kinds = { spider = true } },
}
local FIT_HEX = { ["in"] = "ff40c040", low = "ff888888", high = "ffe06050" }
local ZONE_KINDS = {
    dungeon = " |cff888888(masmorra)|r", raid = " |cff888888(raide)|r", bg = " |cff888888(campo de batalha)|r",
}

-- "10-21", "54+" ou "61" -> menor e maior nivel.
local function LevelRange(text)
    text = tostring(text or "")
    local a, b = text:match("^(%d+)%-(%d+)$")
    if a then return tonumber(a), tonumber(b) end
    a = text:match("^(%d+)%+$")
    if a then return tonumber(a), 63 end
    a = text:match("^(%d+)$")
    if a then return tonumber(a), tonumber(a) end
    return nil
end

-- "nível 10-21" na cor da faixa do personagem.
local function LevelsText(text, level)
    local a, b = LevelRange(text)
    if not a then return "" end
    return "|c" .. FIT_HEX[ns.LevelFit(a, b, level)] .. "nível " .. text .. "|r"
end

local function ClothSummaryText(level)
    local mine = {}
    for _, c in ipairs(ns.CLOTH) do
        if c.kind == "cloth" and ns.LevelFit(c.min, c.max, level) == "in" then mine[#mine + 1] = ns.ItemName(c.id) end
    end
    if #mine == 0 then return format("Seu nível: %d. Clique num pano para ver onde farmar.", level) end
    return format("Seu nível: %d. Criaturas do seu nível dão |cffffffff%s|r.", level, table.concat(mine, " e "))
end

local function ClothListData()
    local o = ns.db.options
    local level = ns.PlayerLevel()
    local data = {}
    for _, g in ipairs(CLOTH_GROUPS) do
        data[#data + 1] = { header = g.label }
        for index, c in ipairs(ns.CLOTH) do
            if g.kinds[c.kind] then
                local lead = ""
                if c.kind ~= "craft" then
                    lead = "|c" .. FIT_HEX[ns.LevelFit(c.min, c.max, level)] .. c.min .. "-" .. c.max .. "|r"
                end
                data[#data + 1] = {
                    icon = ns.ItemIcon(c.id), lead = lead, name = ns.ItemName(c.id), right = PriceShort(c.id),
                    item = c.id, selected = o.clothSel == index,
                    onClick = function()
                        o.clothSel = index
                        ns.Refresh()
                    end,
                }
            end
        end
    end
    return data
end

-- Mooncloth: lucro de cada recarga e os Pocos da Lua.
local function AddMooncloth(lines)
    local felcloth, moon = ns.PriceValue(14256), ns.PriceValue(14342)
    Header(lines, "Mooncloth: 2 Felcloth num Poço da Lua")
    Para(lines, "Alfaiataria 230. Recarga de 4 dias. Padrão: Qia, em Everlook (Winterspring).", { indent = 1 })
    if felcloth then L(lines, { text = "2 Felcloth no leilão", right = ns.Money(felcloth * 2), item = 14256, indent = 1 }) end
    if moon then L(lines, { text = "Mooncloth no leilão", right = ns.Money(moon), item = 14342, indent = 1 }) end
    if felcloth and moon then
        L(lines, { text = "Lucro de cada recarga (já tirados 5%)", right = MoneyDiff(moon * 0.95 - felcloth * 2), indent = 1 })
    end
    L(lines, { text = "Poços da Lua para as duas facções:", sub = true, indent = 1 })
    for _, w in ipairs(ns.MOONWELLS or {}) do
        local way = { m = w.m, x = w.x, y = w.y, title = "Poço da Lua: " .. w.n, place = ns.MapName(w.m) }
        L(lines, { text = format("%s, %s  |cff888888%s %s|r", w.n, ns.MapName(w.m), Coord(w.x), Coord(w.y)),
            way = way, icon = MAP_ICON, indent = 2, tip = w.note .. ".\n\n" .. RouteTip(), tipTitle = w.n,
            right = ns.IsRouteTo(way) and "|cff40c040rota ativa|r" or nil })
        AddRouteState(lines, way, 3)
    end
end

local function BuildClothDetail(index)
    local c = ns.CLOTH[index]
    local lines = {}
    if not c then return lines end
    local level = ns.PlayerLevel()
    local faction = ns.PlayerFaction()
    L(lines, { text = ns.ItemName(c.id), big = true, icon = ns.ItemIcon(c.id), item = c.id })
    if c.kind ~= "craft" then
        local fit = ns.LevelFit(c.min, c.max, level)
        local status = fit == "in" and "sua faixa" or fit == "low" and "abaixo de você" or "acima de você"
        L(lines, { text = format("Criaturas de nível %d a %d", c.min, c.max),
            right = "|c" .. FIT_HEX[fit] .. format("%s (nível %d)", status, level) .. "|r" })
    end
    Para(lines, c.hint)

    if c.zones and #c.zones > 0 then
        Header(lines, "Onde farmar (taxa média de drop na zona)")
        for _, z in ipairs(c.zones) do
            local m = z.m or ns.MapByName(z.n)
            local name = z.n or ns.MapName(z.m)
            local levels = (z.l and z.l ~= "") and ("  " .. LevelsText(z.l, level)) or ""
            local tip = z.t and ("Melhores criaturas: " .. z.t .. ".") or nil
            if m then
                tip = (tip and (tip .. "\n") or "") .. (z.k and "Clique para abrir o mapa da entrada." or "Clique para abrir o mapa.")
            end
            L(lines, { text = name .. (z.k and ZONE_KINDS[z.k] or "") .. levels, right = Pct(z.p), map = m, indent = 1,
                tip = tip, tipTitle = name })
            if z.t then
                -- (as que cabem na linha; a dica mostra todas)
                local best = z.t
                while TextWidth(best) > DETAIL_W - 24 - 2 * 14 and best:find(", ", 1, true) do best = best:gsub(", [^,]*$", "") end
                Sub(lines, best, 2)
            end
        end
    end

    if c.mobs and #c.mobs > 0 then
        Header(lines, "Melhores criaturas (taxa de drop)")
        for _, mob in ipairs(c.mobs) do
            local blocked = mob.f and faction and mob.f ~= faction
            local extra = {}
            if mob.e then extra[#extra + 1] = "elite" end
            if mob.f then extra[#extra + 1] = mob.f == "Horde" and "só Horda" or "só Aliança" end
            local where = (mob.l and mob.l ~= "" and ("nível " .. mob.l .. ", ") or "") .. (mob.z or "?")
            local m = mob.m or ns.MapByName(mob.z)
            local tip
            if blocked then
                tip = "Amigável para a sua facção: você não pode atacar."
            elseif m then
                tip = "Clique para abrir o mapa."
            end
            L(lines, { text = mob.n .. "  |cff888888" .. where .. "|r",
                right = Pct(mob.p) .. (#extra > 0 and ("  |cffffd200" .. table.concat(extra, ", ") .. "|r") or ""),
                map = m, indent = 1, color = blocked and { 0.5, 0.5, 0.5 } or nil, tip = tip, tipTitle = mob.n })
        end
    end

    if c.kind == "craft" or c.kind == "demon" then AddMooncloth(lines) end

    if c.bolt then
        Header(lines, format("Rolo: %d %s = 1 %s", c.per, ns.ItemName(c.id), ns.ItemName(c.bolt)))
        L(lines, { text = ns.ItemText(c.bolt), right = PriceShort(c.bolt), item = c.bolt, indent = 1 })
        local cloth, bolt = ns.PriceValue(c.id), ns.PriceValue(c.bolt)
        if cloth then L(lines, { text = format("%d panos no leilão", c.per), right = ns.Money(cloth * c.per), indent = 1 }) end
        if cloth and bolt then
            if bolt * 0.95 > cloth * c.per then
                Sub(lines, "Fazer o rolo e vender rende mais que vender os panos.", 1)
            elseif bolt < cloth * c.per then
                Sub(lines, "Para a Alfaiataria, comprar o rolo sai mais barato que comprar os panos.", 1)
            end
        end
    end

    local zones, mobs, total = ns.LearnedCloth(c.id)
    if total > 0 then
        Header(lines, format("Você já pegou %d", total))
        for i = 1, math.min(6, #zones) do
            local z = zones[i]
            local known = z[1] ~= 0
            L(lines, { text = known and ns.MapName(z[1]) or "mapa desconhecido", right = tostring(z[2]),
                map = known and z[1] or nil, indent = 1 })
        end
        for i = 1, math.min(5, #mobs) do
            local mob = mobs[i]
            L(lines, { text = mob[3] or ("criatura " .. mob[1]), right = tostring(mob[2]), sub = true, indent = 1 })
        end
    end

    AddPrice(lines, c.id)
    AddUses(lines, c.id)

    Header(lines, "Dicas")
    Para(lines, "Feras não dão pano: os panos vêm de humanoides (nos de nível alto, também de mortos-vivos e demônios) e as sedas, de aranhas.",
        { sub = true, indent = 1 })
    Para(lines, "Masmorras: no máximo 5 entradas por hora. As taxas são do Wowhead: a média de quem saqueou cada criatura.",
        { sub = true, indent = 1 })
    return lines
end

local function RefreshCloth()
    local f = frame
    local o = ns.db.options
    local level = ns.PlayerLevel()
    f.clothSummary:SetText(ClothSummaryText(level))
    if not o.clothSel or not ns.CLOTH[o.clothSel] then
        -- (comeca no pano da faixa do personagem)
        o.clothSel = 1
        for index, c in ipairs(ns.CLOTH) do
            if c.kind == "cloth" and ns.LevelFit(c.min, c.max, level) == "in" then o.clothSel = index end
        end
    end
    f.clothList:SetData(ClothListData(), true)
    local keep = f.clothShown == o.clothSel
    f.clothShown = o.clothSel
    f.clothDetail:SetData(BuildClothDetail(o.clothSel), keep)
end

----------------------------------------------------------------------
-- Abas "Alfaiataria", "Alquimia" e "Ferraria": o mesmo codigo, com a ficha do oficio
-- (ns.CRAFTS, Tailoring.lua). As opcoes e as pecas da janela tem o nome da ficha
-- na frente: o.tailMode, o.alchSel, f.tailList, f.alchDetail...
----------------------------------------------------------------------

local CRAFT_MODES = {
    { key = "route", label = "Rota",
        tip = "A rota dos guias para subir de 1 a 300 gastando pouco, com o custo de cada passo pelos preços do seu reino." },
    { key = "cheap", label = "Barato",
        tip = "O que sobe a sua perícia mais barato agora: receitas que você sabe ou aprende no treinador, pelo custo de cada ponto." },
    { key = "sell", label = "Lucro",
        tip = "O que dá lucro vender na Casa de Leilões: preço do item menos 5% e menos o custo dos materiais." },
    { key = "all", label = "Receitas", tip = "Todas as receitas da profissão, na cor da sua perícia." },
}

local function RecipeNameText(r)
    local name = ns.RecipeName(r)
    if r.out then return "|c" .. ns.QualityHex(ns.ItemQuality(r.out)) .. name .. "|r" end
    return name
end

local function SkillLead(r, skill)
    local color = ns.RecipeColor(r, skill)
    local text = tostring(r.skill or "?")
    return color and ns.Colored(color, text) or text
end

local function CraftStatusShort(c, skill, max)
    if not skill then return "|cff999999Sem " .. c.name .. ": a rota vale para quem começa.|r" end
    local text = format("%s |cffffffff%d/%d|r", c.name, skill, max or 0)
    local due = ns.CraftTrainingDue(c, skill, max)
    if due then
        text = text .. "  |cffffd200treine " .. (due.name:match("^(%S+)") or due.name) .. "|r"
    elseif max and skill >= max and max < 300 then
        text = text .. "  |cffffd200no máximo: treine|r"
    end
    return text
end

local function RouteData(c, skill, max)
    local data = {}
    local current = ns.CraftRouteStep(c, skill or 1)
    local trainings = c.training
    local ti = 1
    local function addTraining(i)
        local t = trainings[i]
        local done = max and max >= t.cap
        local due = not done and skill and skill >= t.skill
        local hex = done and "ff888888" or due and "ffffd200" or "ffffffff"
        data[#data + 1] = {
            key = "train:" .. i, icon = c.icon, lead = "|c" .. hex .. t.skill .. "|r",
            name = "|c" .. hex .. "Treinar " .. t.name .. "|r", right = ns.Money(t.cost),
        }
    end
    for i, step in ipairs(c.route) do
        while trainings[ti] and trainings[ti].skill <= step[1] do
            addTraining(ti)
            ti = ti + 1
        end
        local r = ns.Recipe(step[3])
        local done = skill and skill >= step[2]
        local hex = done and "ff888888" or (skill and i == current) and "ff40c040" or "ffffffff"
        local name = r and ns.RecipeName(r) or ("receita " .. step[3])
        if done then name = "|cff888888" .. name .. "|r" end
        if r and ns.KnowsRecipe(r.id) then name = CHECK .. " " .. name end
        local right = ""
        if not done then
            local _, cost, missing = ns.CraftStepCost(c, i, skill)
            if cost and cost > 0 then right = ns.Money(cost) .. (missing and "|cffff6060+|r" or "") end
        end
        data[#data + 1] = {
            key = "step:" .. i, icon = r and r.out and ns.ItemIcon(r.out) or c.icon,
            lead = "|c" .. hex .. step[1] .. "-" .. step[2] .. "|r", name = name, right = right, item = r and r.out or nil,
        }
    end
    while trainings[ti] do
        addTraining(ti)
        ti = ti + 1
    end
    return data, current and ("step:" .. current) or nil
end

local function CheapData(c, skill)
    local data = {}
    if not skill then return data end
    local list = ns.CraftCheapest(c, skill)
    for i = 1, math.min(60, #list) do
        local e = list[i]
        local r = e.r
        local name = RecipeNameText(r)
        if e.known then name = CHECK .. " " .. name end
        local right
        if e.missing > 0 then
            right = "|cff888888sem preço|r"
        elseif e.perPoint <= 0 then
            right = MoneyDiff(-e.perPoint)
        else
            right = ns.Money(e.perPoint)
        end
        data[#data + 1] = {
            key = r.id, icon = r.out and ns.ItemIcon(r.out) or c.icon,
            lead = ns.Colored(ns.RecipeColor(r, skill) or "none", format("%d%%", math.floor(e.chance * 100 + 0.5))),
            name = name, right = right, item = r.out,
        }
    end
    return data
end

local function SellData(c, skill)
    local data = { { header = "Lucro no leilão (preço - 5% - materiais)" } }
    local tailDone = false
    for _, e in ipairs(ns.CraftProfits(c)) do
        if e.tail and not tailDone then
            tailDone = true
            data[#data + 1] = { header = "Indicados pelos guias, sem lucro calculado" }
        end
        local r = e.r
        local name = RecipeNameText(r)
        if e.known then name = CHECK .. " " .. name end
        local right
        if e.profit then
            right = MoneyDiff(e.profit)
        elseif not e.value then
            right = "|cff888888sem preço|r"
        else
            right = "|cff888888materiais?|r"
        end
        data[#data + 1] = {
            key = r.id, icon = r.out and ns.ItemIcon(r.out) or c.icon, lead = SkillLead(r, skill),
            name = name, right = right, item = r.out,
        }
    end
    return data
end

local function AllData(c, skill)
    local onlyKnown = ns.db.options[c.key .. "OnlyKnown"]
    local data = {}
    for _, r in ipairs(ns.CraftRecipes(c)) do
        local known = ns.KnowsRecipe(r.id)
        if not onlyKnown or known then
            local name = RecipeNameText(r)
            if known then name = CHECK .. " " .. name end
            data[#data + 1] = {
                key = r.id, icon = r.out and ns.ItemIcon(r.out) or c.icon, lead = SkillLead(r, skill),
                name = name, right = r.out and PriceShort(r.out) or "", item = r.out,
            }
        end
    end
    return data
end

-- Estado no topo do painel de detalhes.
local function CraftHeaderLines(lines, c, skill, max)
    if not skill then
        L(lines, { text = format("Você não tem %s. A rota começa na perícia 1.", c.name), sub = true })
        local first = ns.WhereToTrain(c, 1).list[1]
        if first then
            Para(lines, format("Aprenda com %s, %s. Clique para criar a rota.", first.npc[1], ns.NpcPlace(first.npc)),
                { color = { 1, 0.82, 0 }, way = ns.NpcWay(first.npc), tipTitle = first.npc[1], tip = RouteTip() })
        end
        return
    end
    local i = ns.CraftRouteStep(c, skill)
    local step = i and c.route[i]
    local r = step and ns.Recipe(step[3])
    local text = format("Você: %s %d/%d", c.name, skill, max or 0)
    if r then text = text .. format("  ·  passo atual: %d-%d %s", step[1], step[2], ns.RecipeName(r)) end
    L(lines, { text = text, color = { ACCENT[1], ACCENT[2], ACCENT[3] } })
    local due = ns.CraftTrainingDue(c, skill, max)
    local trainer = due and ns.WhereToTrain(c, due.tier).list[1]
    if trainer then
        Para(lines, format("Já dá para treinar %s (nível %d, %s): %s, %s. Clique para criar a rota.", due.name, due.level,
            ns.Money(due.cost), trainer.npc[1], ns.NpcPlace(trainer.npc)),
            { color = { 1, 0.82, 0 }, way = ns.NpcWay(trainer.npc), tipTitle = trainer.npc[1], tip = RouteTip() })
    end
    local known = ns.CharDB().known
    local any = false
    for _, recipe in ipairs(ns.CraftRecipes(c)) do
        if known[recipe.id] then
            any = true
            break
        end
    end
    if not any then
        Para(lines, format("Abra a janela de %s uma vez: o addon passa a saber que receitas você tem.", c.name), { sub = true })
    end
end

local function BuildTrainingDetail(lines, c, t, skill, max)
    if #lines > 0 then L(lines, { text = " " }) end
    L(lines, { text = "Treinar " .. t.name, big = true, icon = c.icon })
    L(lines, { text = format("A partir da perícia %d e do nível %d", t.skill, t.level), right = ns.Money(t.cost) })
    L(lines, { text = format("A perícia máxima passa para %d.", t.cap), sub = true })
    if max and max >= t.cap then
        L(lines, { text = "|cff888888Você já treinou.|r" })
    elseif skill and skill >= t.skill then
        L(lines, { text = "|cff40c040Você já pode treinar.|r" })
    elseif skill then
        L(lines, { text = format("|cffffd200Faltam %d pontos.|r", t.skill - skill) })
    end
    local who = ns.Who()
    local group = ns.WhereToTrain(c, t.tier, who)
    WhereHeader(lines, "Onde treinar", who, { group })
    AddNpcs(lines, group, who, "este nível", max and max >= t.cap)
end

local function StepText(v)
    if not v or v <= 0 then return "-" end
    return tostring(v)
end

-- SemPreco: falta o preco de algum material; so com isso, nao mostra "0c".
local function CostText(cost, missing)
    if not missing then return ns.Money(cost) end
    return (cost > 0 and ns.Money(cost) .. " " or "") .. "|cffff6060" .. (cost > 0 and "+ " or "") .. "sem preço|r"
end

-- Clicar num material leva a ficha dele: o pano na aba Panos, a erva (ou outra
-- coleta) em Recursos, o peixe na aba Pesca. Devolve o clique e o tipo.
local function MaterialGo(itemID)
    local o = ns.db.options
    for _, source in ipairs(ns.ItemSources[itemID] or {}) do
        local sel = source.node and "node:" .. source.node or source.leather and "leather:" .. source.leather
        if sel then
            return function()
                o.tab, o.filter, o.onlyMine, o.selected = "res", "all", false, sel
                ns.Refresh()
            end, "gather"
        end
    end
    if ns.FISH and ns.FISH[itemID] and ns.CreateFishPage then
        return function()
            o.tab, o.fishMode, o.fishSel = "fish", "fish", "fish:" .. itemID
            ns.Refresh()
        end, "fish"
    end
end

local function BuildRecipeDetail(lines, c, r, skill, stepIndex)
    if #lines > 0 then L(lines, { text = " " }) end
    local title = RecipeNameText(r)
    if r.out and r.qty and r.qty > 1 then title = title .. format(" |cff888888x%d|r", r.qty) end
    L(lines, { text = title, big = true, icon = r.out and ns.ItemIcon(r.out) or c.icon, item = r.out,
        spell = not r.out and r.id or nil })
    local color = ns.RecipeColor(r, skill) or "none"
    local chance = ns.SkillUpChance(r, skill)
    local status
    if not skill then
        status = ns.Colored("none", "você não tem a profissão")
    elseif color == "red" then
        status = ns.Colored("red", format("você: %d (faltam %d)", skill, r.skill - skill))
    else
        status = ns.Colored(color, format("você: %d, sobe %d%% das vezes", skill, math.floor(chance * 100 + 0.5)))
    end
    L(lines, { text = ns.Colored(color, format("%s %d", ns.ProfName(r.prof), r.skill)), right = status })
    local s = r.steps
    L(lines, { text = format("%s %s    %s %s    %s %s    %s %s",
        ns.Colored("orange", "Laranja"), StepText(s[1] > 0 and s[1] or r.skill), ns.Colored("yellow", "Amarelo"), StepText(s[2]),
        ns.Colored("green", "Verde"), StepText(s[3]), ns.Colored("gray", "Cinza"), StepText(s[4])), sub = true,
        tip = "Laranja: a perícia sempre sobe. Do amarelo ao cinza a chance cai em linha reta: (cinza - perícia) / (cinza - amarelo).",
        tipTitle = "Cores da receita" })
    local known = ns.KnowsRecipe(r.id)
    L(lines, { text = "Como aprender: " .. (ns.RecipeSourceText(r.id) or "?"),
        right = known and (CHECK .. " |cff40c040você já sabe|r") or "" })
    if not known then
        local price, drops = c.prices and c.prices[r.id], c.drops and c.drops[r.id]
        if price then Para(lines, "Preço da receita no vendedor: " .. price .. ".", { sub = true }) end
        if drops then Para(lines, "Cai de: " .. drops .. ".", { sub = true }) end
    end
    AddWhereToLearn(lines, r, known)

    local step = stepIndex and c.route[stepIndex]
    if step then
        Header(lines, format("Passo da rota: %d a %d", step[1], step[2]))
        if skill and skill >= step[2] then
            Sub(lines, "Você já passou deste passo.", 1)
        else
            local from = math.max(step[1], skill or step[1])
            local crafts, cost, missing = ns.CraftStepCost(c, stepIndex, skill)
            if crafts then
                L(lines, { text = format("Criações esperadas de %d a %d", from, step[2]), right = format("cerca de %d", math.ceil(crafts)),
                    indent = 1, tipTitle = "Criações esperadas",
                    tip = "Pela chance de subir em cada ponto: laranja sempre sobe; do amarelo ao cinza a chance cai." })
                L(lines, { text = "Custo estimado dos materiais", indent = 1,
                    right = CostText(cost, missing) })
            end
        end
        if step[4] then Para(lines, step[4], { indent = 1 }) end
    end
    local note, gold = c.notes and c.notes[r.id], ns.IsCraftGold(c, r.id)
    if note or gold then
        Header(lines, "Dica")
        if gold then Para(lines, "Os guias apontam esta receita para ganhar ouro.", { indent = 1 }) end
        if note then Para(lines, note, { indent = 1 }) end
    end

    local total, parts, missing = ns.RecipeCost(r)
    Header(lines, "Materiais (por criação)")
    local needs = c.needs and c.needs[r.id]
    if needs then Para(lines, needs, { indent = 1, color = { 1, 0.82, 0 } }) end
    local anyCloth, anyOther = false, nil
    for _, p in ipairs(parts) do
        local itemID, qty, unit, from = p[1], p[2], p[3], p[4]
        local have = ItemCount(itemID)
        local text = ns.ItemText(itemID) .. format(" |cffaaaaaax%d|r", qty)
        if have and have > 0 then text = text .. format("  |cff888888(tem %d)|r", have) end
        local bolt = ns.BOLT_FROM[itemID]
        local cloth = ns.CLOTH_BY_ID[itemID] or (bolt and ns.CLOTH_BY_ID[bolt.cloth]) or nil
        local go, kind
        if cloth then
            anyCloth = true
        else
            go, kind = MaterialGo(itemID)
            anyOther = anyOther and kind and anyOther ~= kind and "both" or kind or anyOther
        end
        L(lines, { text = text, item = itemID, indent = 1, cloth = cloth, go = go,
            right = unit and (ns.Money(unit * qty) .. " |cff888888" .. from .. "|r") or "|cff888888sem preço|r" })
    end
    L(lines, { text = "Total", indent = 1, right = CostText(total, missing > 0) })
    if missing > 0 then
        Sub(lines, "Sem preço: busque o material na Casa de Leilões ou abra o vendedor dele.", 1)
    end
    if anyCloth then Sub(lines, "Clique num pano ou rolo para ver onde farmar o pano.", 1) end
    if anyOther then
        Sub(lines, anyOther == "fish" and "Clique no peixe para ver onde pescar."
            or anyOther == "both" and "Clique na erva ou no peixe para ver onde conseguir."
            or "Clique num material de coleta para ver onde farmar.", 1)
    end

    if r.out then
        Header(lines, "Valor do que você cria")
        local value, sell, bop = ns.RecipeValue(r)
        local p = ns.PriceInfo(r.out)
        if bop then
            Sub(lines, "Vincula ao pegar: não vai para a Casa de Leilões.", 1)
        elseif value then
            L(lines, { text = "Casa de Leilões (já tirados 5%)", indent = 1,
                right = ns.Money(value) .. ((p and p.t) and (" |cff888888" .. ns.Ago(p.t) .. "|r") or "") })
            if p and p.qty then L(lines, { text = "Unidades à venda", right = tostring(p.qty), indent = 1 }) end
        else
            Sub(lines, "Sem preço no leilão ainda: busque o item na Casa de Leilões e o addon guarda.", 1)
        end
        if sell then L(lines, { text = "O vendedor paga", right = ns.Money(sell), indent = 1 }) end
        if value and missing == 0 then
            L(lines, { text = "Lucro vendendo no leilão", right = MoneyDiff(value - total), indent = 1 })
        end
        if skill and chance > 0 and missing == 0 then
            local net = total - ns.RecipeResale(r)
            L(lines, { text = "Custo por ponto de perícia agora", indent = 1,
                right = net / chance <= 0 and MoneyDiff(-net / chance) or ns.Money(net / chance),
                tipTitle = "Custo por ponto",
                tip = "Custo dos materiais menos o que sobra (rolos, óleos e pedras de amolar pelo preço do leilão; o resto pelo que o vendedor paga), dividido pela chance de subir." })
        end
        if #ns.UsesOf(r.out) > 0 then AddUses(lines, r.out) end
    end
end

local function BuildCraftDetail(c, sel, skill, max)
    local lines = {}
    CraftHeaderLines(lines, c, skill, max)
    if type(sel) == "string" then
        local kind, i = sel:match("^(%a+):(%d+)$")
        i = tonumber(i)
        if kind == "train" and c.training[i] then
            BuildTrainingDetail(lines, c, c.training[i], skill, max)
        elseif kind == "step" and c.route[i] then
            local r = ns.Recipe(c.route[i][3])
            if r then BuildRecipeDetail(lines, c, r, skill, i) end
        end
    elseif type(sel) == "number" then
        local r = ns.Recipe(sel)
        if r then BuildRecipeDetail(lines, c, r, skill) end
    end
    return lines
end

local function RefreshCraft(c)
    local f, o, key = frame, ns.db.options, c.key
    local modeKey, selKey = key .. "Mode", key .. "Sel"
    local mode = o[modeKey]
    if mode ~= "route" and mode ~= "cheap" and mode ~= "sell" and mode ~= "all" then
        mode = "route"
        o[modeKey] = mode
    end
    for _, b in ipairs(f[key .. "Buttons"]) do
        b:SetSelected(b.key == mode)
    end
    local skill, max = ns.CraftSkill(c)
    f[key .. "OnlyKnown"]:SetShown(mode == "all")
    f[key .. "OnlyKnown"]:Update()
    f[key .. "Status"]:SetShown(mode ~= "all")
    f[key .. "Status"]:SetText(CraftStatusShort(c, skill, max))
    f[key .. "Status"]:SetSkill(c.prof, skill, max)

    local data, default
    if mode == "route" then
        data, default = RouteData(c, skill, max)
    elseif mode == "cheap" then
        data = CheapData(c, skill)
    elseif mode == "sell" then
        data = SellData(c, skill)
    else
        data = AllData(c, skill)
    end
    local valid, first = false, nil
    for _, d in ipairs(data) do
        if d.key ~= nil then
            first = first or d.key
            if d.key == o[selKey] then valid = true end
        end
    end
    if not valid then o[selKey] = default or first end
    for _, d in ipairs(data) do
        if d.key ~= nil then
            local sel = d.key
            d.selected = sel == o[selKey]
            d.onClick = function()
                o[selKey] = sel
                ns.Refresh()
            end
        end
    end
    local keep = f[key .. "ShownMode"] == mode
    f[key .. "ShownMode"] = mode
    f[key .. "List"]:SetData(data, keep)
    f[key .. "Empty"]:SetText(mode == "cheap" and not skill and "Você não tem " .. c.name .. "." or "Nada para mostrar.")
    f[key .. "Empty"]:SetShown(#data == 0)

    local lines = BuildCraftDetail(c, o[selKey], skill, max)
    local keepDetail = f[key .. "DetailShown"] == tostring(o[selKey])
    f[key .. "DetailShown"] = tostring(o[selKey])
    f[key .. "Detail"]:SetData(lines, keepDetail)
end

local function CreateCraftPage(f, c)
    local key = c.key
    local page = Page(f)
    f[key] = page
    local buttons = {}
    f[key .. "Buttons"] = buttons
    for i, def in ipairs(CRAFT_MODES) do
        local b = Button(page, def.label, 76, 24)
        b:SetPoint("TOPLEFT", page, "TOPLEFT", PAD + (i - 1) * 81, CONTENT_TOP)
        b.key = def.key
        b:SetScript("OnClick", function()
            ns.db.options[key .. "Mode"] = def.key
            ns.Refresh()
        end)
        b:SetScript("OnEnter", function(self) ShowTip(self, def.label, def.tip) end)
        b:SetScript("OnLeave", HideTip)
        buttons[i] = b
    end
    f[key .. "Status"] = StatusBar(page)
    f[key .. "OnlyKnown"] = CheckBox(page, PAD, CONTENT_TOP - 30, "Só as que eu conheço",
        format("Mostra só as receitas que o personagem já aprendeu (o addon lê ao abrir a janela de %s).", c.name),
        function() return ns.db.options[key .. "OnlyKnown"] end,
        function(v)
            ns.db.options[key .. "OnlyKnown"] = v
            ns.Refresh()
        end)
    local top = LIST_TOP
    ListPanel(page, top)
    f[key .. "List"] = CreateScrollList(page, LIST_W, FRAME_H + top - FOOTER_H - 6, 22, CreateListRow, UpdateListRow)
    f[key .. "List"]:SetPoint("TOPLEFT", page, "TOPLEFT", PAD, top)
    f[key .. "Empty"] = Label(f[key .. "List"], "GameFontDisable", 8, -10, LIST_W - 16)
    f[key .. "Detail"] = DetailPanel(page, c.prof)
end

----------------------------------------------------------------------
-- Aba "Opcoes"
----------------------------------------------------------------------

local function CreateOptions(f)
    local page = Page(f)
    local o = function() return ns.db.options end
    local column = math.floor((FRAME_W - 2 * PAD) / 2)
    local checksH = 78
    local box = Art.Panel(page, PAD, CONTENT_TOP + 2, FRAME_W - 2 * PAD, checksH, 0.4)
    page.checks = {
        CheckBox(box, 14, -13, "Perícia nos tooltips de nós e criaturas",
            "No ponto dourado do minimapa, na erva ou veio no mundo e nas criaturas esfoláveis: a perícia exigida, na cor da dificuldade.",
            function() return o().tooltip end, function(v) o().tooltip = v end),
        CheckBox(box, 14, -43, "Preço e origem no tooltip dos itens",
            "Nos materiais de coleta, panos e peixes: o preço na Casa de Leilões e de onde vem. As receitas que usam o item ficam na janela.",
            function() return o().tooltipItems end, function(v) o().tooltipItems = v end),
        CheckBox(box, column, -13, "Atualizar preços ao abrir a Casa de Leilões",
            "Ao abrir a Casa de Leilões, pede ao jogo os preços dos materiais de coleta (no máximo a cada 15 minutos). Os resultados aparecem na lista da Casa de Leilões; desligue se atrapalhar outro addon.",
            function() return o().autoScan end, function(v) o().autoScan = v end),
        CheckBox(box, column, -43, "Botão no minimapa",
            "Mostra o botão do CLAD Assistente no minimapa.",
            function() return not o().minimap.hide end,
            function(v)
                if (not o().minimap.hide) ~= v and ns.ToggleMinimapButton then ns.ToggleMinimapButton() end
            end),
    }
    local top = CONTENT_TOP + 2 - checksH - 10
    local help = Art.Panel(page, PAD, top, FRAME_W - 2 * PAD, FRAME_H + top - FOOTER_H - 4, 0.4)
    local text = Label(help, "GameFontHighlightSmall", 14, -12, FRAME_W - 2 * PAD - 28)
    text:SetSpacing(2)
    text:SetText(table.concat({
        "|cffffd200Como usar|r",
        "Ligue \"Rastrear Ervas\" ou \"Encontrar Minerais\" no minimapa e passe o mouse no ponto dourado: o tooltip mostra a perícia exigida na cor da dificuldade (laranja sempre sobe, amarelo quase sempre, verde às vezes, cinza nunca).",
        "Onde farmar: os mapas com mais pontos onde PODEM nascer recursos que ainda sobem a sua perícia; clique num deles para ver os pontos no mapa. Recursos: o que cada nó dá, onde encontrar, o preço e o que dá para criar (" .. CHECK .. " = receita que você conhece).",
        "Panos: de que criaturas cai cada pano e onde. Alfaiataria, Alquimia e Ferraria: a rota barata de 1 a 300 e o que dá lucro no leilão. Pesca: como treinar, onde pescar em cada perícia, a isca certa e os peixes que valem mais. Clique num treinador, vendedor ou lugar (os da sua raça e facção vêm primeiro): a seta do TomTom aponta o caminho.",
        " ",
        "|cffffd200Preços|r",
        "O addon guarda os preços sempre que você usa a Casa de Leilões (buscas, listas e varreduras de outros addons) e o preço dos materiais que você vê nos vendedores. O botão Atualizar preços (ou /clad precos) pede ao jogo o preço de todos os materiais.",
        " ",
        "|cffffd200O que o addon aprende jogando|r",
        "O que vem de cada nó e onde você coletou; onde você pegou cada pano e cada peixe; as receitas que ele ainda não conhecia.",
        " ",
        "|cffffd200Fontes|r",
        "Pontos de spawn e de pesca: GatherLite (Wuild, licença MIT). Perícias, nós, receitas e drops de pano: Wowhead Forever. Materiais: tabelas do jogo (wago.tools). Rotas: Wowhead, Method, Timesaver, Conquest Capped, WoW-Professions, GamingCy, RankedBoost, Guided, Space4Games, Classic WoW Forever, Mythras, How2Gold e Warcraft Tavern. NPCs: QuestieDB (GPL-3.0). Barcos e zepelins: OpenMap (licença MIT). Níveis das zonas: Warcraft Wiki.",
        "Comandos: /clad ajuda      Criado por |cffffffffCLAD Holland|r",
    }, "\n"))
    page:Hide()
    return page
end

----------------------------------------------------------------------
-- Janela
----------------------------------------------------------------------

local TABS = {
    { key = "farm", label = "Onde farmar", icon = "Interface\\Icons\\INV_Misc_Map_01",
        about = "Os melhores mapas para subir a coleta agora, com os pontos de cada recurso" },
    { key = "res", label = "Recursos", icon = "Interface\\Icons\\Trade_Herbalism",
        about = "O que cada erva, minério e couro dá, onde encontrar e quanto vale" },
    { key = "cloth", label = "Panos", icon = "Interface\\Icons\\INV_Fabric_Linen_01",
        about = "De que criaturas cai cada pano e em que zonas cai mais" },
    { key = "tail", label = "Alfaiataria", icon = "Interface\\Icons\\Trade_Tailoring",
        about = "A rota barata de 1 a 300 e o que dá lucro na Casa de Leilões" },
    { key = "alch", label = "Alquimia", icon = "Interface\\Icons\\Trade_Alchemy",
        about = "A rota barata de 1 a 300, as recargas e o que dá lucro na Casa de Leilões" },
    { key = "smith", label = "Ferraria", icon = "Interface\\Icons\\Trade_BlackSmithing",
        about = "A rota barata de 1 a 300, quem ensina cada plano e o que dá lucro na Casa de Leilões" },
    { key = "fish", label = "Pesca", icon = "Interface\\Icons\\Trade_Fishing",
        about = "Como treinar, onde pescar em cada perícia e a isca certa" },
    { key = "opt", label = "Opções", icon = "Interface\\Icons\\INV_Misc_Gear_01",
        about = "O que o addon mostra e como usar cada aba" },
}

local function RefreshFooter()
    local f = frame
    local open = ns.AuctionHouseOpen and ns.AuctionHouseOpen()
    local done, total = nil, nil
    if ns.ScanProgress then done, total = ns.ScanProgress() end
    local prices = ns.PriceTable()
    local n, newest = 0, nil
    for _, rec in pairs(prices) do
        if type(rec) == "table" and rec.t then
            n = n + 1
            if not newest or rec.t > newest then newest = rec.t end
        end
    end
    local text = format("Preços guardados: %d itens", n)
    if newest then text = text .. format(" (último %s)", ns.Ago(newest)) end
    if done then
        text = text .. format("   |cff40c040atualizando %d/%d...|r", done, total)
    elseif open then
        text = text .. "   |cff40c040Casa de Leilões aberta|r"
    else
        text = text .. "   |cff888888Casa de Leilões fechada|r"
    end
    f.footer:SetText(text)
    f.scanButton:SetOn(open and not done)
end

local function SelectTab(key)
    ns.db.options.tab = key
    ns.Refresh()
end

-- Botao de uma aba na coluna da esquerda.
local TAB_W, TAB_H = RAIL_W - 18, 46
local function CreateTab(f, tab, y)
    local b = CreateFrame("Button", nil, f)
    b:SetSize(TAB_W, TAB_H)
    b:SetPoint("TOPLEFT", f, "TOPLEFT", 10, y)
    b.key = tab.key
    b.art = Art.New(b, "BACKGROUND", ATLAS.tab, 1, 1, 1, 0.04)
    b.art:SetAllPoints()
    b.sel = Art.New(b, "BORDER", ATLAS.tabSelected, GOLD[1], GOLD[2], GOLD[3], 0.25)
    b.sel:SetAllPoints()
    b.sel:Hide()
    local hover = Art.New(b, "HIGHLIGHT", ATLAS.tabHover, 1, 1, 1, 0.06)
    hover:SetAllPoints()
    hover:SetBlendMode("ADD")
    b.icon = Art.Icon(b, 24)
    b.icon:SetPoint("LEFT", b, "LEFT", 12, 0)
    b.icon:SetTexture(tab.icon)
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    b.label:SetPoint("LEFT", b.icon, "RIGHT", 11, 0)
    b.label:SetText(tab.label)
    function b:SetSelected(v)
        self.sel:SetShown(v)
        if v then self.label:SetTextColor(1, 0.9, 0.55) else self.label:SetTextColor(0.8, 0.74, 0.64) end
    end
    b:SetScript("OnClick", function() SelectTab(tab.key) end)
    return b
end

-- O quadro no alto da pagina: a pintura da aba, escurecida a esquerda para o titulo.
local function CreateBanner(f)
    local b = CreateFrame("Frame", nil, f)
    b:SetPoint("TOPLEFT", f, "TOPLEFT", RAIL_W, 0)
    b:SetSize(FRAME_W, BANNER_H)
    b.art = b:CreateTexture(nil, "BACKGROUND")
    b.art:SetAllPoints()
    local side = Art.Fade(b, "BORDER", "HORIZONTAL", SURFACE, 0.96, 0)
    side:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    side:SetSize(FRAME_W * 0.72, BANNER_H)
    local foot = Art.Fade(b, "BORDER", "VERTICAL", SURFACE, 0.85, 0, 1)
    foot:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
    foot:SetSize(FRAME_W, 40)
    b.title = b:CreateFontString(nil, "OVERLAY", _G.GameFontNormalHuge and "GameFontNormalHuge" or "GameFontNormalLarge")
    b.title:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", PAD + 4, 36)
    b.about = Label(b, "GameFontHighlight", PAD + 4, -BANNER_H + 30)
    b.about:SetTextColor(0.88, 0.82, 0.72)
    Rule(b, 0, -BANNER_H, FRAME_W)
    function b:SetTab(tab)
        if tab == self.tab then return end
        self.tab = tab
        self.title:SetText(tab.label)
        self.about:SetText(tab.about)
        local painting = PAINTINGS[tab.key]
        local part = BANNER_H / FRAME_W * PAINTING_RATIO
        self.art:SetTexture(painting[1])
        self.art:SetTexCoord(0, 1, painting[2], painting[2] + part)
    end
    return b
end

local function CreateMainFrame()
    local f = CreateFrame("Frame", "CLADAssistenteFrame", UIParent)
    f:SetSize(RAIL_W + FRAME_W, FRAME_H)
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relativePoint, x, y = self:GetPoint(1)
        ns.db.options.pos = { point, relativePoint, x, y }
    end)
    local pos = ns.db.options.pos
    if type(pos) == "table" and type(pos[1]) == "string" and type(pos[2]) == "string" then
        f:SetPoint(pos[1], UIParent, pos[2], tonumber(pos[3]) or 0, tonumber(pos[4]) or 0)
    else
        f:SetPoint("CENTER")
    end
    -- fundo e moldura de bronze (a moldura fica por cima das paginas)
    local fill = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    fill:SetAllPoints()
    fill:SetColorTexture(SURFACE[1], SURFACE[2], SURFACE[3], 0.98)
    local surface = Art.New(f, "BACKGROUND", ATLAS.surface, nil, nil, nil, nil, -7)
    surface:SetAllPoints()
    surface:SetVertexColor(0.85, 0.85, 0.85, 1)
    local border = CreateFrame("Frame", nil, f)
    border:SetFrameLevel(f:GetFrameLevel() + 40)
    border:SetPoint("TOPLEFT", f, "TOPLEFT", -14, 14)
    border:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 14, -14)
    Art.New(border, "ARTWORK", ATLAS.border):SetAllPoints()
    for _, c in ipairs({ { "TOPLEFT", ATLAS.cornerTL }, { "TOPRIGHT", ATLAS.cornerTR }, { "BOTTOMLEFT", ATLAS.cornerBL }, { "BOTTOMRIGHT", ATLAS.cornerBR } }) do
        local corner = Art.New(border, "OVERLAY", c[2])
        corner:SetSize(32, 32)
        corner:SetPoint(c[1], border, c[1], 0, 0)
    end

    -- coluna da esquerda: emblema, nome, abas e creditos
    local rail = CreateFrame("Frame", nil, f)
    rail:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
    rail:SetSize(RAIL_W, FRAME_H)
    local shade = rail:CreateTexture(nil, "BACKGROUND")
    shade:SetAllPoints()
    shade:SetColorTexture(0, 0, 0, 0.35)
    local line = rail:CreateTexture(nil, "BORDER")
    line:SetPoint("TOPRIGHT", rail, "TOPRIGHT", 0, 0)
    line:SetPoint("BOTTOMRIGHT", rail, "BOTTOMRIGHT", 0, 0)
    line:SetWidth(1)
    line:SetColorTexture(BRONZE[1], BRONZE[2], BRONZE[3], 0.6)
    local emblem = Art.New(rail, "ARTWORK", ATLAS.emblem)
    emblem:SetSize(82, 82)
    emblem:SetPoint("TOP", rail, "TOP", 0, -18)
    local ring = Art.New(rail, "ARTWORK", ATLAS.ring, nil, nil, nil, nil, 1)
    ring:SetSize(112, 112)
    ring:SetPoint("CENTER", emblem, "CENTER", 0, 0)
    local title = rail:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", rail, "TOP", 0, -110)
    title:SetText("|cff" .. ns.BRAND .. "CLAD|r Assistente")
    Rule(rail, 14, -136, RAIL_W - 28, true)
    local credit = rail:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    credit:SetPoint("BOTTOM", rail, "BOTTOM", 0, 30)
    credit:SetText("Criado por")
    local author = rail:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    author:SetPoint("BOTTOM", rail, "BOTTOM", 0, 14)
    author:SetText("CLAD Holland")
    author:SetTextColor(0.93, 0.8, 0.55)

    f.tabButtons = {}
    for i, tab in ipairs(TABS) do
        f.tabButtons[i] = CreateTab(rail, tab, -148 - (i - 1) * (TAB_H + 6))
    end

    f.banner = CreateBanner(f)
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)
    close:SetFrameLevel(f:GetFrameLevel() + 45)
    close:SetScript("OnClick", function() f:Hide() end)

    -- Onde farmar
    local farm = Page(f)
    f.farm = farm
    f.cards = {}
    for i, prof in ipairs(ns.GATHER_PROFS) do f.cards[i] = CreateCard(farm, prof, i) end
    f.farmSummary = Label(farm, "GameFontHighlightSmall", PAD + 2, CONTENT_TOP - CARD_H - 10, FRAME_W - 2 * PAD - 4)
    f.farmSummary:SetHeight(18)
    f.farmSummary:SetJustifyV("TOP")
    local listTop = CONTENT_TOP - CARD_H - 34
    local listH = FRAME_H + listTop - FOOTER_H - 6
    f.zoneList = CreateScrollList(farm, ZONE_W, listH, ZONE_ROW, CreateZoneRow, UpdateZoneRow)
    f.zoneList:SetPoint("TOPLEFT", farm, "TOPLEFT", PAD, listTop)
    f.farmPanel = CreateZonePanel(farm, listTop, listH)
    f.farmEmpty = Label(f.zoneList, "GameFontDisable", 8, -12, ZONE_W - 16)
    f.farmEmpty:SetText("Nenhum mapa conhecido tem recursos que ainda sobem esta perícia.")

    -- Recursos
    local res = Page(f)
    f.res = res
    f.filterButtons = {}
    for i, def in ipairs(FILTERS) do
        local b = Button(res, def.label, 76, 24)
        b:SetPoint("TOPLEFT", res, "TOPLEFT", PAD + (i - 1) * 81, CONTENT_TOP)
        b.key = def.key
        b:SetScript("OnClick", function()
            ns.db.options.filter = def.key
            ns.Refresh()
        end)
        f.filterButtons[i] = b
    end
    f.onlyMine = CheckBox(res, PAD, CONTENT_TOP - 30, "Só o que eu já coleto",
        "Mostra só os recursos que a perícia atual do personagem já coleta.",
        function() return ns.db.options.onlyMine end,
        function(v)
            ns.db.options.onlyMine = v
            ns.Refresh()
        end)
    local resTop = LIST_TOP
    ListPanel(res, resTop)
    local resH = FRAME_H + resTop - FOOTER_H - 6
    f.resList = CreateScrollList(res, LIST_W, resH, 22, CreateResourceRow, UpdateResourceRow)
    f.resList:SetPoint("TOPLEFT", res, "TOPLEFT", PAD, resTop)
    f.resEmpty = Label(f.resList, "GameFontDisable", 8, -10, LIST_W - 16)
    f.resEmpty:SetText("Nada para mostrar com este filtro.")
    f.detail = DetailPanel(res, ns.HERBALISM)

    -- Panos
    local cloth = Page(f)
    f.cloth = cloth
    f.clothSummary = Label(cloth, "GameFontHighlightSmall", PAD, CONTENT_TOP, LIST_W)
    f.clothSummary:SetHeight(30)
    f.clothSummary:SetJustifyV("TOP")
    local clothTop = CONTENT_TOP - 40
    ListPanel(cloth, clothTop)
    f.clothList = CreateScrollList(cloth, LIST_W, FRAME_H + clothTop - FOOTER_H - 6, 22, CreateListRow, UpdateListRow)
    f.clothList:SetPoint("TOPLEFT", cloth, "TOPLEFT", PAD, clothTop)
    f.clothDetail = DetailPanel(cloth, 197)

    -- Alfaiataria, Alquimia e Ferraria (sem o arquivo de dados, que so carrega
    -- reiniciando o jogo: um aviso)
    for _, key in ipairs(ns.CRAFT_ORDER) do CreateCraftPage(f, ns.CRAFTS[key]) end
    for _, new in ipairs({ { "alch", "Alquimia" }, { "smith", "Ferraria" } }) do
        if not f[new[1]] then
            f[new[1]] = Page(f)
            local warning = Label(f[new[1]], "GameFontHighlight", PAD, CONTENT_TOP - 6, FRAME_W - 2 * PAD)
            f[new[1] .. "Warning"] = warning
            warning:SetText("A aba " .. new[2] .. " é nova: feche o jogo por completo e abra de novo para ela carregar. (O /reload não carrega arquivos novos.)")
        end
    end

    -- Pesca (arquivos novos: antes de reiniciar o jogo eles nao existem)
    if ns.CreateFishPage then
        ns.CreateFishPage(f)
    else
        f.fish = Page(f)
        f.fishWarning = Label(f.fish, "GameFontHighlight", PAD, CONTENT_TOP - 6, FRAME_W - 2 * PAD)
        f.fishWarning:SetText("A aba Pesca é nova: feche o jogo por completo e abra de novo para ela carregar. (O /reload não carrega arquivos novos.)")
    end

    -- Opcoes
    f.opt = CreateOptions(f)

    -- rodape
    local foot = CreateFrame("Frame", nil, f)
    foot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", RAIL_W, 0)
    foot:SetSize(FRAME_W, FOOTER_H)
    local footShade = foot:CreateTexture(nil, "BACKGROUND")
    footShade:SetAllPoints()
    footShade:SetColorTexture(0, 0, 0, 0.35)
    Rule(foot, 0, 0, FRAME_W)
    local coin = Art.New(foot, "ARTWORK", ATLAS.coin)
    coin:SetSize(18, 18)
    coin:SetPoint("LEFT", foot, "LEFT", PAD, 0)
    f.footer = foot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.footer:SetPoint("LEFT", coin, "RIGHT", 7, 0)
    f.scanButton = Button(foot, "Atualizar preços", 140, 26)
    f.scanButton:SetPoint("RIGHT", foot, "RIGHT", -PAD, 0)
    f.scanButton:SetScript("OnClick", function() ns.ScanPrices(true) end)
    f.scanButton:SetScript("OnEnter", function(self)
        ShowTip(self, "Atualizar preços", "Com a Casa de Leilões aberta, pede ao jogo o menor preço dos materiais de coleta, das barras, dos panos e rolos e, se você tem Alfaiataria, Alquimia, Ferraria ou Pesca, dos materiais, peixes e produtos delas.")
    end)
    f.scanButton:SetScript("OnLeave", HideTip)
    local hint = foot:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("RIGHT", f.scanButton, "LEFT", -12, 0)
    hint:SetText("/clad ajuda")

    f:SetScript("OnShow", function() ns.Refresh() end)
    f:Hide()
    tinsert(UISpecialFrames, "CLADAssistenteFrame") -- fecha com Esc
    return f
end

----------------------------------------------------------------------
-- Atualizacao
----------------------------------------------------------------------

-- force: atualiza mesmo com a janela fechada (autoteste, Diag.lua).
function ns.Refresh(force)
    if not frame or (not force and not frame:IsShown()) then return end
    local tab = ns.db.options.tab
    local valid = false
    for _, def in ipairs(TABS) do valid = valid or def.key == tab end
    if not valid then tab = "farm" end
    for _, b in ipairs(frame.tabButtons) do b:SetSelected(b.key == tab) end
    for _, def in ipairs(TABS) do
        if tab == def.key then frame.banner:SetTab(def) end
        frame[def.key]:SetShown(tab == def.key)
    end
    if tab == "farm" then
        RefreshFarm()
    elseif tab == "res" then
        RefreshResources()
    elseif tab == "cloth" then
        RefreshCloth()
    elseif tab == "tail" or tab == "alch" or tab == "smith" then
        if ns.CRAFTS[tab] then RefreshCraft(ns.CRAFTS[tab]) end
    elseif tab == "fish" then
        if ns.RefreshFishing then ns.RefreshFishing(frame) end
    else
        for _, cb in ipairs(frame.opt.checks) do cb:Update() end
    end
    RefreshFooter()
end

local function LaterRefresh()
    ns.Debounce("ui", 0.2, ns.Refresh)
end
for _, message in ipairs({ "PROFESSIONS", "PRICES", "ITEMS", "LEARNED", "OPTIONS", "AH", "SCAN", "ROUTE" }) do
    ns.Listen(message, LaterRefresh)
end

function ns.Toggle()
    if not ns.db then return end
    if not frame then frame = CreateMainFrame() end
    if frame:IsShown() then
        frame:Hide()
    else
        if ns.PauseSelfTest then ns.PauseSelfTest() end
        if ns.RefreshProfessions then ns.RefreshProfessions() end
        frame:Show()
        ns.TraceLimit("ui-open", 5, "UI", "janela aberta na aba %s", tostring(ns.db.options.tab))
    end
end

-- A janela (criada se ainda nao existe), para o autoteste.
function ns.EnsureFrame()
    if not ns.db then return nil end
    if not frame then frame = CreateMainFrame() end
    return frame
end

-- Abre a janela num recurso (usado pelo botao do minimapa).
function ns.ShowTab(tab)
    if not ns.db then return end
    if not frame then frame = CreateMainFrame() end
    if ns.PauseSelfTest and not frame:IsShown() then ns.PauseSelfTest() end
    ns.db.options.tab = tab
    if frame:IsShown() then ns.Refresh() else frame:Show() end
end
