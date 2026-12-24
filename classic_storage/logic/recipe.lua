-- Lays a recipe out in a grid of three by three. Pure Lua, no engine.
local recipe = {}

local function groups_in(ingredient)
	local list = ingredient:match("^group:(.+)$")
	if not list then return nil end
	local groups = {}
	for group in list:gmatch("[^,]+") do groups[#groups + 1] = group end
	return groups
end

--[[ items: { [place] = name or "group:a,b" }, may have holes
width: of the recipe; 0 if the order does not matter
counts: { name = count } of what there is
has_groups(name, groups): is this item in all of them?
returns { [slot] = name } and how many ingredients are missing, or nil if the
recipe does not fit ]]
function recipe.choose(items, width, counts, has_groups)
	if width > 3 then return nil end
	local left, places, last = {}, {}, 0
	for name, count in pairs(counts) do left[name] = count end
	for place, ingredient in pairs(items) do
		if ingredient ~= "" then
			places[#places + 1] = place
			last = math.max(last, place)
		end
	end
	if last > 3 * (width == 0 and 3 or width) then return nil end
	table.sort(places)

	local slots, missing = {}, 0
	local function put(place, name)
		if not name or (left[name] or 0) < 1 then
			missing = missing + 1
			return
		end
		left[name] = left[name] - 1
		slots[width == 0 and place or math.floor((place - 1) / width) * 3 + (place - 1) % width + 1] = name
	end
	-- What is asked for by name goes first, or a group might use it up.
	for _, place in ipairs(places) do
		if not groups_in(items[place]) then put(place, items[place]) end
	end
	for _, place in ipairs(places) do
		local groups = groups_in(items[place])
		if groups then
			local best
			for name, count in pairs(left) do
				if count > 0 and has_groups(name, groups) and (not best or count > left[best]
						or count == left[best] and name < best) then
					best = name
				end
			end
			put(place, best)
		end
	end
	return slots, missing
end

return recipe
