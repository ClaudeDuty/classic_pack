-- The contents of the channels. They belong to no block: each channel is a
-- detached inventory, kept in mod storage.
local S = core.get_translator("ender_links")
local lib = classic_lib
local logic = dofile(core.get_modpath("ender_links") .. "/logic/channel.lua")
local storage = core.get_mod_storage()
ender_links.storage = storage

local channels = { SLOTS = 27, DEFAULT = "white:white:white" }
ender_links.channels = channels

local FORM = "ender_links:channel"
local REACH = 10 -- how far a player may be from a chest and still use it
local open = {} -- inventory by channel
local viewers = {} -- player name -> { key =, pos = position of the chest or nil }

------------------------------------------------------------------- contents

channels.changed = lib.saver(function(key)
	local list, used = {}, false
	for i, stack in ipairs(open[key]:get_list("main")) do
		list[i] = stack:to_string()
		used = used or not stack:is_empty()
	end
	storage:set_string("chest:" .. key, used and core.serialize(list) or "")
end)

-- Only through a chest or a pouch that the server opened for this player.
local function may_use(player, key)
	local viewed = viewers[player:get_player_name()]
	if not viewed or viewed.key ~= key then return false end
	return not viewed.pos or vector.distance(player:get_pos(), viewed.pos) <= REACH
		and lib.window.may_change(viewed.pos, player)
end

function channels.inventory(key)
	if open[key] then return open[key] end
	local function touched() channels.changed(key) end
	local inv = core.create_detached_inventory("ender_links:" .. key, {
		allow_put = function(_, _, _, stack, player) return may_use(player, key) and stack:get_count() or 0 end,
		allow_take = function(_, _, _, stack, player) return may_use(player, key) and stack:get_count() or 0 end,
		allow_move = function(_, _, _, _, _, count, player) return may_use(player, key) and count or 0 end,
		on_put = touched, on_take = touched, on_move = touched,
	})
	inv:set_size("main", channels.SLOTS)
	for i, stack in ipairs(core.deserialize(storage:get_string("chest:" .. key), true) or {}) do
		inv:set_stack("main", i, stack)
	end
	open[key] = inv
	return inv
end

--------------------------------------------------------------------- colours

-- The channel written in the metadata of a block or an item.
function channels.read(meta)
	local key = meta:get_string("channel")
	return logic.split(key, lib.colors.by_id) and key or channels.DEFAULT
end

function channels.paint(key, stripe, color)
	return logic.paint(key, stripe, color, lib.colors.by_id)
end
channels.stripe_at, channels.on_valve = logic.stripe_at, logic.on_valve

local function colors_of(key)
	local list = {}
	for i, id in ipairs(logic.split(key, lib.colors.by_id)) do list[i] = lib.colors.by_id[id] end
	return list
end

-- `image` with <prefix>1.png to 3.png over it, in the colours of the channel.
function channels.texture(key, image, prefix)
	for i, color in ipairs(colors_of(key)) do
		image = image .. ("^(%s%d.png^[multiply:%s)"):format(prefix, i, color.hex)
	end
	return image
end

function channels.label(key)
	local list = colors_of(key)
	return S("@1, @2, @3", list[1].name, list[2].name, list[3].name)
end

-- Writes the channel on an item, with its tooltip and its picture, which is made
-- like in channels.texture.
function channels.write(stack, key, image, prefix)
	local meta = stack:get_meta()
	if key == channels.DEFAULT then
		meta:set_string("channel", "")
		meta:set_string("description", "")
		meta:set_string("inventory_image", "")
	else
		meta:set_string("channel", key)
		meta:set_string("description", ItemStack(stack:get_name()):get_description() .. "\n"
			.. core.colorize("#a8a8a8", channels.label(key)))
		meta:set_string("inventory_image", image and channels.texture(key, image, prefix) or "")
	end
	return stack
end

--------------------------------------------------------------------- windows

-- pos: the chest it is opened with, or nil for a pouch
function channels.show(player, key, pos)
	channels.inventory(key)
	local name = player:get_player_name()
	viewers[name] = { key = key, pos = pos and vector.copy(pos) }
	lib.window.show(player, FORM,
		lib.window.chest(channels.label(key), "detached:ender_links:" .. key, 9, channels.SLOTS / 9))
end

-- When a chest goes away or changes its channel.
function channels.close_at(pos)
	for name, viewed in pairs(viewers) do
		if viewed.pos and vector.equals(viewed.pos, pos) then
			viewers[name] = nil
			core.close_formspec(name, FORM)
		end
	end
end

core.register_on_player_receive_fields(function(player, form, fields)
	if form == FORM and fields.quit then viewers[player:get_player_name()] = nil end
end)
core.register_on_leaveplayer(function(player) viewers[player:get_player_name()] = nil end)
