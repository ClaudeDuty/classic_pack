-- The Linked Tank: 16 buckets that every tank with the same colours shares.
-- Channels of tanks and of chests have nothing to do with each other. A valve on
-- the front lets the fluid out into whatever touches the tank.
local S = core.get_translator("ender_links")
local lib, channels = classic_lib, ender_links.channels
local fluids, compat, names = lib.fluids, lib.compat, lib.compat.names
local NAME, BUTTONS = "ender_links:linked_tank", "ender_links:tank_buttons" -- the valve is one of them
local CAPACITY = 16 * fluids.BUCKET
local TEXTURE, BUTTON = "ender_links_chest.png", "ender_links_button_"
local ITEM_IMAGE, ITEM_BUTTON = "ender_links_tank_item.png", "ender_links_tank_item_button_"
local storage = ender_links.storage

------------------------------------------------------------------- contents

local contents = {} -- channel -> { fluid =, amount = }
local changed = lib.saver(function(key)
	local held = contents[key]
	storage:set_string("tank:" .. key, held.amount > 0 and held.fluid .. " " .. held.amount or "")
end)

local function held_by(key)
	if not contents[key] then
		local fluid, amount = storage:get_string("tank:" .. key):match("^(%S+) (%d+)$")
		if not fluids.registered[fluid] then fluid, amount = nil, 0 end
		contents[key] = { fluid = fluid, amount = tonumber(amount) }
	end
	return contents[key]
end

--------------------------------------------------------------------- blocks

local loaded = {} -- channel -> { hash = position } of the tanks that may be drawn

local function channel_at(pos) return channels.read(core.get_meta(pos)) end

local function forget(pos)
	for _, list in pairs(loaded) do list[core.hash_node_position(pos)] = nil end
end

local function draw(pos, key)
	lib.tank.show(pos, held_by(key).fluid, held_by(key).amount, CAPACITY)
end

-- The new amount shows in every loaded tank of the channel.
local function set(key, fluid, amount)
	contents[key] = { fluid = amount > 0 and fluid or nil, amount = amount }
	changed(key)
	for hash, pos in pairs(loaded[key] or {}) do
		local node = core.get_node_or_nil(pos)
		if node and lib.tank.of(node) == NAME then
			draw(pos, key)
		else
			loaded[key][hash] = nil -- it comes back when its area does
		end
	end
end

local function buttons_at(pos)
	local found
	for object in core.objects_inside_radius(pos, 0.1) do
		local entity = object:get_luaentity()
		if entity and entity.name == BUTTONS then
			if found then object:remove() else found = object end
		end
	end
	return found
end

-- A redstone signal opens a closed valve and closes an open one.
local function is_open(pos)
	return (core.get_meta(pos):get_int("valve") == 1) ~= compat.is_powered(pos)
end

local function draw_buttons(buttons, pos)
	local look = is_open(pos) and "open" or "closed"
	local texture = channels.texture(channel_at(pos), TEXTURE, BUTTON) .. "^ender_links_valve_" .. look .. ".png"
	local entity = buttons:get_luaentity()
	if entity.texture == texture then return end
	entity.texture = texture
	buttons:set_properties({ textures = { texture } })
end

-- Puts the buttons on a tank and draws what is inside.
local function set_up(pos)
	local key = channel_at(pos)
	forget(pos)
	loaded[key] = loaded[key] or {}
	loaded[key][core.hash_node_position(pos)] = vector.copy(pos)
	draw(pos, key)
	local timer = core.get_node_timer(pos)
	if not timer:is_started() then timer:start(1) end
	local buttons = buttons_at(pos) or core.add_entity(pos, BUTTONS)
	if not buttons then return end
	draw_buttons(buttons, pos)
	buttons:set_yaw(core.dir_to_yaw(core.facedir_to_dir(core.get_node(pos).param2)))
end

function ender_links.set_tank_channel(pos, key)
	core.get_meta(pos):set_string("channel", key)
	set_up(pos)
end

core.register_entity(BUTTONS, {
	initial_properties = {
		visual = "mesh", mesh = "ender_links_tank.obj", textures = { TEXTURE },
		physical = false, pointable = false, static_save = false,
	},
})

local function paint(pos, player, stack, pointed, color)
	if not lib.window.may_change(pos, player) then return end
	local point = core.pointed_thing_to_face_pos(player, pointed)
	local button = channels.stripe_at(core.get_node(pos).param2, vector.subtract(point, pos))
	local before = channel_at(pos)
	local after = channels.paint(before, button, color)
	if after == before then return end
	ender_links.set_tank_channel(pos, after)
	if not core.is_creative_enabled(player:get_player_name()) then stack:take_item() end
