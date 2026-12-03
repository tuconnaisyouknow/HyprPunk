import QtQuick
import qs.components
import qs.modules.workspaces
import qs.theme

// A glance's first end (IslandView.glance): the workspace you went to, or the switch's
// icon. The workspace is its number's disc, as big as its app's icon at the other end,
// so both sides of the glance match. Its block keeps one size whatever it draws, so a run
// of glances leaves the island as it is. IslandView draws it at the island's end, or in
// the band across its bottom once it's open.
Item {
    id: start

    required property var glance
    // The workspace you went to (WorkspaceSwitcher).
    property var workspace: null
    property bool animated: true
    readonly property bool workspaceShown: glance.kind === "workspace"

    // The switch's icon takes its whole size.
    implicitWidth: workspaceShown ? workspaceNumber.implicitWidth : 2 * Math.ceil(switchIcon.size / 2)
    implicitHeight: workspaceShown ? implicitWidth : switchIcon.implicitHeight

    WorkspaceNumber {
        id: workspaceNumber

        anchors.fill: parent
        visible: start.workspaceShown
        workspaceId: start.workspace !== null ? start.workspace.id : 0
        animated: start.animated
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
