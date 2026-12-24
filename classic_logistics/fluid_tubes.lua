-- Fluid Tube and Fluid Extractor. Nothing ever stays inside a tube.
local S = core.get_translator("classic_logistics")
local lib = classic_lib
local fluids, names = lib.fluids, lib.compat.names
local tubes, device = classic_logistics.tubes, classic_logistics.device
local TUBE, EXTRACTOR = "classic_logistics:fluid_tube", "classic_logistics:fluid_extractor"

local function work(pos, _, mouth)
	local outputs = {}
	for _, dir in ipairs(lib.sides.dirs) do
		if not vector.equals(dir, mouth) then outputs[#outputs + 1] = dir end
	end
	return fluids.push(pos, outputs, vector.add(pos, mouth), vector.multiply(mouth, -1), device.owner(pos)) > 0
end

tubes.register(TUBE, {
	description = S("Fluid Tube"),
	tooltip = S("Connects Fluid Extractors to tanks and machines"),
	longdesc = S("Leads fluids from a Fluid Extractor to tanks and machines. Nothing stays inside, so breaking a tube "
		.. "spills nothing."),
	usagehelp = S("Lead a line of tubes from an extractor to the tanks. The nearest one is filled first."),
	picture = "classic_logistics_fluid_tube",
	group = "classic_fluid_tube",
	connects_to = { "group:classic_fluid_port" },
})

local side, port = "classic_logistics_casing.png", "classic_logistics_fluid_extractor_port.png"
device.register(EXTRACTOR, {
	description = S("Fluid Extractor"),
	tooltip = S("Moves up to @1 mB per second", fluids.PER_SECOND),
	longdesc = S("Takes fluid out of the tank at its mouth and sends it through Fluid Tubes, or straight into tanks and "
		.. "machines that touch it. Nothing leaves without a place to go."),
	usagehelp = S("Place it against a tank. A Wrench turns the mouth to the face you click. "
		.. "A redstone signal stops it."),
	tiles = { port, port, port, port, side .. "^classic_logistics_fluid_mouth.png", port },
	port = "classic_fluid_port",
	lists = {},
	work = work,
	sound = { file = lib.compat.sound_files.water, gain = 0.5, pitch = 0.8 },
})

local glass, iron, copper = names.glass, names.iron_ingot, names.copper_ingot
core.register_craft({
	output = TUBE .. " 8",
	recipe = { { glass, glass, glass }, { iron, "", iron }, { glass, glass, glass } },
})
core.register_craft({
	output = EXTRACTOR,
	recipe = { { copper, names.bucket_empty, copper }, { copper, names.piston, copper } },
})
