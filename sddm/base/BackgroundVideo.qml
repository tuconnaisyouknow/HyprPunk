import QtQuick

// The theme's video behind the login screen. Starting it takes longer than drawing the
// whole screen: QtMultimedia loads FFmpeg and opens the file before the first frame can
// show. So the screen comes first, on its own color, and the video once asked to start,
// loaded by its path so that even its import waits (VideoPlayer).
Item {
    id: background

    // The screen has arrived: the video may start.
    property bool started: false

    Loader {
        anchors.fill: parent
        active: background.started
        source: "VideoPlayer.qml"
    }

}
