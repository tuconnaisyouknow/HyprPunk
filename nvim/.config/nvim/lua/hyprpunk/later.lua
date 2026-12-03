-- Setups that can wait until the first screen is drawn, so Neovim shows up at once:
-- what you type into, popups and tools. Each runs on its own turn of the event loop,
-- so keys and redraws get through between them. Headless Neovim draws nothing and skips them.
--   require("hyprpunk.later")(function() require("plugin").setup() end)

local queue = {}

vim.api.nvim_create_autocmd("UIEnter", {
  once = true,
  callback = function()
    for _, setup in ipairs(queue) do
      vim.schedule(setup)
    end
  end,
})

return function(setup) table.insert(queue, setup) end
