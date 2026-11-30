import QtQuick
import qs.components
import qs.theme

// Whether the music plays or is paused, as an icon: in the island's end while its
// equalizer doesn't dance (IslandEqualizer), and on its way into the player, where it
// becomes the equalizer (PlayerCard). Only to see, so it shows the state rather than the
// action. A change swaps the icons, the old one shrinking away as the new one grows: the
// player's morph, drawn this small, broke them into shapes that were neither.
Item {
    id: state

    property bool playing: false
    property real size: Metrics.text.title
    // Its icons are drawn as pictures, which scale smoothly: a glyph scaled steps and
    // thickens (Icon).
    readonly property bool zoomsContent: true

    implicitWidth: playIcon.implicitWidth
    implicitHeight: playIcon.implicitHeight

    Side {
        id: playIcon

        text: "play_arrow"
        size: state.size
        shown: state.playing
    }

    Side {
        text: "pause"
        size: state.size
        shown: !state.playing
    }

    component Side: Icon {
        property bool shown
        property real share: shown ? 1 : 0

        x: (parent.width - width) / 2
        y: (parent.height - height) / 2
        width: implicitWidth
        height: implicitHeight
        visible: share > 0
        opacity: share * share
        scale: 0.5 + 0.5 * share
        filled: true

        Behavior on share {
            Anim {
                token: Motion.swap
            }

        }

    }

}
