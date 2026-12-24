-- What keeps a player safe around cables and reactors, and the world safe from
-- a meltdown.
local S = core.get_translator("classic_industry")
local compat, balance = classic_lib.compat, classic_industry.balance.protection
local names, CI = compat.names, "classic_industry:"

--------------------------------------------------------------------- the suit

local PIECES = 4

-- Radiation on a player: each piece of the suit takes a quarter of it, and wears.
function classic_industry.irradiate(player, damage)
	local pieces = 0
	for slot, stack in pairs(compat.worn(player, "classic_hazmat")) do
		pieces = pieces + 1
		compat.wear_down(player, slot, stack, 1)
	end
	if pieces < PIECES then compat.hurt(player, damage * (1 - pieces / PIECES), "classic_radiation") end
end

compat.on_fall(function(player, damage)
	if classic_industry.jetpacks.breaks_fall(player) then return 0 end
	local slot, boots = next(compat.worn(player, "classic_rubber_boots"))
	if not slot then return damage end
	local taken = damage * balance.fall
	compat.wear_down(player, slot, boots, math.max(1, math.floor(taken)))
	return damage - taken
end)

local function piece(id, element, points, description, more_groups, tooltip, help)
	local groups = { classic_hazmat = 1 }
	for group, value in pairs(more_groups or {}) do groups[group] = value end
	compat.register_armor_piece(CI .. id, {
		description = description, element = element, points = points, groups = groups,
		tooltip = (tooltip and tooltip .. "\n" or "") .. S("Takes a quarter of the radiation"),
		longdesc = help or S("Part of the Hazmat Suit. With all four pieces, Rubber Boots included, radiation does "
			.. "nothing to you."),
		uses = balance.uses, repair = CI .. "rubber",
		image = "classic_industry_inv_" .. id .. ".png", texture = "classic_industry_" .. id .. ".png",
	})
end

piece("hazmat_helmet", "head", 1, S("Hazmat Helmet"))
piece("hazmat_suit", "torso", 3, S("Hazmat Suit"))
piece("hazmat_leggings", "legs", 2, S("Hazmat Leggings"))
piece("rubber_boots", "feet", 1, S("Rubber Boots"), { classic_rubber_boots = 1, classic_insulating = 1 },
	S("Bare cables do not shock you") .. "\n" .. S("Half the damage from falls"),
	S("Rubber keeps electricity away and softens a fall. The boots are also the last piece of the Hazmat Suit."))

local rubber, dye = CI .. "rubber", compat.dye_item("yellow")
for output, recipe in pairs({
	hazmat_helmet = { { rubber, dye, rubber }, { rubber, names.glass, rubber } },
	hazmat_suit = { { rubber, "", rubber }, { rubber, dye, rubber }, { rubber, rubber, rubber } },
	hazmat_leggings = { { rubber, dye, rubber }, { rubber, "", rubber }, { rubber, "", rubber } },
	rubber_boots = { { rubber, "", rubber }, { rubber, compat.groups.wool, rubber } },
}) do
	core.register_craft({ output = CI .. output, recipe = recipe })
end

------------------------------------------------------------ reinforced blocks

local HELP = S("Holds back even the meltdown of a Nuclear Reactor.")
core.register_node(CI .. "reinforced_stone", {
	description = S("Reinforced Stone"),
	_tt_help = S("Withstands explosions"),
	_doc_items_longdesc = HELP,
	tiles = { "classic_industry_reinforced_stone.png" },
	is_ground_content = false,
	groups = { pickaxey = 4, building_block = 1, material_stone = 1 },
	sounds = compat.sounds.stone(),
	_mcl_hardness = 10,
	_mcl_blast_resistance = balance.blast_resistance,
})
core.register_node(CI .. "reinforced_glass", {
	description = S("Reinforced Glass"),
	_tt_help = S("Withstands explosions"),
	_doc_items_longdesc = HELP,
	drawtype = "glasslike_framed_optional",
	tiles = { "classic_industry_reinforced_glass.png", "classic_industry_reinforced_glass_detail.png" },
	paramtype = "light",
	paramtype2 = "glasslikeliquidlevel",
	sunlight_propagates = true,
	is_ground_content = false,
	groups = { pickaxey = 4, building_block = 1, glass = 1, material_glass = 1 },
	sounds = compat.sounds.glass(),
	_mcl_hardness = 5,
	_mcl_blast_resistance = balance.blast_resistance,
})

local stone, glass, alloy = names.stone, names.glass, CI .. "advanced_alloy"
core.register_craft({
	output = CI .. "reinforced_stone 8",
	recipe = { { stone, stone, stone }, { stone, alloy, stone }, { stone, stone, stone } },
})
core.register_craft({
	output = CI .. "reinforced_glass 7",
	recipe = { { alloy, glass, glass }, { glass, glass, glass }, { glass, glass, alloy } },
})
