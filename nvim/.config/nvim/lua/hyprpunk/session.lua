-- The session of the folder Neovim runs in, found as persistence's load() finds it:
-- the git branch's, otherwise the folder's. The dashboard offers it, <leader>qd forgets it.
--   require("hyprpunk.session").file()   its path, or nil when there's none

local M = {}

function M.file()
  local persistence = require("persistence")
  for _, file in ipairs({ persistence.current(), persistence.current({ branch = false }) }) do
    if vim.fn.filereadable(file) == 1 then
      return file
    end
  end
end

return M
