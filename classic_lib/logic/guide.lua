-- The parts of the Classic Guide that need no game: text, recipes and turning pages.
local guide = {}

guide.GAP = "\n<style size=6> </style>\n" -- above a heading
local MOST_STEPS = 50 -- how far back "Back" goes

-- Plain text for a hypertext element; *words* become bold.
function guide.markup(text)
	text = text:gsub("\\", "\\\\"):gsub("<", "\\<")
	return (text:gsub("%*(%S[^*\n]-)%*", "<b>%1</b>"))
end

-- Lines of a page as hypertext. "# " starts a heading and "- " a point of a list;
-- everything else is a paragraph.
function guide.body(lines)
	local out, before = {}, nil
	for _, line in ipairs(lines) do
		local kind = line:match("^([#-]) ")
		local text = guide.markup(kind and line:sub(3) or line)
		if before then
			out[#out + 1] = kind == "#" and guide.GAP or "\n"
		end
		if kind == "#" then text = "<style size=18><b>" .. text .. "</b></style>"
		elseif kind == "-" then text = "• " .. text end
		out[#out + 1] = text
		before = kind or "text"
	end
	return table.concat(out)
end

-- Where each ingredient of a recipe goes in a grid of 3x3. recipe: width, 0 if the
-- order does not matter, and items, which may have gaps.
function guide.shape(recipe)
	local width, places, cells = recipe.width > 0 and recipe.width or 3, {}, {}
	for place in pairs(recipe.items) do places[#places + 1] = place end
	table.sort(places)
	for i, place in ipairs(places) do
		cells[i] = { x = (place - 1) % width, y = math.floor((place - 1) / width), item = recipe.items[place] }
	end
	return cells
end

-- The item of `index` that explains a block. Blocks have other looks, such as
-- <name>_active or <name>_water_3, so endings are taken away until one fits.
function guide.find(name, index)
	while name do
		if index[name] ~= nil then return name end
		name = name:match("^(.+:.+)_[^_]*$")
	end
end

-- What each machine makes, for a page of pictures. recipes: list of { machine, input,
-- output }. Returns a list of { machine, recipes } in the order the machines came.
function guide.by_machine(recipes)
	local list, of = {}, {}
	for _, recipe in ipairs(recipes) do
		if not of[recipe.machine] then
			of[recipe.machine] = { machine = recipe.machine, recipes = {} }
			list[#list + 1] = of[recipe.machine]
		end
		table.insert(of[recipe.machine].recipes, recipe)
	end
	for _, group in ipairs(list) do
		table.sort(group.recipes, function(a, b)
			if a.output ~= b.output then return a.output < b.output end
			return a.input < b.input
		end)
	end
	return list
end

------------------------------------------------------------- turning pages

-- A place is { section, page, item, recipe }; the last two only for an item.
local function same(a, b)
	return a.section == b.section and a.page == b.page and a.item == b.item and a.recipe == b.recipe
end

function guide.new(place) return { at = place, past = {} } end

function guide.go(state, place)
	if same(state.at, place) then return end
	state.past[#state.past + 1] = state.at
	if #state.past > MOST_STEPS then table.remove(state.past, 1) end
	state.at = place
end

function guide.back(state)
	state.at = table.remove(state.past) or state.at
end

return guide
