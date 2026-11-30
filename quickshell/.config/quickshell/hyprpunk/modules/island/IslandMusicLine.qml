import QtQuick
import qs.components
import qs.services
import qs.theme

// What plays, across the bottom of the open island while a player runs (IslandView): the
// track over its artist, between the cover and the equalizer, which glide down into its
// ends from the island's. Only to see it: a click opens the player, which has the controls.
IslandBlock {
    id: line

    // Each end's slot, where the cover and the equalizer land, and the room around them.
    readonly property real slot: Metrics.pillHeight - 2 * Metrics.islandMusicInset
    readonly property real inset: (height - slot) / 2
    property string title: ""
    property string artist: ""

    // The last track stays while the line closes after the player quits.
    Binding on title {
        when: Music.player !== null
        value: Music.player?.trackTitle || Music.player?.identity || ""
        restoreMode: Binding.RestoreNone
    }

    Binding on artist {
        when: Music.player !== null
        value: Music.player?.trackArtist || Music.player?.trackAlbum || ""
        restoreMode: Binding.RestoreNone
    }

    Column {
        x: line.inset + line.slot + Metrics.spacing.normal
        y: (line.height - height) / 2
        width: line.width - 2 * x

        // Scrolls round when it's too long, while you see it.
        MarqueeText {
            width: parent.width
            running: line.visible
            text: line.title
            color: Colors.primary
            font.family: Metrics.font
            font.pixelSize: Metrics.text.body
            font.weight: Font.DemiBold
        }

        Text {
            width: parent.width
            visible: text !== ""
            elide: Text.ElideRight
            text: line.artist
            color: Colors.secondary
            font.family: Metrics.font
            font.pixelSize: Metrics.text.small
            font.weight: Font.DemiBold
        }

    }

}
