-- What Neovim looks like around the code: icons, messages, the statusline and the
-- buffers' tabs, the keys' popup, and colors and markdown drawn in place

local icons = require("hyprpunk.icons")
local keyboard = require("hyprpunk.keyboard")
local later = require("hyprpunk.later")
local map = require("hyprpunk.map")

-----------
-- ICONS --
-----------

-- One icon set for every plugin, those asking for nvim-web-devicons included
require("mini.icons").setup()
MiniIcons.mock_nvim_web_devicons()

-----------
-- NOICE --
-----------

-- The command line and messages float. Snacks shows the notifications and fidget the
-- language servers' progress, so noice leaves those to them.
later(function()
  require("noice").setup({
    notify = { enabled = false },
    lsp = {
      progress = { enabled = false },
      override = {
        ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
        ["vim.lsp.util.stylize_markdown"] = true,
      },
    },
    -- "Written", undo and redo are worth a glance, not a popup
    routes = {
      {
        filter = {
          event = "msg_show",
          any = { { find = "%d+L, %d+B" }, { find = "; after #%d+" }, { find = "; before #%d+" } },
        },
        view = "mini",
      },
    },
    presets = {
      bottom_search = true,
      command_palette = true,
      long_message_to_split = true,
    },
  })
end)

map("c", "<S-Enter>", function() require("noice").redirect(vim.fn.getcmdline()) end, "Redirect the command line")

-- Ctrl+f and Ctrl+b scroll a hover's documentation while one is open
for key, lines in pairs({ ["<c-f>"] = 4, ["<c-b>"] = -4 }) do
  map({ "i", "n", "s" }, key, function()
    if not require("noice.lsp").scroll(lines) then
      return key
    end
  end, "Scroll the documentation", { expr = true })
end

-- Language servers' progress in the corner
later(function() require("fidget").setup({}) end)

----------------
-- STATUSLINE --
----------------

-- Where you are in the code, from trouble's symbols
local symbols = require("trouble").statusline({
  mode = "symbols",
  groups = {},
  title = false,
  filter = { range = true },
  format = "{kind_icon}{symbol.name:Normal}",
  hl_group = "lualine_c_normal",
})

local function noice_status(kind, group)
  return {
    function() return require("noice").api.status[kind].get() end,
    cond = function() return require("noice").api.status[kind].has() end,
    color = function() return { fg = Snacks.util.color(group) } end,
  }
end

-- "auto" takes lualine/themes/hyprpunk.lua, after the colorscheme's name
require("lualine").setup({
  options = {
    theme = "auto",
    globalstatus = true,
    disabled_filetypes = { statusline = { "snacks_dashboard" } },
  },
  sections = {
    lualine_a = { "mode" },
    lualine_b = { "branch" },
    lualine_c = {
      {
        "diagnostics",
        symbols = {
          error = icons.diagnostics.ERROR,
          warn = icons.diagnostics.WARN,
          info = icons.diagnostics.INFO,
          hint = icons.diagnostics.HINT,
        },
      },
      { "filetype", icon_only = true, separator = "", padding = { left = 1, right = 0 } },
      { "filename", path = 1 },
      { symbols.get, cond = symbols.has },
    },
    lualine_x = {
      noice_status("command", "Statement"),
      noice_status("mode", "Constant"),
      {
        "diff",
        symbols = icons.git,
        source = function()
          local git = vim.b.gitsigns_status_dict
          return git and { added = git.added, modified = git.changed, removed = git.removed }
        end,
      },
    },
    lualine_y = {
      { "progress", separator = " ", padding = { left = 1, right = 0 } },
      { "location", padding = { left = 0, right = 1 } },
    },
    lualine_z = {
      function() return "\u{f43a} " .. os.date("%R") end,
    },
  },
})

-----------------
-- BUFFER LINE --
-----------------

