-- CLAD Assistente: botao no minimapa (LibDataBroker + LibDBIcon, em Libs).
-- Clique esquerdo: abre ou fecha a janela. Clique direito: atualiza os
-- precos (com a Casa de Leiloes aberta) ou abre a aba Recursos.

local ADDON, ns = ...

local NAME = "CLAD Assistente"
local ICON = "Interface\\Icons\\Trade_Herbalism"

local function Libraries()
    if not LibStub then return nil end
    return LibStub("LibDataBroker-1.1", true), LibStub("LibDBIcon-1.0", true)
end

local function ShowTooltip(tooltip)
    if not tooltip or not tooltip.AddLine or not ns.db then return end
    tooltip:AddLine("|cff" .. ns.BRAND .. NAME .. "|r")
    -- (so as profissoes de coleta que voce tem)
    for _, prof in ipairs(ns.GATHER_PROFS) do
        local eff, rank, max = ns.Skill(prof)
        if eff then tooltip:AddDoubleLine(ns.ProfName(prof), format("%d/%d", rank, max or 0), 0.6, 0.6, 0.6, 1, 1, 1) end
    end
    local open = ns.AuctionHouseOpen and ns.AuctionHouseOpen()
    tooltip:AddDoubleLine("Clique", "abrir", 0.6, 0.6, 0.6, 1, 1, 1)
    tooltip:AddDoubleLine("Botão direito", open and "atualizar preços" or "recursos", 0.6, 0.6, 0.6, 1, 1, 1)
    tooltip:AddLine("Criado por CLAD Holland", 0.5, 0.5, 0.5)
end

function ns.InstallMinimapButton()
    local broker, icon = Libraries()
    if not broker or not icon or not ns.db then return false end
    local options = ns.db.options
    if type(options.minimap) ~= "table" then options.minimap = {} end
    if icon:IsRegistered(NAME) then return true end

    local launcher = broker:NewDataObject(NAME, {
        type = "launcher",
        text = NAME,
        icon = ICON,
        OnClick = function(_, button)
            if button == "RightButton" then
                if ns.AuctionHouseOpen and ns.AuctionHouseOpen() then
                    ns.ScanPrices(true)
                else
                    ns.ShowTab("res")
                end
            elseif ns.Toggle then
                ns.Toggle()
            end
        end,
        OnTooltipShow = ShowTooltip,
    })
    if not launcher then return false end
    icon:Register(NAME, launcher, options.minimap)
    return true
end

-- true se o botao ficou visivel, false se ficou oculto, nil se nao ha botao.
function ns.ToggleMinimapButton()
    local _, icon = Libraries()
    if not icon or not ns.db or not icon:IsRegistered(NAME) then return nil end
    local settings = ns.db.options.minimap
    settings.hide = not settings.hide
    if settings.hide then
        icon:Hide(NAME)
    else
        icon:Show(NAME)
    end
    ns.Send("OPTIONS")
    return not settings.hide
end
