-- The Wrench turns blocks of the pack and takes them out whole.
--
-- It works on nodes in the group classic_wrench. Those may define
--   _classic_on_wrench_turn(pos, node, player, side) -> true if handled
--   _classic_on_wrench_take(pos, node, player) -> ItemStack for the block
local S = core.get_translator("classic_lib")
local USES = 250

-- Turns the front of a facedir node to `side`.
local function turn(pos, node, player, side)
	local def = core.registered_nodes[node.name]
	if def._classic_on_wrench_turn then
		return def._classic_on_wrench_turn(pos, node, player, side)
	end
	if def.paramtype2 ~= "facedir" then return false end
	local param2 = core.dir_to_facedir(vector.multiply(side, -1), true)
	if param2 == node.param2 then return false end
	core.swap_node(pos, { name = node.name, param1 = node.param1, param2 = param2 })
	classic_lib.networks.notify(pos)
	return true
end

local function take(pos, node, player)
	local def = core.registered_nodes[node.name]
	local block = def._classic_on_wrench_take and def._classic_on_wrench_take(pos, node, player)
		or ItemStack(node.name)
	local contents, inv = {}, core.get_meta(pos):get_inventory()
	for name, list in pairs(inv:get_lists()) do
		for _, stack in ipairs(list) do
			if not stack:is_empty() then contents[#contents + 1] = stack end
		end
		inv:set_list(name, {}) -- blocks that drop their contents have nothing left to drop
	end
	core.remove_node(pos)
	classic_lib.items.give(player, block)
	for _, stack in ipairs(contents) do classic_lib.items.give(player, stack) end
	return true
end

-- For anything that works as a Wrench; paid() is called after it did something,
-- and changes the stack.
function classic_lib.use_wrench(stack, player, pointed, paid)
	if not player or pointed.type ~= "node" then return stack end
	local pos = pointed.under
	local node = core.get_node(pos)
	if core.get_item_group(node.name, "classic_wrench") == 0 then
		return classic_lib.compat.call_on_rightclick(stack, player, pointed) or stack
	end

	local name = player:get_player_name()
	if core.is_protected(pos, name) then
		core.record_protection_violation(pos, name)
		return stack
	end
	local done
	if player:get_player_control().sneak then
		done = take(pos, node, player)
	else
		done = turn(pos, node, player, vector.subtract(pointed.above, pos))
	end
	if done then
		paid(stack, player)
		local files = classic_lib.compat.sound_files
		core.sound_play(player:get_player_control().sneak and files.metal_take or files.metal_turn,
			{ pos = pos, gain = 0.7, max_hear_distance = 16 }, true)
	end
	return stack
end

local function wear(stack, player)
	if not core.is_creative_enabled(player:get_player_name()) then stack:add_wear_by_uses(USES) end
end

core.register_tool("classic_lib:wrench", {
	description = S("Wrench"),
	_tt_help = S("Use: turn a machine") .. "\n" .. S("Sneak and use: take the whole machine"),
	_doc_items_longdesc = S("The wrench turns machines and takes them out in one piece."),
	_doc_items_usagehelp = S("Place it on a machine to turn its front to the face you clicked. "
		.. "Sneak while doing it to take the machine with you."),
	inventory_image = "classic_lib_wrench.png",
	wield_image = "classic_lib_wrench.png",
	wield_scale = classic_lib.compat.tool_wield_scale,
	_mcl_toollike_wield = true,
	groups = { tool = 1 },
	on_place = function(stack, player, pointed)
		return classic_lib.use_wrench(stack, player, pointed, wear)
	end,
})

local iron = classic_lib.compat.names.iron_ingot
core.register_craft({
	output = "classic_lib:wrench",
	recipe = {
		{ iron, "", iron },
		{ iron, iron, iron },
		{ "", iron, "" },
	},
})
