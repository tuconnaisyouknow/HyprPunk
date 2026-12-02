import QtQuick
import QtQuick.Effects
import qs.theme

// A dark halo around words written straight on the picture (the lock's clock and
// lyrics), for an item's layer.effect. The accent comes from the wallpaper, so on a light
// one it barely stands out: the halo darkens the picture around the glyphs, and on a dark
// one it sinks into it unseen, with nothing to measure.
MultiEffect {
    // How much of it there is: the clock's grows as it leaves the island.
    property real strength: 1

    shadowEnabled: true
    shadowColor: Colors.crust
    shadowOpacity: 0.9 * strength
    shadowBlur: 1
    // How far it reaches: about a tenth of the text's size.
    blurMax: 24
}
