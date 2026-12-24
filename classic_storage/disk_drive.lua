-- The Disk Drive: eight disks, each with a light in front.
local S = core.get_translator("classic_storage")
local lib, disks, system = classic_lib, classic_storage.disks, classic_storage.system
local window, names = lib.window, lib.compat.names
local NAME, LIGHTS = system.DRIVE, "classic_storage:drive_lights"

--------------------------------------------------------------------- lights

-- The disks as seen from the front, laid over it: two columns of four.
local function lights_of(pos)
	local parts = {}
	system.each_disk(pos, function(slot, disk, works)
		local state = works and disks.logic.state(disk) or "off"
		parts[#parts + 1] = ("%d,%d=classic_storage_slot_%s.png"):format(
			2 + (slot - 1) % 2 * 7, 2 + math.floor((slot - 1) / 2) * 3, state)
	end)
	return #parts > 0 and "[combine:16x16:" .. table.concat(parts, ":") or "blank.png"
end

local function lights_at(pos)
	local found
	for object in core.objects_inside_radius(pos, 0.6) do
		local entity = object:get_luaentity()
		if entity and entity.name == LIGHTS and entity.drive and vector.equals(entity.drive, pos) then
			if found then object:remove() else found = object end
		end
	end
	return found
end

core.register_entity(LIGHTS, {
	initial_properties = {
		visual = "upright_sprite", textures = { "blank.png", "blank.png" }, glow = 6,
		physical = false, pointable = false, static_save = false,
	},
})

-- Brings the lights and the tooltips of the disks up to date.
local function update(pos)
	local dir = core.facedir_to_dir(core.get_node(pos).param2)
	local place = vector.subtract(pos, vector.multiply(dir, 0.505))
	local object = lights_at(pos) or core.add_entity(place, LIGHTS)
	if not object then return end
	local entity, look = object:get_luaentity(), lights_of(pos)
	entity.drive = vector.copy(pos)
	object:set_pos(place)
	object:set_yaw(core.dir_to_yaw(vector.multiply(dir, -1))) -- its picture looks forward
	if entity.look ~= look then
		entity.look = look
		object:set_properties({ textures = { look, "blank.png" } })
	end
end

disks.register_on_change(function(id)
	local holder = system.holder(id)
	if holder and core.compare_block_status(holder.pos, "loaded") and core.get_node(holder.pos).name == NAME then
		update(holder.pos)
	end
end)

core.register_lbm({
	label = "Lights of Disk Drives",
	name = "classic_storage:drive_lights",
	nodenames = { NAME },
	run_at_every_load = true,
	action = function(pos)
		disks.touch()
		update(pos)
	end,
})

------------------------------------------------------------------- the block

local form = window.register(NAME, {
	build = function(pos)
		return table.concat({
			window.with_inventory(11.75, 4.1),
			window.label(0.375, 0.375, S("Disk Drive")),
			window.slots(window.nodemeta(pos), "disks", 3.5, 0.75, 4, 2),
			window.label(0.375, 3.6, S("Lights: blue is empty, green is in use, red is full.")),
			("listring[%s;disks]listring[current_player;main]"):format(window.nodemeta(pos)),
		})
	end,
})

local function changed(pos)
	disks.touch()
	update(pos)
end

local def = system.fields({ pickaxey = 1, deco_block = 1, classic_wrench = 1, unmovable_by_piston = 1 })
local side = "classic_storage_casing.png"
for field, value in pairs(window.protected_slots()) do def[field] = value end
for field, value in pairs({
	description = S("Disk Drive"),
	_tt_help = S("@1 slots for disks", system.SLOTS),
	_doc_items_longdesc = S("Holds the disks of a storage system. Everything that touches it, or is joined to it with "
		.. "Storage Cable, is one system. It needs no energy."),
	_doc_items_usagehelp = S("Put disks in, and look at them through a Storage Terminal. A disk taken out keeps "
		.. "everything that is on it."),
	tiles = { side, side, side, side, side, "classic_storage_drive_front.png" },
	paramtype2 = "facedir",
	sounds = lib.compat.sounds.metal(),
	_mcl_hardness = 3.5,
	_mcl_blast_resistance = 6,
	on_rotate = false,

	on_construct = function(pos)
		core.get_meta(pos):get_inventory():set_size("disks", system.SLOTS)
		changed(pos)
	end,
	-- Whatever takes the block away, an explosion too, leaves the disks.
	on_destruct = function(pos)
		local inv = core.get_meta(pos):get_inventory()
		for _, stack in ipairs(inv:get_list("disks") or {}) do
			if not stack:is_empty() then core.add_item(pos, stack) end
		end
		inv:set_list("disks", {})
		local lights = lights_at(pos)
		if lights then lights:remove() end
		form.close_at(pos)
		disks.touch()
	end,
	on_rightclick = function(pos, _, player, stack)
		if player and player:is_player() then form.show(pos, player) end
		return stack
	end,
	allow_metadata_inventory_put = function(pos, _, _, stack, player)
		return disks.is_disk(stack) and window.may_change(pos, player) and 1 or 0
	end,
	allow_metadata_inventory_take = function(pos, _, _, stack, player)
		if not window.may_change(pos, player) then return 0 end
		system.each_disk(pos, function() end) -- the tooltip must be right when it leaves
		return stack:get_count()
	end,
	on_metadata_inventory_put = changed,
	on_metadata_inventory_take = changed,
	on_metadata_inventory_move = changed,

	_classic_on_wrench_turn = function(pos, node, _, face)
		if face.y ~= 0 then return false end
		local param2 = core.dir_to_facedir(vector.multiply(face, -1))
		if param2 == node.param2 then return false end
		core.swap_node(pos, { name = NAME, param1 = node.param1, param2 = param2 })
		update(pos)
		return true
	end,
}) do
	def[field] = value
end
core.register_node(NAME, def)

local iron, quartz, pearl = names.iron_ingot, names.quartz, names.ender_pearl
core.register_craft({
	output = NAME,
	recipe = { { iron, quartz, iron }, { pearl, names.redstone_block, pearl }, { iron, quartz, iron } },
})
