-- Names of channels and places of the stripes. Pure Lua, no engine.
local channel = {}

function channel.join(colors) return table.concat(colors, ":") end

-- known: { colour id = anything }. Returns nil unless there are three of them.
function channel.split(key, known)
	local colors = {}
	for id in (key .. ":"):gmatch("([^:]*):") do
		if not known[id] then return nil end
		colors[#colors + 1] = id
	end
	return #colors == 3 and colors or nil
end

function channel.paint(key, stripe, color, known)
	local colors = channel.split(key, known)
	colors[stripe] = color
	return channel.join(colors)
end

-- The player's right when looking at the front, for each facedir.
local RIGHT = { [0] = { 1, 0 }, { 0, -1 }, { -1, 0 }, { 0, 1 } }
local STRIPE = 4 / 16

-- offset: x and z of the clicked point, from the middle of the block
function channel.stripe_at(facedir, offset)
	local right = RIGHT[facedir % 4]
	local across = offset.x * right[1] + offset.z * right[2]
	return math.max(1, math.min(3, math.floor(across / STRIPE + 1.5) + 1))
end

-- The valve of a tank: a tap below the window of its front, a bit larger than it looks.
-- offset: the clicked point, from the middle of the block
function channel.on_valve(facedir, offset)
	local right = RIGHT[facedir % 4]
	local across = offset.x * right[1] + offset.z * right[2]
	local away = offset.z * right[1] - offset.x * right[2] -- from whoever placed it
	return away < -0.49 and math.abs(across) <= 4 / 16 and offset.y <= -4 / 16
end

return channel
