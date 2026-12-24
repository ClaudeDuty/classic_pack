-- Cells carry one bucket of something.
local S = core.get_translator("classic_industry")
local lib = classic_lib
local EMPTY = "classic_industry:empty_cell"
local filled = { water = "classic_industry:water_cell" }

local function cell(id, description, help)
	core.register_craftitem("classic_industry:" .. id, {
		description = description,
		_doc_items_longdesc = help,
		inventory_image = "classic_industry_" .. id .. ".png",
		groups = { craftitem = 1 },
	})
end

cell("water_cell", S("Water Cell"), S("A cell full of water. An Extractor turns it into a Coolant Cell."))
cell("coolant_cell", S("Coolant Cell"), S("Takes heat away. Fast machines need it, and so does a Nuclear Reactor."))

-- Its wear is how much of it has been burnt, so cells do not stack.
core.register_tool("classic_industry:uranium_cell", {
	description = S("Uranium Cell"),
	_tt_help = S("Burns for @1 hours in a Nuclear Reactor", "2.8"),
	_doc_items_longdesc = S("The fuel of the Nuclear Reactor. Cells side by side give more energy, and far more heat."),
	inventory_image = "classic_industry_uranium_cell.png",
	groups = { tool = 1, disable_repair = 1 },
	-- A grindstone must not make fuel out of nothing.
	_on_repair = function(stack) stack:set_wear(65535) end,
})
core.register_craft({
	type = "shapeless", output = "classic_industry:uranium_cell",
	recipe = { "classic_industry:refined_uranium", EMPTY },
})

core.register_craftitem(EMPTY, {
	description = S("Empty Cell"),
	_tt_help = S("Use on water to fill it"),
	_doc_items_longdesc = S("A small tin can that holds as much as a bucket."),
	_doc_items_usagehelp = S("Use it on a water source. The source is used up."),
	inventory_image = "classic_industry_empty_cell.png",
	liquids_pointable = true,
	groups = { craftitem = 1 },
	on_place = function(stack, player, pointed)
		if not player or pointed.type ~= "node" then return stack end
		local pos = pointed.under
		local cell_name = filled[lib.fluids.from_source(core.get_node(pos).name)]
		if not cell_name then return lib.compat.call_on_rightclick(stack, player, pointed) or stack end
		local name = player:get_player_name()
		if core.is_protected(pos, name) then
			core.record_protection_violation(pos, name)
			return stack
		end
		core.remove_node(pos)
		if not core.is_creative_enabled(name) then stack:take_item() end
		if stack:is_empty() then return ItemStack(cell_name) end
		lib.items.give(player, ItemStack(cell_name))
		return stack
	end,
})

local tin = "classic_industry:tin_ingot"
core.register_craft({ output = EMPTY .. " 16", recipe = { { "", tin, "" }, { tin, "", tin }, { "", tin, "" } } })
