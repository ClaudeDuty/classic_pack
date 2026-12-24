-- Which mapblocks loaders keep active, and who pays for them. Pure Lua, no engine.
-- A mapblock is a cube of 16 x 16 x 16 blocks, the unit in which the engine works.
local loaders = { SIZE = 16 }

-- How many mapblocks an area reaches to the sides, and up and down.
loaders.SPOT = { side = 0, height = 0 }
loaders.AREAS = { { side = 1, height = 0 }, { side = 1, height = 1 }, { side = 2, height = 1 } }

function loaders.block_of(pos)
	local size = loaders.SIZE
	return { x = math.floor(pos.x / size), y = math.floor(pos.y / size), z = math.floor(pos.z / size) }
end

-- All mapblocks of an area around this one.
function loaders.blocks(center, area)
	local list = {}
	for x = center.x - area.side, center.x + area.side do
		for y = center.y - area.height, center.y + area.height do
			for z = center.z - area.side, center.z + area.side do list[#list + 1] = { x = x, y = y, z = z } end
		end
	end
	return list
end

-- Width and height of an area in blocks.
function loaders.extent(area)
	return (2 * area.side + 1) * loaders.SIZE, (2 * area.height + 1) * loaders.SIZE
end

-- The first and the last position inside the area of a loader at `pos`.
function loaders.corners(pos, area)
	local center, size = loaders.block_of(pos), loaders.SIZE
	return {
		x = (center.x - area.side) * size, y = (center.y - area.height) * size, z = (center.z - area.side) * size,
	}, {
		x = (center.x + area.side + 1) * size - 1, y = (center.y + area.height + 1) * size - 1,
		z = (center.z + area.side + 1) * size - 1,
	}
end

----------------------------------------------------------------------- book

local book_class = {}
book_class.__index = book_class

-- limits: { player =, total = } mapblocks, read every time. load(block) and
-- free(block) are called when the first loader needs a mapblock and when the last
-- one does no longer.
function loaders.new(limits, load, free)
	return setmetatable({
		limits = limits, load = load, free = free,
		held = {}, -- id -> { owner =, blocks = { key = block } }
		needed = {}, count = 0, -- key -> number of loaders
		owners = {}, -- owner -> { count =, needed = { key = number of this owner's loaders } }
	}, book_class)
end

function book_class:used(owner) return self.owners[owner] and self.owners[owner].count or 0 end
function book_class:total() return self.count end
function book_class:holds(id) return self.held[id] ~= nil end

local function add(set, key, by)
	local before = set.needed[key] or 0
	local after = before + by
	set.needed[key] = after > 0 and after or nil
	if before == 0 then set.count = set.count + 1 elseif after == 0 then set.count = set.count - 1 end
	return before, after
end

-- Gives this loader exactly these mapblocks instead of the ones it had. All or
-- nothing: returns nil and "player" or "total", the limit in the way.
function book_class:set(id, owner, blocks)
	local old, new = self.held[id], {}
	for _, block in ipairs(blocks) do new[block.x .. "," .. block.y .. "," .. block.z] = block end
	local mine = self.owners[owner] or { count = 0, needed = {} }

	-- What would change for the owner and for the server.
	local own, all = mine.count, self.count
	for key in pairs(new) do
		if not mine.needed[key] then own = own + 1 end
		if not self.needed[key] then all = all + 1 end
	end
	for key in pairs(old and old.blocks or {}) do
		if not new[key] then
			if mine.needed[key] == 1 then own = own - 1 end
			if self.needed[key] == 1 then all = all - 1 end
		end
	end
	if own > self.limits.player and own > mine.count then return nil, "player" end
	if all > self.limits.total and all > self.count then return nil, "total" end

	for key, block in pairs(new) do
		if not (old and old.blocks[key]) then
			add(mine, key, 1)
			if add(self, key, 1) == 0 then self.load(block) end
		end
	end
	for key, block in pairs(old and old.blocks or {}) do
		if not new[key] then
			add(mine, key, -1)
			if select(2, add(self, key, -1)) == 0 then self.free(block) end
		end
	end
	self.held[id] = next(new) and { owner = owner, blocks = new } or nil
	self.owners[owner] = mine.count > 0 and mine or nil
	return true
end

return loaders
