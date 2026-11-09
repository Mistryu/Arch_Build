# Module: layouts

Tiling layout per workspace, switched with **SUPER+Y** (bindings.lua).

| File | Linked to | What |
|---|---|---|
| `layoutctl` | `~/.local/bin/layoutctl` | `cycle`, `set <layout>`, `show` for the current workspace |

| Layout | What |
|---|---|
| dwindle (default) | tiles split the screen; new windows open right / below |
| scrolling | windows are columns side by side; the view scrolls instead of shrinking them (good on a small screen with many windows) |
| monocle | one window fills the workspace; SUPER+h/k (←/↑) shows the previous window, SUPER+l/j (→/↓) the next |

Focus, swap and resize keys work in all three. In monocle there is no
"window to the left" (all fill the screen), so the focus keys switch to the
previous / next window there (`focus()` in bindings.lua uses the layout's
own cyclenext / cycleprev). Other workspaces keep their own layout.

## How it's kept

Hyprland forgets runtime rules on every reload (a theme switch reloads it),
so `layoutctl` writes the choices to `$XDG_RUNTIME_DIR/hypr-layouts.lua` and
`config/hypr/windows.lua` applies them on each (re)load. The file lives
until log out; a layout that should always apply belongs in windows.lua as
a `hl.workspace_rule({ workspace = "3", layout = "scrolling" })`.
