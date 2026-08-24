local displays = require("displays")

perch.settings_declare({
	{
		key = "games",
		label = "Games",
		kind = "list",
		add_label = "Add game",
		item = { { key = "appid", kind = "game", label = "Game" } },
	},
	{ key = "trend", label = "Show the trend line", kind = "toggle", default = true },
})

local M = {}
local games = {} -- appid -> { history = {n, …} }
local trend = true

local function widget_id(appid)
	return "g" .. appid
end

local function format_count(n)
	local s = tostring(n)
	return s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
end

local function push_chart(host, appid)
	local g = games[appid]
	if not g then
		return
	end
	local h = g.history
	host.push_data(widget_id(appid), {
		chart = trend and { points = h, up = #h < 2 or h[#h] >= h[#h - 1] } or { points = {}, up = true },
	})
end

local function add_game(host, appid)
	local info = perch.steam.app_info(appid) -- local name/icon now; store details arrive as on_steam
	local name = (info and info.name ~= "") and info.name or ("App " .. appid)
	perch.widget_add({
		id = widget_id(appid),
		label = name,
		urgency = "ambient",
		contexts = { expanded = { display = "card" } },
		preview = {
			game = name,
			countText = "1,436,921",
			icon = info and info.icon or "",
			chart = { points = { 1, 8, 3, 4, 2, 8, 4, 12 }, up = true },
		},
	})
	games[appid] = { history = {} }
	host.set_presence(widget_id(appid), true, { game = name, countText = "-", icon = info and info.icon or "" })
	-- The trend line comes from Steam's own history (perch.steam.player_history),
	-- not from samples we collect ourselves; the live count rides on top.
	local hist = perch.steam.player_history(appid) -- cached, or nil + a fetch → on_steam
	if hist then
		games[appid].history = hist.points
	end
	local pc = perch.steam.player_count(appid) -- cached value, or nil + a fetch → on_steam
	if pc then
		host.push_data(widget_id(appid), { countText = format_count(pc.count) })
	end
	push_chart(host, appid)
end

local function remove_game(appid)
	perch.widget_remove(widget_id(appid))
	games[appid] = nil
end

function M.on_configure(host, settings)
	trend = settings.trend ~= false
	local want = {}
	for _, row in ipairs(settings.games or {}) do
		if row.appid and row.appid ~= "" then
			want[row.appid] = true
		end
	end
	for appid in pairs(want) do
		if not games[appid] then
			add_game(host, appid)
		end
	end
	for appid in pairs(games) do
		if not want[appid] then
			remove_game(appid)
		end
	end
	for appid in pairs(games) do
		push_chart(host, appid)
	end
end

function M.on_start(host)
	host.timer("poll", 150000) -- perch floors Steam fetches at 60 s per game anyway
end

function M.on_timer(host, name)
	for appid in pairs(games) do
		perch.steam.player_count(appid)
		perch.steam.player_history(appid) -- perch refreshes it hourly at most
	end
end

function M.on_steam(host, ev)
	local g = games[ev.appid or ""]
	if not g then
		return
	end
	if ev.kind == "player_count" then
		host.push_data(widget_id(ev.appid), { countText = format_count(ev.count) })
	elseif ev.kind == "player_history" then
		g.history = ev.points
		push_chart(host, ev.appid)
	elseif ev.kind == "app_info" then
		host.push_data(widget_id(ev.appid), { game = ev.name, icon = ev.header ~= "" and ev.header or ev.icon })
		-- The widget's NAME (Layout gallery, priority stack) follows the
		-- store's title: widget_add is an upsert, placements survive.
		perch.widget_add({
			id = widget_id(ev.appid),
			label = ev.name,
			urgency = "ambient",
			contexts = { expanded = { display = "card" } },
			preview = {
				game = ev.name,
				countText = "1,436,921",
				icon = ev.header,
				chart = { points = { 1, 8, 3, 4, 2, 8, 4, 12 }, up = true },
			},
		})
	end
end

return {
	displays = displays,
	on_configure = M.on_configure,
	on_start = M.on_start,
	on_timer = M.on_timer,
	on_steam = M.on_steam,
}
