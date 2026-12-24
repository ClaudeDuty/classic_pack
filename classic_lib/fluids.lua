-- Fluids and the blocks that hold them. Amounts are whole millibuckets (mB).
--
-- A fluid container is a table of three functions:
--   get(pos, side)                  -> fluid or nil, amount, capacity
--   fill(pos, side, fluid, amount)  -> accepted amount
--   drain(pos, side, fluid, amount) -> drained amount
--   identity(pos)                   optional; blocks with the same contents, like
--                                   tanks on top of each other, return the same
local fluids = { BUCKET = 1000, registered = {} }
classic_lib.fluids = fluids

local containers = {}
local by_bucket, by_source = {}, {}

--[[ def: description, texture, source, bucket
     also_from: optional list of other source nodes that give this fluid ]]
function fluids.register(name, def)
	assert(not fluids.registered[name], "fluid registered twice: " .. name)
	fluids.registered[name] = def
	if def.bucket then by_bucket[def.bucket] = name end
	if def.source then by_source[def.source] = name end
	for _, node in ipairs(def.also_from or {}) do by_source[node] = name end
end

function fluids.from_bucket(item_name) return by_bucket[item_name] end
function fluids.from_source(node_name) return by_source[node_name] end

function fluids.register_container(node_name, def)
	assert(def.get and def.fill and def.drain, "fluid container needs get, fill and drain")
	containers[node_name] = def
end

-- By node, for networks, which ask before anything is loaded.
function fluids.container_of(node) return containers[node.name] end

function fluids.get_container(pos)
	local node = core.get_node_or_nil(pos)
	return node and containers[node.name]
end

-- A text that two positions share only if they hold the same fluid.
function fluids.identity(pos)
	local def = fluids.get_container(pos)
	return def and def.identity and def.identity(pos) or core.pos_to_string(pos)
end

local function open(pos, actor)
	if actor and core.is_protected(pos, actor) then return nil end
	return fluids.get_container(pos)
end

-- How much of `fluid` still fits.
local function room(def, pos, side, fluid)
	local held, amount, capacity = def.get(pos, side)
	if held and held ~= fluid then return 0 end
	return math.max(0, capacity - amount)
end

function fluids.room(pos, side, fluid)
	local def = fluids.get_container(pos)
	return def and room(def, pos, side, fluid) or 0
end

-- Moves up to `max` mB and returns how much was moved.
function fluids.transfer(src_pos, src_side, dst_pos, dst_side, max, actor)
	if vector.equals(src_pos, dst_pos) then return 0 end
	local src, dst = open(src_pos, actor), open(dst_pos, actor)
	if not src or not dst then return 0 end
	local fluid, amount = src.get(src_pos, src_side)
	if not fluid then return 0 end
	local wanted = math.min(max, amount, room(dst, dst_pos, dst_side, fluid))
	if wanted <= 0 then return 0 end

	local drained = src.drain(src_pos, src_side, fluid, wanted)
	if drained <= 0 then return 0 end
	local accepted = dst.fill(dst_pos, dst_side, fluid, drained)
	if accepted < drained then
		src.fill(src_pos, src_side, fluid, drained - accepted)
	end
	return accepted
end

-- For a click: fills or empties a block with the bucket in hand, always a
-- whole bucket. Returns whether the item was a bucket, and the new stack.
function fluids.use_bucket(pos, side, stack, player)
	local empty_bucket = classic_lib.compat.names.bucket_empty
	local fluid = by_bucket[stack:get_name()]
	if not fluid and stack:get_name() ~= empty_bucket then return false, stack end

	local name = player:get_player_name()
	if core.is_protected(pos, name) then
		core.record_protection_violation(pos, name)
		return true, stack
	end
	local def = fluids.get_container(pos)
	if not def then return false, stack end

	local result
	if fluid then
		if room(def, pos, side, fluid) < fluids.BUCKET then return true, stack end
		def.fill(pos, side, fluid, fluids.BUCKET)
		result = empty_bucket
	else
		local held, amount = def.get(pos, side)
		local bucket = held and fluids.registered[held].bucket
		if not bucket or amount < fluids.BUCKET then return true, stack end
		local drained = def.drain(pos, side, held, fluids.BUCKET)
		if drained < fluids.BUCKET then
			-- Some blocks do not give back what they took.
			if drained > 0 then def.fill(pos, side, held, drained) end
			return true, stack
		end
		result = bucket
	end

	if core.is_creative_enabled(name) then return true, stack end
	stack:take_item()
	if stack:is_empty() then return true, ItemStack(result) end
	classic_lib.items.give(player, ItemStack(result))
	return true, stack
end
