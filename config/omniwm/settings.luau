--!strict
-- Only deviations from OmniWM's defaults live here. Every deviation and the
-- reason for it is in readme.md, next to this file.
local settings: OmniWMSettings = {
    appRules = {
        -- Pinned to the laptop workspaces (6 and 7 sit on the secondary monitor). ForAllWindows:
        -- without it only the first window is moved, and apps like Discord open a splash first
        { bundleId = "com.hnc.Discord", assignToWorkspace = "6", assignToWorkspaceForAllWindows = true, minHeight = 500, minWidth = 800 },
        { bundleId = "com.tinyspeck.slackmacgap", assignToWorkspace = "6", assignToWorkspaceForAllWindows = true },
        { bundleId = "com.apple.MobileSMS", assignToWorkspace = "6", assignToWorkspaceForAllWindows = true, minHeight = 320, minWidth = 660 },
        { bundleId = "com.spotify.client", assignToWorkspace = "7", assignToWorkspaceForAllWindows = true, minHeight = 600, minWidth = 800 },

        -- Minimum window sizes, carried over from the previous config
        { bundleId = "com.openai.codex", minHeight = 600, minWidth = 800 },
        { bundleId = "com.eltima.cmd1.pro.mas", minHeight = 550, minWidth = 950 },
        { bundleId = "com.google.Chrome", minHeight = 375, minWidth = 500 },
        { bundleId = "dev.zed.Zed", minHeight = 240, minWidth = 360 },
        { bundleId = "com.apple.Safari", minHeight = 220, minWidth = 574 },
        { bundleId = "app.zen-browser.zen", minHeight = 495, minWidth = 500 },
        { bundleId = "org.mozilla.firefox", minHeight = 120, minWidth = 500 },
        { bundleId = "company.thebrowser.dia", minHeight = 420, minWidth = 500 },
        { bundleId = "com.mitchellh.ghostty", minHeight = 48, minWidth = 90 },
        { bundleId = "com.microsoft.Outlook", minHeight = 650, minWidth = 930 },
    },

    -- Gruvbox, same orange as the workspace bar accent
    borders = {
        color = { red = 254 / 255, green = 128 / 255, blue = 25 / 255, alpha = 1 }, -- bright_orange #fe8019
        -- color = { red = 250 / 255, green = 189 / 255, blue = 47 / 255, alpha = 1 }, -- alternative: bright_yellow #fabd2f (Zellij frame)
        -- Focused floating window, so it stands out from tiled ones
        floatingColor = { red = 142 / 255, green = 192 / 255, blue = 124 / 255, alpha = 1 }, -- bright_aqua #8ec07c
    },

    -- Default not confirmed; the previous config had it on
    overview = {
        enabled = true,
    },

    -- Tinycast covers applications and files
    commandPalette = {
        searchedModes = { "windows", "commands", "menu" },
    },

    -- Built-in default is niri; set explicitly because the previous config said dwindle
    general = {
        defaultLayoutType = "niri",
    },

    -- OmniWM uses ONLY the hotkeys listed here when this table is present:
    -- every key we want must be listed, defaults included. Changed from the
    -- defaults: focus.*, move.*, toggleWorkspaceLayout, toggleOverview, toggleQuakeTerminal,
    -- toggleFocusedWindowFloating. See readme.md.
    hotkeys = {
        { id = "switchWorkspace.0", binding = "Option+1" },
        { id = "moveToWorkspace.0", binding = "Option+Shift+1" },
        { id = "switchWorkspace.1", binding = "Option+2" },
        { id = "moveToWorkspace.1", binding = "Option+Shift+2" },
        { id = "switchWorkspace.2", binding = "Option+3" },
        { id = "moveToWorkspace.2", binding = "Option+Shift+3" },
        { id = "switchWorkspace.3", binding = "Option+4" },
        { id = "moveToWorkspace.3", binding = "Option+Shift+4" },
        { id = "switchWorkspace.4", binding = "Option+5" },
        { id = "moveToWorkspace.4", binding = "Option+Shift+5" },
        { id = "switchWorkspace.5", binding = "Option+6" },
        { id = "moveToWorkspace.5", binding = "Option+Shift+6" },
        { id = "switchWorkspace.6", binding = "Option+7" },
        { id = "moveToWorkspace.6", binding = "Option+Shift+7" },
        { id = "switchWorkspace.7", binding = "Option+8" },
        { id = "moveToWorkspace.7", binding = "Option+Shift+8" },
        { id = "switchWorkspace.8", binding = "Option+9" },
        { id = "moveToWorkspace.8", binding = "Option+Shift+9" },
        { id = "workspaceBackAndForth", binding = "Control+Option+Tab" },
        { id = "focus.left", binding = "Option+H" },
        { id = "focus.down", binding = "Option+J" },
        { id = "focus.up", binding = "Option+K" },
        { id = "focus.right", binding = "Option+L" },
        { id = "focusPrevious", binding = "Option+Tab" },
        { id = "moveWindowToWorkspaceUp", binding = "Control+Option+Shift+Up Arrow" },
        { id = "moveWindowToWorkspaceDown", binding = "Control+Option+Shift+Down Arrow" },
        { id = "moveColumnToWorkspaceUp", binding = "Control+Option+Shift+Page Up" },
        { id = "moveColumnToWorkspaceDown", binding = "Control+Option+Shift+Page Down" },
        { id = "move.left", binding = "Option+Shift+H" },
        { id = "move.down", binding = "Option+Shift+J" },
        { id = "move.up", binding = "Option+Shift+K" },
        { id = "move.right", binding = "Option+Shift+L" },
        { id = "focusMonitorNext", binding = "Control+Command+Tab" },
        { id = "focusMonitorLast", binding = "Control+Command+Grave" },
        { id = "toggleFullscreen", binding = "Option+Return" },
        { id = "moveColumn.left", binding = "Control+Option+Shift+Left Arrow" },
        { id = "moveColumn.right", binding = "Control+Option+Shift+Right Arrow" },
        { id = "moveColumnToFirst", binding = "Control+Option+Home" },
        { id = "moveColumnToLast", binding = "Control+Option+End" },
        { id = "toggleColumnTabbed", binding = "Option+T" },
        { id = "focusColumnFirst", binding = "Option+Home" },
        { id = "focusColumnLast", binding = "Option+End" },
        { id = "focusColumn.0", binding = "Control+Option+1" },
        { id = "focusColumn.1", binding = "Control+Option+2" },
        { id = "focusColumn.2", binding = "Control+Option+3" },
        { id = "focusColumn.3", binding = "Control+Option+4" },
        { id = "focusColumn.4", binding = "Control+Option+5" },
        { id = "focusColumn.5", binding = "Control+Option+6" },
        { id = "focusColumn.6", binding = "Control+Option+7" },
        { id = "focusColumn.7", binding = "Control+Option+8" },
        { id = "focusColumn.8", binding = "Control+Option+9" },
        { id = "cycleSizeForward", binding = "Option+Period" },
        { id = "cycleSizeBackward", binding = "Option+Comma" },
        { id = "toggleContainerFullPrimarySpan", binding = "Option+Shift+F" },
        { id = "expandContainerToAvailablePrimarySpan", binding = "Control+Option+F" },
        { id = "resetWindowSecondarySpan", binding = "Control+Option+R" },
        { id = "resizeContainerPrimarySpan.shrink", binding = "Option+Minus" },
        { id = "resizeContainerPrimarySpan.grow", binding = "Option+Equal" },
        { id = "resizeWindowSecondarySpan.shrink", binding = "Option+Shift+Minus" },
        { id = "resizeWindowSecondarySpan.grow", binding = "Option+Shift+Equal" },
        { id = "balanceSizes", binding = "Option+Shift+B" },
        { id = "undo", binding = "Option+Command+Z" },
        { id = "redo", binding = "Option+Shift+Command+Z" },
        { id = "palette.mode.windows", binding = "Default" },
        { id = "palette.mode.menu", binding = "Default" },
        { id = "palette.mode.clipboard", binding = "Default" },
        { id = "palette.mode.commands", binding = "Default" },
        { id = "palette.mode.applications", binding = "Default" },
        { id = "palette.mode.files", binding = "Default" },
        { id = "palette.topHit.1", binding = "Default" },
        { id = "palette.topHit.2", binding = "Default" },
        { id = "palette.topHit.3", binding = "Default" },
        { id = "palette.nextGroup", binding = "Default" },
        { id = "palette.previousGroup", binding = "Default" },
        { id = "palette.nextResult", binding = "Default" },
        { id = "palette.previousResult", binding = "Default" },
        { id = "palette.togglePreview", binding = "Default" },
        { id = "palette.quickLook", binding = "Default" },
        { id = "palette.reveal", binding = "Default" },
        { id = "palette.alternate", binding = "Default" },
        { id = "palette.setMark", binding = "Default" },
        { id = "palette.removeMark", binding = "Default" },
        { id = "overview.nextDisplay", binding = "Default" },
        { id = "overview.previousDisplay", binding = "Default" },
        { id = "overview.nextSelection", binding = "Default" },
        { id = "overview.previousSelection", binding = "Default" },
        { id = "overview.closeSelection", binding = "Default" },
        { id = "openCommandPalette", binding = "Control+Option+Space" },
        { id = "raiseAllFloatingWindows", binding = "Option+Shift+R" },
        { id = "openMenuAnywhere", binding = "Control+Option+M" },
        { id = "toggleQuakeTerminal", binding = "Option+Escape" }, -- backtick key sends Esc on my keyboard
        { id = "toggleWorkspaceLayout", binding = "Option+Shift+Space" }, -- Opt+Shift+L is move.right
        { id = "toggleFocusedWindowFloating", binding = "Option+F" }, -- unassigned by default
        { id = "toggleOverview", binding = "Option+Shift+O" },
    },

    -- Replaces SketchyBar
    workspaceBar = {
        enabled = true,
        -- Gruvbox
        accentColor = { red = 254 / 255, green = 128 / 255, blue = 25 / 255, alpha = 1 }, -- bright_orange #fe8019
        -- accentColor = { red = 250 / 255, green = 189 / 255, blue = 47 / 255, alpha = 1 }, -- alternative: bright_yellow #fabd2f (Zellij frame)
        textColor = { red = 235 / 255, green = 219 / 255, blue = 178 / 255, alpha = 1 }, -- fg #ebdbb2
    },

    -- Laptop + one external display: external is main, 6 and 7 sit on the laptop
    workspaces = {
        { id = "AD36F001-C57E-41A5-AC1D-DF5249D007F0", name = "1", layoutType = "default", monitorAssignment = { type = "main" } },
        { id = "454CECD4-5E9D-4ED1-95D7-979D48817F5F", name = "2", layoutType = "default", monitorAssignment = { type = "main" } },
        { id = "BEB842B5-E894-4791-9FD1-397C3CDD3538", name = "3", layoutType = "default", monitorAssignment = { type = "main" } },
        { id = "248AA883-2261-4D45-943C-79C0E46A232B", name = "4", layoutType = "default", monitorAssignment = { type = "main" } },
        { id = "8B8C45D6-CE9E-41D9-BD50-BE4989D5E3DE", name = "5", layoutType = "default", monitorAssignment = { type = "main" } },
        { id = "5953F2BF-A378-4266-91B2-287174C4FA4D", name = "6", displayName = "❤️", layoutType = "default", monitorAssignment = { type = "secondary" } },
        { id = "A7D5E104-6985-4516-8ED5-07F144F2A33D", name = "7", displayName = "🚀", layoutType = "default", monitorAssignment = { type = "secondary" } },
        { id = "0E18F6B0-345A-4078-8B21-33641F07A861", name = "8", layoutType = "default", monitorAssignment = { type = "main" } },
        { id = "8D4D711C-2B2F-4FEC-86BF-FA952037738A", name = "9", layoutType = "default", monitorAssignment = { type = "main" } },
    },
}

return settings
