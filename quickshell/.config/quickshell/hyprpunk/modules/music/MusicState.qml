import QtQuick
import qs.components
import qs.theme

// Whether the music plays or is paused, as an icon: in the island's end while its
// equalizer doesn't dance (IslandEqualizer), and on its way into the player, where it
// becomes the equalizer (PlayerCard). Only to see, so it shows the state rather than the
// action. A change crossfades the icons where they stand: the player's morph, drawn this
// small, broke them into shapes that were neither, and a glyph scaled steps and thickens.
// Its box is what the icons draw, both starting at its left edge: Material centres each in
// a square with room around it, and the island counted that room in the gap before them.
Item {
    id: state

    property bool playing: false
    // Drawn by a 24 px font, the pause's bars fall on whole pixels, 4 wide (Material draws
    // them 160 units of 960): a size smaller, they ended mid-pixel and looked blurred.
    // As tall as the time's digits.
    property real size: 20

    implicitWidth: Math.max(playIcon.inkWidth, pauseIcon.inkWidth)
    implicitHeight: pauseIcon.implicitHeight

    Side {
        id: playIcon

        text: "play_arrow"
        size: state.size
        shown: state.playing
    }

    Side {
        id: pauseIcon

        text: "pause"
        size: state.size
        shown: !state.playing
    }

    // On whole pixels, as sharp as any icon at rest.
    component Side: Icon {
        id: side

        property bool shown
        property real share: shown ? 1 : 0
        readonly property real inkWidth: Math.ceil(ink.tightBoundingRect.width)

        x: -Math.round(ink.tightBoundingRect.x)
        y: Math.round((parent.height - height) / 2)
        width: implicitWidth
        height: implicitHeight
        visible: share > 0
        opacity: share
        filled: true

        TextMetrics {
            id: ink

            font: side.font
            text: side.text
        }

        Behavior on share {
            Anim {
                token: Motion.swap
            }

        }

    }

}
