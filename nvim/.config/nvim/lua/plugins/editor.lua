-- Moving around and the tools around the code: jumps, git, search and replace across the
-- project, the lists of problems and places, sessions

local later = require("hyprpunk.later")
local map = require("hyprpunk.map")

-----------
-- FLASH --
-----------

-- Jump anywhere on screen in a few keys, zk to start
later(function() require("flash").setup() end)

map({ "n", "x", "o" }, "zk", function() require("flash").jump() end, "Flash")
map({ "n", "x", "o" }, "Zk", function() require("flash").treesitter() end, "Flash treesitter")
map("o", "r", function() require("flash").remote() end, "Remote flash")
map({ "o", "x" }, "R", function() require("flash").treesitter_search() end, "Treesitter search")
map("c", "<c-s>", function() require("flash").toggle() end, "Toggle flash search")

---------
-- GIT --
---------

-- The changed lines in the margin, and the hunks at hand: a bar beside the lines that
-- changed, an arrow where lines went, staged or not
local signs = {
  add = { text = "▎" },
  change = { text = "▎" },
  delete = { text = "\u{f0da}" },
  topdelete = { text = "\u{f0da}" },
  changedelete = { text = "▎" },
  untracked = { text = "▎" },
}

later(function()
  require("gitsigns").setup({
    signs = signs,
    signs_staged = signs,
    on_attach = function(buffer)
      local function buffer_map(mode, lhs, rhs, desc) map(mode, lhs, rhs, desc, { buffer = buffer }) end
      local gs = package.loaded.gitsigns
      -- In a diff, ]h and [h keep jumping between the diff's own changes
      local function hunk(direction, key)
        return function()
          if vim.wo.diff then
            vim.cmd.normal({ key, bang = true })
          else
            gs.nav_hunk(direction)
          end
        end
      end
      buffer_map("n", "]h", hunk("next", "]c"), "Next hunk")
      buffer_map("n", "[h", hunk("prev", "[c"), "Previous hunk")
      buffer_map("n", "]H", function() gs.nav_hunk("last") end, "Last hunk")
      buffer_map("n", "[H", function() gs.nav_hunk("first") end, "First hunk")
      buffer_map({ "n", "x" }, "<leader>ghs", ":Gitsigns stage_hunk<cr>", "Stage the hunk")
      buffer_map({ "n", "x" }, "<leader>ghr", ":Gitsigns reset_hunk<cr>", "Reset the hunk")
      buffer_map("n", "<leader>ghS", gs.stage_buffer, "Stage the buffer")
      buffer_map("n", "<leader>ghu", gs.undo_stage_hunk, "Undo the stage")
      buffer_map("n", "<leader>ghR", gs.reset_buffer, "Reset the buffer")
      buffer_map("n", "<leader>ghp", gs.preview_hunk_inline, "Preview the hunk")
      buffer_map("n", "<leader>ghb", function() gs.blame_line({ full = true }) end, "Blame the line")
      buffer_map("n", "<leader>ghB", function() gs.blame() end, "Blame the buffer")
      buffer_map("n", "<leader>ghd", gs.diffthis, "Diff this")
      buffer_map("n", "<leader>ghD", function() gs.diffthis("~") end, "Diff this against the last commit")
      buffer_map({ "o", "x" }, "ih", ":<C-U>Gitsigns select_hunk<cr>", "The hunk")
    end,
  })
end)

---------------------
-- SEARCH, REPLACE --
---------------------

later(function() require("grug-far").setup({ headerMaxWidth = 80 }) end)

-- Search and replace across the project, in files like this one to start with
map({ "n", "x" }, "<leader>sr", function()
  local ext = vim.bo.buftype == "" and vim.fn.expand("%:e")
  require("grug-far").open({
    transient = true,
    prefills = { filesFilter = ext and ext ~= "" and "*." .. ext or nil },
  })
end, "Search and replace")

-----------
-- LISTS --
-----------

-- The project's problems, symbols and lists in trouble's panel, or Neovim's own lists
later(function() require("trouble").setup({ modes = { lsp = { win = { position = "right" } } } }) end)

map("n", "<leader>xx", "<cmd>Trouble diagnostics toggle<cr>", "Diagnostics")
map("n", "<leader>xX", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", "Buffer diagnostics")
map("n", "<leader>cs", "<cmd>Trouble symbols toggle<cr>", "Symbols")
map("n", "<leader>cS", "<cmd>Trouble lsp toggle<cr>", "References, definitions…")
map("n", "<leader>xL", "<cmd>Trouble loclist toggle<cr>", "Location list (trouble)")
map("n", "<leader>xQ", "<cmd>Trouble qflist toggle<cr>", "Quickfix list (trouble)")
map(
  "n",
  "<leader>xl",
  function() pcall(vim.fn.getloclist(0, { winid = 0 }).winid ~= 0 and vim.cmd.lclose or vim.cmd.lopen) end,
  "Location list"
)
map(
  "n",
  "<leader>xq",
  function() pcall(vim.fn.getqflist({ winid = 0 }).winid ~= 0 and vim.cmd.cclose or vim.cmd.copen) end,
  "Quickfix list"
)

-- [q and ]q walk trouble's list while it's open, and the quickfix list otherwise
local function walk(step, command)
  return function()
    if require("trouble").is_open() then
      require("trouble")[step]({ skip_groups = true, jump = true })
    else
      pcall(command)
    end
  end
end
map("n", "[q", walk("prev", vim.cmd.cprev), "Previous item")
map("n", "]q", walk("next", vim.cmd.cnext), "Next item")

-------------
-- SESSION --
-------------

-- Each folder remembers the files you had open. Set up before the first screen: the
-- dashboard asks it whether this folder has a session.
require("persistence").setup()

map("n", "<leader>qs", function() require("persistence").load() end, "Restore the session")
map("n", "<leader>qS", function() require("persistence").select() end, "Select a session")
map("n", "<leader>ql", function() require("persistence").load({ last = true }) end, "Restore the last session")
-- A session saved while no window showed a file (the dashboard was up) holds its files
-- in the background: the window shows the last one you used instead of staying empty
vim.api.nvim_create_autocmd("User", {
  group = vim.api.nvim_create_augroup("hyprpunk_session", { clear = true }),
  pattern = "PersistenceLoadPost",
  callback = function()
    if vim.api.nvim_buf_get_name(0) ~= "" then
      return
    end
    local files = vim.fn.getbufinfo({ buflisted = 1 })
    table.sort(files, function(a, b) return a.lastused > b.lastused end)
    if files[1] then
      vim.cmd.buffer(files[1].bufnr)
    end
  end,
})

-- Forgetting the folder's session also stops saving it when you quit, or it would be back
map("n", "<leader>qd", function()
  local file = require("hyprpunk.session").file()
  require("persistence").stop()
  if file then
    os.remove(file)
  end
  vim.notify(file and "Session forgotten" or "No session here")
end, "Forget this folder's session")
map("n", "<leader>qa", function()
  local kept = require("hyprpunk.session").file()
  local forgotten = 0
  for _, file in ipairs(require("persistence").list()) do
    if file ~= kept and os.remove(file) then
      forgotten = forgotten + 1
    end
  end
  vim.notify(("%d sessions forgotten"):format(forgotten))
end, "Forget all the other sessions")
