// Qt marks every Text as watching where it shows on screen until its text is set, and a
// Text whose text stays empty is never set: each move or resize of anything around it then
// walks down to it and rebuilds it. This clears the mark on those, as Qt does for any
// short text. Called by the frame driver as each window starts a frame.
#pragma once

class QQuickWindow;

namespace EmptyText {
void release(QQuickWindow* window);
}
