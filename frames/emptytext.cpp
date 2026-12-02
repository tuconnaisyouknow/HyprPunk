// Qt's QQuickText sets ItemObservesViewport "until its size is known" and only clears it in
// setText, which returns early when the text doesn't change: a Text that stays empty keeps
// it for good. Each of its ancestors then walks its whole subtree at every move or resize
// (QQuickItemPrivate::transformChanged), and the Text rebuilds its node at each one.
// Every item that enters a window, or changes, is on the window's dirty list before its
// next frame, so reading that list once a frame finds each of them.
#include "emptytext.h"

#include <QQuickItem>
#include <QQuickWindow>
#include <private/qquickitem_p.h>
#include <private/qquickwindow_p.h>

void EmptyText::release(QQuickWindow* window) {
    for (QQuickItem* item = QQuickWindowPrivate::get(window)->dirtyItemList; item;
         item = QQuickItemPrivate::get(item)->nextDirtyItem) {
        if (!item->flags().testFlag(QQuickItem::ItemObservesViewport) || !item->inherits("QQuickText"))
            continue;
        // Any other text went through setText, which kept the mark only for a long one
        if (item->property("text").toString().isEmpty())
            item->setFlag(QQuickItem::ItemObservesViewport, false);
    }
}
