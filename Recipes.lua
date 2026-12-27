-- CLAD Assistente: receitas ("o que da para criar com este recurso").
--
-- Os dados vem de Data/Recipes1..5.lua (ns.RECIPE_DATA, das listas de
-- receitas do Wowhead Forever) e do que o addon aprende quando voce abre a
-- janela de uma profissao (Learn.lua, ns.db.learned.recipes).
--
-- Uma receita por linha (veja Recipes1.lua):
--   feitico  laranja[/pericia]  amarelo  verde  cinza  criado[*qtd]  reagente[*qtd] ...

local _, ns = ...

local recipes          -- [feitico] = receita
local uses             -- [itemID] = { receita, ... } que usam o item
local madeBy           -- [itemID] = { receita, ... } que criam o item
local byProf           -- [profissao] = { receita, ... }, da menor para a maior pericia
local count = 0

-- "123*4" -> 123, 4; "123" -> 123, 1
local function Amount(token)
    local id, n = token:match("^(%d+)%*(%d+)$")
    if id then return tonumber(id), tonumber(n) end
    return tonumber(token), 1
end

local function Parse(prof, line)
    local t = {}
    for token in tostring(line):gmatch("%S+") do t[#t + 1] = token end
    if #t < 7 then return nil end
    local id = tonumber(t[1])
    local orange, learned = t[2]:match("^(%d+)/(%d+)$")
    if orange then
        orange, learned = tonumber(orange), tonumber(learned)
    else
        orange = tonumber(t[2])
        learned = orange
    end
    local out, qty = Amount(t[6])
    if not id or not orange or not out then return nil end
    local r = {
        id = id, prof = prof, skill = learned or 0,
        steps = { orange, tonumber(t[3]) or 0, tonumber(t[4]) or 0, tonumber(t[5]) or 0 },
        out = out ~= 0 and out or nil, qty = qty,
        reagents = {},
    }
    for i = 7, #t do
        local itemID, n = Amount(t[i])
        if itemID then r.reagents[#r.reagents + 1] = { itemID, n } end
    end
    if #r.reagents == 0 then return nil end
    return r
end

local function Add(r)
    if not r or recipes[r.id] then return end
    recipes[r.id] = r
    count = count + 1
    for _, rg in ipairs(r.reagents) do
        local list = uses[rg[1]] or {}
        list[#list + 1] = r
        uses[rg[1]] = list
    end
    if r.out then
        local list = madeBy[r.out] or {}
        list[#list + 1] = r
        madeBy[r.out] = list
    end
    local mine = byProf[r.prof] or {}
    mine[#mine + 1] = r
    byProf[r.prof] = mine
end

local function BySkill(a, b)
    if a.skill ~= b.skill then return a.skill < b.skill end
    return a.id < b.id
end

local function SortRecipes(list)
    table.sort(list, function(a, b)
        if a.prof ~= b.prof then return ns.ProfName(a.prof) < ns.ProfName(b.prof) end
        if a.skill ~= b.skill then return a.skill < b.skill end
        return a.id < b.id
    end)
end

-- Uma receita so interessa ao addon se usar um item de coleta (erva, minerio,
-- pedra, gema, couro) ou algo feito direto de um (barra, couro curtido,
-- pocao...): a mesma regra das receitas da base. As da janela de profissao
-- passam por aqui antes de entrar no indice.
local intermediate = {} -- [itemID] = true: criado direto de um item de coleta

local function Gathered(itemID)
    return ns.ItemSources[itemID] ~= nil
end

local function Relevant(r)
    for _, rg in ipairs(r.reagents) do
        if Gathered(rg[1]) or intermediate[rg[1]] then return true end
    end
    return false
end

function ns.BuildRecipeIndex()
    recipes, uses, madeBy, byProf, count = {}, {}, {}, {}, 0
    intermediate = {}
    for prof, text in pairs(ns.RECIPE_DATA or {}) do
        for line in tostring(text):gmatch("[^\r\n]+") do Add(Parse(prof, line)) end
    end
    for _, r in pairs(recipes) do
        if r.out then
            for _, rg in ipairs(r.reagents) do
                if Gathered(rg[1]) then
                    intermediate[r.out] = true
                    break
                end
            end
        end
    end
    local learned = ns.db and ns.db.learned and ns.db.learned.recipes
    if type(learned) == "table" then
        -- (sem os itens de coleta ainda, nao da para filtrar: fica tudo)
        local filter = next(ns.ItemSources) ~= nil
        for recipeID, line in pairs(learned) do
            local prof, rest = tostring(line):match("^(%d+)%s+(.*)$")
            local r = prof and Parse(tonumber(prof), rest)
            if r and (not filter or Relevant(r)) then
                Add(r)
            elseif filter then
                learned[recipeID] = nil -- (guardada pela 1.0.0: sem material de coleta)
            end
        end
    end
    for _, list in pairs(uses) do SortRecipes(list) end
    for _, list in pairs(madeBy) do SortRecipes(list) end
    for _, list in pairs(byProf) do table.sort(list, BySkill) end
end

local function Ensure()
    if not recipes then ns.BuildRecipeIndex() end
end

function ns.RecipeCount()
    Ensure()
    return count
end

function ns.Recipe(spellID)
    Ensure()
    return recipes[spellID]
end

-- Receitas que usam o item.
function ns.UsesOf(itemID)
    Ensure()
    return uses[itemID] or {}
end

-- Receitas que criam o item.
function ns.MadeBy(itemID)
    Ensure()
    return madeBy[itemID] or {}
end

-- Receitas de uma profissao, da menor para a maior pericia.
function ns.RecipesOf(prof)
    Ensure()
    return byProf[prof] or {}
end

-- A receita ja esta no indice? (Learn.lua so guarda as que faltam.)
function ns.HasRecipe(spellID)
    Ensure()
    return recipes[spellID] ~= nil
end

-- Uma receita aprendida no jogo entra no indice na hora.
function ns.AddLearnedRecipe(prof, line)
    Ensure()
    local r = Parse(prof, line)
    if not r or recipes[r.id] or not Relevant(r) then return false end
    Add(r)
    for _, rg in ipairs(r.reagents) do SortRecipes(uses[rg[1]]) end
    if r.out then SortRecipes(madeBy[r.out]) end
    table.sort(byProf[r.prof], BySkill)
    return true
end

function ns.RecipeName(r)
    local name
    if C_Spell and C_Spell.GetSpellName then name = ns.Text(ns.Safe(C_Spell.GetSpellName, r.id)) end
    if not name and GetSpellInfo then name = ns.Text(ns.Safe(GetSpellInfo, r.id)) end
    if not name and r.out then name = ns.ItemName(r.out) end
    return name or ("receita " .. r.id)
end

-- Cor da receita para a pericia de criacao dada (nil: sem dados de cor,
-- como nas receitas aprendidas da janela de profissao).
function ns.RecipeColor(r, skill)
    if not skill then return "none" end
    local s = r.steps
    if not s[4] or s[4] == 0 then return nil end
    if skill < (r.skill or 0) then return "red" end
    if s[2] and skill < s[2] then return "orange" end
    if s[3] and skill < s[3] then return "yellow" end
    if s[4] and skill < s[4] then return "green" end
    return "gray"
end
