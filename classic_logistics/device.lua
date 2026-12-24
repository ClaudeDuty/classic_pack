-- What extractors and sorters have in common: a mouth that takes items out of a
-- container once a second, filters, redstone and a window.
local lib = classic_lib
local compat, window = lib.compat, lib.window
local faces = classic_logistics.faces

local device = {
	BUDGET = 16, -- items per second
	sounds = core.settings:get_bool("classic_logistics_sounds", true),
}
classic_logistics.device = device

-- Counts deliveries, so that destinations at the same distance take turns. Only
-- in memory: writing it down would save the map every second.
local turns = {}
function device.turn(pos) return turns[core.hash_node_position(pos)] or 0 end
function device.next_turn(pos)
	local key = core.hash_node_position(pos)
	turns[key] = (turns[key] or 0) + 1
end

-- A device is heard when it starts to move something after a rest, not every second.
local REST = 3 -- seconds
local idle = {} -- position hash -> seconds without work; nil after a restart, which is no start
local function listen(pos, moved, sound, id)
	local key = core.hash_node_position(pos)
	local rested = (idle[key] or 0) >= REST
	idle[key] = moved and 0 or (idle[key] or 0) + 1
	if moved and rested and device.sounds then
		lib.options.play(sound.file, { pos = pos, gain = sound.gain, pitch = sound.pitch, max_hear_distance = 16 },
			"classic_logistics", { "device_volume", "volume_" .. id })
	end
end
local PISTON = { file = compat.sound_files.piston, gain = 0.5, pitch = 1.4 }

-- Lets a player hear one device, to choose its volume.
local sounds = {} -- name without "classic_logistics:" -> sound
function device.try(player, id)
	local sound = sounds[id]
	local gain = sound.gain * lib.options.loudness(player, "classic_logistics", { "device_volume", "volume_" .. id })
	if gain > 0 then
		core.sound_play(sound.file, { to_player = player:get_player_name(), gain = gain, pitch = sound.pitch }, true)
	end
end

function device.mouth(node) return faces.dir(node.param2, "back") end

-- The player who placed it; the block may only do what they may.
function device.owner(pos)
	local owner = core.get_meta(pos):get_string("owner")
	return owner ~= "" and owner or nil
end

-------------------------------------------------------------------- filters

function device.filter(inv, list)
	local wanted = {}
	for _, stack in ipairs(inv:get_list(list)) do
		if not stack:is_empty() then wanted[stack:get_name()] = true end
	end
	return wanted
end

------------------------------------------------------------------ the block

--[[ def: description, tooltip, longdesc, usagehelp, tiles, groups (extra), fields
  (extra node fields), lists (filter list = size)
  work(pos, node, mouth)     once a second, while there is no redstone signal;
                             returns whether it moved something
  sound                      optional; { file, gain, pitch } for when it starts
  port                       group its tubes connect to; for items if left out
  form(pos)                  optional; formspec of the window
  on_fields(pos, fields)     true if something changed ]]
function device.register(name, def)
	local id = name:match(":(.+)$")
	sounds[id] = def.sound or PISTON
	local form = def.form and window.register(name, {
		build = def.form,
		on_fields = function(pos, fields, player)
			return window.may_change(pos, player) and def.on_fields(pos, fields)
		end,
	})
	local groups = {
		pickaxey = 1, deco_block = 1, classic_wrench = 1, unmovable_by_piston = 1,
		[def.port or "classic_item_port"] = 1,
	}
	for group, value in pairs(def.groups or {}) do groups[group] = value end

	local node_def = {
		description = def.description,
		_tt_help = def.tooltip,
		_doc_items_longdesc = def.longdesc,
		_doc_items_usagehelp = def.usagehelp,
		tiles = def.tiles,
		paramtype2 = "facedir",
		is_ground_content = false,
		groups = groups,
		sounds = compat.sounds.metal(),
		_mcl_hardness = 3,
		_mcl_blast_resistance = 3,
		on_rotate = false,

		-- The mouth looks at the block it is placed against.
		on_place = function(stack, player, pointed)
			local handled = compat.call_on_rightclick(stack, player, pointed)
			if handled then return handled end
			if pointed.type ~= "node" then return stack end
			local facedir = faces.facing(vector.subtract(pointed.under, pointed.above)) or 0
			return (core.item_place_node(stack, player, pointed, facedir))
		end,
		after_place_node = function(pos, player)
			if player and player:is_player() then core.get_meta(pos):set_string("owner", player:get_player_name()) end
		end,
		on_construct = function(pos)
			local inv = core.get_meta(pos):get_inventory()
			for list, size in pairs(def.lists) do inv:set_size(list, size) end
			core.get_node_timer(pos):start(1)
			idle[core.hash_node_position(pos)] = REST
		end,
		on_destruct = function(pos)
			local key = core.hash_node_position(pos)
			turns[key], idle[key] = nil, nil
			if form then form.close_at(pos) end
		end,
		on_timer = function(pos)
			local moved = false
			if not compat.is_powered(pos) then
				local node = core.get_node(pos)
				moved = def.work(pos, node, device.mouth(node))
			end
			listen(pos, moved, sounds[id], id)
			return true
		end,
		_mcl_redstone = compat.redstone_input(function() end),

		on_rightclick = form and function(pos, _, player, stack)
			if player and player:is_player() then form.show(pos, player) end
			return stack
		end,
		_classic_on_wrench_turn = function(pos, node, _, side)
			local facedir = faces.facing(side)
			if facedir == node.param2 then return false end
			core.swap_node(pos, { name = node.name, param1 = node.param1, param2 = facedir })
			lib.networks.notify(pos)
			return true
		end,
		_classic_on_wrench_take = function(pos)
			-- The copies in the filters are not real items.
			for list in pairs(def.lists) do core.get_meta(pos):get_inventory():set_list(list, {}) end
			return ItemStack(name)
		end,
	}
	for field, value in pairs(window.ghost_slots()) do node_def[field] = value end
	for field, value in pairs(def.fields or {}) do node_def[field] = value end
	core.register_node(name, node_def)
end
