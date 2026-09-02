-- steam-player-count - visuals (Lua API v2, DEC-0311): the one page card,
-- built with the ui.* vocabulary; main.lua computes the fields it binds.
return {
    card = ui.column { gap = ui.gap.xs, flex = 1, pad = { 4, 10, 4, 10 },
        ui.row { gap = ui.gap.s, align = ui.align.center,
            -- the SQUARE Steam client icon (perch.steam.artwork - works for
            -- games that are not installed); cover-cropped defensively.
            ui.image { bind = "icon", w = 24, h = 24, radius = 6, flex = 0, fit = ui.fit.cover,
                fallback = ui.box { bg = ui.bg.well, w = 24, h = 24, radius = 6 } },
            ui.text { bind = "game", role = ui.role.h2 },
        },
        ui.text { bind = "countText", role = ui.role.huge, size = 34, color = ui.color.accent_warm },
        ui.text { value = "players online", role = ui.role.label, color = ui.color.half },
        ui.sparkline { bind = "chart", h = 22, flex = 0 },
    },
}
