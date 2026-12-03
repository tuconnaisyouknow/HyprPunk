-- Understanding and writing code: treesitter's syntax trees, completion and snippets,
-- what closes on its own, and blocks split or joined

local later = require("hyprpunk.later")
local map = require("hyprpunk.map")

----------------
-- TREESITTER --
----------------

local parsers = {
  "bash",
  "c",
  "css",
  "diff",
  "dockerfile",
  "html",
  "hyprlang",
  "java",
  "javascript",
  "jsdoc",
  "json",
  "lua",
  "luadoc",
  "luap",
  "markdown",
  "markdown_inline",
  "printf",
  "python",
  "qmljs",
  "query",
  "regex",
  "toml",
  "tsx",
  "typescript",
  "vim",
  "vimdoc",
  "xml",
  "yaml",
}

-- Installs what's missing in the background; the rest is already there
later(function() require("nvim-treesitter").install(parsers) end)

-- Highlights, indents and folds come from the tree wherever there's a parser for it
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("hyprpunk_treesitter", { clear = true }),
  callback = function(event)
    local lang = vim.treesitter.language.get_lang(event.match)
    if not (lang and pcall(vim.treesitter.start, event.buf, lang)) then
      return
    end
    if vim.treesitter.query.get(lang, "indents") then
      vim.bo[event.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
    if vim.treesitter.query.get(lang, "folds") then
      vim.wo.foldmethod = "expr"
      vim.wo.foldexpr = "v:lua.vim.treesitter.foldexpr()"
    end
  end,
})

-- ]f [f between functions, ]c [c classes, ]a [a parameters; capitals reach their end
require("nvim-treesitter-textobjects").setup({ move = { set_jumps = true } })

local moves = {
  goto_next_start = { ["]f"] = "@function.outer", ["]c"] = "@class.outer", ["]a"] = "@parameter.inner" },
  goto_next_end = { ["]F"] = "@function.outer", ["]C"] = "@class.outer", ["]A"] = "@parameter.inner" },
  goto_previous_start = { ["[f"] = "@function.outer", ["[c"] = "@class.outer", ["[a"] = "@parameter.inner" },
  goto_previous_end = { ["[F"] = "@function.outer", ["[C"] = "@class.outer", ["[A"] = "@parameter.inner" },
}

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("hyprpunk_textobjects", { clear = true }),
  callback = function(event)
    local lang = vim.treesitter.language.get_lang(event.match)
    local ok, textobjects = pcall(vim.treesitter.query.get, lang or event.match, "textobjects")
    if not (ok and textobjects) then
      return
    end
    for method, keys in pairs(moves) do
      for key, query in pairs(keys) do
        map({ "n", "x", "o" }, key, function()
          -- In a diff, ]c and [c stay Vim's jumps between changes
          if vim.wo.diff and key:find("[cC]") then
            return vim.cmd("normal! " .. key)
          end
          require("nvim-treesitter-textobjects.move")[method](query, "textobjects")
        end, method:gsub("_", " ") .. " " .. query, { buffer = event.buf })
      end
    end
  end,
})

-- HTML and JSX tags close and rename in pairs
later(function() require("nvim-ts-autotag").setup() end)
-- gc comments with the right marks inside mixed files (JSX, Vue, Markdown)
later(function() require("ts-comments").setup() end)

----------------
-- COMPLETION --
----------------

-- Enter accepts. Tab goes to the snippet's next field, and otherwise out of the brackets.
later(function()
  require("blink.cmp").setup({
    keymap = {
      preset = "enter",
      ["<C-y>"] = { "select_and_accept" },
      ["<Tab>"] = { "snippet_forward", "fallback" },
    },
    appearance = { nerd_font_variant = "mono" },
    completion = {
      accept = { auto_brackets = { enabled = true } },
      menu = { draw = { treesitter = { "lsp" } } },
      documentation = { auto_show = true, auto_show_delay_ms = 200 },
      ghost_text = { enabled = true },
    },
    sources = {
      default = { "lsp", "path", "snippets", "buffer" },
      per_filetype = { lua = { inherit_defaults = true, "lazydev" } },
      -- The words already in your buffers always come along: blink would only offer them
      -- when the server has nothing, and a server almost always has something
      providers = {
        lsp = { fallbacks = {} },
        path = { fallbacks = {} },
        lazydev = { name = "LazyDev", module = "lazydev.integrations.blink", score_offset = 100 },
      },
    },
    -- In the command line, the menu shows for commands and the arrows keep moving the cursor
    cmdline = {
      keymap = { preset = "cmdline", ["<Right>"] = false, ["<Left>"] = false },
      completion = {
        list = { selection = { preselect = false } },
        menu = {
          auto_show = function() return vim.fn.getcmdtype() == ":" end,
        },
        ghost_text = { enabled = true },
      },
    },
  })
end)

----------------
-- PAIRS, TAB --
----------------

-- Brackets and quotes close as you open them
later(function() require("mini.pairs").setup({ modes = { insert = true, command = true, terminal = false } }) end)

-- Tab jumps past the end of the innermost brackets or quotes around the cursor on its
-- line, Shift+Tab back before their start; again, out of the next ones. With nothing
-- around the cursor, Tab is a plain Tab. The pairs come from treesitter's tree, so a
-- quote in a comment or an escaped one never counts.
--
-- Inserting on a visual block types the same text on every line, so there both keys
-- stay plain: a jump would move the cursor away from the block.
local block_insert = false

vim.api.nvim_create_autocmd("ModeChanged", {
  group = vim.api.nvim_create_augroup("hyprpunk_block_insert", { clear = true }),
  pattern = "*:i",
  callback = function() block_insert = vim.v.event.old_mode == "\22" end,
})

local closers = { ["("] = ")", ["["] = "]", ["{"] = "}", ['"'] = '"', ["'"] = "'", ["`"] = "`" }

-- Where the innermost pair around the cursor starts and ends on its line, if there's one.
-- A string's prefix (Python's f", rb") belongs to its pair.
local function pair_around_cursor()
  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  row = row - 1
  local ok, node = pcall(function()
    vim.treesitter.get_parser():parse()
    return vim.treesitter.get_node({ pos = { row, col }, ignore_injections = false })
  end)
  node = ok and node or nil
  while node do
    local start_row, start_col, end_row, end_col = node:range()
    if start_row == row and end_row == row and start_col < col and col < end_col then
      local text = vim.treesitter.get_node_text(node, 0)
      local opener = text:match("^[%(%[{]") or text:match("^%a?%a?([\"'`])")
      if opener and text:sub(-1) == closers[opener] then
        return start_col, end_col
      end
    end
    node = node:parent()
  end
end

-- An expression map, so the completion menu's fallback runs it in turn
local function tab_key(key, plain, to_end)
  return function()
    if block_insert then
      return key
    end
    local start_col, end_col = pair_around_cursor()
    if not start_col then
      return plain
    end
    return ("<Cmd>call cursor(line('.'), %d)<CR>"):format((to_end and end_col or start_col) + 1)
  end
end

map("i", "<Tab>", tab_key("<Tab>", "<Tab>", true), "Jump out of the brackets", { expr = true })
map("i", "<S-Tab>", tab_key("<S-Tab>", "", false), "Jump back before the brackets", { expr = true })

-- A block (arguments, a table, an object) goes from one line to one item a line and
-- back. One key does both: treesj's own three keys would take Space+s from the searches.
later(function() require("treesj").setup({ use_default_keymaps = false, max_join_length = 9999 }) end)

map("n", "<leader>m", function() require("treesj").toggle() end, "Split or join the block")
