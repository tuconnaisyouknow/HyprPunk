-- The icons the sign column, the statusline and the buffer line share, so a diagnostic
-- or a change looks the same wherever it shows.
--   require("hyprpunk.icons").diagnostics.ERROR

return {
  -- By vim.diagnostic.severity's names
  diagnostics = { ERROR = "\u{f057} ", WARN = "\u{f071} ", INFO = "\u{f05a} ", HINT = "\u{f0eb} " },
  git = { added = "\u{f0fe} ", modified = "\u{f14b} ", removed = "\u{f146} " },
}
