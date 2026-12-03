import QtQuick
import qs.components
import qs.theme

// A workspace's number on the switcher's light grown into a disc, rolling the way you go.
// The island's glance shows the workspace you went to with it (IslandGlanceStart), the
// preview card the one you're looking at (WorkspacePreviewCard).
Item {
    id: disc

    // The workspace's id, 0 for none.
    property int workspaceId: 0
    property bool animated: true

    // As wide as an app's icon (WorkspaceApp): the glance sets one at each of its ends.
    implicitWidth: 2 * Math.round(Metrics.pill.appIcon / 2)
    implicitHeight: implicitWidth

    Light {
        anchors.fill: parent
    }

    // Centred on its digits' ink: a 1 leaves more room on its right than a 0.
    RollingText {
        id: number

        x: (disc.width - numberInk.width) / 2 - numberInk.left
        y: (disc.height - inkHeight) / 2 - inkTop
        text: disc.workspaceId !== 0 ? String(disc.workspaceId) : ""
        bothWays: true
        animated: disc.animated
        color: Colors.over(Colors.primary)
        font.pixelSize: Metrics.pill.chipLabel
        font.weight: Font.Bold
    }

    InkMetrics {
        id: numberInk

        font: number.font
        text: number.text
    }

}
