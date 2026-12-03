-- Reads which windows are see-through, saved by transparencyctl.sh: all of them, the
-- terminal alone or none. No file yet means the terminal alone. While the computer saves
-- power, none, unless you turned that off: behind a see-through window Hyprland draws
-- the blurred wallpaper again at each of the shell's frames, twice the work. The shell
-- reloads Hyprland when the profile changes.
local state = __require("lib.state")

-- power-profiles-daemon's profile, nothing when it isn't running. Never started from
-- here: at boot it waits for the network, and Hyprland's load would wait with it until
-- it times out. The shell reloads Hyprland once the daemon shows a saving profile.
local function profile()
	local reply = io.popen(
		"busctl --system --auto-start=no get-property org.freedesktop.UPower.PowerProfiles "
			.. "/org/freedesktop/UPower/PowerProfiles org.freedesktop.UPower.PowerProfiles ActiveProfile 2>/dev/null"
	)
	if reply == nil then
		return nil
	end

	local answer = reply:read("*a")
	reply:close()
	return answer:match('"(.-)"')
end

local saving = state.line("transparency-saver", "on") ~= "off" and profile() == "power-saver"
local which = saving and "none" or state.line("transparency", "terminal")
-- Slight, so the wallpaper shows behind the blur while the text stays easy to read
local see_through = 0.9

return {
	-- Every window's opacity
	windows = which == "all" and see_through or 1,
	-- The terminal's own, when it's the only one see-through
	terminal = which ~= "all" and which ~= "none" and see_through or nil,
}
