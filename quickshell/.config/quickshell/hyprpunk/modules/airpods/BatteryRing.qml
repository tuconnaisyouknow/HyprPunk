import QtQuick
import QtQuick.Shapes
import qs.components
import qs.theme

// An AirPods battery ring, with the pod's letter inside (a bolt while charging)
// and the level below. Used by the popup and the sound page.
Column {
    id: ring

    // {level, charging, label}, level 0-100 or null when unknown.
    property var battery: null
    readonly property var level: battery !== null ? battery.level : null
    readonly property bool charging: battery !== null && battery.charging
    readonly property bool low: level !== null && level <= 20 && !charging

    spacing: Metrics.spacing.small

    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 40
        height: 40

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: Colors.faint
                strokeWidth: 4
                fillColor: "transparent"

                PathAngleArc {
                    centerX: 20
                    centerY: 20
                    radiusX: 18
                    radiusY: 18
                    startAngle: 0
                    sweepAngle: 360
                }

            }

            ShapePath {
                strokeColor: ring.low ? Colors.red : Colors.green
                strokeWidth: 4
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: 20
                    centerY: 20
                    radiusX: 18
                    radiusY: 18
                    startAngle: -90
                    sweepAngle: ring.level === null ? 0 : 3.6 * ring.level

                    Behavior on sweepAngle {
                        Anim {
                            token: Motion.move.large
                        }

                    }

                }

            }

        }

        Icon {
            visible: ring.charging
            anchors.centerIn: parent
            text: "bolt"
            color: Colors.green
            size: Metrics.text.title
        }

        Text {
            visible: !ring.charging
            anchors.centerIn: parent
            text: ring.battery !== null && ring.battery.label ? ring.battery.label : ""
            textFormat: Text.PlainText
            color: Colors.secondary
            font.family: Metrics.font
            font.pixelSize: Metrics.text.body
            font.weight: Font.Bold
        }

    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: ring.level === null ? "--" : ring.level + "%"
        textFormat: Text.PlainText
        color: ring.low ? Colors.red : Colors.secondary
        font.family: Metrics.font
        font.pixelSize: Metrics.text.title
        font.weight: Font.Medium
    }

}
