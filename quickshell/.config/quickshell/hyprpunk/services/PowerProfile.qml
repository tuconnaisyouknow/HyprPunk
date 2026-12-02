pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower as UPower

// The power profile, through power-profiles-daemon: the one in use, followed as it
// changes whoever changes it, and the ones there are, listed once at startup.
Singleton {
    id: power

    // UPower's profiles by their number, as power-profiles-daemon names them.
    readonly property var names: ["power-saver", "balanced", "performance"]
    readonly property string current: names[UPower.PowerProfiles.profile] ?? "balanced"
    // Saver, balanced, then performance where the computer has it.
    property var profiles: []
    // Laptops and desktops alike: power-profiles-daemon always has at least saver and
    // balanced, so fewer means it isn't running.
    readonly property bool available: profiles.length > 1

    function set(profile) {
        const index = names.indexOf(profile);
        if (index >= 0)
            UPower.PowerProfiles.profile = index;

    }

    Process {
        // Profile lines look like "* balanced:" (active) or "  performance:".
        command: ["powerprofilesctl", "list"]
        running: true
        onExited: (exitCode) => {
            if (exitCode !== 0)
                power.profiles = [];

        }

        stdout: StdioCollector {
            onStreamFinished: {
                const profiles = [];
                const pattern = /^[* ] ([a-z-]+):$/gm;
                let match;
                while ((match = pattern.exec(text)) !== null) {
                    profiles.push(match[1]);
                }
                profiles.sort((a, b) => {
                    return power.names.indexOf(a) - power.names.indexOf(b);
                });
                power.profiles = profiles;
            }
        }

    }

}
