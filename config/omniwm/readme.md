# OmniWM Configuration

My [OmniWM](https://github.com/OmniNull/OmniWM) setup. OmniWM is a tiling window manager for macOS with scrolling columns (`niri`) and a split tree (`dwindle`). It replaces AeroSpace, SketchyBar and JankyBorders for me.

## Intro

I stay as close to OmniWM's defaults as I can. `settings.luau` holds only the settings I changed, and OmniWM's defaults cover everything else. [NOTES.md](./NOTES.md) lists each change, why I made it, and the full default keymap.

## Files

- `settings.luau` - my changes to the defaults, linked to `~/.config/omniwm` by dotbot
- `NOTES.md` - decisions, the default keymap and open questions

## Features

- `niri` layout: windows sit in columns on a horizontal strip. Switch a workspace to `dwindle` with `Opt Shift Space`
- Workspaces 1-9. `6` (❤️) and `7` (🚀) live on the laptop screen, the rest on the external display
- Discord, Slack and Messages open on `6`, Spotify on `7`
- Workspace bar in the menu bar, empty workspaces included
- Quake terminal: a dropdown Ghostty on `Opt Esc`
- Command palette searches windows, commands and menus. Apps and files go through Tinycast (`Cmd Space`)
- `Ctrl Opt` plus a letter is left free for terminal apps, apart from `f`, `r` and `m`. Zellij uses `Ctrl Opt h/j/k/l`

## Key bindings

A selection. The full keymap is in [NOTES.md](./NOTES.md).

### Focus and move (changed from defaults)

- `Opt h/j/k/l` - Focus window left/down/up/right
- `Opt Shift h/j/k/l` - Move window left/down/up/right
- `Opt Tab` - Focus previous window

### Workspaces

- `Opt 1-9` - Switch to workspace
- `Opt Shift 1-9` - Move window to workspace
- `Ctrl Opt Tab` - Back and forth between workspaces
- `Opt Shift o` - Overview

### Columns and sizing

- `Ctrl Opt 1-9` - Focus column
- `Ctrl Opt Shift Left/Right` - Move column
- `Opt t` - Toggle tabbed column
- `Opt .`, `Opt ,` - Cycle column width
- `Opt -`, `Opt =` - Shrink/grow column
- `Opt Shift f` - Toggle full-width column
- `Opt Return` - Toggle fullscreen

### Other

- `Ctrl Opt Space` - Command palette
- `Opt Esc` - Quake terminal
- `Opt Cmd z`, `Opt Cmd Shift z` - Undo/redo layout change