-- The open buffers as tabs, and Vim's tabs numbered on the right.
--
-- The bar shows once there's more than one buffer or more than one tab: bufferline only
-- counts the buffers, so it would hide the tabs while a single file is open.
local function show_bar()
  local many = #vim.fn.getbufinfo({ buflisted = 1 }) > 1 or vim.fn.tabpagenr("$") > 1
  vim.o.showtabline = many and 2 or 0
end

later(function()
  require("bufferline").setup({
    options = {
      close_command = function(buffer) Snacks.bufdelete(buffer) end,
      right_mouse_command = function(buffer) Snacks.bufdelete(buffer) end,
      diagnostics = "nvim_lsp",
      always_show_bufferline = false,
      auto_toggle_bufferline = false,
      diagnostics_indicator = function(_, _, diagnostics)
        local errors = diagnostics.error and icons.diagnostics.ERROR .. diagnostics.error .. " " or ""
        local warnings = diagnostics.warning and icons.diagnostics.WARN .. diagnostics.warning or ""
        return vim.trim(errors .. warnings)
      end,
      -- The tabs start right of the explorer
      offsets = { { filetype = "snacks_layout_box" } },
    },
  })
  show_bar()
  vim.api.nvim_create_autocmd({ "BufAdd", "BufDelete", "TabNew", "TabClosed" }, {
    group = vim.api.nvim_create_augroup("hyprpunk_bar", { clear = true }),
    -- Once the buffer or tab is really gone
    callback = function() vim.schedule(show_bar) end,
  })
end)

-- Shift + left and right go through the buffers in the bar's order; on a key that isn't
-- a letter there's no Shift, and the list (<leader>,) is left. Of the capitals they
-- hide, only J edits text, so joining lines moves under the leader when it's one of them.
keyboard.follow(function(follow_map)
  local buffer_keys = {
    { keyboard.left, "<cmd>BufferLineCyclePrev<cr>", "Previous buffer" },
    { keyboard.right, "<cmd>BufferLineCycleNext<cr>", "Next buffer" },
  }
  for _, buffer_key in ipairs(buffer_keys) do
    local key = buffer_key[1]
    if key:match("^%a$") then
      follow_map("n", key:upper(), buffer_key[2], buffer_key[3])
      if key:upper() == "J" then
        follow_map("n", "<leader>J", "J", "Join the lines")
      end
    end
  end
end)

---------------
-- WHICH-KEY --
---------------

-- The keys that follow the one you pressed, by group
later(function()
  require("which-key").setup({
    preset = "helix",
    spec = {
      {
        mode = { "n", "x" },
        { "<leader>b", group = "buffer" },
        { "<leader>c", group = "code" },
        { "<leader>f", group = "file/find" },
        { "<leader>g", group = "git" },
        { "<leader>gh", group = "hunks" },
        { "<leader>q", group = "quit/session" },
        { "<leader>s", group = "search" },
        { "<leader>t", group = "tabs" },
        { "<leader>u", group = "ui" },
        { "<leader>w", group = "windows", proxy = "<c-w>" },
        -- <leader>wa takes their place (keymaps.lua)
        { "<c-w>o", hidden = true },
        { "<leader>wo", hidden = true },
        { "<leader>x", group = "diagnostics/quickfix" },
        { "[", group = "prev" },
        { "]", group = "next" },
        { "g", group = "goto" },
        { "z", group = "fold" },
      },
    },
  })
end)

map("n", "<leader>?", function() require("which-key").show({ global = false }) end, "Buffer keymaps")

--------------------
-- DRAWN IN PLACE --
--------------------

-- Colors like #cba6f7 painted in their own color, rgb() too in CSS. Set up before the
-- first screen, since it only paints buffers that open after it.
require("colorizer").setup({ filetypes = { "*", css = { rgb_fn = true } } })

-- Markdown rendered right in the buffer: headings, lists, tables
later(function() require("render-markdown").setup({}) end)
