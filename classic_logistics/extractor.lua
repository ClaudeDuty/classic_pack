local S = core.get_translator("classic_logistics")
local lib = classic_lib
local window, names = lib.window, lib.compat.names
local tubes, device = classic_logistics.tubes, classic_logistics.device
local NAME = "classic_logistics:item_extractor"

local function work(pos, _, mouth)
	local outputs = {}
	for _, dir in ipairs(lib.sides.dirs) do
		if not vector.equals(dir, mouth) then outputs[#outputs + 1] = dir end
	end
	local meta = core.get_meta(pos)
	local listed, except = device.filter(meta:get_inventory(), "filter"), meta:get_int("except") == 1
	local everything = next(listed) == nil
	local moved = tubes.pull(vector.add(pos, mouth), vector.multiply(mouth, -1), pos, outputs, device.BUDGET, {
		filter = function(stack) return everything or (listed[stack:get_name()] or false) ~= except end,
		actor = device.owner(pos),
		turn = device.turn(pos),
	})
	if moved > 0 then device.next_turn(pos) end
	return moved > 0
end

local side, port = "classic_logistics_casing.png", "classic_logistics_extractor_port.png"
device.register(NAME, {
	description = S("Item Extractor"),
	tooltip = S("Moves up to @1 items per second", device.BUDGET),
	longdesc = S("Takes items out of the container at its mouth and sends them through tubes, or straight into "
		.. "containers that touch it. Nothing leaves without a place to go."),
	usagehelp = S("Place it against a chest. A Wrench turns the mouth to the face you click. "
		.. "Filters only copy an item; it stays with you. A redstone signal stops the extractor."),
	tiles = { port, port, port, port, side .. "^classic_logistics_mouth.png", port },
	lists = { filter = 9 },
	work = work,
	form = function(pos)
		local except = core.get_meta(pos):get_int("except") == 1
		return table.concat({
			window.with_inventory(11.75, 3.3),
			window.label(0.375, 0.375, S("Item Extractor")),
			window.slots(window.nodemeta(pos), "filter", 0.375, 0.75, 9, 1),
			("button[0.375,2;5,0.8;mode;%s]"):format(core.formspec_escape(
				except and S("Take all but these") or S("Take only these"))),
			window.label(5.6, 2.4, S("With no filter it takes everything.")),
		})
	end,
	on_fields = function(pos, fields)
		if not fields.mode then return false end
		local meta = core.get_meta(pos)
		meta:set_int("except", 1 - meta:get_int("except"))
		return true
	end,
})

local iron = names.iron_ingot
core.register_craft({
	output = NAME,
	recipe = { { iron, names.hopper, iron }, { iron, names.piston, iron } },
})
