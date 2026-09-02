-- Workshop preview (Lua API v2, DEC-0311): run sandboxed and scopeless by
-- Perch Studio at publish; the real renderer frames this surface's tree with
-- this demo data as the item thumbnail.
return {
    surface = surface.page,
    display = require("displays").card,
    data = {
        game = "Team Fortress 2",
        countText = "1,436,921",
        -- TF2's real square client icon - the exact URL perch.steam.artwork()
        -- produces at runtime (community_icon hash from GetItems), so the
        -- thumbnail matches what a user actually sees on the card.
        icon =
        "https://cdn.cloudflare.steamstatic.com/steamcommunity/public/images/apps/440/f568912870a4684f9ec76277a1a404dda6bab213.jpg",
        chart = { points = { 1, 8, 3, 4, 5, 8, 4, 12 }, up = true },
    },
}
