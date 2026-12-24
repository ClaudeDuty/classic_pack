-- Keeps search results until something changes in their network. Pure Lua.
local route_cache = {}

local cache_class = {}
cache_class.__index = cache_class

local NEIGHBOURS = {
	{ 0, 0, 0 },
	{ 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 },
}

--[[ opts:
  hash(pos)             position -> key
  search(source, ...)   runs the real search; see graph.search
  retry_after           seconds before repeating a search that met unloaded map
]]
function route_cache.new(opts)
	return setmetatable({
		hash = opts.hash,
		search = opts.search,
		retry_after = opts.retry_after or 5,
		entries = {}, -- "source|variant" -> entry
		index = {},   -- node key -> { [entry] = true }
		count = 0,
	}, cache_class)
end

function cache_class:size()
	return self.count
end

function cache_class:forget(entry)
	if self.entries[entry.key] ~= entry then return end
	self.entries[entry.key] = nil
	self.count = self.count - 1
	for node_key in pairs(entry.found.visited) do
		local set = self.index[node_key]
		if set then
			set[entry] = nil
			if not next(set) then self.index[node_key] = nil end
		end
	end
end

-- `variant` tells apart searches that leave the same source differently. Extra
-- arguments go to the search function.
function cache_class:get(source, variant, now, ...)
	local key = string.format("%.0f|%s", self.hash(source), variant)
	local entry = self.entries[key]
	if entry then
		if not entry.found.incomplete or now - entry.time < self.retry_after then
			return entry.found
		end
		self:forget(entry)
	end

	entry = { key = key, time = now, found = self.search(source, ...) }
	self.entries[key] = entry
	self.count = self.count + 1
	for node_key in pairs(entry.found.visited) do
		local set = self.index[node_key]
		if not set then
			set = {}
			self.index[node_key] = set
		end
		set[entry] = true
	end
	return entry.found
end

-- Remembered searches that went through the node at `pos`.
function cache_class:through(pos)
	local list = {}
	for entry in pairs(self.index[self.hash(pos)] or {}) do list[#list + 1] = entry.found end
	return list
end

-- Call when the node at `pos` appears, disappears or turns around. Neighbours
-- count too: a new cable has never been visited, but the one it touches has.
function cache_class:invalidate(pos)
	for _, n in ipairs(NEIGHBOURS) do
		local set = self.index[self.hash({ x = pos.x + n[1], y = pos.y + n[2], z = pos.z + n[3] })]
		if set then
			local entries = {}
			for entry in pairs(set) do entries[#entries + 1] = entry end
			for _, entry in ipairs(entries) do self:forget(entry) end
		end
	end
end

return route_cache
