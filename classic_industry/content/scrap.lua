local S = core.get_translator("classic_industry")
local lib = classic_lib
local box = dofile(core.get_modpath("classic_industry") .. "/logic/scrap_box.lua")
local CI = "classic_industry:"
local SCRAP, BOX = CI .. "scrap", CI .. "scrap_box"

core.register_craftitem(SCRAP, {
	description = S("Scrap"),
	_doc_items_longdesc = S("What the Recycler leaves of things nobody needs."),
	inventory_image = "classic_industry_scrap.png",
	groups = { craftitem = 1 },
})

-- The item a prize stands for.
local function item_of(prize)
	return prize.ours and CI .. prize.item or lib.compat.names[prize.item]
end
classic_industry.scrap_box = { prizes = box.prizes, item_of = item_of }

local function open(stack, player)
	if not player or not player:is_player() then return stack end
	if not core.is_creative_enabled(player:get_player_name()) then stack:take_item() end
	lib.items.give(player, ItemStack(item_of(box.draw(math.random(box.total())))))
	core.sound_play("default_dig_crumbly", { pos = player:get_pos(), max_hear_distance = 8, gain = 0.4 }, true)
	return stack
end

core.register_craftitem(BOX, {
	description = S("Scrap Box"),
	_tt_help = S("Use to see what is inside"),
	_doc_items_longdesc = S("Nine pieces of scrap, pressed together. Something useful may be among them."),
	inventory_image = "classic_industry_scrap_box.png",
	groups = { craftitem = 1 },
	on_place = function(stack, player, pointed)
		return lib.compat.call_on_rightclick(stack, player, pointed) or open(stack, player)
	end,
	on_secondary_use = open,
})
core.register_craft({
	output = BOX,
	recipe = { { SCRAP, SCRAP, SCRAP }, { SCRAP, SCRAP, SCRAP }, { SCRAP, SCRAP, SCRAP } },
})
