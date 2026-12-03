-- How every key of this config is made: silent, with a description which-key and the
-- keymaps picker show. The options add what a key needs on top (buffer, expr).
--   map(mode, lhs, rhs, "What it does", { buffer = 0 })

return function(mode, lhs, rhs, desc, opts)
  vim.keymap.set(mode, lhs, rhs, vim.tbl_extend("force", { silent = true, desc = desc }, opts or {}))
end
