import QtQuick
import qs.components
import qs.theme

// A check box for the control center's forms: a small glass square that turns to the accent
// when checked, and bounces when clicked.
Item {
    id: check

    required property string label
    property bool checked: false

    signal toggled()

    function activate() {
        checkBounce.restart();
        checked = !checked;
        toggled();
    }

    implicitWidth: row.implicitWidth
    implicitHeight: 24
    opacity: enabled ? 1 : Colors.offOpacity
    activeFocusOnTab: true

    Row {
        id: row

        anchors.verticalCenter: parent.verticalCenter
        spacing: Metrics.spacing.normal

        Rectangle {
            id: box

            width: 20
            height: 20
            radius: 7
            color: "transparent"

            GlassSurface {
                radius: parent.radius
                hovered: checkHover.hovered
                backgroundColor: Colors.lit(Colors.primary, check.checked, checkHover.hovered)
                lit: true

                ColorFade on backgroundColor {
                    token: Motion.color.small
                }

            }

            Icon {
                anchors.centerIn: parent
                visible: check.checked
                text: "check"
                color: Colors.over(Colors.primary)
                size: Metrics.text.small
            }

            BounceAnimation {
                id: checkBounce

                target: box
            }

        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: check.label
            textFormat: Text.PlainText
            color: Colors.secondary
            font.family: Metrics.font
            font.pixelSize: Metrics.text.body
        }

    }

    HoverHandler {
        id: checkHover

        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        gesturePolicy: TapHandler.ReleaseWithinBounds
        onTapped: check.activate()
    }

}
