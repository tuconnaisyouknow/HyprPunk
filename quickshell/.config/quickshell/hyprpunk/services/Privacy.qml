pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// Is anything using the microphone or the camera? Feeds the privacy dot.
// PipeWire tells us most of it; browsers open the camera themselves, out of
// PipeWire's sight, so the camera's device is watched too.
Singleton {
    id: privacy

    readonly property bool microphoneInUse: recordingApps(PwNodeType.AudioSource).length > 0
    readonly property bool cameraInUse: recordingApps(PwNodeType.VideoSource).length > 0 || cameraUsers.length > 0
    // Process names of what has the camera's device open.
    property var cameraUsers: []

    // The apps streaming from a device of this kind, leaving out the shell itself
    // (the sound page's level meter) and the Bluetooth link.
    function recordingApps(type) {
        const names = [];
        for (const group of Pipewire.linkGroups.values) {
            const source = group.source;
            const target = group.target;
            if (source === null || target === null || source.type !== type || !target.isStream)
                continue;

            const properties = target.properties;
            const binary = properties["application.process.binary"] || "";
            if (binary === "qs" || binary === "quickshell" || (properties["media.class"] || "").endsWith("/Internal"))
                continue;

            const name = properties["application.name"] || binary || target.name;
            if (name && !names.includes(name))
                names.push(name);

        }
        return names;
    }

    // The camera's device nodes (/dev/video*), read at start and again whenever one comes or
    // goes. None, and nothing below runs.
    property var cameraNodes: []

    onCameraNodesChanged: cameraProcess.ask()

    RereadProcess {
        id: nodesRead

        command: ["sh", "-c", "ls /dev/video* 2>/dev/null"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                const nodes = text.split("\n").filter((node) => {
                    return node !== "";
                });
                if (JSON.stringify(nodes) !== JSON.stringify(privacy.cameraNodes))
                    privacy.cameraNodes = nodes;

            }
        }

    }

    // A camera plugged in or out, told once udev has let you read it.
    TiedProcess {
        program: ["udevadm", "monitor", "--udev", "--subsystem-match=video4linux"]
        running: true

        stdout: SplitParser {
            onRead: (line) => {
                if (line.includes("(video4linux)"))
                    nodesRead.ask();

            }
        }

    }

    // The kernel tells each time a node is opened or closed (inotify), so a camera nobody
    // uses costs nothing: who has it is only looked for then. A new set of nodes gets a
    // new watch, the old one ending with its object.
    Variants {
        model: privacy.cameraNodes.length > 0 ? [privacy.cameraNodes] : []

        TiedProcess {
            required property var modelData

            program: ["inotifywait", "--monitor", "--quiet", "--event", "open,close"].concat(modelData)
            running: true

            stdout: SplitParser {
                onRead: cameraProcess.ask()
            }

        }

    }

    // Who has a node open, by process name. fuser goes through /proc, so it opens no camera
    // and sets off no event of its own.
    RereadProcess {
        id: cameraProcess

        command: ["sh", "-c", 'for pid in $(fuser /dev/video* 2>/dev/null); do cat "/proc/$pid/comm"; done']

        stdout: StdioCollector {
            onStreamFinished: {
                const users = text.split("\n").filter((name) => {
                    return name !== "";
                });
                if (JSON.stringify(users) !== JSON.stringify(privacy.cameraUsers))
                    privacy.cameraUsers = users;

            }
        }

    }

}
