--!strict
-- steam-player-count - live player counts for the Steam games you pick,
-- one widget per game. Every Steam lookup is a callback: a cached answer
-- calls back at once, a fresh one when it lands.

local displays = require("displays")

--- One row of the `games` list, as on_configure delivers it.
type game_row_t = { appid: string? }
--- What on_configure delivers: the declared settings, by key.
type settings_t = { games: { game_row_t }?, trend: boolean? }
--- The chart record a push carries (what ui.sparkline reads).
type chart_t = { points: { number }, up: boolean }
--- What a push carries: the same keys as the schema, as plain values.
type payload_t = { game: string?, count_text: string?, icon: string?, trend: boolean?, chart: chart_t? }
--- One tracked game: its widget and the whole of its current data.
type tracked_t = { w: widget_t<displays.fields_t>, data: payload_t }

perch.settings.declare {
	__order = { "games", "trend" },
	games = settings.list("Games", {
		add_label = "Add game",
		item = { appid = settings.game("Game") },
	}),
	trend = settings.toggle("Show the trend line", { default = true }),
}

local games: { [string]: tracked_t } = {}
local trend: boolean = true
local started: boolean = false

local function chart_of(history: { number }): chart_t
	local n = #history
	return { points = history, up = n < 2 or history[n] >= history[n - 1] }
end

-- Merge a partial update into the game's data and show it. Before on_start a
-- present carries the whole state (the boot on_configure runs first); after
-- it, a push of just the change is enough.
local function apply(appid: string, delta: payload_t)
	local g = games[appid]
	if not g then
		return -- a game the user removed
	end
	for k, v in pairs(delta) do
		(g.data :: any)[k] = v
	end
	if started then
		g.w:push(delta)
	else
		g.w:present(g.data)
	end
end

local function new_widget(appid: string, name: string): widget_t<displays.fields_t>
	local w = widget.new {
		id = "g" .. appid,
		label = name,
		urgency = urgency.ambient,
		fields = displays.schema(),
	}
	w:preview {
		game = name,
		count_text = "1,436,921",
		icon = "",
		trend = true,
		chart = { points = { 1, 8, 3, 4, 2, 8, 4, 12 }, up = true },
	}
	w:place(surface.page, displays.card)
	w:register()
	return w
end

-- The answers. Each ignores a game the user has removed meanwhile.
local function on_count(pc: steam_player_count_t)
	apply(pc.appid, { count_text = perch.text.number(pc.count) })
end

local function on_history(h: steam_player_history_t)
	apply(h.appid, { chart = chart_of(h.points) })
end

local function on_artwork(art: steam_artwork_t)
	-- The genuine square icon: it lands for games we do NOT have installed too.
	if art.icon ~= "" then
		apply(art.appid, { icon = art.icon })
	end
end

local function on_app_info(info: steam_app_info_t)
	local g = games[info.appid]
	if g and info.name ~= "" and info.name ~= g.data.game then
		-- The widget's NAME (Layout gallery, priority stack) follows the
		-- store's title; a relabel keeps its placements.
		g.w:relabel(info.name)
		apply(info.appid, { game = info.name })
	end
end

local function add_game(appid: string)
	local placeholder = "App " .. appid
	games[appid] = {
		w = new_widget(appid, placeholder),
		data = { game = placeholder, count_text = "-", icon = "", trend = trend, chart = chart_of({}) },
	}
	games[appid].w:present(games[appid].data)
	-- app_info answers at once with what the local library knows; for a game
	-- that is not installed the store's title lands later on on_app_info.
	perch.steam.app_info(appid, on_app_info)
	perch.steam.artwork(appid, on_artwork)
	perch.steam.player_history(appid, on_history)
	perch.steam.player_count(appid, on_count)
end

local function remove_game(appid: string)
	local g = games[appid]
	if g then
		g.w:remove()
	end
	games[appid] = nil
end

perch.on_configure:connect(function(s: settings_t)
	trend = s.trend ~= false
	local want: { [string]: boolean } = {}
	for _, row in ipairs(s.games or {}) do
		if row.appid ~= nil and row.appid ~= "" then
			want[row.appid] = true
		end
	end
	for appid in pairs(want) do
		if not games[appid] then
			add_game(appid)
		end
	end
	for appid in pairs(games) do
		if not want[appid] then
			remove_game(appid)
		end
	end
	for appid, g in pairs(games) do
		if g.data.trend ~= trend then
			apply(appid, { trend = trend })
		end
	end
end)

-- The store's answer for a game the local library did not know.
perch.steam.on_app_info:connect(on_app_info)

-- perch floors Steam fetches at 60 s per game and refreshes the history
-- hourly at most, so polling faster than this gains nothing.
local poll = timer.new(150 * 1000)
poll.on_fire:connect(function()
	for appid in pairs(games) do
		perch.steam.player_count(appid, on_count)
		perch.steam.player_history(appid, on_history)
	end
end)

perch.on_start:connect(function()
	started = true
	poll:start()
end)
