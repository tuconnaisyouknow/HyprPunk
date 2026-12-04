pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// The shell's colors: the wallpaper's palette, written by matugen. The primary is the
// accent, the secondary the rest of what you read, in place of the greys. Every file
// takes its colors from here by role, so a new wallpaper recolors the whole shell at once.
Singleton {
    id: colors

    // A new palette lands at once: fading into it re-evaluates every color of the
    // shell on each frame, which dropped it to a few frames a second. While it lands,
    // the fades of single colors stand aside (ColorFade).
    property bool landing: false
    readonly property color crust: palette.crust
    readonly property color base: palette.base
    readonly property color surface0: palette.surface0
    readonly property color surface1: palette.surface1
    readonly property color primary: palette.primary
    readonly property color secondary: palette.secondary
    // The light the glass catches and the selected text in fields, the same on every
    // palette.
    readonly property color light: "#cdd6f4"
    // Colors that mean something, the same on every palette.
    readonly property color blue: palette.blue
    readonly property color green: palette.green
    readonly property color yellow: palette.yellow
    readonly property color peach: palette.peach
    readonly property color red: palette.red

    // Neon emits its light, daydream receives it. In neon, a state of the machine (on,
    // chosen, the current one) is a dark tube glowing at its edge rather than a surface
    // filled with the accent (GlassSurface). A selection that's a pane of glass lights up
    // inward instead, with no halo, like the button that answers, and an amount stays a
    // fill.
    readonly property bool emits: theme === "neon"
    // "neon" or "daydream", the wallpaper's theme. It comes with the palette, so the
    // lights change in the same frame as the colors.
    readonly property string theme: palette.theme

    // The cards and pills: the base, solid, or at 0.9 for the see-through glass, blurred
    // behind by Hyprland where the shell asks (ScreenShell).
    readonly property color panel: alpha(base, Session.seeThrough ? 0.9 : 1)
    // Glass a little see-through: the search and password fields inside a card, the lock
    // screen's player over the blurred desktop.
    readonly property color field: alpha(base, 0.6)
    // Selected text in the fields.
    readonly property color selection: alpha(primary, 0.35)

    // How strongly a color shows says the state of what wears it, the same everywhere, and
    // pointing at something raises it one step. What's off or unavailable shows at half:
    // the secondary for its words, the whole of it for a control.
    readonly property real offOpacity: 0.5
    readonly property color off: alpha(secondary, offOpacity)
    // The faint lines and grooves: a level's empty track, what parts a menu or a row of
    // buttons, the outline of a swatch or of a window not chosen.
    readonly property color faint: alpha(secondary, 0.2)

    // A color with its alpha replaced, for the see-through variants above and the like.
    function alpha(color, opacity) {
        return Qt.rgba(color.r, color.g, color.b, opacity);
    }

    // A light: on, chosen, the button that answers. Off, it's its color at no opacity,
    // never "transparent": that one is black, and the light would darken as it fades.
    function lit(color, on, hovered) {
        return alpha(color, !on ? 0 : hovered ? 0.95 : 0.85);
    }

    // A wash of color: a chip, the current entry of a list, what you point at in a row.
    // The pointer brings it in, or deepens one already there.
    function wash(color, on, hovered) {
        return alpha(color, [0, 0.16, 0.28][(on ? 1 : 0) + (hovered ? 1 : 0)]);
    }

    // Dark behind what sits on a picture (a window's capture, the dimmed screen around a
    // region), so it reads whatever the picture, a little deeper under the pointer.
    function veil(hovered) {
        return alpha(crust, hovered ? 0.85 : 0.65);
    }

    // The forms' boxes, sunk into the glass, a little deeper under the pointer.
    function recessed(hovered) {
        return alpha(crust, hovered ? 0.6 : 0.45);
    }

    // What's written over something lit in this color: dark on a fill, the light's own
    // color inside a tube, where dark would vanish.
    function over(light) {
        return emits ? light : base;
    }

    // Read before the first frame, so the shell never starts in a color it then
    // replaces, and again whenever wallpaperctl.sh writes a new palette.
    FileView {
        path: Session.stateDir + "/colors.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: {
            colors.landing = true;
            reload();
        }
        onLoaded: colors.landing = false
        onLoadFailed: colors.landing = false

        JsonAdapter {
            id: palette

            // HyprPunk's default palette, until the first one is written.
            property string crust: "#11111b"
            property string base: "#1e1e2e"
            property string surface0: "#313244"
            property string surface1: "#45475a"
            property string primary: "#cba6f7"
            property string secondary: "#b4befe"
            property string blue: "#89b4fa"
            property string green: "#a6e3a1"
            property string yellow: "#f9e2af"
            property string peach: "#fab387"
            property string red: "#f38ba8"
            property string theme: ""
        }

    }

}
