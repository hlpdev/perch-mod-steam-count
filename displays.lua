-- steam-player-count — visuals (Lua API v2, DEC-0311): the one page card,
-- built with the ui.* vocabulary; main.lua computes the fields it binds.
return {
	card = ui.col { gap = ui.gap.xs, flex = 1, pad = { 4, 10, 4, 10 },
		ui.row { gap = ui.gap.s, align = ui.align.center,
			ui.image { bind = "icon", w = 46, h = 22, radius = 4, flex = 0,
				fallback = ui.box { bg = ui.bg.well, w = 46, h = 22, radius = 4 } },
			ui.text { bind = "game", role = ui.role.h2 },
		},
		ui.text { bind = "countText", role = ui.role.huge, size = 34, color = ui.color.accent_warm },
		ui.text { value = "players online", role = ui.role.label, color = ui.color.half },
		ui.spark { bind = "chart", h = 22, flex = 0 },
	},
}
