local displays = require("displays")
local M = { displays = displays }

local appid = "730"
local history = {} -- seeded from steamcharts, then live samples append

local function push(host, fields)
    host.push_data("live-player-count", fields)
end

local function push_chart(host)
    push(host, {
        chart = {
            points = history,
            up = #history < 2 or history[#history] >= history[#history - 1],
        },
    })
end

local function trim_history()
    while #history > 48 do table.remove(history, 1) end
end

local function seed_chart(host)
    host.http.get("https://steamcharts.com/app/" .. appid .. "/chart-data.json", function(status, body)
        if status ~= 200 then return end -- no seed: live samples still build the line

        local parsed = perch.json.decode(body)
        if not parsed or #parsed == 0 then return end

        history = {}
        for i = math.max(1, #parsed - 40), #parsed do
            local point = parsed[i]
            if point and point[2] then history[#history + 1] = point[2] end
        end
        push_chart(host)
    end)
end

local function poll(host)
    host.http.get("https://api.steampowered.com/ISteamUserStats/GetNumberOfCurrentPlayers/v1/?appid=" .. appid, function(status, body)
        if status ~= 200 then return end -- keep the last good number, never blank

        local parsed = perch.json.decode(body)
        local count = parsed and parsed.response and parsed.response.player_count
        if not count then return end

        history[#history + 1] = count
        trim_history()

        push(host, {
            countText = tostring(count):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""),
        })
        push_chart(host)
    end)
end

local function identify(host)
    host.http.get("https://store.steampowered.com/api/appdetails?appids=" .. appid, function(status, body)
        if status ~= 200 then return end

        local parsed = perch.json.decode(body)
        local data = parsed and parsed[appid] and parsed[appid].data
        if data then
            push(host, { game = data.name, icon = data.header_image })
        end
    end)
end

function M.on_start(host)
    host.set_presence("live-player-count", true, { game = "...", countText = "-" })
    seed_chart(host)
    identify(host)
    poll(host)
    host.timer("poll", 150000) -- 2.5 min = 24 req/h, under the 30/h per-host cap
end

function M.on_timer(host)
    poll(host)
end

function M.on_configure(host, settings)
    if settings.appid and settings.appid ~= appid then
        appid = settings.appid
        history = {}
        seed_chart(host)
        identify(host)
        poll(host)
    end
end

return M