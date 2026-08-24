-- Steam Player Count: one widget per game the user adds in Settings.
-- Everything Steam comes through perch.steam (scope "steam") — no
-- net.http scopes at all. Widgets are created and removed on the fly
-- (perch.widget_add / widget_remove) as the games list changes.
local displays = require("displays")

perch.settings_declare({
    { key = "games", label = "Games", kind = "list", add_label = "Add game",
      item = { { key = "appid", kind = "game", label = "Game" } } },
    { key = "trend", label = "Show the trend line", kind = "toggle", default = true },
})

local M = {}
local games = {}   -- appid -> { history = {n, …} }
local trend = true

local function widget_id(appid) return "g" .. appid end

local function format_count(n)
    local s = tostring(n)
    return s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
end

local function push_chart(host, appid)
    local g = games[appid]
    if not g then return end
    local h = g.history
    host.push_data(widget_id(appid), {
        chart = trend and { points = h, up = #h < 2 or h[#h] >= h[#h - 1] } or { points = {}, up = true },
    })
end

local function add_game(host, appid)
    local info = perch.steam.app_info(appid)   -- local name/icon now; store details arrive as on_steam
    local name = (info and info.name ~= "") and info.name or ("App " .. appid)
    perch.widget_add({
        id = widget_id(appid), label = name, urgency = "ambient",
        contexts = { expanded = { display = "card" } },
        preview = { game = name, countText = "1,436,921", icon = info and info.icon or "",
                    chart = { points = { 1, 8, 3, 4, 2, 8, 4, 12 }, up = true } },
    })
    games[appid] = { history = {} }
    host.set_presence(widget_id(appid), true, { game = name, countText = "-", icon = info and info.icon or "" })
    local pc = perch.steam.player_count(appid)   -- cached value, or nil + a fetch → on_steam
    if pc then
        games[appid].history[1] = pc.count
        host.push_data(widget_id(appid), { countText = format_count(pc.count) })
        push_chart(host, appid)
    end
end

local function remove_game(appid)
    perch.widget_remove(widget_id(appid))
    games[appid] = nil
end

function M.on_configure(host, settings)
    trend = settings.trend ~= false
    local want = {}
    for _, row in ipairs(settings.games or {}) do
        if row.appid and row.appid ~= "" then want[row.appid] = true end
    end
    for appid in pairs(want) do
        if not games[appid] then add_game(host, appid) end
    end
    for appid in pairs(games) do
        if not want[appid] then remove_game(appid) end
    end
    for appid in pairs(games) do push_chart(host, appid) end
end

function M.on_start(host)
    host.timer("poll", 150000)   -- perch floors Steam fetches at 60 s per game anyway
end

function M.on_timer(host, name)
    for appid in pairs(games) do perch.steam.player_count(appid) end
end

function M.on_steam(host, ev)
    local g = games[ev.appid or ""]
    if not g then return end
    if ev.kind == "player_count" then
        g.history[#g.history + 1] = ev.count
        while #g.history > 48 do table.remove(g.history, 1) end
        host.push_data(widget_id(ev.appid), { countText = format_count(ev.count) })
        push_chart(host, ev.appid)
    elseif ev.kind == "app_info" then
        host.push_data(widget_id(ev.appid), { game = ev.name, icon = ev.header ~= "" and ev.header or ev.icon })
        -- The widget's NAME (Layout gallery, priority stack) follows the
        -- store's title: widget_add is an upsert, placements survive.
        perch.widget_add({
            id = widget_id(ev.appid), label = ev.name, urgency = "ambient",
            contexts = { expanded = { display = "card" } },
            preview = { game = ev.name, countText = "1,436,921", icon = ev.header,
                        chart = { points = { 1, 8, 3, 4, 2, 8, 4, 12 }, up = true } },
        })
    end
end

return { displays = displays, on_configure = M.on_configure, on_start = M.on_start,
         on_timer = M.on_timer, on_steam = M.on_steam }
