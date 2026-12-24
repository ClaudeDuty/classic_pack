-- The rules of energy, without the engine.
local energy = {}

local TICKS_PER_SECOND = 20
local MAX_ELAPSED = 5 -- seconds a reloaded block may catch up

function energy.ticks(elapsed)
	return math.floor(math.min(elapsed, MAX_ELAPSED) * TICKS_PER_SECOND + 0.5)
end

--------------------------------------------------------------------- routes

-- What a route adds up cable by cable: loss, and the weakest cable so far.
function energy.start_route()
	return { loss = 0, max = math.huge }
end

function energy.extend(acc, cable, pos)
	local weaker = cable.max < acc.max
	return {
		loss = acc.loss + cable.loss,
		max = weaker and cable.max or acc.max,
		weakest = weaker and pos or acc.weakest,
	}
end

function energy.arriving(packet, acc)
	return math.max(0, packet - math.floor(acc.loss / 1000))
end

------------------------------------------------------------------- delivery

--[[ Shares `count` packets between the targets, one packet each in turn.

targets: list of { acc, max_input, stored, capacity }
start: target that gets the first packet
no_explosions: machines refuse packets that are too strong

returns:
  packets   how many left the source
  received  EU for each target
  next      where to start next time
  failure   nil, or { kind = "cable" or "machine", target = index }; the packet
            that caused it is lost and nothing is sent after it
]]
function energy.deliver(packet, count, targets, start, no_explosions)
	local n = #targets
	local result = { packets = 0, received = {}, next = start }
	local arriving = {}
	for i, target in ipairs(targets) do
		result.received[i] = 0
		arriving[i] = energy.arriving(packet, target.acc)
	end

	local function wants(i)
		local target = targets[i]
		return arriving[i] > 0 and target.stored + result.received[i] < target.capacity
			and not (no_explosions and arriving[i] > target.max_input)
	end

	for _ = 1, count do
		local chosen
		for offset = 0, n - 1 do
			local i = (result.next - 1 + offset) % n + 1
			if wants(i) then
				chosen = i
				break
			end
		end
		if not chosen then break end

		result.packets = result.packets + 1
		result.next = chosen % n + 1
		if packet > targets[chosen].acc.max then
			result.failure = { kind = "cable", target = chosen }
			break
		elseif arriving[chosen] > targets[chosen].max_input then
			result.failure = { kind = "machine", target = chosen }
			break
		end
		result.received[chosen] = result.received[chosen] + arriving[chosen]
	end
	return result
end

------------------------------------------------------------------ generator

-- EU inside a fuel that burns for `seconds` in a furnace.
function energy.fuel_value(seconds, generator)
	return math.floor(seconds * generator.fuel)
end

-- Runs a generator. state: eu stored, fuel (EU left in what is burning).
-- next_fuel() uses up one more fuel item and returns its EU, or nil.
function energy.burn(state, ticks, generator, next_fuel)
	local wanted = math.min(generator.output * ticks, generator.capacity - state.eu)
	local made = 0
	while made < wanted do
		if state.fuel <= 0 then
			local value = next_fuel()
			if not value or value <= 0 then break end
			state.fuel = value
		end
		local part = math.min(state.fuel, wanted - made)
		state.fuel = state.fuel - part
		made = made + part
	end
	state.eu = state.eu + made
	return made
end

---------------------------------------------------------------------- shock

-- Damage from touching a cable that carries packets of this size.
function energy.shock(packet, cable, eu_per_damage)
	return math.ceil(math.max(0, packet - cable.insulation) / (eu_per_damage or 64))
end

return energy
