import QtQuick

// Where a text's glyphs actually draw, from where it starts and from its baseline (up is
// negative), to an eighth of a pixel: what to centre a text on, rather than its line.
// TextMetrics rounds the ink out to whole pixels, off by up to one, enough to set a digit
// off centre in a small disc. So the text is measured eight times as big: the shell's text
// isn't fitted to the pixel grid, so its ink grows with its size exactly.
QtObject {
    id: ink

    property font font
    property string text
    readonly property real left: zoomed.tightBoundingRect.x / zoom
    readonly property real top: zoomed.tightBoundingRect.y / zoom
    readonly property real width: zoomed.tightBoundingRect.width / zoom
    readonly property real height: zoomed.tightBoundingRect.height / zoom
    readonly property real right: left + width
    readonly property real bottom: top + height
    readonly property real zoom: 8

    // The same font eight times as big. A copy built field by field: changing a copy of
    // the font in a binding would write back into the text's own.
    readonly property TextMetrics zoomed: TextMetrics {
        text: ink.text
        font: Qt.font({
            "family": ink.font.family,
            "styleName": ink.font.styleName,
            "weight": ink.font.weight,
            "italic": ink.font.italic,
            "capitalization": ink.font.capitalization,
            "features": ink.font.features,
            "variableAxes": ink.font.variableAxes,
            "hintingPreference": ink.font.hintingPreference,
            "letterSpacing": ink.font.letterSpacing * ink.zoom,
            "wordSpacing": ink.font.wordSpacing * ink.zoom,
            "pixelSize": ink.font.pixelSize * ink.zoom
        })
    }

}
