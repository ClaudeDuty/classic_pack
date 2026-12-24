-- What disks hold and which one takes an item. Pure Lua, no engine.
--
-- A disk is { capacity =, used =, items = { name = count } }. It has no limit of
-- kinds, only of items. `changed(disk)` is optional and is called for every disk
-- whose contents changed.
local disks = {}

function disks.new(capacity, items)
	local disk = { capacity = capacity, used = 0, items = items or {} }
	for _, count in pairs(disk.items) do disk.used = disk.used + count end
	return disk
end

function disks.state(disk)
	return disk.used == 0 and "empty" or disk.used < disk.capacity and "used" or "full"
end

-- First the disks that already have this kind, then the first with room.
-- Returns how many went in.
function disks.insert(list, name, count, changed)
	local left = count
	local function fill(disk)
		local part = math.min(left, disk.capacity - disk.used)
		if part <= 0 then return end
		disk.items[name] = (disk.items[name] or 0) + part
		disk.used = disk.used + part
		left = left - part
		if changed then changed(disk) end
	end
	for _, disk in ipairs(list) do
		if disk.items[name] then fill(disk) end
	end
	for _, disk in ipairs(list) do fill(disk) end
	return count - left
end

-- Returns how many came out.
function disks.take(list, name, count, changed)
	local left = count
	for _, disk in ipairs(list) do
		local part = math.min(left, disk.items[name] or 0)
		if part > 0 then
			disk.items[name] = disk.items[name] > part and disk.items[name] - part or nil
			disk.used = disk.used - part
			left = left - part
			if changed then changed(disk) end
		end
	end
	return count - left
end

function disks.count(list, name)
	local sum = 0
	for _, disk in ipairs(list) do sum = sum + (disk.items[name] or 0) end
	return sum
end

function disks.free(list)
	local sum = 0
	for _, disk in ipairs(list) do sum = sum + disk.capacity - disk.used end
	return sum
end

-- Everything together: { name = count }
function disks.sum(list)
	local all = {}
	for _, disk in ipairs(list) do
		for name, count in pairs(disk.items) do all[name] = (all[name] or 0) + count end
	end
	return all
end

return disks
