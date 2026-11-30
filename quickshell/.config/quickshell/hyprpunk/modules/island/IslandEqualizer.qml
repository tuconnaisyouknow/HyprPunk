import QtQuick
import qs.config
import qs.modules.music
import qs.services
import qs.theme

// The music's equalizer, at the island's right end or at the end of the music's line in
// the open island (IslandView places it), in a slot as wide as the cover, so the island
// stays even around the time. Its bars sit closer than in the player, so the four of them
// fit the cover's circle. Kept from dancing (the music settings), the slot shows whether
// the music plays or is paused instead (MusicState): bars frozen mid-step said nothing,
// and dancing they redraw the whole screen at every frame. A click opens the player.
Item {
    id: slot

    // How far it has come, 0 gone, 1 whole.
    property real arrival: 0
    // Drawn elsewhere for now: the player's equalizer, flying out of it.
    property bool lifted: false
    // Off, the bars stand still: the island hidden under a card or the lock, where they
    // would only redraw the screen for nothing.
    property bool live: true
    // The room the slot leaves before what it draws, which counts in the gap before it.
    readonly property real slack: MusicSettings.equalizer ? bars.x : state.x
    // Where its bars stand in it, where the player's equalizer flies from.
    readonly property real barsX: bars.x

    width: Metrics.pillHeight - 2 * Metrics.islandMusicInset
    height: width
    visible: arrival > 0
    scale: arrival
    opacity: arrival * arrival

    // On a whole pixel in its slot, as it is in the player: centred, its thin bars would
    // sit across half pixels. An even number of pixels in, so its place in the island's
    // row, the gap before the bars included, stays even (IslandPart).
    Equalizer {
        id: bars

        x: 2 * Math.round((parent.width - width) / 4)
        anchors.verticalCenter: parent.verticalCenter
        visible: MusicSettings.equalizer
        opacity: slot.lifted ? 0 : 1
        playing: Music.playing
        running: slot.live && slot.visible && visible
        roundness: 1
        spacing: Metrics.spacing.hairline
    }

    MusicState {
        id: state

        x: Math.round((parent.width - width) / 2)
        y: Math.round((parent.height - height) / 2)
        visible: !MusicSettings.equalizer
        opacity: slot.lifted ? 0 : 1
        playing: Music.playing
    }

}
