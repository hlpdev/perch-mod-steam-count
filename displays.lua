return {
    card = {
        type = "col",
        gap = "xs",
        flex = 1,
        pad = { 4, 10, 4, 10 },
        children = {
            {
                type = "row",
                gap = "s",
                align = "center",
                children = {
                    {
                        type = "image",
                        bind = "icon",
                        w = 46,
                        h = 22,
                        radius = 4,
                        flex = 0,
                        children = { { type = "box", bg = "well", w = 46, h = 22, radius = 4 } },
                    },
                    { type = "text", bind = "game", role = "h2" },
                },
            },
            { type = "text", bind = "countText", role = "huge", size = 34, color = "accent-warm" },
            { type = "text", value = "players online", role = "label", color = "half" },
            { type = "spark", bind = "chart", h = 22, flex = 0 },
        },
    },
}