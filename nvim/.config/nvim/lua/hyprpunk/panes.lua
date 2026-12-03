-- Neovim's half of the panes plugin, shared with tmux's (tmux's panes/panes.tmux): one
-- set of keys for Neovim's windows and tmux's panes. A move goes to the next window, and
-- past Neovim's edge to the next pane; a resize pushes the window's border, or the
-- pane's once there's no other window that way. tmux hands the keys over to any pane
-- running Neovim. Loaded once by init.lua, it makes its own keys:
--   Ctrl + left down up right   go to the next window or pane, with the keyboard layout
--   Ctrl+\                      go back to the last one
--   Ctrl + the arrows           push the border that way
--
-- Whoever moves the focus into a pane leaves it the edge you arrive on (@hyprpunk_edge),
-- so coming into Neovim from the right lands on its rightmost window, and going round
-- past tmux's last pane lands on the window at the other end.

local keyboard = require("hyprpunk.keyboard")
local map = require("hyprpunk.map")

local pane = vim.env.TMUX_PANE
local tmux_flags = { h = "L", j = "D", k = "U", l = "R", p = "l" }
local arrival_edges = { h = "right", j = "top", k = "bottom", l = "left" }
local edge_moves = { left = "h", right = "l", top = "k", bottom = "j" }

-- Ctrl+\ goes back to tmux when tmux had the focus last
local left_for_tmux = false
-- The last window you were in that isn't floating, which an editor-wide float covers
local last_window = vim.api.nvim_get_current_win()

local function tmux(args, on_exit) vim.system(vim.list_extend({ "tmux" }, args), { text = true }, on_exit) end

-- Floating windows have no neighbours: one drawn over a window (the explorer's list
-- over its sidebar) moves from that window, one over the whole editor (a picker,
-- Mason, a hover) from the window it covers
local function under(window)
  local config = vim.api.nvim_win_get_config(window)
  while config.relative == "win" and config.win do
    window = config.win
    config = vim.api.nvim_win_get_config(window)
  end
  local covered = config.relative ~= ""
    and vim.api.nvim_win_is_valid(last_window)
    and vim.api.nvim_win_get_tabpage(last_window) == vim.api.nvim_get_current_tabpage()
  return covered and last_window or window
end

-- Goes to the next window that way (as far as it goes with a count), and says whether
-- there was one
local function reach(direction, count)
  local current = vim.api.nvim_get_current_win()
  local start = direction == "p" and current or under(current)
  local target = vim.api.nvim_win_call(start, function()
    pcall(vim.api.nvim_command, (count or "") .. "wincmd " .. direction)
    return vim.api.nvim_get_current_win()
  end)
  if target == start then
    return false
  end
  vim.api.nvim_set_current_win(target)
  return true
end

local function move(direction)
  if not (direction == "p" and left_for_tmux) and reach(direction) then
    return
  end
  if not pane then
    return
  end
  local args = { "select-pane", "-t", pane, "-" .. tmux_flags[direction] }
  -- Only once the focus has left: with no pane that way, the edge would stay on
  -- Neovim's own pane and move its windows at the next focus
  if arrival_edges[direction] then
    local left = "#{!=:#{pane_id}," .. pane .. "}"
    vim.list_extend(args, { ";", "if-shell", "-F", left, "set-option -p @hyprpunk_edge " .. arrival_edges[direction] })
  end
  tmux(args)
  left_for_tmux = true
end

-- Pushes the window's border that way, as tmux does for its panes: the right
-- (or bottom) one when there's a window past it, otherwise the left (or top) one. With no
-- other window in that dimension, Neovim's own pane moves its border instead.
local across = { h = "l", l = "l", k = "j", j = "j" }

local function resize(direction, amount)
  local window = under(vim.api.nvim_get_current_win())
  local after = across[direction]
  local before = ({ l = "h", j = "k" })[after]
  local neighbours = vim.api.nvim_win_call(window, function()
    local number = vim.fn.winnr()
    return { after = vim.fn.winnr(after) ~= number, before = vim.fn.winnr(before) ~= number }
  end)
  local has_after = neighbours.after
  if has_after or neighbours.before then
    local dimension = after == "l" and "width" or "height"
    -- Pushed right or down, the right or bottom border grows the window; pushed back, the
    -- same border shrinks it, and the left or top one grows it
    local grows = (direction == after) == has_after
    local size = vim.api["nvim_win_get_" .. dimension](window)
    return vim.api["nvim_win_set_" .. dimension](window, size + (grows and amount or -amount))
  end
  if pane then
    tmux({ "resize-pane", "-t", pane, "-" .. tmux_flags[direction], tostring(amount) })
  end
end

local group = vim.api.nvim_create_augroup("hyprpunk_panes", { clear = true })

vim.api.nvim_create_autocmd("WinEnter", {
  group = group,
  callback = function()
    left_for_tmux = false
    local window = vim.api.nvim_get_current_win()
    if vim.api.nvim_win_get_config(window).relative == "" then
      last_window = window
    end
  end,
})

if pane then
  -- An edge left on this pane before Neovim started isn't for it
  tmux({ "set-option", "-pu", "-t", pane, "@hyprpunk_edge" })

  -- The edge is read once and cleared, so a focus coming back another way (the mouse,
  -- another app) leaves the windows as they were
  vim.api.nvim_create_autocmd("FocusGained", {
    group = group,
    callback = function()
      local read = { "display-message", "-p", "-t", pane, "#{@hyprpunk_edge}" }
      local clear = { "set-option", "-pu", "-t", pane, "@hyprpunk_edge" }
      tmux(vim.list_extend(vim.list_extend(read, { ";" }), clear), function(result)
        local way = edge_moves[vim.trim(result.stdout or "")]
        if way then
          vim.schedule(function()
            reach(way, 999)
            left_for_tmux = true
          end)
        end
      end)
    end,
  })
end

-- The moves sit on the keyboard layout's keys, Ctrl+\ and the arrows stay put
keyboard.follow(function(follow_map)
  follow_map("n", keyboard.pane_left, function() move("h") end, "Go to the left window")
  follow_map("n", keyboard.pane_down, function() move("j") end, "Go to the lower window")
  follow_map("n", keyboard.pane_up, function() move("k") end, "Go to the upper window")
  follow_map("n", keyboard.pane_right, function() move("l") end, "Go to the right window")
end)
map("n", "<C-\\>", function() move("p") end, "Go back to the last window")

map("n", "<C-Up>", function() resize("k", 2) end, "Push the border up")
map("n", "<C-Down>", function() resize("j", 2) end, "Push the border down")
map("n", "<C-Left>", function() resize("h", 2) end, "Push the border left")
map("n", "<C-Right>", function() resize("l", 2) end, "Push the border right")
