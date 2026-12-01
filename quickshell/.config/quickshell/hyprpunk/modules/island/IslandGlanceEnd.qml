import QtQuick
import qs.components
import qs.modules.workspaces
import qs.theme

// A glance's other end (IslandView.glance): the app you were last on in the workspace,
// or whether the switch is on. The app's icon is as big as the workspace's disc at the
// other end; the switch's chip is as wide for on as for off. IslandView draws it at the
// island's end, or in the band across its bottom once it's open.
Item {
    id: end

    required property var glance
    // The workspace you went to (WorkspaceSwitcher).
    property var workspace: null
    property bool animated: true
    readonly property bool workspaceShown: glance.kind === "workspace"

    implicitWidth: workspaceShown ? app.implicitWidth : switchState.width
    implicitHeight: workspaceShown ? app.implicitHeight : switchState.height

    WorkspaceApp {
        id: app

        x: (end.width - inkWidth) / 2 - inkLeft
        anchors.verticalCenter: parent.verticalCenter
        visible: end.workspaceShown
        workspace: end.workspace
        animated: end.animated
        size: Metrics.pill.appIcon
    }

    // On, a light; off, a plain chip, like the time's chips. As wide for on as for off,
    // so the word changes and the chip doesn't.
    Rectangle {
        id: switchState

        x: Math.round((end.width - width) / 2)
        anchors.verticalCenter: parent.verticalCenter
        visible: !end.workspaceShown
        width: 2 * Math.ceil(Math.max(onInk.advanceWidth, offInk.advanceWidth) / 2) + 2 * Metrics.spacing.large
        height: Metrics.pill.chipHeight
        radius: height / 2
        color: Colors.alpha(Colors.secondary, end.glance.enabled ? 0 : 0.16)

        Light {
            anchors.fill: parent
            radius: parent.radius
            opacity: end.glance.enabled ? 1 : 0
        }

        Readout {
            id: switchWord

            x: (parent.width - implicitWidth) / 2
            anchors.verticalCenter: parent.verticalCenter
            text: end.glance.enabled ? "On" : "Off"
            ink: end.glance.enabled ? Colors.over(Colors.primary) : Colors.secondary
            font.pixelSize: Metrics.pill.chipLabel
            font.weight: Font.Bold
        }

        TextMetrics {
            id: onInk

            font: switchWord.font
            text: "On"
        }

        TextMetrics {
            id: offInk

            font: switchWord.font
            text: "Off"
        }

    }

}
