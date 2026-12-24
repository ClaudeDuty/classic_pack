local MP = core.get_modpath("classic_logistics")
classic_logistics = {
	faces = dofile(MP .. "/logic/faces.lua"),
	deliver = classic_lib.deliver,
}
for _, file in ipairs({ "tubes", "device", "extractor", "sorter", "fluid_tubes", "tank", "options", "guide" }) do
	dofile(MP .. "/" .. file .. ".lua")
end
