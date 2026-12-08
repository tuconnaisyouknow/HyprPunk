-- HyprPunk's Neovim, with no distribution: Neovim's own settings (lua/config), then
-- every plugin it uses, installed by vim.pack (Neovim's built-in manager) and set up in
-- lua/plugins. HyprPunk's own pieces, which both use, live in lua/hyprpunk, and yours in
-- lua/personal.lua.
-- nvim-pack-lock.json pins the plugins' versions, which move with HyprPunk's updates:
-- updating them yourself (:lua vim.pack.update()) changes the repository, and git then
-- refuses `hyprpunk update`.

require("config.options")
require("config.keymaps")
require("config.autocmds")
-- One set of keys for Neovim's windows and tmux's panes
require("hyprpunk.panes")

-------------
-- PLUGINS --
-------------

-- Parsers are compiled for the nvim-treesitter they came with, so they follow its updates
vim.api.nvim_create_autocmd("PackChanged", {
  callback = function(event)
    if event.data.spec.name == "nvim-treesitter" and event.data.kind == "update" then
      vim.schedule(function() vim.cmd("TSUpdate") end)
    end
  end,
})

local function gh(repo) return "https://github.com/" .. repo end

-- Every plugin there is, all in one place. The list is the config's, so a new one
-- installs without asking.
vim.pack.add({
  -- Interface
  gh("nvim-mini/mini.icons"),
  gh("folke/snacks.nvim"),
  gh("MunifTanjim/nui.nvim"),
  gh("folke/noice.nvim"),
  gh("nvim-lualine/lualine.nvim"),
  gh("akinsho/bufferline.nvim"),
  gh("folke/which-key.nvim"),
  gh("j-hui/fidget.nvim"),

  -- Language servers, formatters and linters
  gh("mason-org/mason.nvim"),
  gh("mason-org/mason-lspconfig.nvim"),
  gh("WhoIsSethDaniel/mason-tool-installer.nvim"),
  gh("neovim/nvim-lspconfig"),
  gh("stevearc/conform.nvim"),
  gh("mfussenegger/nvim-lint"),
  gh("folke/lazydev.nvim"),

  -- Code
  { src = gh("nvim-treesitter/nvim-treesitter"), version = "main" },
  { src = gh("nvim-treesitter/nvim-treesitter-textobjects"), version = "main" },
  gh("windwp/nvim-ts-autotag"),
  gh("folke/ts-comments.nvim"),
  -- Releases come with the fuzzy matcher already built
  { src = gh("saghen/blink.cmp"), version = vim.version.range("1") },
  gh("rafamadriz/friendly-snippets"),
  gh("nvim-mini/mini.pairs"),
  gh("Wansmer/treesj"),

  -- Editing and tools
  gh("folke/flash.nvim"),
  gh("lewis6991/gitsigns.nvim"),
  gh("MagicDuck/grug-far.nvim"),
  gh("folke/trouble.nvim"),
  gh("folke/persistence.nvim"),
  gh("catgoose/nvim-colorizer.lua"),
  gh("MeanderingProgrammer/render-markdown.nvim"),
}, { confirm = false })

vim.cmd.colorscheme("hyprpunk")

-- Snacks first, since the others call it as they set up (the statusline's colors).
-- Mason puts the tools on the PATH before treesitter needs its CLI to build parsers.
require("plugins.snacks")
require("plugins.ui")
require("plugins.lsp")
require("plugins.code")
require("plugins.editor")

-- Your own settings, kept out of git and skipped if missing. Read last, so they win.
if #vim.api.nvim_get_runtime_file("lua/personal.lua", false) > 0 then
  require("personal")
end
