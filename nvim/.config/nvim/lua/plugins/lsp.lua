-- Language servers, formatters and linters, and the diagnostics they give. Mason
-- installs them; Neovim's own LSP client runs the servers, conform formats on save and
-- nvim-lint adds what the servers don't check.

local icons = require("hyprpunk.icons")
local later = require("hyprpunk.later")
local map = require("hyprpunk.map")

-----------------
-- WHAT TO RUN --
-----------------

-- The language servers, by nvim-lspconfig's names
local servers = {
  "bashls", -- Runs shellcheck too
  "pyright",
  "ruff",
  "html",
  "cssls",
  "ts_ls",
  "tailwindcss",
  "eslint",
  "jdtls",
  "marksman",
  "jsonls",
  "dockerls",
  "docker_compose_language_service",
  "lua_ls",
  "hyprls",
  "taplo",
  "yamlls",
}

-- Formatters where the language's server doesn't format, or not as well
local formatters = {
  lua = { "stylua" },
  sh = { "shfmt" },
  bash = { "shfmt" },
  -- Qt 6.12's formatter rewrites the shell's QML in another style: QML keeps its own
  qml = { lsp_format = "never" },
}

-- Linters for what no server checks
local linters = {
  dockerfile = { "hadolint" },
  markdown = { "markdownlint" },
  html = { "htmlhint" },
}

-----------
-- MASON --
-----------

-- Mason puts what it installs on the PATH, for the servers and for treesitter's CLI
require("mason").setup({
  ui = {
    icons = {
      package_installed = "✓",
      package_pending = "➜",
      package_uninstalled = "✗",
    },
  },
})
-- Only translates the servers' names into Mason's packages: they're enabled below
require("mason-lspconfig").setup({ automatic_enable = false })
later(
  function()
    require("mason-tool-installer").setup({
      ensure_installed = vim.list_extend(vim.deepcopy(servers), {
        "shellcheck",
        "shfmt",
        "stylua",
        "hadolint",
        "markdownlint",
        "htmlhint",
        "tree-sitter-cli",
      }),
    })
  end
)

map("n", "<leader>cm", "<cmd>Mason<cr>", "Mason")

-------------
-- SERVERS --
-------------

-- Servers hear about files renamed from the explorer (blink adds its completion on its own)
vim.lsp.config("*", {
  capabilities = { workspace = { fileOperations = { didRename = true, willRename = true } } },
})

vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      workspace = { checkThirdParty = false },
      completion = { callSnippet = "Replace" },
      doc = { privateName = { "^_" } },
      hint = { enable = true, setType = false, paramType = true, arrayIndex = "Disable" },
    },
  },
})

vim.lsp.enable(servers)

-- QML's server comes with Qt rather than Mason, and only where Qt's tools are installed
local qmlls = "/usr/lib/qt6/bin/qmlls"
if vim.fn.executable(qmlls) == 1 then
  vim.lsp.config("qmlls", { cmd = { qmlls } })
  vim.lsp.enable("qmlls")
end

vim.lsp.inlay_hint.enable(true)

-- The keys of a server only exist in the buffers it serves
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("hyprpunk_lsp_keys", { clear = true }),
  callback = function(event)
    local function buffer_map(mode, lhs, rhs, desc) map(mode, lhs, rhs, desc, { buffer = event.buf }) end
    buffer_map("n", "gd", function() Snacks.picker.lsp_definitions() end, "Go to definition")
    buffer_map("n", "gr", function() Snacks.picker.lsp_references() end, "References")
    buffer_map("n", "gI", function() Snacks.picker.lsp_implementations() end, "Go to implementation")
    buffer_map("n", "gy", function() Snacks.picker.lsp_type_definitions() end, "Go to type definition")
    buffer_map("n", "gD", vim.lsp.buf.declaration, "Go to declaration")
    buffer_map("n", "gK", vim.lsp.buf.signature_help, "Signature help")
    buffer_map("i", "<c-k>", vim.lsp.buf.signature_help, "Signature help")
    buffer_map({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, "Code action")
    buffer_map("n", "<leader>cr", vim.lsp.buf.rename, "Rename")
    buffer_map("n", "<leader>cR", function() Snacks.rename.rename_file() end, "Rename the file")
    buffer_map("n", "<leader>cl", function() Snacks.picker.lsp_config() end, "Language servers")
    buffer_map("n", "<leader>ss", function() Snacks.picker.lsp_symbols() end, "Symbols")
    buffer_map("n", "<leader>sS", function() Snacks.picker.lsp_workspace_symbols() end, "Workspace symbols")
    -- Between the places the word under the cursor is used
    buffer_map("n", "]]", function() Snacks.words.jump(vim.v.count1) end, "Next reference")
    buffer_map("n", "[[", function() Snacks.words.jump(-vim.v.count1) end, "Previous reference")
  end,
})

