-- Single reusable pi terminal instance.
-- pi manages its own conversations/sessions internally (/resume, /name, pi -r),
-- so one live terminal is enough; args-carrying opens replace it with a fresh one.

local config = require("pi.config")

local M = {}

local state = {
	buf = nil,
	win = nil,
	job = nil,
	prev_buf = nil, -- buffer shown before pi took over the window ("buffer" layout)
	layout = nil, -- layout the current window was opened with
}

local function current_layout()
	return state.layout or config.options.window.layout
end

local function is_buffer_layout()
	return current_layout() == "buffer"
end

local function is_win_valid()
	return state.win
		and vim.api.nvim_win_is_valid(state.win)
		and state.buf
		and vim.api.nvim_win_get_buf(state.win) == state.buf
end

-- Close pi's window; in "buffer" layout restore the previous buffer instead.
local function close_win()
	if not is_win_valid() then
		return
	end
	if is_buffer_layout() then
		local prev = state.prev_buf
		if not (prev and vim.api.nvim_buf_is_valid(prev) and prev ~= state.buf) then
			local alt = vim.fn.bufnr("#")
			prev = alt > 0 and vim.api.nvim_buf_is_valid(alt) and alt ~= state.buf and alt or nil
		end
		if not prev then
			prev = vim.api.nvim_create_buf(true, false)
		end
		vim.api.nvim_win_set_buf(state.win, prev)
	else
		vim.api.nvim_win_hide(state.win)
	end
end

local function is_running()
	return state.buf and vim.api.nvim_buf_is_valid(state.buf) and state.job ~= nil
end

local function open_window(layout)
	local w = config.options.window
	layout = layout or config.options.window.layout
	state.layout = layout
	if layout == "buffer" then
		state.win = vim.api.nvim_get_current_win()
		local cur = vim.api.nvim_get_current_buf()
		if cur ~= state.buf then
			state.prev_buf = cur
		end
		vim.api.nvim_win_set_buf(state.win, state.buf)
	elseif layout == "vertical" then
		vim.cmd("botright vsplit")
		state.win = vim.api.nvim_get_current_win()
		vim.api.nvim_win_set_width(state.win, math.floor(vim.o.columns * w.split_width))
		vim.api.nvim_win_set_buf(state.win, state.buf)
	elseif layout == "horizontal" then
		vim.cmd("botright split")
		state.win = vim.api.nvim_get_current_win()
		vim.api.nvim_win_set_height(state.win, math.floor(vim.o.lines * w.split_height))
		vim.api.nvim_win_set_buf(state.win, state.buf)
	else -- float
		local width = math.floor(vim.o.columns * w.width)
		local height = math.floor(vim.o.lines * w.height)
		state.win = vim.api.nvim_open_win(state.buf, true, {
			relative = "editor",
			width = width,
			height = height,
			row = math.floor((vim.o.lines - height) / 2),
			col = math.floor((vim.o.columns - width) / 2),
			style = "minimal",
			border = w.border,
			title = w.title,
			title_pos = "center",
		})
	end
	if config.options.start_insert then
		vim.cmd("startinsert")
	end
end

local function cleanup()
	close_win()
	if state.buf and vim.api.nvim_buf_is_valid(state.buf) then
		vim.api.nvim_buf_delete(state.buf, { force = true })
	end
	state.win, state.buf, state.job, state.prev_buf = nil, nil, nil, nil
end

-- Called when the pi process exits.
-- Clean exit (code 0): tear everything down.
-- Failure: keep the window open so the error output is visible, and let the
-- user dismiss it with q / <Esc>. Without this, a fast-failing pi just "flashes".
local function on_exit(code)
	state.job = nil
	if code == 0 or not is_win_valid() then
		cleanup()
		return
	end
	vim.notify("pi exited with code " .. code .. " (press q or <Esc> to close)", vim.log.levels.ERROR)
	if state.buf and vim.api.nvim_buf_is_valid(state.buf) then
		vim.api.nvim_buf_set_keymap(state.buf, "n", "q", "", { callback = M.kill, noremap = true, silent = true })
		vim.api.nvim_buf_set_keymap(state.buf, "n", "<Esc>", "", { callback = M.kill, noremap = true, silent = true })
	end
	if is_win_valid() then
		vim.api.nvim_set_current_win(state.win)
		vim.cmd("stopinsert")
	end
end

-- Launch a fresh pi process with `extra` (list) appended to the configured args.
local function start(extra, layout)
	-- "buffer" layout: a normal listed buffer so it shows up in :ls / bufferline.
	state.layout = layout
	state.buf = vim.api.nvim_create_buf(is_buffer_layout(), true)
	open_window(layout)

	local cmd = { config.options.cmd }
	vim.list_extend(cmd, config.options.args)
	vim.list_extend(cmd, extra or {})

	state.job = vim.fn.jobstart(cmd, {
		term = true,
		on_exit = vim.schedule_wrap(function(_, code)
			on_exit(code)
		end),
	})
	if state.job <= 0 then
		vim.notify("pi: failed to start '" .. config.options.cmd .. "' (jobstart returned " .. state.job .. ")", vim.log.levels.ERROR)
		state.job = nil
		cleanup()
	end
end

-- Hide the window but keep the pi process running.
function M.hide()
	close_win()
	state.win = nil
	-- keep state.layout so a hidden session knows how it was opened
end

-- Toggle the pi terminal.
-- With no `extra`: show/hide the reusable session (starting it if needed).
-- With `extra` (list of CLI args): always start a fresh session with those args.
---@param extra string[]|nil
---@param layout "float"|"vertical"|"horizontal"|"buffer"|nil  override config.window.layout
function M.toggle(extra, layout)
	if not extra then
		if is_win_valid() then
			local was = state.layout
			M.hide()
			-- Asked for a different layout than what's showing: re-open there instead of just hiding.
			if layout and layout ~= was and is_running() then
				open_window(layout)
			end
		elseif is_running() then
			open_window(layout)
		else
			start(nil, layout)
		end
		return
	end

	if is_running() then
		cleanup()
	else
		M.hide()
	end
	start(extra, layout)
end

-- Send a running pi session to the background and terminate it.
function M.kill()
	cleanup()
end

return M
