import QtQuick
import qs.components
import qs.theme

// A glance's first end (IslandView.glance): the workspace you went to, or the switch's
// icon. The workspace is the switcher's light grown into a disc with its number, as big
// as its app's icon at the other end, so both sides of the glance match. Its block keeps
// one size whatever it draws, so a run of glances leaves the island as it is.
// IslandView draws it at the island's end, or in the band across its bottom once it's
// open.
Item {
    id: start

    required property var glance
    // The workspace you went to (WorkspaceSwitcher).
    property var workspace: null
    property bool animated: true
    readonly property bool workspaceShown: glance.kind === "workspace"

    // The disc is as wide as an app's icon (WorkspaceApp), the switch's icon its whole size.
    implicitWidth: workspaceShown ? 2 * Math.round(Metrics.pill.appIcon / 2) : 2 * Math.ceil(switchIcon.size / 2)
    implicitHeight: workspaceShown ? implicitWidth : switchIcon.implicitHeight

    // The workspace you're on, lit as in the switcher.
    Light {
        anchors.fill: parent
        visible: start.workspaceShown
    }

    // Its number, rolling the way you go, centred on its digits' ink: a 1 leaves more
    // room on its right than a 0.
    RollingText {
        id: number

        x: (start.width - numberInk.tightBoundingRect.width) / 2 - numberInk.tightBoundingRect.x
        y: (start.height - inkHeight) / 2 - inkTop
        visible: start.workspaceShown
        text: start.workspace !== null ? String(start.workspace.id) : ""
        bothWays: true
        animated: start.animated
        color: Colors.over(Colors.primary)
        font.pixelSize: Metrics.pill.chipLabel
        font.weight: Font.Bold
    }

    TextMetrics {
        id: numberInk

        font: number.font
        text: number.text
    }

    // Placed by hand, on a whole pixel: centerIn rounds as the island grows.
    Icon {
        id: switchIcon

        x: Math.round((start.width - implicitWidth) / 2)
        anchors.verticalCenter: parent.verticalCenter
        visible: !start.workspaceShown
        text: start.glance.icon || ""
        size: Metrics.pill.label
    }

}
