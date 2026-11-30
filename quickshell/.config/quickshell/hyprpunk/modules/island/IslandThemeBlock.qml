import QtQuick
import qs.components
import qs.services
import qs.theme

// The theme, in the open island at the end of the wallpaper's line, the way its picture
// starts it (IslandView): a tile lit the way the theme draws its lights, emitted in neon,
// filled in daydream, with the theme's sign. A click opens the theme picker.
IslandBlock {
    id: block

    // The theme's sign: neon's light, daydream's cloud.
    readonly property var icons: ({
        "neon": "flare",
        "daydream": "cloud"
    })

    implicitWidth: Metrics.islandBlockHeight
    radius: Metrics.spacing.normal

    Light {
        anchors.fill: parent
        radius: block.radius
    }

    Icon {
        x: (parent.width - implicitWidth) / 2
        y: (parent.height - implicitHeight) / 2
        text: block.icons[Wallpapers.theme] || "palette"
        color: Colors.over(Colors.primary)
        size: Metrics.text.title
    }

}
