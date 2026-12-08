-- Your own keyboard, mouse and touchpad settings, read after input.lua so they win.
-- install.sh copies this example into ~/.config/hypr/personal/ once; edit that copy.
-- Uncomment what you want, it all does nothing as it stands.

-- hl.config({
--   input = {
--     -- The keyboard layout is left out: the shell's settings pick it for you
--     sensitivity = -0.3,
--     touchpad = { natural_scroll = true },
--   },
-- })

-- A second layout to type in, Russian here, switched with Alt+Shift (the island shows
-- which you're on). The settings' stays first: the shortcuts are read on it, so they
-- keep their letters whichever you type in.
-- hl.config({
--   input = {
--     kb_layout = hyprpunk.keyboard.layout .. ",ru",
--     kb_variant = hyprpunk.keyboard.variant .. ",",
--     kb_options = "grp:alt_shift_toggle",
--   },
-- })

-- A gesture already set in input.lua has to be unset before you give it a new action
-- hl.gesture({ fingers = 3, direction = "horizontal", action = "unset" })
-- hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace", scale = 1.5 })
