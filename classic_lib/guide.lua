-- The Classic Guide, a book that explains the pack. Every mod adds a section with its
-- pages; what is known about an item, and its recipes, come from the game itself.
local S = core.get_translator("classic_lib")
local F = core.formspec_escape
local compat, window = classic_lib.compat, classic_lib.window
local logic = dofile(core.get_modpath("classic_lib") .. "/logic/guide.lua")

local NAME = "classic_lib:guide"
local WIDTH, HEIGHT = 17.5, 12.5
local LEFT, TOP = 5.6, 1.75 -- of the page
local PAGE_W, PAGE_H = WIDTH - LEFT - 0.375, HEIGHT - TOP - 0.375
local PAD = 0.3 -- between the edge of the page and what is on it
local CELL, PER_ROW = 0.95, 11 -- items below the text

local guide = { sections = {} }
classic_lib.guide = guide

--[[ Adds a section. def:
  title, order          where it stands among the others
  icon                  an item or a picture
  pages                 list of { title, text, items, grids, machines }
    text                lines; see logic/guide.lua for headings, points and bold
    items               optional; names of the items it explains, shown below it
    grids               optional; pictures of slots: { title, rows, key }, where every
                        letter of a row stands for the item key[letter]
    machines            optional; true to show what every machine makes
  sources               optional; for items without a recipe: name -> how to get it
  also                  optional; for blocks no page lists: name -> the item that does ]]
