-- What a shot of the Mining Laser gets through. Pure Lua.
local laser = {}

-- The force left behind a block of this hardness, or nil if the shot ends there.
-- What nothing can break has a negative hardness.
function laser.cut(force, hardness)
	if hardness < 0 or hardness > force then return nil end
	return force - hardness
end

-- A new laser has mode 0, which is the first one too.
function laser.next_mode(mode, count)
	return math.max(1, mode) % count + 1
end

return laser
