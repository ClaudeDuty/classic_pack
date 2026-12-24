-- The Rubber Tree and its resin. The shapes come from logic/rubber_tree.lua and
-- are turned into .mts files by "make schematics".
local S = core.get_translator("classic_industry")
local lib, balance = classic_lib, classic_industry.balance
local compat = lib.compat
local MP = core.get_modpath("classic_industry")
local WET, DRY = "classic_industry:rubber_wood_resin", "classic_industry:rubber_wood_resin_dry"
local tree = balance.rubber_tree

local schematics = {}
for i = 1, 4 do schematics[i] = ("%s/schematics/classic_industry_rubber_tree_%d.mts"):format(MP, i) end
compat.register_tree({
	id = "rubber", title = "Rubber", textures = "classic_industry_rubber",
	schematics = schematics, one_in = tree.one_in, height = 9,
})

local function trunk(name, overlay, description, extra)
	local def = compat.trunk_fields("rubber", "classic_industry_rubber", overlay)
	def.description = description
	def._doc_items_longdesc = S("A Rubber Tree trunk with a spot of resin. A Treetap collects it, and it fills up again.")
	for key, value in pairs(extra) do def[key] = value end
	core.register_node(name, def)
end

local function start_regrowing(pos)
	core.get_node_timer(pos):start(tree.regrow * (0.5 + math.random()))
end

trunk(WET, "classic_industry_resin_wet.png", S("Rubber Log with Resin"), {})
trunk(DRY, "classic_industry_resin_dry.png", S("Rubber Log with a Dry Resin Spot"), {
	on_construct = start_regrowing,
	on_timer = function(pos)
		core.swap_node(pos, { name = WET, param2 = core.get_node(pos).param2 })
	end,
})

-- For anything that works as a Treetap; paid() is called after it took resin,
-- and changes the stack.
function classic_industry.use_treetap(stack, player, pointed, paid)
	if not player or pointed.type ~= "node" then return stack end
	local pos = pointed.under
	local node = core.get_node(pos)
	if node.name ~= WET then
		if node.name == DRY then return stack end
		return compat.call_on_rightclick(stack, player, pointed) or stack
	end
	local name = player:get_player_name()
	if core.is_protected(pos, name) then
		core.record_protection_violation(pos, name)
		return stack
	end
	core.swap_node(pos, { name = DRY, param2 = node.param2 })
	start_regrowing(pos)
	core.sound_play("default_dig_crumbly", { pos = pos, max_hear_distance = 8, gain = 0.4 }, true)
	lib.items.give(player, ItemStack({
		name = "classic_industry:sticky_resin", count = math.random(tree.resin[1], tree.resin[2]),
	}))
	paid(stack, player)
	return stack
end

local function wear(stack, player)
	if not core.is_creative_enabled(player:get_player_name()) then stack:add_wear_by_uses(balance.treetap_uses) end
end

core.register_tool("classic_industry:treetap", {
	description = S("Treetap"),
	_tt_help = S("Use on a wet spot of a Rubber Tree"),
	_doc_items_longdesc = S("Collects Sticky Resin from Rubber Trees, which grow in forests and swamps."),
	_doc_items_usagehelp = S("Look for a yellow spot on the trunk and use the Treetap on it. "
		.. "The spot dries out and fills up again after a while."),
	inventory_image = "classic_industry_treetap.png",
	wield_image = "classic_industry_treetap.png",
	groups = { tool = 1 },
	_mcl_burntime = 10,
	on_place = function(stack, player, pointed)
		return classic_industry.use_treetap(stack, player, pointed, wear)
	end,

})

local planks = compat.groups.planks
core.register_craft({
	output = "classic_industry:treetap",
	recipe = { { "", planks, "" }, { planks, planks, planks }, { planks, "", "" } },
})
