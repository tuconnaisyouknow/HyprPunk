-- Snacks, the toolbox most of the interface comes from: the welcome screen, the pickers
-- and the explorer, notifications, closing buffers, and the small helpers around the
-- code (indent guides, the other uses of a word, the sign column)

local keyboard = require("hyprpunk.keyboard")
local map = require("hyprpunk.map")

---------------
-- DASHBOARD --
---------------

local header = {
  "██╗  ██╗██╗   ██╗██████╗ ██████╗ ██████╗ ██╗   ██╗███╗   ██╗██╗  ██╗",
  "██║  ██║╚██╗ ██╔╝██╔══██╗██╔══██╗██╔══██╗██║   ██║████╗  ██║██║ ██╔╝",
  "███████║ ╚████╔╝ ██████╔╝██████╔╝██████╔╝██║   ██║██╔██╗ ██║█████╔╝ ",
  "██╔══██║  ╚██╔╝  ██╔═══╝ ██╔══██╗██╔═══╝ ██║   ██║██║╚██╗██║██╔═██╗ ",
  "██║  ██║   ██║   ██║     ██║  ██║██║     ╚██████╔╝██║ ╚████║██║  ██╗",
  "╚═╝  ╚═╝   ╚═╝   ╚═╝     ╚═╝  ╚═╝╚═╝      ╚═════╝ ╚═╝  ╚═══╝╚═╝  ╚═╝",
}

local dashboard = {
  preset = {
    header = table.concat(header, "\n"),
    keys = {
      { icon = "󰍉 ", key = "f", desc = "Find File", action = ":lua Snacks.dashboard.pick('files')" },
      { icon = "\u{f022} ", key = "g", desc = "Live Grep", action = ":lua Snacks.dashboard.pick('live_grep')" },
      {
        icon = "\u{e615} ",
        key = "c",
        desc = "Config",
        action = ":lua Snacks.dashboard.pick('files', { cwd = vim.fn.stdpath('config') })",
      },
      {
        icon = "\u{f1da} ",
        key = "s",
        desc = "Restore Session",
        action = ":lua require('persistence').load()",
        -- Only when the folder Neovim started in has one
        enabled = function() return require("hyprpunk.session").file() ~= nil end,
      },
      { icon = "󰒲 ", key = "u", desc = "Update Plugins", action = ":lua vim.pack.update()" },
      { icon = "\u{f121} ", key = "m", desc = "Mason", action = ":Mason" },
      { icon = "\u{f426} ", key = "q", desc = "Quit", action = ":qa" },
    },
  },
  sections = {
    { section = "header" },
    { section = "keys", gap = 1, padding = 1 },
  },
}

------------------------------
-- PICKERS AND THE EXPLORER --
------------------------------

-- What you pick opens in a split with the letters of the splits (v stacks, h sets side
-- by side, as in tmux) or in a tab. Snacks' Ctrl keys for it go, and the two Alt keys
-- this takes move: hidden files to Alt+., Trouble to Alt+x like its <leader>x.
local open_keys = {
  ["<a-v>"] = "edit_split",
  ["<a-h>"] = "edit_vsplit",
  ["<a-t>"] = "tab",
  ["<a-.>"] = "toggle_hidden",
  ["<a-x>"] = "trouble_open",
  ["<c-s>"] = false,
  ["<c-v>"] = false,
  ["<c-t>"] = false,
}

-- The search field takes them while you type too
local function typing(keys)
  local typed = {}
  for key, action in pairs(keys) do
    typed[key] = action and { action, mode = { "i", "n" } }
  end
  return typed
end

