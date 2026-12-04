import QtQuick
import qs.theme

// A glass block of the control center. It grows a little under the pointer and
// bounces when pressed (call bounce()). One that's off doesn't answer the pointer.
Item {
    id: block

    property real radius: Metrics.cardRadius
    readonly property alias hovered: blockHover.hovered
    // The same few pixels for every block, whatever its size.
    property real zoom: hovered ? 1 + 6 / Math.max(width, 1) : 1
    // Its icons draw as pictures, which zoom without thickening (Icon).
    readonly property bool zoomsContent: true
    property real pressScale: 1
    // Its glass, for a block that lights up (an armed action).
    readonly property alias glass: glass

    function bounce() {
        bounceAnimation.restart();
    }

    scale: zoom * pressScale
    // Grows over its neighbours.
    z: hovered ? 1 : 0

    GlassSurface {
        id: glass

        radius: block.radius
        hovered: block.hovered

        ColorFade on backgroundColor {
            token: Motion.color.small
        }

    }

    HoverHandler {
        id: blockHover

        enabled: block.enabled
    }

    BounceAnimation {
        id: bounceAnimation

        target: block
        scaleProperty: "pressScale"
    }

    Behavior on zoom {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }

    }

}
