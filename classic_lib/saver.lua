-- Keeps things that belong to no block: whatever changed is written once, at the
-- end of the same server step, and when the server stops.
--
--   local changed = classic_lib.saver(function(id) ... write it ... end)
--   changed(id)
local savers = {}

function classic_lib.saver(write)
	local saver = { write = write, dirty = {} }
	savers[#savers + 1] = saver
	return function(id) saver.dirty[id] = true end
end

local function write_all()
	for _, saver in ipairs(savers) do
		if next(saver.dirty) then
			local dirty = saver.dirty
			saver.dirty = {}
			for id in pairs(dirty) do saver.write(id) end
		end
	end
end
core.register_globalstep(write_all)
core.register_on_shutdown(write_all)