-- Built from the keyboard layout. Snacks reads these options each time a picker opens,
-- so a layout switch only has to build them again.
local function picker()
  -- The pane keys keep moving between windows (panes.lua), so the lists move with Alt +
  -- the Vim keys, and the explorer with the keys themselves
  local pane_keys = {
    [keyboard.pane_left] = false,
    [keyboard.pane_down] = false,
    [keyboard.pane_up] = false,
    [keyboard.pane_right] = false,
  }
  return {
    enabled = true,
    win = {
      input = {
        keys = vim.tbl_extend("force", pane_keys, typing(open_keys), {
          ["<m-" .. keyboard.down .. ">"] = { "list_down", mode = { "i", "n" } },
          ["<m-" .. keyboard.up .. ">"] = { "list_up", mode = { "i", "n" } },
        }),
      },
      list = { keys = vim.tbl_extend("force", pane_keys, open_keys) },
    },
    actions = {
      trouble_open = function(...) return require("trouble.sources.snacks").actions.trouble_open.action(...) end,
    },
    -- Hidden files are always shown
    sources = {
      explorer = {
        hidden = true,
        win = {
          list = {
            keys = vim.tbl_extend("force", pane_keys, {
              [keyboard.left] = "explorer_close",
              [keyboard.down] = "list_down",
              [keyboard.up] = "list_up",
              [keyboard.right] = "confirm",
              [keyboard.key("m")] = "explorer_move",
            }),
          },
        },
      },
      files = { hidden = true },
      grep = { hidden = true },
    },
  }
end

-----------
-- SETUP --
-----------

require("snacks").setup({
  -- Huge files open without the features that would choke on them
  bigfile = { enabled = true },
  -- A file given on the command line shows before the plugins finish loading
  quickfile = { enabled = true },
  notifier = { enabled = true },
  input = { enabled = true },
  statuscolumn = { enabled = true },
  indent = { enabled = true },
  scope = { enabled = true },
  words = { enabled = true },
  dashboard = dashboard,
})

keyboard.follow(function() Snacks.config.picker = picker() end)

----------
-- KEYS --
----------

-- Find
map("n", "<leader><space>", function() Snacks.picker.files() end, "Find files")
map("n", "<leader>fg", function() Snacks.picker.git_files() end, "Find git files")
map("n", "<leader>fr", function() Snacks.picker.recent() end, "Recent files")
map("n", "<leader>fc", function() Snacks.picker.files({ cwd = vim.fn.stdpath("config") }) end, "Find config file")
map("n", "<leader>,", function() Snacks.picker.buffers() end, "Buffers")
map("n", "<leader>e", function() Snacks.explorer() end, "Explorer")

-- Search
map("n", "<leader>/", function() Snacks.picker.grep() end, "Grep")
map({ "n", "x" }, "<leader>sw", function() Snacks.picker.grep_word() end, "Grep the word or selection")
map("n", "<leader>sb", function() Snacks.picker.lines() end, "Buffer lines")
map("n", "<leader>sd", function() Snacks.picker.diagnostics() end, "Diagnostics")
map("n", "<leader>sD", function() Snacks.picker.diagnostics_buffer() end, "Buffer diagnostics")
map("n", "<leader>sh", function() Snacks.picker.help() end, "Help pages")
map("n", "<leader>sk", function() Snacks.picker.keymaps() end, "Keymaps")
map("n", "<leader>:", function() Snacks.picker.command_history() end, "Command history")

-- Notifications
map("n", "<leader>n", function() Snacks.picker.notifications() end, "Notification history")
map("n", "<leader>un", function() Snacks.notifier.hide() end, "Dismiss all notifications")

-------------
-- BUFFERS --
-------------

-- x closes, as for windows and tabs, and keeps the window; <leader>bX takes it along
map("n", "<leader>bx", function() Snacks.bufdelete() end, "Close the buffer")
map("n", "<leader>ba", function() Snacks.bufdelete.other() end, "Close all the others")

-- Closing the last file, however you close it, turns the empty buffer Neovim leaves
-- into the dashboard, as at startup, so it doesn't stay as a tab
vim.api.nvim_create_autocmd("BufDelete", {
  group = vim.api.nvim_create_augroup("hyprpunk_dashboard_back", { clear = true }),
  callback = function()
    vim.schedule(function()
      local current = vim.api.nvim_get_current_buf()
      local empty = vim.bo[current].buflisted
        and vim.api.nvim_buf_get_name(current) == ""
        and not vim.bo[current].modified
      if vim.v.exiting ~= vim.NIL or not empty then
        return
      end
      for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
        if vim.bo[buffer].buflisted and buffer ~= current then
          return
        end
      end
      -- Nothing's left to show in the other windows and tabs: the dashboard takes the screen
      pcall(vim.api.nvim_command, "silent tabonly")
      pcall(vim.api.nvim_command, "silent only")
      Snacks.dashboard({ buf = 0, win = 0 })
    end)
  end,
})
