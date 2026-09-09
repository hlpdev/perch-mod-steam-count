--!strict
-- steam-player-count - visuals: the one page card, a typed function of the
-- widget's field refs. main.luau declares the same schema (via `schema`) and
-- pushes the values; preview.luau renders this card for the Workshop thumbnail.

--- One game widget's fields. `chart` binds whole to ui.sparkline.
export type fields_t = {
	game: field_ref_t<string>,
	count_text: field_ref_t<string>,
	icon: field_ref_t<string>,
	trend: field_ref_t<boolean>,
	chart: record_ref_t<chart_record_t>,
}

--- The schema every game widget (and the preview) declares.
local function schema(): fields_t
	return {
		game = field.string(""),
		count_text = field.string("-"),
		icon = field.image(),
		trend = field.boolean(true),
		chart = field.record { points = field.numbers(), up = field.boolean(true) },
	}
end

local function card(f: fields_t): node_t
	return ui.column { gap = ui.gap.xs, flex = 1, pad = { 4, 10, 4, 10 },
		ui.row { gap = ui.gap.s, align = ui.align.center,
			-- the SQUARE Steam client icon (perch.steam.artwork - works for
			-- games that are not installed); cover-cropped defensively.
			ui.image { src = f.icon, w = 24, h = 24, radius = 6, flex = 0, fit = ui.fit.cover,
				fallback = ui.box { bg = ui.bg.well, w = 24, h = 24, radius = 6 } },
			ui.text { text = f.game, role = ui.role.h2 },
		},
		ui.text { text = f.count_text, role = ui.role.huge, size = 34, color = ui.color.accent_warm },
		ui.text { text = "players online", role = ui.role.label, color = ui.color.half },
		-- Steam's own hourly history; `up` picks the stroke colour. Hidden
		-- when the user turns the trend line off.
		ui.sparkline { points = f.chart, h = 22, flex = 0, when = f.trend },
	}
end

return {
	schema = schema,
	card = card,
}
