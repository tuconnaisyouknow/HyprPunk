import QtQuick
import qs.theme

// An icon from Material Symbols Rounded, written by its name: `Icon { text: "lock" }`.
// Always outlined: what it stands for being on shows in its color.
Item {
    id: icon

    property string text
    // The size of what's drawn, in pixels. Material draws in the middle 20 px of a 24 px
    // square, so the font is a fifth larger for the icon to stand as tall as the text
    // beside it.
    property real size: Metrics.text.body
    property color color: Colors.primary
    property alias style: face.style
    property alias styleColor: face.styleColor
    property alias horizontalAlignment: face.horizontalAlignment
    readonly property alias font: face.font
    // Inside something that zooms its content (a ControlBlock under the pointer), the
    // glyph is drawn twice as large into a picture shown at half. A glyph alone stays on
    // whole pixels: scaled a little, its stroke thickens, and moving slowly it steps. The
    // picture zooms and glides, and from twice the pixels it stays as fine as the glyph.
    readonly property bool picture: findZoomer() !== null
    readonly property int sharpness: picture ? 2 : 1

    function findZoomer() {
        for (let item = parent; item; item = item.parent) {
            if (item.zoomsContent === true)
                return item;

        }
        return null;
    }

    // The optical size Material draws nearest the font's size. Each optical size is a font
    // Qt opens and keeps apart, the whole file again: following every size, an icon
    // growing with what holds it would open one each frame.
    function opticalSize(pixels) {
        const drawn = [20, 24, 40, 48];
        return drawn.reduce((best, size) => Math.abs(size - pixels) < Math.abs(best - pixels) ? size : best);
    }

    implicitWidth: face.implicitWidth / sharpness
    implicitHeight: face.implicitHeight / sharpness
    baselineOffset: face.baselineOffset / sharpness

    // The icon as drawn: the glyph, or its picture scaled back into the icon's box.
    Item {
        width: icon.width * icon.sharpness
        height: icon.height * icon.sharpness
        scale: 1 / icon.sharpness
        transformOrigin: Item.TopLeft
        layer.enabled: icon.picture
        layer.smooth: true
        layer.mipmap: true

        Text {
            id: face

            anchors.fill: parent
            text: icon.text
            color: icon.color
            font.family: Metrics.iconFont
            font.pixelSize: Math.round(icon.size * 24 / 20) * icon.sharpness
            font.variableAxes: ({
                "opsz": icon.opticalSize(icon.size * 24 / 20)
            })
            // Rasterized by FreeType, unhinted. Material's glyphs are outlines laid over each
            // other: the distance field leaves holes where they overlap, hinting snaps each
            // edge apart and leaves seams, and the curve renderer frays the edges.
            renderType: Text.NativeRendering
            font.hintingPreference: Font.PreferNoHinting
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }

    }

}
