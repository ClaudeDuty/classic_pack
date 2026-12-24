-- Which items a terminal shows, and in what order. Pure Lua, no engine.
local listing = {}

--[[ counts: { name = count }, title(name): what the player calls it, lower case
search: words that all have to be in the title or in the name
returns a list of { name =, count = } in alphabetical order ]]
function listing.find(counts, title, search)
	local words, list = {}, {}
	for word in search:lower():gmatch("%S+") do words[#words + 1] = word end
	for name, count in pairs(counts) do
		local text, found = title(name) .. "\n" .. name, true
		for _, word in ipairs(words) do found = found and text:find(word, 1, true) ~= nil end
		if found then list[#list + 1] = { name = name, count = count, title = title(name) } end
	end
	table.sort(list, function(a, b)
		if a.title ~= b.title then return a.title < b.title end
		return a.name < b.name
	end)
	return list
end

function listing.pages(list, size) return math.max(1, math.ceil(#list / size)) end

return listing