end

local function redraw_valve(pos)
	local buttons = buttons_at(pos)
	if buttons then draw_buttons(buttons, pos) end
end

local function turn_valve(pos, player)
	if not lib.window.may_change(pos, player) then return end
	local meta = core.get_meta(pos)
	meta:set_int("valve", 1 - meta:get_int("valve"))
	redraw_valve(pos)
end

lib.tank.register(NAME, {
	description = S("Linked Tank"),
	tooltip = S("Shares its fluid with every tank of the same three colors"),
	longdesc = S("Linked Tanks with the same colors hold the same 16 buckets, however far apart, even in the "
		.. "Nether. They are not linked to chests.") .. "\n" .. S("The fluid stays when a tank is broken."),
	usagehelp = S("Click it with a bucket to fill or empty it. Use a dye on one of the three wool buttons on top to "
		.. "paint it.") .. "\n" .. S("Click the tap on the front to open it: the fluid then flows into tanks, machines "
		.. "and Fluid Tubes that touch the tank, without an extractor. A redstone signal turns the valve the other way."),
	texture = "ender_links_tank.png",
	groups = { classic_linked_tank = 1 },
	container = {
		identity = function(pos) return "ender_links:tank:" .. channel_at(pos) end,
		get = function(pos)
			local held = held_by(channel_at(pos))
			return held.fluid, held.amount, CAPACITY
		end,
		fill = function(pos, _, fluid, amount)
			local key = channel_at(pos)
			local held = held_by(key)
			if held.fluid and held.fluid ~= fluid then return 0 end
			local accepted = math.max(0, math.min(amount, CAPACITY - held.amount))
			if accepted > 0 then set(key, fluid, held.amount + accepted) end
			return accepted
		end,
		drain = function(pos, _, fluid, amount)
			local key = channel_at(pos)
			local held = held_by(key)
			if held.fluid ~= fluid then return 0 end
			local drained = math.min(amount, held.amount)
			if drained > 0 then set(key, fluid, held.amount - drained) end
			return drained
		end,
	},
	fields = {
		inventory_image = channels.texture(channels.DEFAULT, ITEM_IMAGE, ITEM_BUTTON),
		_mcl_redstone = compat.redstone_input(redraw_valve),
		on_timer = function(pos)
			redraw_valve(pos)
			if is_open(pos) then
				local owner = core.get_meta(pos):get_string("owner")
				fluids.push(pos, nil, pos, nil, owner ~= "" and owner or nil)
			end
			return true
		end,
		_mcl_hardness = 10,
		_mcl_blast_resistance = 1200,
		on_construct = set_up,
		on_destruct = function(pos)
			forget(pos)
			local buttons = buttons_at(pos)
			if buttons then buttons:remove() end
		end,
		after_place_node = function(pos, player, stack)
			if player and player:is_player() then
				-- The valve may only do what this player may.
				core.get_meta(pos):set_string("owner", player:get_player_name())
			end
			ender_links.set_tank_channel(pos, channels.read(stack:get_meta()))
		end,
		preserve_metadata = function(_, _, meta, drops)
			local key = channels.read({ get_string = function(_, field) return meta[field] or "" end })
			for _, stack in ipairs(drops) do
				if stack:get_name() == NAME then channels.write(stack, key, ITEM_IMAGE, ITEM_BUTTON) end
			end
		end,
		-- Anything turns the valve, unless the player sneaks. Dyes paint the buttons.
		-- Everything else is placed against the tank.
		_mcl_on_rightclick_optional = function(pos, _, player, stack, pointed)
			if not pointed.above then return nil end
			if pointed.above.y == pointed.under.y and not player:get_player_control().sneak then
				local point = vector.subtract(core.pointed_thing_to_face_pos(player, pointed), pos)
				if channels.on_valve(core.get_node(pos).param2, point) then
					turn_valve(pos, player)
					return stack
				end
			end
			local color = lib.colors.from_dye(stack:get_name())
			if not color or pointed.above.y <= pointed.under.y then return nil end
			paint(pos, player, stack, pointed, color)
			return stack
		end,
	},
})

core.register_lbm({
	label = "Buttons and level of Linked Tanks",
	name = "ender_links:tanks",
	nodenames = { "group:classic_linked_tank" },
	run_at_every_load = true,
	action = set_up,
})

local o, g = names.obsidian, names.glass
core.register_craft({
	output = NAME,
	recipe = { { o, names.ender_pearl, o }, { g, names.cauldron, g }, { o, g, o } },
})