function guide.register(id, def)
	def.id = id
	guide.sections[#guide.sections + 1] = def
	table.sort(guide.sections, function(a, b) return a.order < b.order end)
end

local index -- item -> { section, page } of the first page that has it
local also = {}
local function get_index()
	if index then return index end
	index = {}
	for s, section in ipairs(guide.sections) do
		for p, page in ipairs(section.pages) do
			for _, item in ipairs(page.items or {}) do index[item] = index[item] or { section = s, page = p } end
		end
		for name, item in pairs(section.also or {}) do also[name] = item end
	end
	return index
end

-- The item of the guide that explains this item or block, or nil.
function guide.find(name) return also[name] or logic.find(name, get_index()) or also[name] end

-- How to get an item that is not made from others, or nil.
function guide.source(item)
	for _, section in ipairs(guide.sections) do
		local source = section.sources and section.sources[item]
		if source then return source end
	end
end

-- Every way to make an item: { label, cells = { { x, y, item } }, output }.
function guide.recipes(item)
	local found = {}
	for _, recipe in ipairs(core.get_all_craft_recipes(item) or {}) do
		if recipe.method == "normal" or recipe.method == "cooking" then
			found[#found + 1] = {
				label = recipe.method == "cooking" and S("Furnace")
					or recipe.width == 0 and S("Crafting, in any order") or S("Crafting"),
				cells = logic.shape(recipe), output = recipe.output,
			}
		end
	end
	for _, recipe in ipairs(compat.machine_recipes) do
		if ItemStack(recipe.output):get_name() == item then
			found[#found + 1] = { label = recipe.machine, cells = { { x = 0, y = 0, item = recipe.input } },
				output = recipe.output }
		end
	end
	return found
end

-- One item that stands for "group:a,b".
local members = {}
local function member_of(groups)
	if not members[groups] then
		local best
		for name in pairs(core.registered_items) do
			local fits = core.get_item_group(name, "not_in_creative_inventory") == 0 and (not best or name < best)
			for _, group in ipairs(fits and groups:sub(7):split(",") or {}) do
				fits = fits and core.get_item_group(name, group) > 0
			end
			if fits then best = name end
		end
		members[groups] = best or "unknown"
	end
	return members[groups]
end

------------------------------------------------------------------ drawing

local states = {} -- player name -> what is open, and where its buttons lead

local function language_of(viewer)
	local info = core.get_player_information(viewer)
	return info and info.lang_code or ""
end

local function plain(text, lang) return core.strip_colors(core.get_translated_string(lang, text)) end

local function text_area(x, y, w, h, source)
	return ("hypertext[%s,%s;%s,%s;text;%s]"):format(x, y, w, h,
		F("<global color=#2b2118 size=16 margin=0>" .. source))
end

local function icon(x, y, size, name)
	local kind = name:find("%.png$") and "image" or "item_image"
	return ("%s[%s,%s;%s,%s;%s]"):format(kind, x, y, size, size, F(name))
end

-- A slot with an item that leads to the page of that item.
local function link(state, x, y, item, size)
	local group = item:find("^group:")
	local shown = group and member_of(item) or item
	local id = "go_" .. (#state.links + 1)
	state.links[#state.links + 1] = ItemStack(shown):get_name()
	return ("item_image_button[%s,%s;%s,%s;%s;%s;%s]"):format(x, y, size, size, F(shown), id, group and "\n\n  *" or "")
		.. (group and ("tooltip[%s;%s]"):format(id, F(S("Any item of this kind"))) or "")
end

local function draw_grids(grids, x, y)
	local out, cell, w, h = {}, 0.62, 3.65, 3.05
	for i, grid in ipairs(grids) do
		local gx, gy = x + (i - 1) % 3 * w, y + math.floor((i - 1) / 3) * h
		out[#out + 1] = text_area(gx, gy, w - 0.1, 0.45, "<b>" .. logic.markup(grid.title) .. "</b>")
		for r, row in ipairs(grid.rows) do
			for c = 1, #row do
				local px, py = gx + (c - 1) * cell, gy + 0.45 + (r - 1) * cell
				out[#out + 1] = ("box[%s,%s;%s,%s;#00000038]"):format(px, py, cell - 0.05, cell - 0.05)
				local item = grid.key[row:sub(c, c)]
				if item then out[#out + 1] = icon(px + 0.03, py + 0.03, cell - 0.11, item) end
			end
		end
	end
	return table.concat(out), math.ceil(#grids / 3) * h
end

-- Pictures of every recipe that belongs to a machine: input, arrow, output.
local function draw_machines(state, x, top, lang)
	local out, y, size, columns = {}, top, 0.68, 4
	for _, group in ipairs(logic.by_machine(compat.machine_recipes)) do
		out[#out + 1] = text_area(x, y, 8, 0.42, "<b>" .. logic.markup(plain(group.machine, lang)) .. "</b>")
		y = y + 0.42
		for i, recipe in ipairs(group.recipes) do
			local rx, ry = x + (i - 1) % columns * 2.7, y + math.floor((i - 1) / columns) * (size + 0.04)
			out[#out + 1] = link(state, rx, ry, recipe.input, size)
				.. ("image[%s,%s;0.4,0.4;%s]"):format(rx + size + 0.1, ry + 0.14, compat.textures.crafting_arrow)
				.. link(state, rx + size + 0.6, ry, recipe.output, size)
		end
		y = y + math.ceil(#group.recipes / columns) * (size + 0.04) + 0.12
	end
	return table.concat(out)
end

local function draw_page(state, page, lang)
	local x, y, w = LEFT + PAD, TOP + PAD, PAGE_W - 2 * PAD
	local bottom, out = TOP + PAGE_H - PAD, {}
	local items = page.items or {}
	if #items > 0 then
		bottom = bottom - math.ceil(#items / PER_ROW) * CELL
		for i, item in ipairs(items) do
			out[#out + 1] = link(state, x + (i - 1) % PER_ROW * CELL, bottom + math.floor((i - 1) / PER_ROW) * CELL,
				item, CELL - 0.05)
		end
		bottom = bottom - 0.15
	end
	if page.grids then
		local grids = {}
		for i, grid in ipairs(page.grids) do
			grids[i] = { title = plain(grid.title, lang), rows = grid.rows, key = grid.key }
		end
		local drawn, height = draw_grids(grids, x, bottom - math.ceil(#grids / 3) * 3.05)
		out[#out + 1] = drawn
		bottom = bottom - height - 0.1
	end
	if page.machines then
		out[#out + 1] = draw_machines(state, x, y + 1.8, lang)
		bottom = y + 1.75
	end
	local lines = {}
	for i, line in ipairs(page.text) do lines[i] = plain(line, lang) end
	return text_area(x, y, w, bottom - y, "<style size=24><b>" .. logic.markup(plain(page.title, lang))
		.. "</b></style>\n" .. logic.body(lines)) .. table.concat(out)
end

local function draw_item(state, item, lang)
	local def = core.registered_items[item] or core.registered_items["unknown"]
	local x, y, w = LEFT + PAD, TOP + PAD, PAGE_W - 2 * PAD
	local bottom = TOP + PAGE_H - PAD
	local out, lines = { icon(x, y, 1.4, item) }, {}

	local name = plain(def.description ~= "" and def.description or item, lang):match("[^\n]*")
	out[#out + 1] = text_area(x + 1.7, y + 0.4, w - 1.7, 0.9, "<style size=24><b>" .. logic.markup(name) .. "</b></style>")
	for line in plain(def._tt_help or "", lang):gmatch("[^\n]+") do lines[#lines + 1] = "- " .. line end
	for _, text in ipairs({ def._doc_items_longdesc or "", def._doc_items_usagehelp or "", guide.source(item) or "" }) do
		if text ~= "" then lines[#lines + 1] = plain(text, lang) end
	end

	local recipes = guide.recipes(item)
	local recipe = recipes[state.at.recipe or 1] or recipes[1]
	if recipe then
		bottom = bottom - 4.1
		out[#out + 1] = text_area(x, bottom + 0.1, w, 0.5, "<b>" .. logic.markup(plain(recipe.label, lang)) .. "</b>")
		local top, single = bottom + 0.65, #recipe.cells == 1
		if single then
			out[#out + 1] = link(state, x + 2.2, top + 1.1, recipe.cells[1].item, 1.05)
		else
			for i = 0, 8 do
				out[#out + 1] = ("box[%s,%s;1.05,1.05;#00000028]")
					:format(x + i % 3 * 1.1, top + math.floor(i / 3) * 1.1)
			end
			for _, cell in ipairs(recipe.cells) do
				out[#out + 1] = link(state, x + cell.x * 1.1, top + cell.y * 1.1, cell.item, 1.05)
			end
		end
		out[#out + 1] = ("image[%s,%s;1.05,1.05;%s]"):format(x + 3.75, top + 1.1, compat.textures.crafting_arrow)
		out[#out + 1] = link(state, x + 5.2, top + 1, recipe.output, 1.25)
		if #recipes > 1 then
			out[#out + 1] = ("button[%s,%s;3.8,0.8;recipe;%s]"):format(x + 7.2, top + 1.25,
				F(S("Other recipe (@1 of @2)", state.at.recipe or 1, #recipes)))
		end
	end
	out[#out + 1] = text_area(x, y + 1.6, w, bottom - y - 1.7, logic.body(lines))
	return table.concat(out)
end

local function build(viewer)
	local state = states[viewer]
	local lang, at = language_of(viewer), state.at
	local section = guide.sections[at.section]
	state.links = {}
	local out = { window.size(WIDTH, HEIGHT) }
	for i, other in ipairs(guide.sections) do
		local x, id = 0.375 + (i - 1) * 1.15, "section_" .. i
		if i == at.section then out[#out + 1] = ("box[%s,0.27;1.21,1.21;#f0b429ff]"):format(x - 0.055) end
		out[#out + 1] = ("%s[%s,0.35;1.05,1.05;%s;%s;]"):format(
			other.icon:find("%.png$") and "image_button" or "item_image_button", x + 0.025, other.icon, id)
		out[#out + 1] = ("tooltip[%s;%s]"):format(id, F(other.title))
	end
	out[#out + 1] = window.label(0.375 + #guide.sections * 1.15 + 0.3, 0.88, section.title)
	if #state.past > 0 then
		out[#out + 1] = ("button[%s,0.45;2.2,0.85;back;%s]"):format(WIDTH - 2.575, F(S("Back")))
	end

	local titles = {}
	for i, page in ipairs(section.pages) do titles[i] = F(page.title) end
	out[#out + 1] = ("textlist[0.375,%s;%s,%s;pages;%s;%d;false]"):format(TOP, LEFT - 0.575, PAGE_H,
		table.concat(titles, ","), at.page)
	out[#out + 1] = ("box[%s,%s;%s,%s;#6b4a2bff]box[%s,%s;%s,%s;#e6d8b4ff]"):format(LEFT, TOP, PAGE_W, PAGE_H,
		LEFT + 0.08, TOP + 0.08, PAGE_W - 0.16, PAGE_H - 0.16)
	out[#out + 1] = at.item and draw_item(state, at.item, lang) or draw_page(state, section.pages[at.page], lang)
	return table.concat(out)
end

----------------------------------------------------------------- the book

-- Opens the guide at a place { section, page, item, recipe }, or where it was.
function guide.show(player, place)
	local viewer = player:get_player_name()
	local state = states[viewer] or logic.new({ section = 1, page = 1 })
	states[viewer] = state
	if place then logic.go(state, place) end
	window.show(player, NAME, build(viewer))
end

-- Where an item is explained. Things of the game itself are shown on the page
-- the reader came from.
local function place_of(item, from)
	local found = get_index()[item]
	return { section = found and found.section or from.section, page = found and found.page or from.page, item = item }
end

core.register_on_player_receive_fields(function(player, formname, fields)
	if formname ~= NAME then return end
	local state = states[player:get_player_name()]
	if not state or fields.quit then return true end
	local at, place = state.at, nil
	if fields.back then
		logic.back(state)
		guide.show(player)
		return true
	elseif fields.recipe and at.item then
		local count = math.max(1, #guide.recipes(at.item))
		state.at = { section = at.section, page = at.page, item = at.item, recipe = (at.recipe or 1) % count + 1 }
		guide.show(player)
		return true
	elseif fields.pages then
		local event = core.explode_textlist_event(fields.pages)
		if event.type ~= "INV" and guide.sections[at.section].pages[event.index] then
			place = { section = at.section, page = event.index }
		end
	end
	for field in pairs(fields) do
		local section, target = tonumber(field:match("^section_(%d+)$")), tonumber(field:match("^go_(%d+)$"))
		if section and guide.sections[section] then place = { section = section, page = 1 } end
		if target and state.links[target] then place = place_of(state.links[target], at) end
	end
	if place then guide.show(player, place) end
	return true
end)
core.register_on_leaveplayer(function(player) states[player:get_player_name()] = nil end)

local function open(stack, player)
	if player and player:is_player() then guide.show(player) end
	return stack
end

core.register_craftitem(NAME, {
	description = S("Classic Guide"),
	_tt_help = S("Explains the Classic mods"),
	_doc_items_longdesc = S("A book about everything the Classic mods add, with every recipe."),
	_doc_items_usagehelp = S("Use it to read. Use it on a block of these mods to read about that block. "
		.. "Click any item in it to see how it is made."),
	inventory_image = "classic_lib_guide.png",
	stack_max = 1,
	groups = { book = 1 },
	on_place = function(stack, player, pointed)
		if not player or not player:is_player() then return stack end
		local item = pointed.type == "node" and guide.find(core.get_node(pointed.under).name)
		if item then
			local found = get_index()[item]
			guide.show(player, { section = found.section, page = found.page, item = item })
			return stack
		end
		return compat.call_on_rightclick(stack, player, pointed) or open(stack, player)
	end,
	on_secondary_use = open,
})
core.register_craft({
	type = "shapeless", output = NAME,
	recipe = { compat.names.book, compat.names.copper_ingot },
})

------------------------------------------------------- the first section

local has = core.get_modpath
local together = {}
local function add(condition, line) if condition then together[#together + 1] = "- " .. line end end
local industry, logistics = has("classic_industry"), has("classic_logistics")
local storage, links = has("classic_storage"), has("ender_links")
add(industry and logistics, S("Put an Item Extractor on a chest of ore and lead tubes to Macerators and furnaces. "
	.. "Tubes fill each slot by the same rules as hoppers."))
add(industry and logistics, S("*Fluid Tubes* bring lava from a Pump to Geothermal Generators, and water to "
	.. "Water Mills."))
add(storage and logistics, S("A *Storage Port* joins tubes and disks: whatever a tube brings is stored, and what its "
	.. "filter shows is handed out."))
add(links and logistics, S("Tubes fill and empty a *Linked Chest*, so items cross any distance between two workshops."))
add(links and industry, S("A *loader* keeps generators and machines working while you are away. A reactor also goes "
	.. "on heating up, so make sure that its core is stable first."))
add(links and storage, S("A *loader* beside a storage system lets the Portable Terminal reach it from anywhere."))
add(storage and industry, S("Bronze, for the Bronze Chest, comes from Classic Industry."))

local pages = {
	{
		title = S("Welcome"), items = { NAME },
		text = {
			S("This book explains the Classic mods that are enabled in this world."),
			"- " .. S("The pictures at the top are the chapters. The list on the left has the pages of one chapter."),
			"- " .. S("Below a page are the items it is about. *Click one* to see what it does and how it is made; "
				.. "click an ingredient to see how to make that."),
			"- " .. S("Use the book *on a block* of these mods to read about that block."),
			"- " .. S("A star on an ingredient means that any item of its kind will do, such as any planks."),
			"# " .. S("Where to begin"),
			industry and S("Classic Industry has a page called *First steps* that leads to your first machines.")
				or S("Look through the chapters and pick what helps you most right now."),
			S("Every recipe is also in the recipe book of the game."),
		},
	},
	{
		title = S("The Wrench"), items = { "classic_lib:wrench" },
		text = {
			S("The Wrench is for every machine and most other blocks of these mods."),
			"- " .. S("*Use* it on a face of a block to turn its front to that face."),
			"- " .. S("*Sneak and use* it to take the whole block. Its energy and settings stay with it, and what was "
				.. "inside goes to your inventory."),
			S("Take machines with the Wrench, not with a pickaxe: most break apart under a pickaxe and leave "
				.. "only their casing."),
		},
	},
}
if #together > 0 then pages[#pages + 1] = { title = S("Mods that work together"), text = together } end
guide.register("classic_lib", { title = S("The Classic mods"), icon = NAME, order = 1, pages = pages })
