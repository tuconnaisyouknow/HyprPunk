import QtQuick
import QtQuick.Layouts
import qs.theme

// A text field for the control center's forms and the Wi-Fi password, sunk into the
// glass, with its label above when it has one. Secret ones hide what you type.
ColumnLayout {
    id: field

    property string label: ""
    property alias text: input.text
    property string placeholder: ""
    property bool secret: false
    // Shown in clear by a "Show password" check.
    property bool revealed: false
    property string tooltip: ""
    // Escape gives up (escaped()) instead of reaching the page.
    property bool escapable: false
    readonly property alias input: input

    signal accepted()
    signal escaped()

    spacing: 5

    Text {
        visible: field.label !== ""
        text: field.label
        textFormat: Text.PlainText
        color: Colors.secondary
        font.family: Metrics.font
        font.pixelSize: Metrics.text.body
        font.weight: Font.Bold
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 34
        radius: 12
        color: Colors.recessed()
        opacity: field.enabled ? 1 : Colors.offOpacity
        // An accent ring while you can type in it, like the glass fields.
        border.width: 1.5
        border.color: Colors.lit(Colors.primary, input.activeFocus)

        ColorFade on border.color {
            token: Motion.color.small
        }

        TextInput {
            id: input

            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            verticalAlignment: TextInput.AlignVCenter
            echoMode: field.secret && !field.revealed ? TextInput.Password : TextInput.Normal
            passwordCharacter: "■"
            color: Colors.primary
            selectionColor: Colors.selection
            selectedTextColor: Colors.light
            font.family: Metrics.font
            font.pixelSize: Metrics.text.emphasis
            font.letterSpacing: field.secret && !field.revealed ? 1 : 0
            // The control center's keys reach it; the ring above already shows it has them.
            property bool drawsFocus: true

            clip: true
            activeFocusOnTab: true
            cursorDelegate: Item {
            }
            onAccepted: field.accepted()
            Keys.onEscapePressed: (event) => {
                event.accepted = field.escapable;
                if (field.escapable)
                    field.escaped();

            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: parent.text === ""
                text: field.placeholder
                textFormat: Text.PlainText
                color: Colors.off
                font.family: parent.font.family
                font.pixelSize: parent.font.pixelSize
            }

            BlockCursor {
                input: input
            }

        }

        HoverHandler {
            cursorShape: Qt.IBeamCursor
        }

        ToolTipArea {
            visible: field.tooltip !== ""
            text: field.tooltip
        }

    }

}
