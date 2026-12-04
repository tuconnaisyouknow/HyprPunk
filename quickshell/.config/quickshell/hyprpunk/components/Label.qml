import QtQuick
import qs.theme

// Plain text in the accent in the shell's font.
Text {
    textFormat: Text.PlainText
    color: Colors.primary
    font.family: Metrics.font
    font.pixelSize: Metrics.text.title
    font.weight: Font.DemiBold
    verticalAlignment: Text.AlignVCenter
}
