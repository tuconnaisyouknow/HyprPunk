import QtQuick
import Quickshell
import Quickshell.Io

// The desktop's music wave lying flat under the lock, so the lock's snapshot doesn't
// freeze it. The lock connects while it covers the screen (Lock.qml): the desktop's wave
// (VisualizerShell.qml) settles into the floor meanwhile, tells it once its flat frame is
// shown, and rises once the lock has gone.
Scope {
    id: rest

    // The lock's end of it: asks for the rest instead of answering.
    property bool asking: false
    // Asking: connected while on.
    property bool active: false
    // Answering: a lock on its way or up wants the wave flat.
    readonly property bool asked: locks.length > 0
    property var locks: []
    readonly property string path: Quickshell.env("XDG_RUNTIME_DIR") + "/hyprpunk-wave.sock"

    // Asking: the wave lies flat.
    signal flat()

    // Answering: the wave lies flat.
    function tell() {
        for (const lock of locks) {
            lock.write("flat\n");
            lock.flush();
        }
    }

    SocketServer {
        active: !rest.asking
        path: rest.path

        handler: Socket {
            id: lock

            Component.onCompleted: rest.locks = rest.locks.concat([lock])
            // The lock has gone: the connection stays around, closed.
            onConnectedChanged: {
                if (!connected)
                    rest.locks = rest.locks.filter((other) => {
                    return other !== lock;
                });

            }
        }

    }

    Socket {
        path: rest.path
        connected: rest.asking && rest.active

        parser: SplitParser {
            onRead: (line) => {
                if (line === "flat")
                    rest.flat();

            }
        }

    }

}
