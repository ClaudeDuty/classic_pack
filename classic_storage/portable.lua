-- The Portable Terminal: the list of one linked terminal, from anywhere, as long
-- as the area of that terminal is loaded.
local S = core.get_translator("classic_storage")
local lib, terminal = classic_lib, classic_storage.terminal
local compat, window, names = lib.compat, lib.window, lib.compat.names
local NAME = "classic_storage:portable_terminal"

local function linked_to(stack)
	return stack:get_name() == NAME and core.string_to_pos(stack:get_meta():get_string("terminal")) or nil
end

local function open(stack, player)
	local pos = linked_to(stack)
	if not pos then
		compat.notice(player, S("Click a terminal to link this to it"))
	elseif not core.get_node_or_nil(pos) then
		compat.notice(player, S("Out of reach: nothing keeps the area of the terminal loaded"))
	elseif not terminal.is_at(pos) then
		compat.notice(player, S("The terminal is gone"))
	elseif window.may_change(pos, player) then
		-- It works while this item stays in the hand.
		terminal.show(pos, player, function(at, who)
			local held = linked_to(who:get_wielded_item())
			return held ~= nil and vector.equals(held, at)
		end)
	end
end

local function link(stack, player, pos)
	if not window.may_change(pos, player) then return end
	local meta = stack:get_meta()
	meta:set_string("terminal", core.pos_to_string(pos))
	meta:set_string("description", core.registered_items[NAME].description .. "\n"
		.. core.colorize("#a8a8a8", S("Linked to the terminal at @1", core.pos_to_string(pos))))
	compat.notice(player, S("Linked to this terminal"))
end

core.register_craftitem(NAME, {
	description = S("Portable Terminal"),
	_tt_help = S("Shows a storage system from anywhere"),
	_doc_items_longdesc = S("Opens a linked storage system from any distance, also from the Nether, while the area "
		.. "of its terminal is loaded: because someone is there, or something like a Chunk Loader keeps it so."),
	_doc_items_usagehelp = S("Use it on a Storage Terminal or a Crafting Terminal to link it. Then use it anywhere else. "
		.. "It shows the list, without a crafting grid."),
	inventory_image = "classic_storage_portable_terminal.png",
	stack_max = 1,
	groups = { tool = 1 },
	on_place = function(stack, player, pointed)
		if not player or not player:is_player() then return stack end
		if pointed.type == "node" and terminal.is_at(pointed.under) then
			link(stack, player, pointed.under)
			return stack
		end
		local handled = compat.call_on_rightclick(stack, player, pointed)
		if handled then return handled end
		open(stack, player)
		return stack
	end,
	on_secondary_use = function(stack, player)
		if player and player:is_player() then open(stack, player) end
		return stack
	end,
})

local shell = names.shulker_shell
core.register_craft({
	output = NAME,
	recipe = { { shell, names.ender_eye, shell }, { "", "classic_storage:storage_terminal", "" } },
})
