local S = core.get_translator("classic_logistics")
local lib = classic_lib
local window, items, names = lib.window, lib.items, lib.compat.names
local faces, tubes, device = classic_logistics.faces, classic_logistics.tubes, classic_logistics.device
local NAME = "classic_logistics:sorter"
local SLOTS = 9

-- Every face has a colour of its own on the block and in the window.
local OUTPUTS = {
	{ face = "top", color = "white", label = S("White") },
	{ face = "bottom", color = "blue", label = S("Blue") },
	{ face = "right", color = "red", label = S("Red") },
	{ face = "left", color = "lime", label = S("Green") },
	{ face = "front", color = "yellow", label = S("Yellow") },
}

-- Sorters can feed each other in a circle. Whoever is already at work says no.
local busy = {}
local function guarded(pos, otherwise, work)
	local key = core.hash_node_position(pos)
	if busy[key] then return otherwise end
	busy[key] = true
	local result = work()
	busy[key] = nil
	return result
end

local function options(pos) return { actor = device.owner(pos), turn = device.turn(pos) } end

-- rules[i](item name): does it go out of output i?
local function rules_at(pos)
	local meta = core.get_meta(pos)
	local inv, rest = meta:get_inventory(), meta:get_int("rest")
	local listed, anywhere = {}, {}
	for i, output in ipairs(OUTPUTS) do
		listed[i] = device.filter(inv, output.face)
		for name in pairs(listed[i]) do anywhere[name] = true end
	end
	return function(i, name) return listed[i][name] or i == rest and not anywhere[name] end
end

local function outlet(node, i) return { faces.dir(node.param2, OUTPUTS[i].face) } end

local function work(pos, node, mouth)
	local source = vector.add(pos, mouth)
	if not items.get_container(source) then return false end
	local belongs, turn = rules_at(pos), device.turn(pos)
	local moved = guarded(pos, 0, function()
		local total = 0
		for k = 0, #OUTPUTS - 1 do
			local i = (turn + k) % #OUTPUTS + 1 -- another face goes first each time
			local opts = options(pos)
			opts.filter = function(stack) return belongs(i, stack:get_name()) end
			total = total + tubes.pull(source, vector.multiply(mouth, -1), pos, outlet(node, i),
				device.BUDGET - total, opts)
			if total >= device.BUDGET then break end
		end
		return total
	end)
	if moved > 0 then device.next_turn(pos) end
	return moved > 0
end

-- Tubes and hoppers can push items into the mouth. The sorter keeps nothing: it
-- only accepts what fits behind the right face at once.
local function for_outputs(pos, stack, visit)
	if lib.compat.is_powered(pos) then return end
	local node, belongs = core.get_node(pos), rules_at(pos)
	for i in ipairs(OUTPUTS) do
		if belongs(i, stack:get_name()) and visit(tubes.destinations(pos, outlet(node, i))) then return end
	end
end
items.register_container(NAME, {
	accepts_side = function(node, side) return vector.equals(side, device.mouth(node)) end,
	fickle = true,
	insert = function(pos, side, stack)
		if not vector.equals(side, device.mouth(core.get_node(pos))) then return stack end
		return guarded(pos, stack, function()
			local before = stack:get_count()
			for_outputs(pos, stack, function(list)
				stack = tubes.push(stack, list, options(pos))
				return stack:is_empty()
			end)
			if stack:get_count() < before then device.next_turn(pos) end
			return stack
		end)
	end,
	room = function(pos, side, stack)
		if not vector.equals(side, device.mouth(core.get_node(pos))) then return 0 end
		return guarded(pos, 0, function()
			local most = 0
			for_outputs(pos, stack, function(list)
				most = math.max(most, tubes.room(stack, list, options(pos)))
				return most >= stack:get_count()
			end)
			return most
		end)
	end,
	extract = function() return ItemStack("") end,
})

local function port(color)
	return ("classic_logistics_casing.png^classic_logistics_port.png^(classic_logistics_port_color.png^[multiply:%s)")
		:format(lib.colors.by_id[color].hex)
end
local tiles, lists = {}, {}
for i, face in ipairs(faces.names) do
	for _, output in ipairs(OUTPUTS) do
		if output.face == face then tiles[i], lists[face] = port(output.color), SLOTS end
	end
	tiles[i] = tiles[i] or "classic_logistics_casing.png^classic_logistics_mouth.png^classic_logistics_sorter_mark.png"
end

device.register(NAME, {
	description = S("Sorter"),
	tooltip = S("Sends each item out of the face it belongs to"),
	longdesc = S("Takes items at its mouth, from a container, a tube or a hopper, and sends each one out of the "
		.. "colored face whose filter lists it. One face may take everything else. If a face is full, "
		.. "its items wait."),
	usagehelp = S("Place it against a chest. A Wrench turns the mouth to the face you click. "
		.. "Filters only copy an item; it stays with you. A redstone signal stops the sorter."),
	tiles = tiles,
	lists = lists,
	groups = { container = 1 },
	fields = { _on_hopper_in = items.on_hopper_in },
	work = work,
	form = function(pos)
		local rest = core.get_meta(pos):get_int("rest")
		local parts = { window.with_inventory(15.5, 7.45, 2.4), window.label(0.375, 0.375, S("Sorter")) }
		for i, output in ipairs(OUTPUTS) do
			local y = 0.75 + (i - 1) * 1.25
			parts[#parts + 1] = ("box[0.375,%s;0.35,1;#373737ff]box[0.425,%s;0.25,0.9;%sff]"):format(
				y, y + 0.05, lib.colors.by_id[output.color].hex)
			parts[#parts + 1] = window.label(0.9, y + 0.5, output.label)
			parts[#parts + 1] = window.slots(window.nodemeta(pos), output.face, 2.4, y, SLOTS, 1)
			parts[#parts + 1] = ("button[13.7,%s;1.45,1;rest_%d;%s]"):format(y, i,
				core.formspec_escape(i == rest and S("Rest: on") or S("Rest: off")))
		end
		return table.concat(parts)
	end,
	on_fields = function(pos, fields)
		for i in ipairs(OUTPUTS) do
			if fields["rest_" .. i] then
				local meta = core.get_meta(pos)
				meta:set_int("rest", meta:get_int("rest") ~= i and i or 0)
				return true
			end
		end
		return false
	end,
})

local iron = names.iron_ingot
core.register_craft({
	output = NAME,
	recipe = { { iron, names.comparator, iron }, { iron, "classic_logistics:item_extractor", iron } },
})
