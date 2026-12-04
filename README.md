# pi.nvim

Run the [pi](https://github.com/earendil-works/pi-coding-agent) coding agent
inside Neovim, in a reusable floating or split terminal.

pi is a terminal TUI agent that already manages its own conversations and
sessions (`/resume`, `/name`, `pi -r`). This plugin does the small part Neovim
should own: launching pi in a managed window, keeping one session live across
toggles, and wiring a few convenience entry points. It intentionally does **not**
reimplement pi's UI.

## Requirements

- Neovim ≥ 0.10 (uses `jobstart({ term = true })`)
- The `pi` executable on your `PATH`

## Install

### lazy.nvim (from GitHub, later)

```lua
{
  "YOURUSER/pi.nvim",
  cmd = { "Pi", "PiResume", "PiContinue", "PiNew", "PiFile", "PiKill" },
  keys = { "<leader>pp", "<leader>pr", "<leader>pn", "<leader>pc", "<leader>pf" },
  opts = {},
}
```

### lazy.nvim (local, for development)

```lua
{
  dir = "/home/pablo/tools/pi.nvim",
  opts = {},
}
```

`opts = {}` is enough; lazy calls `require("pi").setup(opts)` for you.

## Configuration

Defaults:

```lua
require("pi").setup({
  cmd = "pi",            -- executable
  args = {},             -- extra args always passed to pi
  window = {
    layout = "float",    -- "float" | "vertical" | "horizontal" | "buffer" (pi as a regular buffer in the current window)
    width = 0.85,        -- float: fraction of columns
    height = 0.85,       -- float: fraction of lines
    split_width = 0.4,   -- "vertical" pane: fraction of columns
    split_height = 0.4,  -- "horizontal" pane: fraction of lines
    border = "rounded",
    title = " pi ",
  },
  start_insert = true,
  keymaps = {            -- set any to false to disable
    toggle       = "<leader>pp",
    resume       = "<leader>pr",
    new_named    = "<leader>pn",
    continue     = "<leader>pc",
    current_file = "<leader>pf",
    toggle_pane  = "<leader>pv",  -- force side pane
    toggle_float = "<leader>pF",  -- force float
  },
})
```

## Commands

| Command | Action |
|---|---|
| `:Pi [args]` | Toggle pi. With args, starts a fresh session passing them to `pi`. |
| `:PiPane` | Toggle pi in a side pane (vertical split), whatever `window.layout` is. |
| `:PiFloat` | Toggle pi in a floating window. Running a different one than is showing moves the same session. |
| `:PiResume` | Open pi's session picker (`pi -r`): list, switch, rename, delete. |
| `:PiContinue` | Continue the most recent session (`pi -c`). |
| `:PiNew` | Prompt for a name and start a fresh named session. |
| `:PiFile` | Start a fresh session with the current file as an `@file` reference. |
| `:PiKill` | Terminate the running pi session. |

Inside the pi window, `<Esc><Esc>` leaves terminal mode.

## Sessions

Session listing, switching, and renaming are handled by pi itself — this plugin
just launches into them. Inside pi use `/resume`, `/name`, `/new`, `/tree`, or
launch straight into the picker with `:PiResume`.

## License

MIT
