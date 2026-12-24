local S = core.get_translator("ender_links")
local lib, channels = classic_lib, ender_links.channels
local compat, names = lib.compat, lib.compat.names
local NAME, PLACED = "ender_links:linked_chest", "ender_links:linked_chest_placed"
local TEXTURE, BUTTON = "ender_links_chest.png", "ender_links_button_"
-- The same chest as a flat picture: the engine cannot paint the model of an item.
local ITEM_IMAGE, ITEM_BUTTON = "ender_links_chest_item.png", "ender_links_chest_item_button_"

local function channel_at(pos) return channels.read(core.get_meta(pos)) end
local function show_colors(pos)
	compat.set_chest_texture(pos, channels.texture(channel_at(pos), TEXTURE, BUTTON))
end

-- Also a way for other code to change the colours of a chest.
function ender_links.set_channel(pos, key)
	channels.close_at(pos)
	core.get_meta(pos):set_string("channel", key)
	show_colors(pos)
end

local function paint(pos, node, player, stack, pointed, color)
	if not lib.window.may_change(pos, player) then return end
	local point = core.pointed_thing_to_face_pos(player, pointed)
	local button = channels.stripe_at(node.param2, vector.subtract(point, pos))
	local before = channel_at(pos)
	local after = channels.paint(before, button, color)
	if after == before then return end
	ender_links.set_channel(pos, after)
	if not core.is_creative_enabled(player:get_player_name()) then stack:take_item() end
end

compat.register_chest(NAME, {
	description = S("Linked Chest"),
	tooltip = S("Shares its contents with every chest of the same three colours"),
	longdesc = S("Linked Chests with the same colors hold the same items, however far apart, even in the Nether.")
		.. "\n" .. S("The items stay when a chest is broken."),
	usagehelp = S("Use a dye on one of the three wool buttons on the lid to paint it."),
	model = "ender_links_chest",
	texture = channels.texture(channels.DEFAULT, TEXTURE, BUTTON),
	sounds = compat.sounds.stone(),
	groups = { pickaxey = 1, container = 1 },
	hardness = 10,
	blast = 1200,
	on_place = function(pos, _, stack)
		ender_links.set_channel(pos, channels.read(stack:get_meta()))
	end,
	placed = {
		light_source = 7,
		on_construct = show_colors,
		on_destruct = channels.close_at,
		preserve_metadata = function(_, _, meta, drops)
			local key = channels.read({ get_string = function(_, field) return meta[field] or "" end })
			for _, stack in ipairs(drops) do
				if stack:get_name() == NAME then channels.write(stack, key, ITEM_IMAGE, ITEM_BUTTON) end
			end
		end,
		on_rightclick = function(pos, node, player, stack, pointed)
			if not player or not player:is_player() then return stack end
			local color = lib.colors.from_dye(stack:get_name())
			if color and pointed and pointed.above and pointed.above.y > pointed.under.y then
				paint(pos, node, player, stack, pointed, color)
			elseif not compat.chest_is_blocked(pos) then
				compat.open_chest(pos, player)
				show_colors(pos)
				channels.show(player, channel_at(pos), pos)
			end
			return stack
		end,
		_on_hopper_in = lib.items.on_hopper_in,
		_on_hopper_out = lib.items.on_hopper_out,
	},
})

local function slots(pos)
	return { { inv = channels.inventory(channel_at(pos)), list = "main" } }
end
lib.items.register_container(PLACED, lib.items.from_inventory({
	targets = slots,
	sources = slots,
	changed = function(pos) channels.changed(channel_at(pos)) end,
	identity = function(pos) return "ender_links:" .. channel_at(pos) end,
}))

-- The lid is an entity that is not saved, so its colours come back with the area.
core.register_lbm({
	label = "Colours of Linked Chests",
	name = "ender_links:lids",
	nodenames = { PLACED },
	run_at_every_load = true,
	action = show_colors,
})

local o, wool = names.obsidian, compat.groups.wool
core.register_craft({
	output = NAME,
	recipe = { { o, wool, o }, { o, names.chest, o }, { o, names.ender_pearl, o } },
})
