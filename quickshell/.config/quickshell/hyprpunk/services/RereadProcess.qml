import Quickshell.Io

// A command that reads a state again each time it's told the state changed (ask()).
// Told while a read is on its way, it reads once more after it: that read may have
// started before the change, and the last one must see it.
Process {
    id: reread

    // Told of a change while reading.
    property bool asked: false

    function ask() {
        if (running)
            asked = true;
        else
            running = true;
    }

    onExited: {
        if (asked) {
            asked = false;
            running = true;
        }
    }
}
