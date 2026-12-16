# OmniWM Configuration

My [OmniWM](https://github.com/OmniNull/OmniWM) setup. OmniWM is a tiling window manager for macOS with scrolling columns (`niri`) and a split tree (`dwindle`). It replaces AeroSpace, SketchyBar and JankyBorders for me.

![My OmniWM desktop: workspace bar, a niri strip with Neovim and a browser, orange focus border](screenshot.png)

This is how my screen looks, with `niri` as the default layout: Neovim in Ghostty and a browser sit in two columns side by side. The colors are Gruvbox, the same as in Zellij. The focused window has an orange frame, so it's easy to find. In the workspace bar, the active workspace (here 5) has the same orange frame, and each workspace shows the app icons of its windows. Workspaces 6 and 7 are missing from the bar because they live on the laptop screen.

## Intro

I stay as close to OmniWM's defaults as I can. `settings.luau` holds only the settings I changed, and OmniWM's defaults cover everything else. Each change and the reason for it is listed under [Deviations from defaults](#deviations-from-defaults).

## Files

- `settings.luau` - my changes to the defaults, linked to `~/.config/omniwm` by dotbot
- `shell/shell.luau` - workspace bar accent color, linked to `~/.config/omniwm/shell/` (only the file: OmniWM keeps its own files in that folder)

## Features

- `niri` layout: windows sit in columns on a horizontal strip. Switch a workspace to `dwindle` with `Opt Shift Space`
- Workspaces 1-9. `6` (❤️) and `7` (🚀) live on the laptop screen, the rest on the external display
- Discord, Slack and Messages open on `6`, Spotify on `7`
- Workspace bar in the menu bar, empty workspaces included
- Quake terminal: a dropdown Ghostty on `Opt Esc`
- Command palette searches windows, commands and menus. Apps and files go through Tinycast (`Cmd Space`)
- `Ctrl Opt` plus a letter is left free for terminal apps, apart from `f`, `r` and `m`. Zellij uses `Ctrl Opt h/j/k/l`

## Layouts

Each workspace uses one of two layouts. `Opt Shift Space` switches the active workspace between them.

### niri (scrolling columns, the default)

Think of the workspace as a filmstrip. Each frame is a container, and the strip scrolls sideways as focus moves.

- On a horizontal display, containers are columns side by side. On a vertical display the strip flips to rows that scroll up and down.
- A container holds one window, several stacked windows, or several windows as tabs with one visible at a time. A tabbed container gets a tab rail along its leading edge.
- Moving focus slides the view to the focused container. Other windows keep their size instead of shrinking to fit.
- `Opt h/l` moves across containers on the strip, `Opt j/k` between windows in a column. Add `Shift` to move the window instead of focus.
- When a column gets crowded, tab it (`Opt t`) so related windows stay in one container instead of stretching the strip.
- Containers keep their size even when there is free space on the strip. Cycle presets with `Opt .`/`Opt ,` or go full width with `Opt w`.

### dwindle (split tree)

A binary split tree, like Hyprland's dwindle. Each new window splits an existing tile, so all windows fit on screen without scrolling. Good for a fixed set of windows on one screen. niri is better for keeping windows at a comfortable size and scrolling through them.

### Fullscreen

OmniWM has three actions that look like fullscreen:

| Action | Key | What it does |
| --- | --- | --- |
| Toggle OmniWM Fullscreen | `Opt Return` | The window fills the monitor but stays on its workspace and under OmniWM, so workspace switching, the bar and the keys keep working. Press again to put it back in the layout |
| Toggle Native Fullscreen | `Opt Shift Return` (unassigned by default) | macOS fullscreen, like the green title-bar button. The window moves to its own macOS Space, outside OmniWM's layout and workspaces |
| Toggle Container Full Primary Span | `Opt w` | Not real fullscreen: in niri the column becomes as wide as the screen, with the menu bar, gaps and the other columns still on the strip. Press again for the previous width |

#### Which one to use

`Opt Return` (OmniWM fullscreen) is the everyday one:

- Focus on one window: writing, reading a long doc, a big diff, a terminal session
- A quick zoom in: press it, look, press it again to drop back into the column layout
- Everything keeps working: `Opt 1-9`, the workspace bar, `Opt h/l`, the quake terminal, floating windows on top

`Opt Shift Return` (native fullscreen) is for apps that need it:

- Video and presentations. Players and Keynote/PowerPoint expect real fullscreen, and some only hide their controls or menu bar in native mode
- Apps with their own fullscreen mode, like a browser's distraction-free view, games or some video-call layouts
- The cost: the window moves to its own macOS Space, outside OmniWM. The workspace keys won't bring it back. Swipe, use Mission Control, or press `Opt Shift Return` again

`Opt w` (full-width column) is the in-between for working wide for a while. It keeps the strip, so `Opt h/l` still scrolls to the neighbouring columns, and the menu bar and gaps stay.

In short: `Opt w` for wider for a while, `Opt Return` for only this window, `Opt Shift Return` when the app wants real fullscreen. `Ctrl Opt f` is different again: it widens the column into the free space left on the screen, without pushing other columns off.

## Learn the keys

The [OmniWM playground](https://omniwm.app/playground/) on OmniWM's home site is a great way to learn the keys. Quit OmniWM on the laptop first: while it runs, it takes the key bindings and the playground never gets them.

## Key bindings

A selection. The full keymap is under [Default keymap](#default-keymap-omniwm). `Opt ?` shows this section as a cheat sheet: Hammerspoon reads it from this file, so keep to `###` headings and `- ` bullets.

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
- `Opt w` - Toggle full-width column
- `Ctrl Opt f` - Expand column to fill the free width
- `Opt Shift -`, `Opt Shift =` - Shrink/grow window height in its column
- `Ctrl Opt r` - Reset window height
- `Opt Shift b` - Balance sizes
- `Opt Return` - Toggle fullscreen
- `Opt Shift Return` - Toggle native macOS fullscreen

In `niri` a window's width is its column's width, so resize a window's width with the column keys above and its height with `Opt Shift -`/`=`.

### Other

- `Ctrl Opt Space` - Command palette
- `Opt ?` - Cheat sheet of this Key bindings section (Hammerspoon). `Esc` closes it
- `Opt f` - Float/unfloat window (no default key)
- `Opt Esc` - Quake terminal
- `Opt Cmd z`, `Opt Cmd Shift z` - Undo/redo layout change

## Deviations from defaults

| Action                       | Default          | Ours                    | Why                                                                                        |
| ---------------------------- | ---------------- | ----------------------- | ------------------------------------------------------------------------------------------ |
| focus.left/down/up/right     | Opt+arrows       | Opt+h/j/k/l             | Vim muscle memory, one modifier. Neovim Alt j/k (LazyVim move line) no longer reach Neovim. Works in 0.9.5 |
| move.left/down/up/right      | Opt+Shift+arrows | Opt+Shift+h/j/k/l       | Two modifiers at most. Opt+Cmd+Shift was awkward to press. Works in 0.9.5                  |
| commandPalette.searchedModes | all              | windows, commands, menu | Tinycast covers apps and files                                                             |
| shell: workspaceBar.accentColor | macOS accent (light blue) | gruvbox orange #fe8019 | Active workspace frame and number were hard to see. Yellow #fabd2f tried and rolled back, kept commented. In `shell/shell.luau`: the shell profile ignores `settings.luau`'s bar colors |
| borders.color                | default          | gruvbox orange #fe8019  | Gruvbox, matches the bar accent. Yellow #fabd2f tried and rolled back, kept commented      |
| borders.floatingColor        | normal border    | gruvbox aqua #8ec07c    | Tells a focused floating window apart from tiled ones                                      |
| toggleOverview               | unverified       | Opt+Shift+O             | Carried over from the previous config. Works in 0.9.5                                      |
| overview.enabled             | unverified       | true                    | Needed for the overview. Default not confirmed                                             |
| toggleQuakeTerminal          | Opt+` (unverified) | Opt+Esc               | Backtick key sends Esc on the Ultimate Hacking Keyboard. Same physical key. Works in 0.9.5 |
| toggleWorkspaceLayout        | Opt+Shift+L      | Opt+Shift+Space         | Opt+Shift+L is taken by move.right                                                         |
| toggleFocusedWindowFloating  | unassigned       | Opt+F                   | No default key; the command palette was the only way                                       |
| toggleNativeFullscreen       | unassigned       | Opt+Shift+Return        | No default key. Shift + the OmniWM fullscreen key                                          |
| toggleContainerFullPrimarySpan | Opt+Shift+F    | Opt+W                   | One modifier. Opt+U (my first pick) is the umlaut dead key on the ABC layout and would block ä/ö |

OmniWM allows one binding per action id and refuses to load a file with duplicates, so the hjkl keys replace the default arrows for focus and move. The `hotkeys` table has to list the full keymap, because any default left out is unbound.

## Default keymap (OmniWM)

Source: `Sources/OmniWM/Core/Input/ActionCatalog+*.swift` on the `main` branch of github.com/OmniNull/OmniWM, read 2026-12-14. The installed version is 0.9.5. I haven't checked that `main` matches 0.9.5.

### Focus

| Action                   | Key                |
| ------------------------ | ------------------ |
| focus.left/right/up/down | Opt+arrows         |
| focusPrevious            | Opt+Tab            |
| focusColumnFirst / Last  | Opt+Home / Opt+End |
| focusColumn.0-8          | Ctrl+Opt+1-9       |
| openCommandPalette       | Ctrl+Opt+Space     |
| openMenuAnywhere         | Ctrl+Opt+M         |

### Workspaces

| Action                               | Key                        |
| ------------------------------------ | -------------------------- |
| switchWorkspace.0-8                  | Opt+1-9                    |
| moveToWorkspace.0-8                  | Opt+Shift+1-9              |
| workspaceBackAndForth                | Ctrl+Opt+Tab               |
| moveWindowToWorkspaceUp / Down       | Ctrl+Opt+Shift+Up / Down   |
| moveColumnToWorkspaceUp / Down       | Ctrl+Opt+Shift+PgUp / PgDn |
| toggleWorkspaceLayout (niri/dwindle) | Opt+Shift+L                |

### Moving windows and columns

| Action                   | Key                         |
| ------------------------ | --------------------------- |
| move.left/right/up/down  | Opt+Shift+arrows            |
| moveColumn.left / right  | Ctrl+Opt+Shift+Left / Right |
| moveColumnToFirst / Last | Ctrl+Opt+Home / End         |
| toggleColumnTabbed       | Opt+T                       |

### Sizing

| Action                                   | Key                         |
| ---------------------------------------- | --------------------------- |
| cycleSizeForward / Backward              | Opt+. / Opt+,               |
| resizeContainerPrimarySpan shrink / grow | Opt+- / Opt+=               |
| resizeWindowSecondarySpan shrink / grow  | Opt+Shift+- / Opt+Shift+=   |
| toggleContainerFullPrimarySpan           | Opt+Shift+F                 |
| expandContainerToAvailablePrimarySpan    | Ctrl+Opt+F                  |
| resetWindowSecondarySpan                 | Ctrl+Opt+R                  |
| balanceSizes                             | Opt+Shift+B                 |
| undo / redo                              | Opt+Cmd+Z / Opt+Cmd+Shift+Z |
| raiseAllFloatingWindows                  | Opt+Shift+R                 |

### Not verified from source

These come from our old `settings.luau`, so they are probably the defaults: focusMonitorNext Ctrl+Cmd+Tab, focusMonitorLast Ctrl+Cmd+`. toggleFullscreen Opt+Return and the overview on Opt+Shift+O both work (tested in 0.9.5).

Unassigned by default: toggleFocusedWindowFloating, toggleFloatingFocus, scratchpads, monitor moves, the dwindle-only actions and consume/expel.
