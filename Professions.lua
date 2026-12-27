-- CLAD Assistente: profissoes do personagem e as regras de pericia.
--
-- Pericia efetiva = nivel na profissao + bonus (luvas, encantamentos).
-- Cor de um recurso de coleta (Herborismo, Mineracao, Esfolamento), pela
-- pericia exigida R:
--   vermelho  pericia < R            nao da para coletar
--   laranja   R ate R+24             a pericia sempre sobe
--   amarelo   R+25 ate R+49          sobe quase sempre
--   verde     R+50 ate R+99          sobe as vezes
--   cinza     R+100 ou mais          nao sobe mais
-- Esfolamento: R vem do nivel da criatura (ns.SkinReq).

local _, ns = ...

local Safe = ns.Safe

ns.HERBALISM, ns.MINING, ns.SKINNING = 182, 186, 393
ns.GATHER_PROFS = { 182, 186, 393 }
ns.PROF_OF_TYPE = { herb = 182, ore = 186, skin = 393 }

local PROF_NAMES = {
    [182] = "Herborismo", [186] = "Mineração", [393] = "Esfolamento",
    [171] = "Alquimia", [164] = "Ferraria", [165] = "Couraria", [197] = "Alfaiataria",
    [202] = "Engenharia", [333] = "Encantamento", [185] = "Culinária",
    [129] = "Primeiros Socorros", [356] = "Pesca",
}
ns.PROF_NAMES = PROF_NAMES

function ns.ProfName(skillLine)
    return PROF_NAMES[skillLine] or ("profissão " .. tostring(skillLine))
end

-- Nomes como aparecem na lista de pericias (cliente em ingles ou portugues).
local BY_NAME = {
    ["herbalism"] = 182, ["mining"] = 186, ["skinning"] = 393, ["alchemy"] = 171,
    ["blacksmithing"] = 164, ["leatherworking"] = 165, ["tailoring"] = 197,
    ["engineering"] = 202, ["enchanting"] = 333, ["cooking"] = 185, ["first aid"] = 129,
    ["fishing"] = 356,
    ["herborismo"] = 182, ["mineração"] = 186, ["esfolamento"] = 393, ["alquimia"] = 171,
    ["ferraria"] = 164, ["couraria"] = 165, ["alfaiataria"] = 197, ["engenharia"] = 202,
    ["encantamento"] = 333, ["culinária"] = 185, ["primeiros socorros"] = 129, ["pesca"] = 356,
}

----------------------------------------------------------------------
-- Leitura das profissoes
----------------------------------------------------------------------

local profs = {}       -- [skillLine] = { rank, max, mod, name }
local readAt = 0

local function Note(found, skillLine, name, rank, max, mod)
    skillLine, rank = tonumber(skillLine), tonumber(rank)
    if not skillLine or not rank then return end
    local old = found[skillLine]
    if old and old.rank >= rank then return end
    found[skillLine] = { rank = rank, max = tonumber(max), mod = tonumber(mod) or 0, name = ns.Text(name) }
end

