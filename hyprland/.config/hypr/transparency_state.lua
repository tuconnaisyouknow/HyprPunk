-- Reads which windows are see-through, saved by transparencyctl.sh: all of them, the
-- terminal alone or none. No file yet means the terminal alone. While the computer saves
-- power, none, unless you turned that off: behind a see-through window Hyprland draws
-- the blurred wallpaper again at each of the shell's frames, twice the work. Whether it
-- saves power comes from the shell, through the script, which reloads Hyprland when it
-- changes: Hyprland never asks the power daemon, its load would wait on it at boot.
local state = __require("lib.state")

local saving = state.line("transparency-saver", "on") ~= "off" and state.line("power-saving", "off") == "on"
local which = saving and "none" or state.line("transparency", "terminal")
-- Slight, so the wallpaper shows behind the blur while the text stays easy to read
local see_through = 0.9

return {
  -- Every window's opacity
  windows = which == "all" and see_through or 1,
  -- The terminal's own, when it's the only one see-through
  terminal = which ~= "all" and which ~= "none" and see_through or nil,
}
