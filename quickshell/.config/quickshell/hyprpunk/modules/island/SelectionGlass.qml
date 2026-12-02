import QtQuick
import qs.components
import qs.theme

// The glass of the selected entry in the island panels, wherever it sits: under a list's
// current row (SelectionHighlight) or on a row of its own. Plain glass in daydream; in
// neon the glass lights up in the accent, from its edge inward.
GlassSurface {
    hovered: true
    lit: true
    inward: true
    backgroundColor: Colors.lit(Colors.primary, Colors.emits)
}
