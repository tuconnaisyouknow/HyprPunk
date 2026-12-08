-- The keyboard layout and its variant, chosen from the shell (keyboard-layoutctl.sh),
-- for input.lua. US until something else has been picked.
local state = __require("lib.state")

local keyboard = { layout = "us", variant = "" }
for _, entry in ipairs(state.pairs("keyboard-layout") or {}) do
  if entry.key == "layout" or entry.key == "variant" then
    keyboard[entry.key] = entry.value
  end
end

return keyboard
