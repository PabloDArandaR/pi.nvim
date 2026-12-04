local M = {}

---@class pi.WindowOpts
---@field layout "float"|"vertical"|"horizontal"|"buffer"
---@field width number   -- float: fraction of columns (0-1)
---@field height number  -- float: fraction of lines (0-1)
---@field split_width number   -- vertical pane: fraction of columns
---@field split_height number  -- horizontal pane: fraction of lines
---@field border string  -- float border style
---@field title string

---@class pi.Config
---@field cmd string             -- executable to run
---@field args string[]          -- extra args always passed to `cmd`
---@field window pi.WindowOpts
---@field start_insert boolean   -- enter terminal mode on open
---@field keymaps table<string,string|false>  -- action -> lhs (false to disable)

---@type pi.Config
M.defaults = {
	cmd = "pi",
	args = {},
	window = {
		layout = "float",
		width = 0.85,
		height = 0.85,
		split_width = 0.4, -- vertical pane: fraction of columns
		split_height = 0.4, -- horizontal pane: fraction of lines
		border = "rounded",
		title = " pi ",
	},
	start_insert = true,
	keymaps = {
		toggle = "<leader>pp",
		resume = "<leader>pr",
		new_named = "<leader>pn",
		continue = "<leader>pc",
		current_file = "<leader>pf",
		toggle_pane = "<leader>pv",
		toggle_float = "<leader>pF",
	},
}

---@type pi.Config
M.options = vim.deepcopy(M.defaults)

---@param opts pi.Config|nil
function M.setup(opts)
	M.options = vim.tbl_deep_extend("force", vim.deepcopy(M.defaults), opts or {})
	return M.options
end

return M
