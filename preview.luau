--!strict
-- steam-player-count - the Workshop thumbnail: pure and scopeless. Perch
-- Studio runs this through the prelude, builds the card from the field refs,
-- validates `data` against `fields` and renders it in the page chrome.
local displays = require("displays")

return {
	surface = surface.page,
	fields = displays.schema(),
	display = displays.card,
	data = {
		game = "Team Fortress 2",
		count_text = "1,436,921",
		-- TF2's real square client icon - the exact URL perch.steam.artwork
		-- hands out at runtime, so the thumbnail matches the live card.
		icon = "https://cdn.cloudflare.steamstatic.com/steamcommunity/public/images/apps/440/f568912870a4684f9ec76277a1a404dda6bab213.jpg",
		trend = true,
		chart = { points = { 1, 8, 3, 4, 5, 8, 4, 12 }, up = true },
	},
}
