-- Neovim's settings, read first so the leader exists before any mapping is made

vim.g.mapleader = " "

local opt = vim.opt

-- Lines and columns
opt.number = true
opt.relativenumber = true
opt.cursorline = true
opt.signcolumn = "yes" -- Signs coming and going would shift the text
opt.wrap = false
opt.linebreak = true
opt.list = true
opt.scrolloff = 4
opt.sidescrolloff = 8
opt.smoothscroll = true
opt.fillchars = { foldopen = "\u{f47c}", foldclose = "\u{f460}", fold = " ", foldsep = " ", diff = "╱", eob = " " }

-- Indents of two spaces, unless the language says otherwise
opt.expandtab = true
opt.shiftwidth = 2
opt.tabstop = 2
opt.shiftround = true
opt.smartindent = true

-- Folds come from treesitter where it knows the language, and start open
opt.foldlevel = 99
opt.foldmethod = "indent"
opt.foldtext = ""

-- Search
opt.ignorecase = true
opt.smartcase = true
-- :grep skips what git ignores, like the pickers
opt.grepprg = "rg --vimgrep"

-- Windows
opt.splitright = true
opt.splitbelow = true
opt.splitkeep = "screen"
opt.winminwidth = 5
opt.laststatus = 3 -- One statusline for all the splits
-- lualine shows the mode and where you are
opt.showmode = false
opt.ruler = false

-- Menus and messages
opt.pumheight = 10
opt.pumblend = 10
opt.shortmess:append({ W = true, I = true, c = true, C = true })
opt.conceallevel = 2 -- Hides markdown's * around bold and italic
opt.timeoutlen = 300 -- which-key shows up quickly

-- Files
opt.undofile = true
opt.undolevels = 10000
opt.confirm = true -- Asks to save rather than refusing to quit
opt.updatetime = 200 -- The word under the cursor lights up its other uses sooner
-- globals keeps the buffer line's order in the session
opt.sessionoptions = { "buffers", "curdir", "tabpages", "winsize", "help", "globals", "skiprtp", "folds" }

-- Editing
opt.mouse = "a"
opt.virtualedit = "block"
opt.jumpoptions = "view"

-- Markdown's own ftplugin would force 4-space indents
vim.g.markdown_recommended_style = 0
