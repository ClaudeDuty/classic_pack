-- One way to put items into, and take them out of, any block.
--
-- A container is a table of three functions. `side` is the face of the block
-- being used, as a unit vector pointing out of it.
--   insert(pos, side, stack)        -> leftover ItemStack
--   extract(pos, side, filter, max) -> taken ItemStack
--   room(pos, side, stack)          -> how many items of `stack` would fit
--   identity(pos)                  optional; blocks with the same contents, like
--                                  the halves of a double chest, return the same
--   accepts_side(node, side)       optional; does it take items at this face at all?
--   fickle                         optional; true if its room depends on other blocks,
--                                  so that a no must not be remembered
-- `filter(stack)` returns false to skip a stack, true to accept it, or a number
-- to accept at most that many items.
local sides = classic_lib.sides

local items = {}
classic_lib.items = items

local containers = {}
local fallbacks = {}

function items.register_container(node_name, def)
	assert(def.insert and def.extract and def.room, "container needs insert, extract and room")
	containers[node_name] = def
end

-- For whole families of nodes: fn(node) returns a container or nil.
function items.register_fallback(fn)
	fallbacks[#fallbacks + 1] = fn
end

-- By node, for networks, which ask before anything is loaded.
function items.container_of(node)
	if containers[node.name] then return containers[node.name] end
	for _, fn in ipairs(fallbacks) do
		local def = fn(node)
		if def then return def end
	end
	return nil
end

function items.get_container(pos)
	local node = core.get_node_or_nil(pos)
	return node and items.container_of(node)
end

-- A text that two positions share only if they hold the same items.
function items.identity(pos)
	local def = items.get_container(pos)
	return def and def.identity and def.identity(pos) or core.pos_to_string(pos)
end

-- `actor` is the name of the player responsible, if there is one.
local function open(pos, actor)
	if actor and core.is_protected(pos, actor) then return nil end
	return items.get_container(pos)
end

function items.insert(pos, side, stack, actor)
	stack = ItemStack(stack)
	local def = open(pos, actor)
	if not def or stack:is_empty() then return stack end
	return def.insert(pos, side, stack)
end

function items.extract(pos, side, filter, max, actor)
	local def = open(pos, actor)
	if not def then return ItemStack("") end
	return def.extract(pos, side, filter, max)
end

function items.room(pos, side, stack, actor)
	local def = open(pos, actor)
	if not def then return 0 end
	return def.room(pos, side, ItemStack(stack))
end

-- What the container would give through this face: a list of different items.
function items.kinds(pos, side, filter, actor)
	local def, list, seen = open(pos, actor), {}, {}
	if not def then return list end
	def.extract(pos, side, function(stack)
		if not filter or filter(stack) then
			local kind = items.kind_of(stack)
			if not seen[kind] then
				seen[kind] = true
				list[#list + 1] = kind
			end
		end
		return false -- only looking
	end)
	return list
end

function items.kind_of(stack)
	local one = ItemStack(stack)
	one:set_count(1)
	return one:to_string()
end

--[[ Moves one kind of item and returns how many were moved, and the stack.
Nothing leaves the source unless the destination has room for it.
opts: filter, max, actor, and
  full     optional table of the items that this face of the destination has no
           room for; see refusals.lua ]]
function items.transfer(src_pos, src_side, dst_pos, dst_side, opts)
	opts = opts or {}
	if vector.equals(src_pos, dst_pos) then return 0 end
	local src, dst = open(src_pos, opts.actor), open(dst_pos, opts.actor)
	if not src or not dst then return 0 end

	local filter, full = opts.filter, opts.full
	local taken = src.extract(src_pos, src_side, function(stack)
		local allowed = not filter or filter(stack)
		if not allowed then return false end
		local kind = full and items.kind_of(stack)
		if kind and full[kind] then return false end
		local room = dst.room(dst_pos, dst_side, stack)
		if kind and room == 0 then full[kind] = true end
		if type(allowed) == "number" then room = math.min(room, allowed) end
		return room > 0 and room
	end, opts.max)
	if taken:is_empty() then return 0 end

	local wanted = taken:get_count()
	local left = dst.insert(dst_pos, dst_side, ItemStack(taken))
	if not left:is_empty() then
		-- Only a container that lied about its room gets here.
		core.log("error", "[classic_lib] " .. core.get_node(dst_pos).name .. " refused items it had room for")
		core.add_item(src_pos, left)
	end
	return wanted - left:get_count(), taken
end

-- An empty slot swallows any amount in one go, even above the stack limit, so
-- larger amounts are added one full stack at a time.
local function add_split(inv, list, stack)
	local max = stack:get_stack_max()
	while not stack:is_empty() do
		local part = stack:take_item(max)
		local left = inv:add_item(list, part)
		if not left:is_empty() then
			left:set_count(left:get_count() + stack:get_count())
			return left
		end
	end
	return stack
end

--[[ Builds a container on top of ordinary inventories. spec:
  targets(pos, side, stack)  list of { inv =, list = } that accept the stack
  sources(pos, side)         list of { inv =, list =, filter = } to take from
  changed(pos, way)          optional; called after every change; way is "in" or "out"
  identity(pos)              optional; see the top of this file ]]
function items.from_inventory(spec)
	local function changed(pos, way)
		if spec.changed then spec.changed(pos, way) end
	end
	return {
		identity = spec.identity,

		insert = function(pos, side, stack)
			local before = stack:get_count()
			for _, target in ipairs(spec.targets(pos, side, stack)) do
				stack = add_split(target.inv, target.list, stack)
				if stack:is_empty() then break end
			end
			if stack:get_count() < before then changed(pos, "in") end
			return stack
		end,

		room = function(pos, side, stack)
			local left = ItemStack(stack)
			for _, target in ipairs(spec.targets(pos, side, stack)) do
				-- get_list returns copies, so this only pretends to add.
				for _, slot in ipairs(target.inv:get_list(target.list) or {}) do
					if slot:is_empty() then
						left:take_item(left:get_stack_max())
					else
						left = slot:add_item(left)
					end
					if left:is_empty() then return stack:get_count() end
				end
			end
			return stack:get_count() - left:get_count()
		end,

		extract = function(pos, side, filter, max)
			for _, source in ipairs(spec.sources(pos, side)) do
				for i = 1, source.inv:get_size(source.list) do
					local stack = source.inv:get_stack(source.list, i)
					if not stack:is_empty() and (not source.filter or source.filter(stack)) then
						local allowed = not filter or filter(stack)
						local count = math.min(stack:get_count(), max or stack:get_count())
						if type(allowed) == "number" then count = math.min(count, allowed) end
						if allowed and count > 0 then
							local taken = stack:take_item(count)
							source.inv:set_stack(source.list, i, stack)
							changed(pos, "out")
							return taken
						end
					end
				end
			end
			return ItemStack("")
		end,
	}
end

-- Node callbacks for our own containers, so that Mineclonia's hoppers use the
-- same rules. The node also needs the group container = 1.
function items.on_hopper_in(hopper_pos, node_pos)
	return items.transfer(hopper_pos, sides.between(hopper_pos, node_pos),
		node_pos, sides.between(node_pos, hopper_pos), { max = 1 }) > 0
end

function items.on_hopper_out(node_pos, hopper_pos)
	return items.transfer(node_pos, sides.between(node_pos, hopper_pos),
		hopper_pos, sides.between(hopper_pos, node_pos), { max = 1 }) > 0
end

-- Gives a stack to a player, dropping at their feet what does not fit.
function items.give(player, stack)
	local left = player:get_inventory():add_item("main", stack)
	if not left:is_empty() then core.add_item(player:get_pos(), left) end
end
