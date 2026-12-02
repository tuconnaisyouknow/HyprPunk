pragma Singleton

import QtQuick

// The login screen's colors, by the shell's roles (its theme/Colors.qml): the wallpaper's
// palette, which wallpaperctl.sh has written where theme.conf.user points. SDDM reads it
// over theme.conf and its default colors. The primary is the accent, the secondary the
// rest of what you read.
QtObject {
    readonly property color crust: config.crust
    readonly property color base: config.base
    readonly property color primary: config.primary
    readonly property color secondary: config.secondary
    readonly property color red: config.red
    // The light the glass catches, the same on every palette.
    readonly property color light: "#cdd6f4"
    // Neon emits its light, daydream receives it: what's lit is a dark tube glowing at
    // its edge in neon, a shape filled with its color in daydream (Light).
    readonly property bool emits: config.theme === "neon"
    // Only the liquid glass lets the video through, blurred (Pill). The classic one is
    // solid, as in the shell.
    readonly property bool seeThrough: config.glass === "liquid"
    // The pills: the base, solid, or at 0.9 for the see-through glass.
    readonly property color panel: alpha(base, seeThrough ? 0.9 : 1)

    // A color with its alpha replaced.
    function alpha(color, opacity) {
        return Qt.rgba(color.r, color.g, color.b, opacity);
    }

    // What's written over something lit in this color: dark on a fill, the light's own
    // color inside a tube, where dark would vanish.
    function over(light) {
        return emits ? light : base;
    }

}
