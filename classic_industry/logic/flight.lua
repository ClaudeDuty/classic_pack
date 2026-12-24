--[[ How a jetpack flies. Pure Lua.

In flight the player has no gravity and keeps the speed of the last push, so the
client moves on its own and the server speaks only when something changes.

pack: the entry of balance.jetpacks. input: jump, sneak, sprint, ground, eu,
vy (speed upwards, as last heard), dt (seconds). ]]
local flight = {}

local ACCELERATION = 20 -- blocks per second, each second
local PATIENCE = 0.5 -- seconds for the player's answer to a push to arrive
local TOLERANCE = 0.3
local TWICE = 0.6 -- seconds within which two presses of jump belong together
local LANDING = 0.5 -- seconds for the blow of a landing to arrive after the landing

--[[ on: the jetpack works. hover: it stays in the air on its own, after jump was
pressed twice. mute: it was turned off with jump still pressed, so that press must
not start it again. landing: seconds left in which a fall still counts as one that
the jetpack was working in. braced: off, but in the air with sneak pressed and with
charge, which takes the blow of a fall too. ]]
function flight.new()
	return {
		on = false, hover = false, mute = false, held = false, since_press = math.huge, speed = 0, steady = 0,
		landing = 0, braced = false,
	}
end

-- Whether a fall that ends now does not hurt.
function flight.breaks_fall(state) return state.on or state.braced or state.landing > 0 end

-- Whether jump was just pressed for the second time.
local function pressed_twice(state, input)
	state.since_press = state.since_press + input.dt
	local pressed = input.jump and not state.held
	state.held = input.jump
	if not pressed then return false end
	local twice = state.since_press <= TWICE
	-- A third press starts to count anew.
	state.since_press = twice and math.huge or 0
	return twice
end

-- Whether the jetpack should work now. A short press stays a common jump: the
-- jetpack takes over when the jump has slowed down to its speed.
local function works(pack, state, input)
	local twice = pressed_twice(state, input)
	if input.ground or input.eu <= 0 then
		state.hover, state.mute = false, false
		return false
	end
	if twice then
		state.hover = not state.hover
		state.mute = not state.hover
	end
	if not input.jump then state.mute = false end
	return state.hover or input.jump and not state.mute and (state.on or input.vy <= pack.climb)
end

-- Speed upwards that the player asks for.
local function wanted(pack, input)
	return input.jump and pack.climb or input.sneak and -pack.climb or 0
end

local function cost(pack, input, boost)
	if boost then return pack.use * 2 end
	return input.jump and pack.use or pack.use / 2
end

--[[ One step. Changes the state and returns:
  push  - speed to add upwards
  cost  - EU used
  boost - whether the player flies faster forwards ]]
function flight.step(pack, state, input)
	if not works(pack, state, input) then
		local landed = (state.on or state.braced) and input.ground and input.eu > 0
		state.landing = landed and LANDING or math.max(0, state.landing - input.dt)
		state.on, state.braced = false, input.sneak == true and not input.ground and input.eu > 0
		return { push = 0, cost = 0, boost = false }
	end
	state.braced = false
	if not state.on then state.on, state.speed, state.steady, state.landing = true, input.vy, 0, 0 end

	local goal, most = wanted(pack, input), ACCELERATION * input.dt
	local push = math.max(-most, math.min(most, goal - state.speed))
	if push ~= 0 then
		state.speed, state.steady = state.speed + push, 0
	else
		state.steady = state.steady + input.dt
		-- A roof, or a push that came late.
		if state.steady >= PATIENCE and math.abs(input.vy - goal) > TOLERANCE then
			push, state.steady = goal - input.vy, 0
		end
	end
	local boost = pack.boost ~= nil and input.sprint == true
	return { push = push, cost = cost(pack, input, boost) * input.dt, boost = boost }
end

return flight
