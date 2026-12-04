import QtQuick
import qs.theme

// Something breathing on its own while a state lasts (a recording, a critical battery, a
// workspace asking for you): it fades down and back, over and over (Motion.pulse).
// Stopped, it's whole again at once. Run it only while it can be seen: a hidden one keeps
// its window drawing every frame for nothing.
SequentialAnimation {
    id: pulse

    required property Item target

    loops: Animation.Infinite
    onRunningChanged: {
        if (!running)
            target.opacity = 1;

    }

    NumberAnimation {
        target: pulse.target
        property: "opacity"
        to: Motion.pulse.low
        duration: Motion.pulse.duration
        easing.type: Motion.pulse.easing
    }

    NumberAnimation {
        target: pulse.target
        property: "opacity"
        to: 1
        duration: Motion.pulse.duration
        easing.type: Motion.pulse.easing
    }

}
