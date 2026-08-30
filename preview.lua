-- Workshop preview (Lua API v2, DEC-0311): run sandboxed and scopeless by
-- Perch Studio at publish; the real renderer frames this surface's tree with
-- this demo data as the item thumbnail.
return {
	surface = surface.page,
	display = require("displays").card,
	data = {
		game = "Team Fortress 2",
		countText = "1,436,921",
		icon = "",
		chart = { points = { 1, 8, 3, 4, 2, 8, 4, 12 }, up = true },
	},
}
