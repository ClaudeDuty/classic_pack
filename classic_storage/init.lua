local MP = core.get_modpath("classic_storage")
classic_storage = {}
for _, file in ipairs({ "chests", "disks", "system", "disk_drive", "port", "terminal", "portable", "guide" }) do
	dofile(MP .. "/" .. file .. ".lua")
end
