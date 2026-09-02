-- steam-player-count - live player counts for the Steam games you pick,
-- one widget per game (Lua API v2, DEC-0311).

local displays = require("displays")

perch.settings.declare {
    settings.list("games", "Games", {
        add_label = "Add game",
        item = { settings.game("appid", "Game") },
    }),
    settings.toggle("trend", "Show the trend line", { default = true }),
}

local games = {} -- appid -> { w = widget handle, history = {n, …} }
local trend = true

local function push_chart(appid)
    local g = games[appid]
    if not g then
        return
    end
    local h = g.history
    g.w:push({
        chart = trend and { points = h, up = #h < 2 or h[#h] >= h[#h - 1] } or { points = {}, up = true },
    })
end

-- register() is an upsert: re-registering with the store's title keeps
-- placements (Layout gallery, priority stack) and refreshes the label.
local function register_widget(appid, name, icon)
    local w = widget.new { id = "g" .. appid, label = name, urgency = urgency.ambient }
    w:place(surface.page, displays.card)
    w:preview({
        game = name,
        countText = "1,436,921",
        icon = icon or "",
        chart = { points = { 1, 8, 3, 4, 2, 8, 4, 12 }, up = true },
    })
    w:register()
    return w
end

local function add_game(appid)
    local info = perch.steam.app_info(appid) -- local name now; the store title arrives on on_app_info
    local name = (info and info.name ~= "") and info.name or ("App " .. appid)
    -- The SQUARE client icon for ANY game, installed or not (perch DEC-0314):
    -- one keyless GetItems lookup, cached; a miss lands as kind="art".
    local art = perch.steam.artwork(appid)
    local icon = art and art.icon or ""
    local w = register_widget(appid, name, icon)
    games[appid] = { w = w, history = {} }
    w:present({ game = name, countText = "-", icon = icon })
    -- The trend line comes from Steam's own history (perch.steam.player_history),
    -- not from samples we collect ourselves; the live count rides on top.
    local hist = perch.steam.player_history(appid) -- cached, or nil + a fetch → on_player_history
    if hist then
        games[appid].history = hist.points
    end
    local pc = perch.steam.player_count(appid) -- cached value, or nil + a fetch → on_player_count
    if pc then
        w:push({ countText = perch.text.number(pc.count) })
    end
    push_chart(appid)
end

local function remove_game(appid)
    local g = games[appid]
    if g then
        g.w:remove()
    end
    games[appid] = nil
end

perch.on_configure:connect(function(s)
    trend = s.trend ~= false
    local want = {}
    for _, row in ipairs(s.games or {}) do
        if row.appid and row.appid ~= "" then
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
    for appid in pairs(games) do
        push_chart(appid)
    end
end)

local poll = timer.new(150000) -- perch floors Steam fetches at 60 s per game anyway
poll.on_fire:connect(function()
    for appid in pairs(games) do
        perch.steam.player_count(appid)
        perch.steam.player_history(appid) -- perch refreshes it hourly at most
    end
end)

-- A signal per event (perch DEC-0317): no switching on a `kind` string.
local function tracked(appid)
    return games[appid or ""]
end

perch.steam.on_player_count:connect(function(ev)
    local g = tracked(ev.appid)
    if g then
        g.w:push({ countText = perch.text.number(ev.count) })
    end
end)

perch.steam.on_player_history:connect(function(ev)
    local g = tracked(ev.appid)
    if g then
        g.history = ev.points
        push_chart(ev.appid)
    end
end)

perch.steam.on_artwork:connect(function(ev)
    -- The genuine square icon landed - it works for games we do NOT have
    -- installed, which is the whole point of DEC-0314.
    local g = tracked(ev.appid)
    if g then
        g.icon = ev.icon
        g.w:push({ icon = ev.icon })
    end
end)

perch.steam.on_app_info:connect(function(ev)
    local g = tracked(ev.appid)
    if g then
        g.w:push({ game = ev.name })
        -- The widget's NAME (Layout gallery, priority stack) follows the
        -- store's title: register() is an upsert, so placements survive.
        g.w = register_widget(ev.appid, ev.name, g.icon or "")
    end
end)

perch.on_start:connect(function()
    poll:start()
end)
