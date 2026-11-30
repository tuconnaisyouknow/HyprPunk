import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell.Networking
import qs.components
import qs.config
import qs.services
import qs.state
import qs.theme

// What the control pill shows: a dot when a background app waits for you, network (a
// spinner while it connects), Bluetooth, caffeine while it's on, volume and battery. The
// bar and the lock screen both use it.
RowLayout {
    id: status

    // Behind the Ethernet padlock badge: the pill's own color.
    property color badgeColor: Colors.panel
    // On the bar only: the lock screen gives no way to reach the app.
    property bool showsTrayAttention: false
    // The icons a card carries out of here for now (Card.carriedIcons), their places kept
    // empty, and the icons by the same names.
    property var lifted: []
    readonly property var icons: ({
        "network": networkLabel,
        "bluetooth": bluetoothLabel,
        "caffeine": caffeineLabel,
        "volume": volumeLabel.iconItem
    })

    function networkIcon() {
        const device = NetworkStatus.device;
        if (device === null)
            return "signal_wifi_off";

        if (device.type === DeviceType.Wired)
            return device.connected ? "lan" : "settings_ethernet";

        const network = NetworkStatus.activeWifi;
        return Icons.wifi(network !== null ? network.signalStrength : 0, device.connected && Vpn.connection !== null);
    }

    spacing: Metrics.spacing.normal

    // A background app waits for you: it's in the control center.
    Rectangle {
        visible: status.showsTrayAttention && Tray.needsAttention
        Layout.preferredWidth: 7
        Layout.preferredHeight: 7
        radius: 3.5
        color: Colors.primary
    }

    // Spinner in place of the icon while NetworkManager connects (VPN included).
    Item {
        implicitWidth: NetworkStatus.connecting ? Metrics.pill.size(16) : networkLabel.implicitWidth
        implicitHeight: networkLabel.implicitHeight

        Icon {
            id: networkLabel

            visible: !NetworkStatus.connecting
            opacity: status.lifted.includes("network") ? 0 : 1
            text: status.networkIcon()
            size: Metrics.pill.label
        }

        Shape {
            id: networkSpinner

            property real sweep: 90

            visible: NetworkStatus.connecting
            anchors.centerIn: parent
            width: Metrics.pill.size(14)
            height: width
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: "transparent"
                strokeColor: Colors.alpha(Colors.primary, 0.25)
                strokeWidth: 2

                PathAngleArc {
                    centerX: networkSpinner.width / 2
                    centerY: networkSpinner.height / 2
                    radiusX: networkSpinner.width / 2 - 1
                    radiusY: networkSpinner.height / 2 - 1
                    startAngle: 0
                    sweepAngle: 360
                }

            }

            ShapePath {
                fillColor: "transparent"
                strokeColor: Colors.primary
                strokeWidth: 2
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: networkSpinner.width / 2
                    centerY: networkSpinner.height / 2
                    radiusX: networkSpinner.width / 2 - 1
                    radiusY: networkSpinner.height / 2 - 1
                    startAngle: -90
                    sweepAngle: networkSpinner.sweep
                }

            }

            // A plain animation on purpose: an Animator here held the whole shell
            // to 30 frames a second, and everything played in slow motion.
            RotationAnimation on rotation {
                running: networkSpinner.visible
                from: 0
                to: 360
                duration: 900
                loops: Animation.Infinite
            }

            // The arc stretches and shrinks as it turns.
            SequentialAnimation on sweep {
                running: networkSpinner.visible
                loops: Animation.Infinite

                NumberAnimation {
                    to: 270
                    duration: 700
                    easing.type: Easing.InOutCubic
                }

                NumberAnimation {
                    to: 40
                    duration: 700
                    easing.type: Easing.InOutCubic
                }

            }

        }

        // No locked Ethernet glyph in Material Design: a padlock badge instead.
        Rectangle {
            visible: NetworkStatus.wiredLocked && !NetworkStatus.connecting
            anchors.right: networkLabel.right
            anchors.bottom: networkLabel.bottom
            anchors.rightMargin: -4
            anchors.bottomMargin: 1
            width: 11
            height: 11
            radius: width / 2
            color: status.badgeColor

            Icon {
                anchors.centerIn: parent
                text: "lock"
                size: 9
            }

        }

    }

    // Off, on, or linked once a device is connected. Gone without an adapter.
    Icon {
        id: bluetoothLabel

        size: Metrics.pill.label
        visible: BluetoothStatus.adapter !== null
        opacity: status.lifted.includes("bluetooth") ? 0 : 1
        text: Icons.bluetooth(BluetoothStatus.enabled, BluetoothStatus.connected.length > 0)
    }

    // Caffeine on: the computer stays awake.
    Icon {
        id: caffeineLabel

        size: Metrics.pill.label
        visible: ShellState.caffeine
        opacity: status.lifted.includes("caffeine") ? 0 : 1
        text: "coffee"
    }

    IconText {
        id: volumeLabel

        visible: Audio.sink !== null
        iconOpacity: status.lifted.includes("volume") ? 0 : 1
        icon: Icons.volume(Audio.volume, Audio.muted)
        font.pixelSize: Metrics.pill.label
        text: Audio.volume + "%"
        counts: true
    }

    IconText {
        id: batteryPill

        visible: Battery.present
        // Red only when it's running out (the settings' low level), not while charging.
        color: Battery.onBattery && Battery.percent <= BatterySettings.low ? Colors.red : Colors.primary
        icon: Icons.battery(Battery.device.percentage, Battery.onBattery)
        font.pixelSize: Metrics.pill.label
        text: Battery.percent + "%"
        counts: true

        // Pulses once it's critical.
        SequentialAnimation on opacity {
            running: Battery.critical
            loops: Animation.Infinite
            onRunningChanged: {
                if (!running)
                    batteryPill.opacity = 1;

            }

            NumberAnimation {
                to: 0.4
                duration: 900
                easing.type: Easing.InOutSine
            }

            NumberAnimation {
                to: 1
                duration: 900
                easing.type: Easing.InOutSine
            }

        }

    }

}
