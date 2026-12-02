import QtQuick
import QtQuick.Effects

// A dark halo around words written straight on the video (the clock), for an item's
// layer.effect, as the lock screen draws its own. The accent comes from the wallpaper, so
// on a light video it barely stands out: the halo darkens the picture around the glyphs,
// and on a dark one it sinks into it unseen, with nothing to measure.
MultiEffect {
    shadowEnabled: true
    shadowColor: Colors.crust
    shadowOpacity: 0.9
    shadowBlur: 1
    // How far it reaches: about a tenth of the text's size.
    blurMax: 24
}
