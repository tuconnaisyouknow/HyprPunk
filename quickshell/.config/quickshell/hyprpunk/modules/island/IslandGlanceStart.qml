import QtQuick
import qs.components
import qs.theme

// A glance's first end (IslandView.glance): the workspace's number out of the last one,
// or the switch's icon. Its block is wide enough for anything it can draw, so a run of
// glances leaves the island as it is. IslandView draws it at the island's end, or in the
// band across its bottom once it's open.
Item {
    id: start

    required property var glance
    // The workspace you went to, and the last one with a dot (WorkspaceSwitcher).
    property var workspace: null
    property int last: 0
    property bool animated: true
    readonly property bool workspaceShown: glance.kind === "workspace"

    // The widest number it can write ("10/10", the switcher's last), rounded up to an
    // even width, or the icon's whole size.
    implicitWidth: workspaceShown ? 2 * Math.ceil(number.inkOf(widestNumberInk, widestTotalInk) / 2) : 2 * Math.ceil(switchIcon.size / 2)
    implicitHeight: workspaceShown ? number.implicitHeight : switchIcon.implicitHeight

    // Its number, rolling the way you go, centred on its ink.
    Row {
        id: number

        readonly property real inkWidth: inkOf(numberInk, totalInk)

        // From the number's first ink to the total's last.
        function inkOf(numberMetrics, totalMetrics) {
            return numberMetrics.advanceWidth - numberMetrics.tightBoundingRect.x + totalMetrics.tightBoundingRect.x + totalMetrics.tightBoundingRect.width;
        }

        x: (start.width - inkWidth) / 2 - numberInk.tightBoundingRect.x
        visible: start.workspaceShown

        RollingText {
            id: numberText

            text: start.workspace !== null ? String(start.workspace.id) : ""
            bothWays: true
            animated: start.animated
            font.pixelSize: Metrics.pill.label
            font.weight: Font.Bold
        }

        Text {
            id: total

            anchors.baseline: numberText.baseline
            text: "/" + start.last
            color: Colors.secondary
            font.family: Metrics.font
            font.pixelSize: Metrics.pill.chipLabel
        }

    }

    TextMetrics {
        id: numberInk

        font: numberText.font
        text: numberText.text
    }

    TextMetrics {
        id: totalInk

        font: total.font
        text: total.text
    }

    TextMetrics {
        id: widestNumberInk

        font: numberText.font
        text: "10"
    }

    TextMetrics {
        id: widestTotalInk

        font: total.font
        text: "/10"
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
