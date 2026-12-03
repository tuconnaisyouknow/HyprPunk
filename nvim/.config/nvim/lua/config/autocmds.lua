-- What Neovim does on its own as files and windows come and go

local function autocmd(event, opts)
  opts.group = vim.api.nvim_create_augroup("hyprpunk_" .. opts.group, { clear = true })
  vim.api.nvim_create_autocmd(event, opts)
end

-- A file changed outside Neovim (git, a formatter) is read again when you come back
autocmd({ "FocusGained", "TermClose", "TermLeave" }, {
  group = "checktime",
  callback = function()
    if vim.o.buftype ~= "nofile" then
      vim.cmd("checktime")
    end
  end,
})

-- What you yank flashes
autocmd("TextYankPost", {
  group = "highlight_yank",
  callback = function() vim.hl.on_yank() end,
})

-- Splits share the space again when the terminal resizes
autocmd("VimResized", {
  group = "resize_splits",
  callback = function()
    local tab = vim.fn.tabpagenr()
    vim.cmd("tabdo wincmd =")
    vim.cmd("tabnext " .. tab)
  end,
})

-- A file opens where you left it, except commit messages, which are new each time
autocmd("BufReadPost", {
  group = "last_place",
  callback = function(event)
    if vim.bo[event.buf].filetype == "gitcommit" then
      return
    end
    local mark = vim.api.nvim_buf_get_mark(event.buf, '"')
    if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(event.buf) then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Windows you only read close with q, and stay out of the buffer list
autocmd("FileType", {
  group = "close_with_q",
  pattern = { "checkhealth", "gitsigns-blame", "grug-far", "help", "qf" },
  callback = function(event)
    vim.bo[event.buf].buflisted = false
    vim.schedule(function()
      vim.keymap.set("n", "q", function()
        vim.cmd("close")
        pcall(vim.api.nvim_buf_delete, event.buf, { force = true })
      end, { buffer = event.buf, silent = true, desc = "Quit the buffer" })
    end)
  end,
})

-- Man pages close with q on their own
autocmd("FileType", {
  group = "man_unlisted",
  pattern = "man",
  callback = function(event) vim.bo[event.buf].buflisted = false end,
})

-- Prose wraps and is spell-checked
autocmd("FileType", {
  group = "wrap_spell",
  pattern = { "text", "plaintex", "typst", "gitcommit", "markdown" },
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.spell = true
  end,
})

-- JSON's quotes would vanish under conceal
autocmd("FileType", {
  group = "json_conceal",
  pattern = { "json", "jsonc", "json5" },
  callback = function() vim.opt_local.conceallevel = 0 end,
})

-- Saving into a folder that doesn't exist yet creates it
autocmd("BufWritePre", {
  group = "create_dir",
  callback = function(event)
    if event.match:match("^%w%w+:[\\/][\\/]") then
      return
    end
    local file = vim.uv.fs_realpath(event.match) or event.match
    vim.fn.mkdir(vim.fn.fnamemodify(file, ":p:h"), "p")
  end,
})
