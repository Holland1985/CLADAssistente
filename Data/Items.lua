-- CLAD Assistente: nomes em ingles dos itens, para quando o jogo ainda nao
-- carregou o item (o nome mostrado vem do jogo sempre que possivel).
-- Recipes.lua acrescenta os nomes dos itens das receitas.

local _, ns = ...

ns.ITEM_NAMES = ns.ITEM_NAMES or {}
local N = ns.ITEM_NAMES

for id, name in pairs({
    -- ervas
    [2447] = "Peacebloom", [765] = "Silverleaf", [2449] = "Earthroot", [785] = "Mageroyal",
    [2450] = "Briarthorn", [2452] = "Swiftthistle", [3820] = "Stranglekelp", [2453] = "Bruiseweed",
    [3355] = "Wild Steelbloom", [3369] = "Grave Moss", [3356] = "Kingsblood", [3357] = "Liferoot",
    [3818] = "Fadeleaf", [3821] = "Goldthorn", [3358] = "Khadgar's Whisker", [3819] = "Wintersbite",
    [4625] = "Firebloom", [8831] = "Purple Lotus", [8153] = "Wildvine", [8836] = "Arthas' Tears",
    [8838] = "Sungrass", [8839] = "Blindweed", [8845] = "Ghost Mushroom", [8846] = "Gromsblood",
    [13464] = "Golden Sansam", [13463] = "Dreamfoil", [13465] = "Mountain Silversage",
    [13466] = "Plaguebloom", [13467] = "Icecap", [13468] = "Black Lotus",
    [248821] = "Demonsage", [248822] = "Death Lotus", [248823] = "Marefoil",
    [249399] = "Frilled Lichen", [249424] = "Rosecap", [249274] = "Stranglevine",
    [268415] = "Commonplace Herb Seeds", [268416] = "Uncommon Herb Seeds",
    [268417] = "Unusual Herb Seeds", [268418] = "Scarce Herb Seeds",
    -- minerios, pedras e gemas
    [2770] = "Copper Ore", [2771] = "Tin Ore", [2775] = "Silver Ore", [2772] = "Iron Ore",
    [2776] = "Gold Ore", [3858] = "Mithril Ore", [7911] = "Truesilver Ore", [11370] = "Dark Iron Ore",
    [10620] = "Thorium Ore", [3340] = "Incendicite Ore", [4278] = "Lesser Bloodstone Ore",
    [5833] = "Indurium Ore", [2835] = "Rough Stone", [2836] = "Coarse Stone", [2838] = "Heavy Stone",
    [7912] = "Solid Stone", [12365] = "Dense Stone", [774] = "Malachite", [818] = "Tigerseye",
    [1210] = "Shadowgem", [1206] = "Moss Agate", [1705] = "Lesser Moonstone", [1529] = "Jade",
    [3864] = "Citrine", [7909] = "Aquamarine", [7910] = "Star Ruby", [12361] = "Blue Sapphire",
    [12799] = "Large Opal", [12800] = "Azerothian Diamond", [12364] = "Huge Emerald",
    [12363] = "Arcane Crystal", [9262] = "Black Vitriol", [11382] = "Blood of the Mountain",
    [19774] = "Souldarite", [22202] = "Small Obsidian Shard", [22203] = "Large Obsidian Shard",
    [11754] = "Black Diamond", [7076] = "Essence of Earth", [249391] = "Pyrite", [249425] = "Bauxite",
    [249426] = "Pitchblende", [248815] = "Heavy Thorium Ore", [248819] = "Fel Crystal", [248820] = "Torbernite",
    [779] = "Shiny Seashell", [4877] = "Stone Arrowhead", [7096] = "Plucked Feather",
    [275842] = "Fossilized Insect", [275843] = "Tuft of Hair",
    -- barras
    [2840] = "Copper Bar", [3576] = "Tin Bar", [2841] = "Bronze Bar", [2842] = "Silver Bar",
    [3575] = "Iron Bar", [3577] = "Gold Bar", [3859] = "Steel Bar", [3860] = "Mithril Bar",
    [6037] = "Truesilver Bar", [11371] = "Dark Iron Bar", [12359] = "Thorium Bar", [3857] = "Coal",
    -- couros
    [2934] = "Ruined Leather Scraps", [2318] = "Light Leather", [783] = "Light Hide",
    [2319] = "Medium Leather", [4232] = "Medium Hide", [4234] = "Heavy Leather", [4235] = "Heavy Hide",
    [4304] = "Thick Leather", [8169] = "Thick Hide", [8170] = "Rugged Leather", [8171] = "Rugged Hide",
    [8154] = "Scorpid Scale", [8167] = "Turtle Scale", [8165] = "Worn Dragonscale",
    [15408] = "Heavy Scorpid Scale", [15423] = "Chimera Leather", [15419] = "Warbear Leather",
    [15422] = "Frostsaber Leather", [15417] = "Devilsaur Leather", [17012] = "Core Leather",
    [19767] = "Primal Bat Leather", [19768] = "Primal Tiger Leather",
}) do
    if N[id] == nil then N[id] = name end
end
