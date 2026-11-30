import QtQuick
import qs.components
import qs.modules.music
import qs.services
import qs.theme

// The track's cover, round, at the island's left end or at the start of the music's line
// in the open island (IslandView places it), the same cover gliding from one to the
// other. It grows in when a player starts and shrinks away when the last one quits. A
// click on it, or on the equalizer, opens the player out of the island (PlayerCard). On a
// track change it rolls like a record: the old cover out, the next one in from the side it
// comes from, with a pop.
Item {
    id: cover

    // How far it has come, 0 gone, 1 whole.
    property real arrival: 0
    property bool animated: true
    // Drawn elsewhere for now: the player's cover, flying out of it.
    property bool lifted: false

    width: Metrics.pillHeight - 2 * Metrics.islandMusicInset
    height: width
    visible: arrival > 0
    scale: arrival
    // Faster than it shrinks, so it's gone before it's a speck, and whole as it lands.
    opacity: arrival * arrival

    CoverArt {
        anchors.fill: parent
        opacity: cover.lifted ? 0 : 1
        decodeSize: 2 * Math.ceil(cover.width)
        rolls: cover.animated && !cover.lifted

        // The last cover stays while it shrinks away after the player quits.
        Binding on source {
            when: Music.player !== null
            value: Music.player?.trackArtUrl ?? ""
            restoreMode: Binding.RestoreNone
        }

    }

}
