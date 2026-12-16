-- OmniShell settings for the workspace bar. Only deviations from the bundled
-- default profile live here. See readme.md, one folder up.
return {
    profile = "default",
    profiles = {
        default = {
            -- The shell profile takes the bar colors from its theme and ignores
            -- settings.luau's workspaceBar colors, so the accent has to be set here
            workspaceBar = {
                accentColor = { red = 254 / 255, green = 128 / 255, blue = 25 / 255, alpha = 1 }, -- bright_orange #fe8019
                -- accentColor = { red = 250 / 255, green = 189 / 255, blue = 47 / 255, alpha = 1 }, -- alternative: bright_yellow #fabd2f (Zellij frame)
                -- No textColor: with it set, every workspace number and the Apple symbol use it,
                -- and the active number loses the accent color
            },
        },
    },
}