function ns.RefreshProfessions()
    local found = {}
    -- 1) GetProfessions: o que a janela de profissoes mostra (no Forever e a
    --    fonte confiavel; a lista de pericias nem sempre tem as profissoes).
    if type(GetProfessions) == "function" and type(GetProfessionInfo) == "function" then
        local a, b, c, d, e, f = Safe(GetProfessions)
        for _, index in ipairs({ a or false, b or false, c or false, d or false, e or false, f or false }) do
            if index then
                local name, _, rank, max, _, _, skillLine, mod = Safe(GetProfessionInfo, index)
                if not skillLine and name then skillLine = BY_NAME[ns.Lower(name) or ""] end
                Note(found, skillLine, name, rank, max, mod)
            end
        end
    end
    -- 2) a lista de pericias (estilo classico), pelo nome
    if type(GetNumSkillLines) == "function" and type(GetSkillLineInfo) == "function" then
        local n = tonumber((Safe(GetNumSkillLines))) or 0
        for i = 1, n do
            local name, isHeader, _, rank, _, mod, max = Safe(GetSkillLineInfo, i)
            if name and not isHeader then
                local skillLine = BY_NAME[ns.Lower(name) or ""]
                if skillLine then Note(found, skillLine, name, rank, max, mod) end
            end
        end
    end
    local changed = false
    for k, v in pairs(found) do
        local old = profs[k]
        if not old or old.rank ~= v.rank or old.mod ~= v.mod or old.max ~= v.max then changed = true end
    end
    for k in pairs(profs) do
        if not found[k] then changed = true end
    end
    profs = found
    readAt = GetTime()
    if changed then
        local parts = {}
        for k, v in pairs(found) do
            parts[#parts + 1] = format("%s(%d)=%d/%s%s", tostring(v.name), k, v.rank, tostring(v.max),
                (v.mod and v.mod ~= 0) and format("+%d", v.mod) or "")
        end
        table.sort(parts)
        ns.Trace("PROF", "profissões: %s", #parts > 0 and table.concat(parts, ", ") or "nenhuma")
        ns.Send("PROFESSIONS")
    end
    return changed
end

-- Pericia efetiva, nivel, maximo e bonus; nil se o personagem nao tem.
function ns.Skill(skillLine)
    if GetTime() - readAt > 10 then ns.RefreshProfessions() end
    local p = profs[skillLine]
    if not p then return nil end
    return p.rank + (p.mod or 0), p.rank, p.max, p.mod
end

function ns.HasProfession(skillLine)
    return ns.Skill(skillLine) ~= nil
end

-- Profissoes de criacao do personagem (para destacar receitas).
function ns.MyProfessions()
    if GetTime() - readAt > 10 then ns.RefreshProfessions() end
    local out = {}
    for k in pairs(profs) do out[k] = true end
    return out
end

local function Refresh() ns.Debounce("profs", 0.5, ns.RefreshProfessions) end
ns.On("PLAYER_ENTERING_WORLD", Refresh)
ns.On("SKILL_LINES_CHANGED", Refresh)
ns.On("CHAT_MSG_SKILL", Refresh)
ns.On("LEARNED_SPELL_IN_TAB", Refresh)
ns.On("TRADE_SKILL_LIST_UPDATE", Refresh)

----------------------------------------------------------------------
-- Cores de dificuldade
----------------------------------------------------------------------

ns.DIFF = {
    red    = { r = 1.00, g = 0.13, b = 0.13, hex = "ffff2121", label = "vermelho", tip = "ainda não dá para coletar" },
    orange = { r = 1.00, g = 0.50, b = 0.25, hex = "ffff8040", label = "laranja", tip = "a perícia sempre sobe" },
    yellow = { r = 1.00, g = 1.00, b = 0.00, hex = "ffffff00", label = "amarelo", tip = "sobe quase sempre" },
    green  = { r = 0.25, g = 0.75, b = 0.25, hex = "ff40bf40", label = "verde", tip = "sobe às vezes" },
    gray   = { r = 0.50, g = 0.50, b = 0.50, hex = "ff808080", label = "cinza", tip = "não sobe mais" },
    none   = { r = 0.60, g = 0.60, b = 0.60, hex = "ff999999", label = "sem a profissão", tip = "você não tem a profissão" },
}

-- Peso de cada cor na escolha dos mapas.
ns.DIFF_WEIGHT = { orange = 1.0, yellow = 0.6, green = 0.15, gray = 0, red = 0, none = 0 }
ns.DIFF_ORDER = { orange = 1, yellow = 2, green = 3, gray = 4, red = 5, none = 6 }

function ns.GatherColor(req, skill)
    if not skill then return "none" end
    if skill < req then return "red" end
    if skill < req + 25 then return "orange" end
    if skill < req + 50 then return "yellow" end
    if skill < req + 100 then return "green" end
    return "gray"
end

-- Onde cada cor comeca: laranja, amarelo, verde, cinza.
function ns.GatherSteps(req)
    return req, req + 25, req + 50, req + 100
end

function ns.Colored(color, text)
    local d = ns.DIFF[color] or ns.DIFF.none
    return "|c" .. d.hex .. tostring(text) .. "|r"
end

----------------------------------------------------------------------
-- Esfolamento
----------------------------------------------------------------------

-- Pericia para esfolar uma criatura do nivel dado.
function ns.SkinReq(level)
    level = tonumber(level) or 1
    if level <= 10 then return 1 end
    if level <= 20 then return (level - 10) * 10 end
    return level * 5
end

-- Maior nivel de criatura que a pericia esfola.
function ns.MaxSkinLevel(skill)
    skill = tonumber(skill) or 0
    if skill >= 100 then return math.floor(skill / 5) end
    return math.floor(skill / 10) + 10
end

-- Cor de esfolar uma criatura do nivel dado com a pericia dada.
function ns.SkinColor(level, skill)
    return ns.GatherColor(ns.SkinReq(level), skill)
end

-- Faixa de niveis de criatura que ainda sobem a pericia (nao cinza):
-- menor e maior nivel, e a faixa laranja/amarela.
function ns.SkinBand(skill)
    local low, high, goodLow
    for level = 1, 63 do
        local c = ns.SkinColor(level, skill)
        if c ~= "gray" and c ~= "red" and c ~= "none" then
            low = low or level
            high = level
            if (c == "orange" or c == "yellow") and not goodLow then goodLow = level end
        end
    end
    return low, high, goodLow
end
