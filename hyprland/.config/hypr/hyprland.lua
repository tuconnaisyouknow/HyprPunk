-- HyprPunk's Hyprland setup. This file only loads the pieces in order, each about
-- one thing; what the shell's settings saved is read by the *_state.lua files.
-- Your own changes go in ~/.config/hypr/personal/, which install.sh starts from the
-- examples in the dotfiles' personal.example folder.

-- What the modules share with your personal files: programs, bind, app, autostart…
hyprpunk = {}

-- HyprPunk's scripts, for the commands that run them
hyprpunk.scripts = os.getenv("HOME") .. "/.local/lib/hyprpunk"

require("monitors")    -- Screens
require("workspaces")  -- Which workspace lives on which screen, per machine
require("input")       -- Keyboard, mouse, touchpad and gestures
require("looknfeel")   -- Gaps, borders, blur, animations and layout
require("accent")      -- The wallpaper's accent on the borders, and the background before it
require("rules")       -- Where apps open, and the shell's blurred layers
require("keybindings") -- Shortcuts
require("env")         -- Environment variables
require("autostart")   -- What starts with the session, and screen hotplug

-- Your files come last, so whatever they set wins. Each one is skipped if it doesn't exist.
for _, name in ipairs({ "input", "rules", "keybindings", "env", "autostart" }) do
  if package.searchpath("personal." .. name, package.path) then
    require("personal." .. name)
  end
end

-- Your terminal and editor, for every app and the shell's commands. Set here, after
-- your files, so a change you make there counts.
hl.env("TERMINAL", hyprpunk.programs.terminal)
hl.env("EDITOR", hyprpunk.programs.editor)

-- The terminal alone see-through, when the settings ask for it. Its windows are known
-- by its command's name, which most terminals give them (kitty, com.mitchellh.ghostty).
local see_through = __require("transparency_state").terminal
local terminal = hyprpunk.programs.terminal:match("^%S*"):match("[^/]*$")
if see_through and terminal ~= "" then
  hl.window_rule({
    match = { class = "(?i)^(.*\\.)?" .. terminal:gsub("%p", "\\%0") .. "$" },
    opacity = see_through .. " " .. see_through,
  })
end
