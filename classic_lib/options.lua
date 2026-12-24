-- What each player can set for themselves, such as how loud machines are. One window with
-- a tab for every mod, opened by a button in the inventory or with /classic_options.
-- Settings of the whole server stay in settingtypes.txt.
local S = core.get_translator("classic_lib")
local F = core.formspec_escape
local compat, window = classic_lib.compat, classic_lib.window

local options = { sections = {} }
classic_lib.options = options

local FORM, BUTTON = "classic_lib:options", "classic_lib_options"
local KEPT = "classic_options:" -- start of the names in the player's metadata

local known = {} -- mod -> id -> option

--[[ Adds the tab of a mod. def:
  title, order          where it stands among the others
  icon                  an item or a picture
  changed(player, id)   optional; called after the player changed something
  pages                 list of { title, text, options }; a long page is cut into several
    text                optional; lines above the options
    options             list of
      kind              "percent": a slider; "toggle": on or off; "choice": a list
      id, label         the id is kept with the player, so do not change it
      icon, tooltip     optional
      default           value at first
      min, max          of a percent
      choices           of a choice: list of { value, label }
      try(player)       optional; a button to hear or see what was chosen
      get(player), set(player, value)  optional; for what the mod keeps by itself
      available(player) optional; without it the option is hidden ]]
