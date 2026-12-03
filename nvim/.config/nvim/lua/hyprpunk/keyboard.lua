-- Where the Vim keys sit, chosen from the shell and worked out by keyboard-layoutctl.sh:
-- on Vim's own letters, or on the home row (j k l m on AZERTY). A letter the move left
-- free takes over what the key the arrows landed on did (h sets marks on AZERTY).
-- Ctrl + a key the terminal has no code for arrives as a function key, sent by kitty.
--   keyboard.left, .down, .up, .right       the four keys
--   keyboard.pane_left, … .pane_right       the Ctrl keys between windows, as mappings write them
--   keyboard.spare                          { key, what it does now }, for the letters left free
--   keyboard.lhs(key)                       a key as a mapping writes it
--   keyboard.key(role)                      the key that now does what one of Vim's did
--   keyboard.follow(function(map) … end)    keys made from the four, made again on a switch
--
-- :KeyboardLayoutReload reads the choice again after you switch: every key made through
-- follow() is taken back and made anew, with no restart.

local map = require("hyprpunk.map")

local M = {}

local state = (vim.env.XDG_STATE_HOME or (vim.env.HOME .. "/.local/state")) .. "/hyprpunk/keyboard/keys"

-- Vim's letters until something else has been picked
local function read()
  local keys = { left = "h", down = "j", up = "k", right = "l" }
  local panes = { left = "h", down = "j", up = "k", right = "l" }
  M.spare = {}
  local file = io.open(state, "r")
  if file then
    for line in file:lines() do
      local name, value = line:match("^([%w_]+)=(.+)$")
      if keys[name] then
        keys[name] = value
      elseif name and name:match("^ctrl_") then
        panes[name:sub(6)] = value
      elseif name and name:match("^spare_") then
        table.insert(M.spare, { name:sub(7), value })
      end
    end
    file:close()
  end
  for direction, key in pairs(keys) do
    M[direction] = key
  end
  for direction, key in pairs(panes) do
    M["pane_" .. direction] = key:match("^F%d+$") and ("<" .. key .. ">") or ("<C-" .. key .. ">")
  end
end

function M.lhs(key) return (key:gsub("<", "<lt>"):gsub("\\", "<Bslash>"):gsub("|", "<Bar>")) end

function M.key(role)
  for _, pair in ipairs(M.spare) do
    if pair[2] == role then
      return pair[1]
    end
  end
  return role
end

local followers = {}
local made = {}

-- The keys a follower makes are noted, to be taken back before it runs again
local function follow_map(mode, lhs, rhs, desc, opts)
  map(mode, lhs, rhs, desc, opts)
  for _, each in ipairs(type(mode) == "table" and mode or { mode }) do
    table.insert(made, { each, lhs })
  end
end

function M.follow(make)
  table.insert(followers, make)
  make(follow_map)
end

vim.api.nvim_create_user_command("KeyboardLayoutReload", function()
  for _, key in ipairs(made) do
    pcall(vim.keymap.del, key[1], key[2])
  end
  made = {}
  read()
  for _, make in ipairs(followers) do
    make(follow_map)
  end
end, { desc = "Read where the Vim keys sit again" })

read()

return M
