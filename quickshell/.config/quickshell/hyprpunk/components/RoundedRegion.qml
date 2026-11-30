import QtQuick
import Quickshell

// The blur behind a pill, on the pixels its glass covers: a row of pixels is in when the
// glass covers its middle. The blur window draws nothing for Hyprland to follow, as it
// does the cards' glass (ScreenShell), so the corners are laid out here. Each row costs a
// blur of its own: fine for a pill, too much for a card. Quickshell's own radius
// builds its corners from Qt's ellipses, which stop short of the glass at the top and
// spill past it at the bottom: the round ends looked uneven, the sharp wallpaper showing
// through the glass on one side and blur stepping out of it on the other.
// Two bands cover all but the corners, and each corner is a row of pixels at a time. The
// pieces are hidden items laid out by Qt's anchors, each placed from what holds it: the
// corners' rows from their corner, so they only change with the radius, never as the glass
// moves or grows. A region reads its item where it is when the blur is built, once a frame.
// Bound by script to the box, every row was worked out and moved again each time the glass
// changed a side, several times a frame as the island opened.
Region {
    id: region

    // The glass's box, in the window, and the radius of its corners.
    property rect box: Qt.rect(0, 0, 0, 0)
    property real cornerRadius: 0
    // An item at the corner of the window it blurs in, where the pieces are laid out.
    required property Item host
    // On whole pixels, which is all a region can hold.
    readonly property int left: Math.round(box.x)
    readonly property int top: Math.round(box.y)
    readonly property int right: Math.round(box.x + box.width)
    readonly property int bottom: Math.round(box.y + box.height)
    readonly property real usedRadius: Math.max(0, Math.min(cornerRadius, (right - left) / 2, (bottom - top) / 2))
    // How many rows each corner spans, and how far the glass's edge is from the box's side
    // on each, counted from the top or the bottom: its first pixel is the first whose middle
    // is in the glass.
    readonly property int roundRows: Math.ceil(usedRadius)
    readonly property var insets: Array.from({
        "length": roundRows
    }, (_, row) => {
        const fromCenter = usedRadius - (row + 0.5);
        return fromCenter <= 0 ? 0 : Math.round(usedRadius - Math.sqrt(usedRadius * usedRadius - fromCenter * fromCenter));
    })
    // The most rows a corner has spanned: kept once made, so corners easing to their size
    // never make or drop any, only change how many are in use.
    property int madeRows: 0
    // A property rather than a child: a region only holds regions.
    readonly property Item frame: Item {
        parent: region.host
        visible: false
        x: region.left
        y: region.top
        width: region.right - region.left
        height: region.bottom - region.top

        // Between the corners, across and down.
        Item {
            id: acrossBand

            anchors.fill: parent
            anchors.topMargin: region.roundRows
            anchors.bottomMargin: region.roundRows
        }

        Item {
            id: downBand

            anchors.fill: parent
            anchors.leftMargin: region.roundRows
            anchors.rightMargin: region.roundRows
        }

        Corner {
            id: topLeft

            anchors.left: parent.left
            anchors.top: parent.top
        }

        Corner {
            id: topRight

            atRight: true
            anchors.right: parent.right
            anchors.top: parent.top
        }

        Corner {
            id: bottomLeft

            atBottom: true
            anchors.left: parent.left
            anchors.bottom: parent.bottom
        }

        Corner {
            id: bottomRight

            atRight: true
            atBottom: true
            anchors.right: parent.right
            anchors.bottom: parent.bottom
        }

    }
    readonly property var corners: [topLeft, topRight, bottomLeft, bottomRight]
    readonly property Region across: Region {
        item: acrossBand
    }
    readonly property Region down: Region {
        item: downBand
    }
    // A region per corner's row, once it's made: the corners take turns, so the rows made
    // later never shift the ones before.
    readonly property Variants rows: Variants {
        model: Array.from({
            "length": 4 * region.madeRows
        }, (_, index) => {
            return index;
        })

        Region {
            required property int modelData
            readonly property Item corner: region.corners[modelData % 4]
            readonly property int row: Math.floor(modelData / 4)

            item: corner.rows.count > row ? corner.rows.itemAt(row) : null
        }

    }

    onRoundRowsChanged: madeRows = Math.max(madeRows, roundRows)
    Component.onCompleted: madeRows = Math.max(madeRows, roundRows)
    // Itself empty, at the box's corner: it tells the blur to be built again as the glass
    // moves, which its pieces, placed inside the box, don't.
    x: left
    y: top
    width: 0
    height: 0
    regions: [across, down].concat(region.rows.instances)

    // A corner's rows, each from the glass's edge to the band beside it. A row past the
    // corner for now takes no room.
    component Corner: Item {
        id: corner

        // The corner it's at.
        property bool atRight: false
        property bool atBottom: false
        readonly property alias rows: cornerRows

        width: region.roundRows
        height: region.roundRows

        Repeater {
            id: cornerRows

            model: region.madeRows

            Item {
                required property int index
                readonly property bool used: index < region.insets.length
                readonly property int inset: used ? region.insets[index] : 0

                x: corner.atRight ? 0 : inset
                y: corner.atBottom ? corner.height - 1 - index : index
                width: used ? corner.width - inset : 0
                height: used ? 1 : 0
            }

        }

    }

}
