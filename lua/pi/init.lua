-- pi.nvim — run the pi coding agent inside Neovim.
--
-- pi is a terminal TUI agent that manages its own sessions (/resume, /name,
-- pi -r). This plugin wraps it in a reusable float/split, adds a few
-- convenience entry points, and gets out of the way.

local config = require("pi.config")
local terminal = require("pi.terminal")

local M = {}

-- Re-export the core terminal controls.
M.toggle = terminal.toggle
M.hide = terminal.hide
M.kill = terminal.kill

--- Continue the most recent session (`pi -c`).
function M.continue()
	terminal.toggle({ "-c" })
end

--- Open pi's session picker (`pi -r`): list, switch, rename, delete.
function M.resume()
	terminal.toggle({ "-r" })
end

--- Start a fresh named session, prompting for the name.
function M.new_named()
	vim.ui.input({ prompt = "pi session name: " }, function(name)
		if not name or name == "" then
			vim.notify("pi: no name given, aborted", vim.log.levels.INFO)
			return
		end
		terminal.toggle({ "-n", name })
	end)
end

--- Open a fresh session with the current file added as an @file reference.
function M.with_current_file()
	local file = vim.api.nvim_buf_get_name(0)
	if file == "" then
		vim.notify("pi: current buffer has no file", vim.log.levels.WARN)
		return
	end
	terminal.toggle({ "@" .. vim.fn.fnamemodify(file, ":.") })
end

--- Toggle pi in a side pane (vertical split), regardless of configured layout.
function M.toggle_pane()
	terminal.toggle(nil, "vertical")
end

--- Toggle pi in a floating window, regardless of configured layout.
function M.toggle_float()
	terminal.toggle(nil, "float")
end

local actions = {
	toggle_pane = { M.toggle_pane, "pi: toggle in side pane" },
	toggle_float = { M.toggle_float, "pi: toggle in float" },
	toggle = { M.toggle, "pi: toggle" },
	resume = { M.resume, "pi: resume (browse/rename/delete sessions)" },
	new_named = { M.new_named, "pi: new named session" },
	continue = { M.continue, "pi: continue last session" },
	current_file = { M.with_current_file, "pi: open with current file" },
}

local function apply_keymaps()
	for action, lhs in pairs(config.options.keymaps or {}) do
		local spec = actions[action]
		if lhs and spec then
			vim.keymap.set("n", lhs, spec[1], { desc = spec[2] })
		end
	end
	-- Leave terminal mode from the pi window.
	vim.keymap.set("t", "<Esc><Esc>", [[<C-\><C-n>]], { desc = "pi: leave terminal mode" })
end

local function create_commands()
	vim.api.nvim_create_user_command("Pi", function(o)
		if o.args ~= "" then
			M.toggle(vim.split(o.args, "%s+", { trimempty = true }))
		else
			M.toggle()
		end
	end, { nargs = "*", desc = "Toggle pi (optionally with CLI args)" })

	vim.api.nvim_create_user_command("PiPane", M.toggle_pane, { desc = "Toggle pi in a side pane" })
	vim.api.nvim_create_user_command("PiFloat", M.toggle_float, { desc = "Toggle pi in a floating window" })
	vim.api.nvim_create_user_command("PiResume", M.resume, { desc = "Browse/switch pi sessions" })
	vim.api.nvim_create_user_command("PiContinue", M.continue, { desc = "Continue last pi session" })
	vim.api.nvim_create_user_command("PiNew", M.new_named, { desc = "New named pi session" })
	vim.api.nvim_create_user_command("PiFile", M.with_current_file, { desc = "Open pi with current file" })
	vim.api.nvim_create_user_command("PiKill", M.kill, { desc = "Terminate the running pi session" })
end

---@param opts pi.Config|nil
function M.setup(opts)
	config.setup(opts)
	create_commands()
	apply_keymaps()
	return M
end

return M
