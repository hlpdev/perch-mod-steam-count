-- Workshop preview (Lua API v2, DEC-0311): run sandboxed and scopeless by
-- Perch Studio at publish; the real renderer frames this surface's tree with
-- this demo data as the item thumbnail.
return {
	surface = surface.page,
	display = require("displays").card,
	data = {
		game = "Team Fortress 2",
		countText = "1,436,921",
		-- TF2's real square client icon (Steam CDN, stable hash)
		icon = "https://cdn.cloudflare.steamstatic.com/steamcommunity/public/images/apps/440/e3f595a92552da3d664ad00277fad2107345f743.jpg",
		chart = { points = { 1, 8, 3, 4, 2, 8, 4, 12 }, up = true },
	},
}
