import QtQuick
import Quickshell
import Quickshell.Io

// The music's loudness per pitch, for the desktop's wave (VisualizerWave): cava runs
// while the followed player plays.
Scope {
    id: cavaLevels

    // Only the player the shell follows moves the wave.
    readonly property bool playing: Players.followed !== null && Players.followed.isPlaying
    // From 0 to 1, low notes first. Empty while nothing plays.
    property var levels: []

    // Forgets the last frame once the wave has faded out, so the next song doesn't start from it
    Timer {
        running: !cavaLevels.playing
        interval: 700
        onTriggered: cavaLevels.levels = []
    }

    TiedProcess {
        running: cavaLevels.playing
        program: ["cava", "-p", Quickshell.shellPath("data/visualizer.cava")]

        // cava's frame: the levels out of 1000, separated by ';'.
        stdout: SplitParser {
            onRead: (line) => {
                const levels = line.split(";").filter((value) => {
                    return value.trim() !== "";
                }).map((value) => {
                    return Number(value) / 1000;
                });
                if (levels.length > 0)
                    cavaLevels.levels = levels;

            }
        }

    }

}
