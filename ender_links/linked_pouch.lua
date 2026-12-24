local S = core.get_translator("ender_links")
local lib, channels = classic_lib, ender_links.channels
local compat, names = lib.compat, lib.compat.names
local NAME, IMAGE = "ender_links:linked_pouch", "ender_links_pouch.png"
local STRIPE = "ender_links_pouch_stripe_"

local function open(stack, player)
	if player and player:is_player() then
		core.sound_play(compat.sound_files.leather, { to_player = player:get_player_name(), gain = 0.5 }, true)
		channels.show(player, channels.read(stack:get_meta()))
	end
	return stack
end

core.register_craftitem(NAME, {
	description = S("Linked Pouch"),
	_tt_help = S("Opens a Linked Chest from anywhere"),
	_doc_items_longdesc = S("A pouch that opens into the Linked Chests of its colours, wherever they are."),
	_doc_items_usagehelp = S("Use it on a Linked Chest to copy its colours. Use it anywhere else to open it."),
	inventory_image = channels.texture(channels.DEFAULT, IMAGE, STRIPE),
	stack_max = 1,
	groups = { craftitem = 1 },
	on_place = function(stack, player, pointed)
		if player and pointed.type == "node" and core.get_node(pointed.under).name == "ender_links:linked_chest_placed" then
			local key = channels.read(core.get_meta(pointed.under))
			core.chat_send_player(player:get_player_name(), S("Linked Pouch tuned to: @1", channels.label(key)))
			return channels.write(stack, key, IMAGE, STRIPE)
		end
		return compat.call_on_rightclick(stack, player, pointed) or open(stack, player)
	end,
	on_secondary_use = open,
})

local leather, powder = names.leather, names.blaze_powder
core.register_craft({
	output = NAME,
	recipe = {
		{ leather, compat.groups.wool, leather },
		{ powder, names.ender_pearl, powder },
		{ leather, "", leather },
	},
})
