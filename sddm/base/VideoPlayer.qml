import QtMultimedia
import QtQuick

// The theme's video, looping, cropped to fill the screen. It comes out of the screen's
// color with its first frame rather than appearing at once.
Item {
    id: player

    // Its first frame is there.
    property bool playing: false

    MediaPlayer {
        source: "bg.mp4"
        autoPlay: true
        loops: MediaPlayer.Infinite
        videoOutput: videoOutput
    }

    VideoOutput {
        id: videoOutput

        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
        opacity: player.playing ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Motion.videoIn.duration
                easing.type: Motion.videoIn.easing
            }

        }

    }

    Connections {
        function onVideoFrameChanged() {
            player.playing = true;
        }

        target: videoOutput.videoSink
        enabled: !player.playing
    }

}
