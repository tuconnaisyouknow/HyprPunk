import QtQuick
import qs.theme

// The blinking accent block cursor of the shell's prompts, borrowed from the SDDM theme.
// Put it inside the input and hide the input's own cursor (`cursorDelegate: Item {}`).
// It only shows once you start typing, so the placeholder stays readable.
Rectangle {
    id: cursor

    required property TextInput input

    x: input.cursorRectangle.x
    y: input.cursorRectangle.y
    width: 8
    height: input.cursorRectangle.height
    color: Colors.primary
    visible: input.activeFocus && !input.readOnly && input.text !== ""

    SequentialAnimation {
        loops: Animation.Infinite
        running: cursor.visible

        NumberAnimation {
            target: cursor
            property: "opacity"
            from: 1
            to: Motion.blink.low
            duration: Motion.blink.duration
        }

        NumberAnimation {
            target: cursor
            property: "opacity"
            from: Motion.blink.low
            to: 1
            duration: Motion.blink.duration
        }

    }

}