-- The vim.* API and the plugins' own, when you write this config
require("lazydev").setup({
  library = {
    { path = "${3rd}/luv/library", words = { "vim%.uv" } },
    { path = "snacks.nvim", words = { "Snacks" } },
  },
})

----------------
-- FORMATTING --
----------------

-- Every save formats, through the language's formatter or else its server
require("conform").setup({
  formatters_by_ft = formatters,
  default_format_opts = { lsp_format = "fallback" },
  format_on_save = { timeout_ms = 3000 },
})
vim.o.formatexpr = "v:lua.require'conform'.formatexpr()"

map({ "n", "x" }, "<leader>cf", function() require("conform").format() end, "Format")

-------------
-- LINTING --
-------------

local lint = require("lint")
lint.linters_by_ft = linters
-- Prose here isn't wrapped at 80 columns
lint.linters.markdownlint.args = { "--disable", "MD013", "--stdin" }
-- markdownlint writes each rule's severity before it, which isn't part of the message;
-- its rules are about style, so they all stay warnings
lint.linters.markdownlint.parser = require("lint.parser").from_errorformat(
  "stdin:%l:%c %*[a-z] %m,stdin:%l %*[a-z] %m",
  { source = "markdownlint", severity = vim.diagnostic.severity.WARN }
)

-- Once the buffer knows its language, then after each save and each insert. An empty
-- buffer has nothing to check, but reaches a linter as a blank line (two for
-- markdownlint): what was found before it emptied goes instead.
vim.api.nvim_create_autocmd({ "FileType", "BufWritePost", "InsertLeave" }, {
  group = vim.api.nvim_create_augroup("hyprpunk_lint", { clear = true }),
  callback = function(event)
    local lines = vim.api.nvim_buf_get_lines(event.buf, 0, 2, false)
    if #lines > 1 or (lines[1] or "") ~= "" then
      return lint.try_lint()
    end
    for _, name in ipairs(linters[vim.bo[event.buf].filetype] or {}) do
      vim.diagnostic.reset(lint.get_namespace(name), event.buf)
    end
  end,
})

-----------------
-- DIAGNOSTICS --
-----------------

-- What the servers and the linters find, from the worst
local signs = {}
for name, icon in pairs(icons.diagnostics) do
  signs[vim.diagnostic.severity[name]] = icon
end

vim.diagnostic.config({
  severity_sort = true,
  virtual_text = { spacing = 4, source = "if_many", prefix = "●" },
  signs = { text = signs },
})

-- A jump shows what's there; ]e and ]w skip to errors and warnings only
local function diagnostic(count, severity)
  return function()
    vim.diagnostic.jump({
      count = count * vim.v.count1,
      severity = severity and vim.diagnostic.severity[severity],
      float = true,
    })
  end
end

map("n", "<leader>cd", vim.diagnostic.open_float, "Line diagnostics")
map("n", "]d", diagnostic(1), "Next diagnostic")
map("n", "[d", diagnostic(-1), "Previous diagnostic")
map("n", "]e", diagnostic(1, "ERROR"), "Next error")
map("n", "[e", diagnostic(-1, "ERROR"), "Previous error")
map("n", "]w", diagnostic(1, "WARN"), "Next warning")
map("n", "[w", diagnostic(-1, "WARN"), "Previous warning")