function options.register(mod, def)
	def.id = mod
	options.sections[#options.sections + 1] = def
	table.sort(options.sections, function(a, b) return a.order < b.order end)
	known[mod] = {}
	for _, page in ipairs(def.pages) do
		for _, option in ipairs(page.options) do
			assert(not known[mod][option.id], "two options are called " .. option.id)
			known[mod][option.id] = option
		end
	end
end

-- An option for how loud something is, in percent. more: other fields of it.
function options.volume(id, label, more)
	local option = { kind = "percent", id = id, label = label, min = 0, max = 150, default = 100 }
	for field, value in pairs(more or {}) do option[field] = value end
	return option
end

----------------------------------------------------------------------- values

local function key(mod, id) return KEPT .. mod .. ":" .. id end

-- The value this text stands for, or nil.
local function parse(option, text)
	if option.kind == "percent" then
		local value = tonumber(text)
		if not value or value ~= value then return nil end
		return math.max(option.min, math.min(option.max, math.floor(value)))
	elseif option.kind == "toggle" then
		return text == "true" or text ~= "false" and nil
	end
	for _, choice in ipairs(option.choices) do
		if tostring(choice.value) == text then return choice.value end
	end
end

function options.get(player, mod, id)
	local option = known[mod][id]
	if option.get then return option.get(player) end
	local kept = player:get_meta():get_string(key(mod, id))
	local value
	if kept ~= "" then value = parse(option, kept) end
	if value == nil then return option.default end
	return value
end

function options.set(player, mod, id, value)
	local option = known[mod][id]
	if option.set then
		option.set(player, value)
	else
		player:get_meta():set_string(key(mod, id), value == option.default and "" or tostring(value))
	end
end

-- How loud these volumes make a sound together, 1 being normal.
function options.loudness(player, mod, ids)
	local share = 1
	for _, id in ipairs(ids) do share = share * options.get(player, mod, id) / 100 end
	return share
end

-- Plays a short sound at def.pos as loud as each player wants it. ids: volumes of the mod.
function options.play(sound, def, mod, ids)
	local near, changed = {}, false
	for _, player in ipairs(core.get_connected_players()) do
		if vector.distance(player:get_pos(), def.pos) <= def.max_hear_distance then
			local share = options.loudness(player, mod, ids)
			near[#near + 1] = { player:get_player_name(), share }
			changed = changed or share ~= 1
		end
	end
	if not changed then return core.sound_play(sound, def, true) end
	for _, listener in ipairs(near) do
		if listener[2] > 0 then
			local own = table.copy(def)
			own.to_player, own.gain = listener[1], def.gain * listener[2]
			core.sound_play(sound, own, true)
		end
	end
end

--------------------------------------------------------------------- drawing

local WIDTH, HEIGHT = 17.5, 12.5
local LEFT, TOP = 5.6, 1.75 -- of the panel
local PANEL_W, PANEL_H = WIDTH - LEFT - 0.375, HEIGHT - TOP - 0.375
local PAD, ROW, LINE = 0.4, 1.42, 0.5
local EDGE, PANEL, STRIPE = "#457290ff", "#1d2a36ff", "#2a3b4aff"
local TEXT, SOFT, ACCENT = "#eef4f8", "#a9bccb", "#ffd75e"

local states = {} -- player name -> { tab, page }

local function text(x, y, color, line) return ("label[%s,%s;%s]"):format(x, y, F(core.colorize(color, line))) end

local function button(x, y, w, h, name, label, tooltip)
	return ("button[%s,%s;%s,%s;%s;%s]"):format(x, y, w, h, F(name), F(label))
		.. (tooltip and ("tooltip[%s;%s]"):format(F(name), F(tooltip)) or "")
end

-- All numbers of a slider below each other. A window over them moves with the slider, so
-- that the number follows the hand without a word from the server.
local strips = {}
local function strip(min, max)
	local name = min .. " " .. max
	if not strips[name] then
		local lines = {}
		for value = 0, max - min do lines[value + 1] = S("@1%", min + value) end
		strips[name] = F(core.colorize(ACCENT, table.concat(lines, "\n")))
	end
	return strips[name]
end

local draw = {}

function draw.percent(option, name, value, x, y, w)
	local slider = x + 0.8
	local slider_w = w - 1.6 - (option.try and 1.75 or 0)
	return ("scrollbaroptions[min=%d;max=%d;smallstep=1;largestep=10;thumbsize=%d;arrows=hide]"):format(
			option.min, option.max, math.max(1, math.floor((option.max - option.min) / 12)))
		.. ("scrollbar[%s,%s;%s,0.7;horizontal;%s;%d]"):format(slider, y + 0.55, slider_w, F(name), value)
		.. ("scroll_container[%s,%s;1.5,%s;%s;vertical;%s]label[0,%s;%s]scroll_container_end[]"):format(
			slider + slider_w - 0.9, y, LINE, F(name), LINE, LINE / 2 - option.min * LINE, strip(option.min, option.max))
		.. button(x, y + 0.55, 0.7, 0.7, name .. ":less", "−", S("1% less"))
		.. button(slider + slider_w + 0.1, y + 0.55, 0.7, 0.7, name .. ":more", "+", S("1% more"))
		.. (option.try and button(x + w - 1.6, y + 0.55, 1.6, 0.7, name .. ":try", S("Listen")) or "")
end

function draw.toggle(_, name, value, x, y, w)
	return ("style[%s:switch;bgcolor=%s;textcolor=%s]"):format(F(name), value and "#58b04c" or "#7c8790", TEXT)
		.. button(x + w - 2.4, y + 0.35, 2.4, 0.75, name .. ":switch", value and S("On") or S("Off"))
end

function draw.choice(option, name, value, x, y, w)
	local labels, selected = {}, 1
	for i, choice in ipairs(option.choices) do
		labels[i] = F(choice.label)
		if choice.value == value then selected = i end
	end
	return ("dropdown[%s,%s;4,0.75;%s:pick;%s;%d;true]"):format(x + w - 4, y + 0.35, F(name),
		table.concat(labels, ","), selected)
end

local function draw_option(player, mod, option, x, y, w)
	local name, left = mod .. ":" .. option.id, x
	local out = {}
	if option.icon then
		out[1] = ("%s[%s,%s;1.05,1.05;%s]"):format(
			option.icon:find("%.png$") and "image" or "item_image", x, y + 0.17, F(option.icon))
		left = x + 1.35
	end
	out[#out + 1] = text(left, y + (option.kind == "percent" and 0.25 or 0.72), TEXT, option.label)
	if option.tooltip then
		out[#out + 1] = ("tooltip[%s,%s;%s,%s;%s]"):format(x, y, w / 2, 0.5, F(option.tooltip))
	end
	out[#out + 1] = draw[option.kind](option, name, options.get(player, mod, option.id), left, y, x + w - left)
	return table.concat(out)
end

-- The pages of a section as this player gets them: only what is available, and no page
-- longer than the panel.
local function pages_of(player, section)
	local pages = {}
	for _, page in ipairs(section.pages) do
		local parts, room = {}, 0
		for _, option in ipairs(page.options) do
			if not option.available or option.available(player) then
				if room < 1 then
					local above = #parts == 0 and page.text and #page.text * LINE + 0.2 or 0
					parts[#parts + 1] = { title = page.title, text = #parts == 0 and page.text or {}, options = {} }
					room = math.floor((PANEL_H - 2 * PAD - 1 - above) / ROW)
				end
				table.insert(parts[#parts].options, option)
				room = room - 1
			end
		end
		for i, part in ipairs(parts) do
			if #parts > 1 then part.title = S("@1 (@2 of @3)", page.title, i, #parts) end
			pages[#pages + 1] = part
		end
	end
	return pages
end

local function build(player, state)
	local section = options.sections[state.tab]
	local pages = pages_of(player, section)
	state.page = math.max(1, math.min(state.page, #pages))
	local page = pages[state.page] or { title = section.title, text = { S("Nothing to set here.") }, options = {} }

	local out = { window.size(WIDTH, HEIGHT) }
	for i, other in ipairs(options.sections) do
		local x, id = 0.375 + (i - 1) * 1.15, "tab_" .. i
		if i == state.tab then out[#out + 1] = ("box[%s,0.27;1.21,1.21;#f0b429ff]"):format(x - 0.055) end
		out[#out + 1] = ("%s[%s,0.35;1.05,1.05;%s;%s;]tooltip[%s;%s]"):format(
			other.icon:find("%.png$") and "image_button" or "item_image_button", x + 0.025, F(other.icon), id,
			id, F(other.title))
	end
	out[#out + 1] = window.label(0.375 + #options.sections * 1.15 + 0.3, 0.88, section.title)
	out[#out + 1] = window.label(WIDTH - 5.6, 0.88, S("These options are only yours."))

	local titles = {}
	for i, other in ipairs(pages) do titles[i] = F(other.title) end
	out[#out + 1] = ("textlist[0.375,%s;%s,%s;pages;%s;%d;false]"):format(TOP, LEFT - 0.575, PANEL_H,
		table.concat(titles, ","), state.page)
	out[#out + 1] = ("box[%s,%s;%s,%s;%s]box[%s,%s;%s,%s;%s]"):format(LEFT, TOP, PANEL_W, PANEL_H, EDGE,
		LEFT + 0.08, TOP + 0.08, PANEL_W - 0.16, PANEL_H - 0.16, PANEL)

	local x, y, w = LEFT + PAD, TOP + PAD, PANEL_W - 2 * PAD
	out[#out + 1] = "style_type[label;font=bold;font_size=*1.5]" .. text(x, y + 0.3, TEXT, page.title)
		.. "style_type[label;font=normal;font_size=*1]"
	local resets = false
	for _, option in ipairs(page.options) do resets = resets or option.default ~= nil end
	if resets then out[#out + 1] = button(x + w - 3.2, y - 0.05, 3.2, 0.75, "reset", S("Default values")) end
	y = y + 1
	for _, line in ipairs(page.text or {}) do
		out[#out + 1] = text(x, y + LINE / 2 - 0.1, SOFT, line)
		y = y + LINE
	end
	if #(page.text or {}) > 0 then y = y + 0.2 end
	for i, option in ipairs(page.options) do
		if i % 2 == 1 then
			out[#out + 1] = ("box[%s,%s;%s,%s;%s]"):format(x - 0.15, y, w + 0.3, ROW, STRIPE)
		end
		out[#out + 1] = draw_option(player, section.id, option, x, y + 0.03, w)
		y = y + ROW
	end
	return table.concat(out), page
end

function options.show(player)
	local viewer = player:get_player_name()
	states[viewer] = states[viewer] or { tab = 1, page = 1 }
	window.show(player, FORM, (build(player, states[viewer])))
end

---------------------------------------------------------------------- buttons

local function change(player, section, option, value)
	if value == nil or value == options.get(player, section.id, option.id) then return end
	options.set(player, section.id, option.id, value)
	if section.changed then section.changed(player, option.id) end
end

-- Returns true if the window has to be drawn again.
local function pressed(player, section, page, fields)
	-- Buttons first: the fields then also have every slider and list as they are now.
	if fields.reset then
		for _, option in ipairs(page.options) do
			if option.default ~= nil then change(player, section, option, option.default) end
		end
		return true
	end
	for _, option in ipairs(page.options) do
		local name = section.id .. ":" .. option.id
		local value = options.get(player, section.id, option.id)
		if option.kind == "percent" and (fields[name .. ":less"] or fields[name .. ":more"]) then
			change(player, section, option, parse(option, value + (fields[name .. ":more"] and 1 or -1)))
			return true
		elseif option.kind == "toggle" and fields[name .. ":switch"] then
			change(player, section, option, not value)
			return true
		elseif option.try and fields[name .. ":try"] then
			option.try(player)
			return false
		end
	end
	for _, option in ipairs(page.options) do
		local name = section.id .. ":" .. option.id
		local event = option.kind == "percent" and fields[name] and core.explode_scrollbar_event(fields[name])
		if event and event.type == "CHG" then
			change(player, section, option, parse(option, event.value))
		elseif option.kind == "choice" and fields[name .. ":pick"] then
			local choice = option.choices[tonumber(fields[name .. ":pick"])]
			change(player, section, option, choice and choice.value)
		end
	end
	return false
end

core.register_on_player_receive_fields(function(player, formname, fields)
	if formname == "" and fields[BUTTON] then
		options.show(player)
		return true
	end
	if formname ~= FORM then return end
	local state = states[player:get_player_name()]
	if not state then return true end
	for i in ipairs(options.sections) do
		if fields["tab_" .. i] then
			state.tab, state.page = i, 1
			options.show(player)
			return true
		end
	end
	local section = options.sections[state.tab]
	local list = fields.pages and core.explode_textlist_event(fields.pages)
	if list and list.type == "CHG" then
		state.page = list.index
		options.show(player)
		return true
	end
	local page = pages_of(player, section)[state.page]
	if page and pressed(player, section, page, fields) then options.show(player) end
	return true
end)
core.register_on_leaveplayer(function(player) states[player:get_player_name()] = nil end)

compat.add_inventory_button(function()
	if #options.sections == 0 then return "" end
	-- Free space beside the picture of the player, above the button of Classic Fullbright.
	return ("image_button[5.375,1.625;1,1;classic_lib_options.png;%s;]tooltip[%s;%s]"):format(
		BUTTON, BUTTON, F(S("Options of the Classic mods")))
end)

core.register_chatcommand("classic_options", {
	description = S("Opens your options of the Classic mods, such as the volume of machines"),
	func = function(name)
		local player = core.get_player_by_name(name)
		if not player then return false, S("You have to be in the game.") end
		if #options.sections == 0 then return false, S("No mod here has options.") end
		options.show(player)
		return true
	end,
})
