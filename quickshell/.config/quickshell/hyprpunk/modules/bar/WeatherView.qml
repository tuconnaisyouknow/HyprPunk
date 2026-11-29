import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config
import qs.services
import qs.theme

// The weather over the calendar (Weather.qml): now in large, the condition and the
// place beside it, its details under it, then the next hours spread over the width. When the hour turns, they slide a column to the left
// and the next one comes in from the right, like the months. Without a forecast it says
// so in the same room, so the card keeps one shape: its icons stand as clouds
// meanwhile, to keep their height.
Item {
    id: view

    // The island's clock, which moves the hours along.
    required property date now
    // The gap between the calendar's days, kept between the hours.
    required property int columnGap
    // Now and the hours after it: few enough to be read at a glance, and large.
    readonly property int hourCount: 5
    readonly property real columnWidth: (width - (hourCount - 1) * columnGap) / hourCount
    // The card is open: hidden, its animations stand still, so the hours just change.
    required property bool shown

    readonly property bool available: Weather.availableAt(now)
    readonly property var current: Weather.current
    // The hours from the one we're in, and the ones drawn: the old ones until they've
    // slid out.
    readonly property var latestHours: Weather.hoursFrom(now)
    property var hours: latestHours
    // The hour we're in, for its chance of rain.
    readonly property var thisHour: latestHours.length > 0 ? latestHours[0] : null
    // The hours on their way out or in.
    property real hoursSlideX: 0
    property real hoursOpacity: 1

    // A new forecast changes the hours in place; only a turning hour moves them. One
    // that turns while they slide waits for them to land.
    function syncHours() {
        if (hourSlide.running)
            return ;

        const turned = hours.length > 0 && latestHours.length > 0 && latestHours[0].time > hours[0].time;
        if (turned && shown)
            hourSlide.start();
        else
            hours = latestHours;
    }

    // "15:00", or "3PM" when the formats count to 12, to fit a column.
    function hourLabel(time) {
        const date = new Date(time * 1000);
        return Session.twelveHour ? Session.hourText(date) + Session.meridiemText(date) : Session.shortTime(date);
    }

    implicitHeight: content.implicitHeight
    onLatestHoursChanged: syncHours()

    ColumnLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Metrics.spacing.large
        opacity: view.available ? 1 : 0

        RowLayout {
            Layout.fillWidth: true
            spacing: Metrics.spacing.large

            Icon {
                text: view.current ? Weather.icon(view.current.code, view.current.day) : "cloud"
                size: Metrics.text.figure
            }

            Label {
                text: view.current ? Weather.temperature(view.current.temperature) : ""
                font.pixelSize: Metrics.text.figure
                font.weight: Font.Bold
            }

            // The condition over the place, both at the right edge.
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Metrics.spacing.hairline

                Label {
                    Layout.fillWidth: true
                    text: view.current ? Weather.conditionName(view.current.code) : ""
                    color: Colors.secondary
                    font.pixelSize: Metrics.text.emphasis
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                }

                Label {
                    Layout.fillWidth: true
                    text: Weather.place
                    color: Colors.secondary
                    font.pixelSize: Metrics.text.body
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                }

            }

        }

        // Spread over the width, like the days under them.
        RowLayout {
            Layout.fillWidth: true
            spacing: 0

            Detail {
                text: view.current ? "Feels " + Weather.temperature(view.current.feels) : ""
            }

            Item {
                Layout.fillWidth: true
            }

            Detail {
                icon: "arrow_downward"
                text: Weather.data ? Weather.temperature(Weather.data.low) : ""
            }

            Detail {
                Layout.leftMargin: Metrics.spacing.small
                icon: "arrow_upward"
                text: Weather.data ? Weather.temperature(Weather.data.high) : ""
            }

            Item {
                Layout.fillWidth: true
            }

            Detail {
                icon: "water_drop"
                text: view.thisHour ? view.thisHour.rain + "%" : ""
            }

            Item {
                Layout.fillWidth: true
            }

            Detail {
                icon: "air"
                text: view.current ? Weather.wind(view.current.wind) : ""
            }

        }

        // Now, then the hours after it.
        Row {
            id: hoursRow

            spacing: view.columnGap
            opacity: view.hoursOpacity

            transform: Translate {
                x: view.hoursSlideX
            }

            Repeater {
                model: view.hourCount

                Column {
                    required property int index
                    readonly property bool isNow: index === 0
                    readonly property var hour: index < view.hours.length ? view.hours[index] : null
                    readonly property color ink: isNow ? Colors.primary : Colors.secondary
                    // How far the slide takes it past the days' width: gone after a column.
                    readonly property real outside: Math.max(0, -(x + view.hoursSlideX), x + view.hoursSlideX + width - hoursRow.width)

                    width: view.columnWidth
                    opacity: 1 - Math.min(1, outside / hourSlide.step)
                    spacing: Metrics.spacing.normal

                    Label {
                        width: parent.width
                        text: parent.isNow ? "Now" : parent.hour ? view.hourLabel(parent.hour.time) : ""
                        color: parent.ink
                        font.pixelSize: Metrics.text.body
                        horizontalAlignment: Text.AlignHCenter
                    }

                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: parent.isNow && view.current ? Weather.icon(view.current.code, view.current.day) : parent.hour ? Weather.icon(parent.hour.code, parent.hour.day) : "cloud"
                        color: parent.ink
                        size: Metrics.text.heading
                    }

                    Label {
                        width: parent.width
                        text: parent.isNow && view.current ? Weather.temperature(view.current.temperature) : parent.hour ? Weather.temperature(parent.hour.temperature) : ""
                        color: parent.ink
                        font.pixelSize: Metrics.text.emphasis
                        horizontalAlignment: Text.AlignHCenter
                    }

                }

            }

        }

        Behavior on opacity {
            Anim {
                token: Motion.color.small
            }

        }

    }

    // Offline, or nowhere to be found: said where the weather would be.
    Column {
        anchors.centerIn: parent
        spacing: Metrics.spacing.small
        opacity: view.available ? 0 : 1

        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "cloud_off"
            color: Colors.secondary
            size: Metrics.text.figure
        }

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "No weather right now"
            color: Colors.secondary
            font.pixelSize: Metrics.text.emphasis
        }

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Offline, or your place wasn't found"
            color: Colors.alpha(Colors.secondary, 0.5)
            font.pixelSize: Metrics.text.body
        }

        Behavior on opacity {
            Anim {
                token: Motion.color.small
            }

        }

    }

    SequentialAnimation {
        id: hourSlide

        readonly property real step: view.columnWidth + view.columnGap

        onFinished: view.syncHours()

        ParallelAnimation {
            Anim {
                target: view
                property: "hoursSlideX"
                to: -hourSlide.step
                token: Motion.leave.small
            }

            Anim {
                target: view
                property: "hoursOpacity"
                to: 0
                token: Motion.leave.small
            }

        }

        ScriptAction {
            script: {
                view.hours = view.latestHours;
                view.hoursSlideX = hourSlide.step;
            }
        }

        ParallelAnimation {
            Anim {
                target: view
                property: "hoursSlideX"
                to: 0
                token: Motion.enter.small
            }

            Anim {
                target: view
                property: "hoursOpacity"
                to: 1
                token: Motion.enter.small
            }

        }

    }

    // A detail of now: its icon when it has one, and its value.
    component Detail: Row {
        property string icon: ""
        property alias text: value.text

        spacing: Metrics.spacing.hairline

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: parent.icon !== ""
            text: parent.icon
            color: Colors.secondary
            size: Metrics.text.body
        }

        Label {
            id: value

            color: Colors.secondary
            font.pixelSize: Metrics.text.body
        }

    }

}
