-- Drives, terminals and cables that touch each other are one system. There is no
-- controller: whoever needs the system finds its drives from where it is.
local S = core.get_translator("classic_storage")
local lib, disks = classic_lib, classic_storage.disks
local logic, names = disks.logic, lib.compat.names
local MOD, PART = "classic_storage:", "classic_storage_part"
local DRIVE = MOD .. "disk_drive"

local system = { DRIVE = DRIVE, SLOTS = 8 }
classic_storage.system = system

local net = lib.networks.new({
	name = "storage",
	is_conductor = function(node) return core.get_item_group(node.name, PART) > 0 end,
	is_endpoint = function() return false end,
	watches = function(name) return core.get_item_group(name, PART) > 0 end,
})

--------------------------------------------------------------------- drives

local holders = {} -- number of a disk -> { pos =, slot = } where it works

local function is_drive_at(pos)
	return core.compare_block_status(pos, "loaded") and core.get_node(pos).name == DRIVE
end

local function number_in(pos, slot)
	local stack = core.get_meta(pos):get_inventory():get_stack("disks", slot)
	return disks.is_disk(stack) and stack:get_meta():get_int("disk") or 0
end

-- Two items may have the same number, as in creative mode. The first one in a
-- loaded drive works, the other does not.
local function works_here(id, pos, slot)
	local holder = holders[id]
	if holder and not (vector.equals(holder.pos, pos) and holder.slot == slot)
			and is_drive_at(holder.pos) and number_in(holder.pos, holder.slot) == id then
		return false
	end
	if not holder then
		holders[id] = { pos = vector.copy(pos), slot = slot }
	else
		holder.pos, holder.slot = vector.copy(pos), slot
	end
	return true
end

-- Visits the disks of the drive at `pos`: visit(slot, disk, works).
function system.each_disk(pos, visit)
	local inv = core.get_meta(pos):get_inventory()
	for slot = 1, system.SLOTS do
		local stack = inv:get_stack("disks", slot)
		if disks.is_disk(stack) then
			local disk, changed = disks.of(stack)
			if changed then inv:set_stack("disks", slot, stack) end
			visit(slot, disk, works_here(disk.id, pos, slot))
		end
	end
end

function system.holder(id) return holders[id] end

--------------------------------------------------------------------- system

-- Positions of all drives of the network, always in the same order.
local function drives_of(found)
	if not found.drives then
		local keys = {}
		for key in pairs(found.visited) do keys[#keys + 1] = key end
		table.sort(keys)
		found.drives = {}
		for _, key in ipairs(keys) do
			local pos = core.get_position_from_hash(key)
			if core.get_node(pos).name == DRIVE then found.drives[#found.drives + 1] = pos end
		end
	end
	return found.drives
end

-- The working disks that a block of the system reaches, and how many drives are
-- out of reach because their area is not loaded. Reading every drive is slow, and
-- ports ask all the time, so the answer is kept until something moves.
function system.disks(pos)
	local _, found = net:routes(pos)
	local loaded = {}
	for i, drive in ipairs(drives_of(found)) do loaded[i] = is_drive_at(drive) and "1" or "0" end
	loaded = table.concat(loaded)
	local known = found.known
	if known and known.layout == disks.layout and known.loaded == loaded then
		return known.list, known.off, found.incomplete
	end
	local list, off = {}, 0
	for i, drive in ipairs(found.drives) do
		if loaded:sub(i, i) == "1" then
			system.each_disk(drive, function(_, disk, works)
				if works then list[#list + 1] = disk end
			end)
		else
			off = off + 1
		end
	end
	found.known = { layout = disks.layout, loaded = loaded, list = list, off = off }
	return list, off, found.incomplete
end

-- A text that is the same for all blocks of one system, and only for them.
function system.identity(pos)
	local _, found = net:routes(pos)
	if not found.id then
		local least
		for key in pairs(found.visited) do least = math.min(least or key, key) end
		found.id = MOD .. (least or core.pos_to_string(pos))
	end
	return found.id
end

-- Only things that stack and are all alike.
function system.accepts(stack)
	return not stack:is_empty() and stack:get_stack_max() > 1 and stack:get_wear() == 0
		and next(stack:get_meta():to_table().fields) == nil
end

function system.room(pos, stack)
	if not system.accepts(stack) then return 0 end
	return math.min(stack:get_count(), logic.free((system.disks(pos))))
end

-- Returns what did not fit.
function system.insert(pos, stack)
	stack = ItemStack(stack)
	if system.accepts(stack) then
		stack:take_item(logic.insert(system.disks(pos), stack:get_name(), stack:get_count(), disks.changed))
	end
	return stack
end

function system.count(pos, name) return logic.count(system.disks(pos), name) end

-- Returns how many items left the system.
function system.take(pos, name, count)
	return logic.take(system.disks(pos), name, count, disks.changed)
end

--------------------------------------------------------------------- blocks

-- Node fields that every block of a system needs.
function system.fields(groups)
	groups[PART] = 1
	return {
		is_ground_content = false,
		groups = groups,
		on_construct = disks.touch,
		on_destruct = disks.touch,
	}
end

local HALF = 1 / 8
local cable = system.fields({ handy = 1, pickaxey = 1, deco_block = 1 })
for field, value in pairs({
	description = S("Storage Cable"),
	_tt_help = S("Joins Disk Drives and Storage Terminals"),
	_doc_items_longdesc = S("Joins drives and terminals that do not touch each other. It uses no energy."),
	drawtype = "nodebox",
	node_box = {
		type = "connected",
		fixed = { -HALF, -HALF, -HALF, HALF, HALF, HALF },
		connect_top = { -HALF, HALF, -HALF, HALF, 0.5, HALF },
		connect_bottom = { -HALF, -0.5, -HALF, HALF, -HALF, HALF },
		connect_front = { -HALF, -HALF, -0.5, HALF, HALF, -HALF },
		connect_back = { -HALF, -HALF, HALF, HALF, HALF, 0.5 },
		connect_left = { -0.5, -HALF, -HALF, -HALF, HALF, HALF },
		connect_right = { HALF, -HALF, -HALF, 0.5, HALF, HALF },
	},
	connects_to = { "group:" .. PART },
	tiles = { "classic_storage_cable.png" },
	inventory_image = "classic_storage_cable_item.png",
	wield_image = "classic_storage_cable_item.png",
	paramtype = "light",
	sunlight_propagates = true,
	sounds = lib.compat.sounds.glass(),
	_mcl_hardness = 0.3,
	_mcl_blast_resistance = 0.5,
}) do
	cable[field] = value
end
core.register_node(MOD .. "storage_cable", cable)

local glass, red = names.glass, names.redstone
core.register_craft({
	output = MOD .. "storage_cable 8",
	recipe = { { glass, glass, glass }, { red, names.quartz, red }, { glass, glass, glass } },
})
