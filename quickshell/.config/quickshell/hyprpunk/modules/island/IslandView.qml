import QtQuick
import qs.components
import qs.config
import qs.modules.workspaces
import qs.services
import qs.theme

// What the island shows: one row of parts that open and close in place (IslandPart), the
// time between the music's cover and equalizer at its round ends, or the padlock in its
// place while the lock has it, the password's squares in the padlock's place as you type,
// the time's chips and why a try failed, or an OSD over it as another face (IslandFace).
// Alone in the bar, it opens under the pointer (open), and the time stays: it grows a
// little over the date between two sides as wide as each other, so it stays in the middle
// (IslandSide). On its left your workspaces over the wallpaper and its theme, on its right
// the control center's icons over the machine's load, and across the bottom what plays,
// while a player runs: the music's cover and equalizer glide down from the round ends to
// its ends. The chips move under the date.
// A change you only need to glance at opens it at both ends for a moment, around the time
// (glance): the workspace you go to, its number on the left and its app on the right, or a
// switch you turn (the microphone, Caps Lock...), its icon on the left and on or off on
// the right.
// Open, the island stays whole for a change: an OSD or a switch shows in the band across
// its bottom, between the music's cover and equalizer as its words make way, or in a band
// the island grows by for it. The workspace you go to shows in its switcher.
// Its size follows its content as it changes, so the island around it needs no animation
// of its own. The bar's island and the lock's both draw it, so each picks up the island as
// it is.
Item {
    id: view

    required property var bar
    // "clock" for the row, "osd" for an OSD over it.
    property string face: "clock"
    property bool animated: true
    // The chips take the pointer: a click on the recording stops it.
    property bool interactive: true
    property date date
    // The time, gone while the lock has it, and its chips: the notifications leave with
    // it with the updates, the privacy dot and the recording stay until the lock goes.
    property bool timeShown: true
    property bool chipsShown: timeShown
    // The music's cover and equalizer, while a player runs. They leave with the time: the
    // lock shows its own player.
    readonly property bool musicShown: timeShown && Music.player !== null
    // The cover and the equalizer drawn elsewhere for now, their places kept: the player's,
    // as it grows out of the island and folds back into it.
    property bool musicLifted: false
    // The control center's icons a card carries out of the open island for now, by name
    // (Card.carriedIcons), and the icons themselves.
    property var controlsLifted: []
    readonly property Item controlStatus: controlBlock.status
    // The equalizer moves: off while the island is hidden.
    property bool live: true
    // The padlock, while the lock has the time and you've typed nothing.
    property bool padlock: false
    // The time drawn elsewhere for now, its place kept: the lock's clock, as it leaves
    // from there.
    property bool timeLifted: false
    // The password typed on the lock screen (PasswordSquares), and why the last try failed
    // (LockWords).
    property int typed: 0
    property bool checking: false
    property string lockError: ""
    // Open wide under the pointer (Bar.islandOnly), and how far across and down. It
    // unfolds like a card out of the island (Motion.unfold): its width and its height each
    // going past and coming back. The parts it opens onto and the time's block follow the
    // width, the time's size, the date and the island's height the height.
    property bool open: false
    property real openWidthShare: open ? 1 : 0
    property real openness: open ? 1 : 0
    // How far the island has opened, across and down, never past either: what moves from
    // its place in the row to its place in the open island (the chips under the date, the
    // music's ends down to its line) follows the time and the sides, not the island going
    // past its size.
    readonly property real openAcross: Math.max(0, Math.min(1, openWidthShare))
    readonly property real openDown: Math.max(0, Math.min(1, openness))
    // Open, or on its way open or closed.
    readonly property bool unfolded: open || openingWidth.running || opening.running
    // An OSD while the island is open: in the band across its bottom, the island staying
    // open.
    property bool osdInside: false
    // The update packages waiting, as a chip (Bar.islandUpdates).
    property bool updatesShown: false
    // A glance may show: on the time, no OSD over it or in its band (IslandPill, the
    // lock). One that comes meanwhile is gone, as an OSD that couldn't show.
    property bool glances: false
    // The glance, kept as it was while it goes: "workspace", or a switch as Osd gives it
    // ({kind: "switch", icon, enabled}).
    property var glance: ({
        "kind": "workspace"
    })
    property bool glancing: false
    // At the ends at rest; open, in the band across its bottom, like an OSD: from one to
    // the other as the island opens or closes. Not a workspace's there: the switcher
    // shows it already.
    readonly property bool glanceShown: view.glancing && view.glances && !view.open
    readonly property bool glanceInside: view.glancing && view.glances && view.open && view.glance.kind !== "workspace"
    // A change in the open island's band, and which one, kept as it was while it goes.
    readonly property bool changeShown: view.osdInside || view.glanceInside
    property string change: "osd"
    // How far the change has come into the band.
    property real changeArrival: changeShown ? 1 : 0
    // Each side of the open time: room for the workspaces and the icons, and for the
    // wallpaper's title beside its theme under them.
    readonly property real sideWidth: 2 * Math.ceil(Math.max(240, workspaceSwitcher.fullWidth + 2 * Metrics.spacing.large, controlBlock.implicitWidth) / 2)
    // The cover's and the equalizer's slot, and the cover as it grows in or shrinks away.
    readonly property real musicSlot: Metrics.pillHeight - 2 * Metrics.islandMusicInset
    readonly property real coverSize: musicSlot * coverPart.arrival
    // The room the open island makes for the band across its bottom, while a player runs
    // or a change shows: both share it. Not weighed by the openness here: a height reading
    // it twice, once through this, was worked out twice a frame, the bar and the blur
    // around the island with it.
    readonly property real bandArrival: Math.max(coverPart.arrival, changeArrival)
    readonly property real bandHeight: bandArrival * Metrics.islandMusicHeight
    // Its corners: round ends at rest, a card's open. Worked out from the openness alone,
    // like its height, so they change once a frame: the glass and its rim are drawn again
    // each time they do.
    readonly property real radius: (1 - openness) * heightAt(openness) / 2 + openness * Metrics.cardRadius
    // How much bigger the time is, open.
    readonly property real timeScale: 1 + openness * (Metrics.pill.openTime / Metrics.pill.label - 1)
    // The time's place at rest, even, eased as the minutes change its ink. Open, its block
    // around the time and the date, even too.
    property real timeWidth: 2 * Math.ceil(timeInk.tightBoundingRect.width / 2)
    readonly property real openTimeWidth: 2 * Math.ceil(Math.max(timeInk.tightBoundingRect.width * Metrics.pill.openTime / Metrics.pill.label, dateLabel.implicitWidth, chips.width) / 2) + 2 * Metrics.spacing.large

    signal timeClicked()
    // A click on the music's line in the open island.
    signal musicClicked()
    // A click on the screenshot an OSD shows in the open island.
    signal osdClicked()

    // The island's height, as open as given.
    function heightAt(openness) {
        return Metrics.pillHeight + openness * (Metrics.islandOpenHeight + bandHeight - Metrics.pillHeight);
    }

    // Another glance while the ends are out takes their place, and their time starts again.
    function showGlance(content, duration) {
        if (!glances)
            return ;

        glance = content;
        glancing = true;
        glanceTime.interval = duration;
        glanceTime.restart();
    }
    // The time, where the lock's clock leaves from.
    readonly property Item timeItem: timeLabel
    // Between two faces.
    readonly property bool swapping: clockFace.moving || osdFace.moving || openingWidth.running || opening.running
    // Where the time starts, from the view's left edge.
    readonly property real timeX: clockFace.x + timePart.placeX
    // Where the cover and the equalizer's slot are, in the island's ends or the music's
    // line, from the view's corner, and the cover's corners.
    readonly property real coverX: clockFace.x + cover.x + (musicSlot - coverSize) / 2
    readonly property real coverY: clockFace.y + cover.y + (musicSlot - coverSize) / 2
    readonly property real coverRadius: coverSize / 2
    readonly property real equalizerX: clockFace.x + equalizer.x
    readonly property real equalizerY: clockFace.y + equalizer.y
    // Where the equalizer's bars sit in its slot.
    readonly property real equalizerInset: equalizer.barsX
    // The pointer is on a chip with its own click (the recording, the updates).
    readonly property bool chipHovered: chips.chipHovered
    // The pointer is on the cover or the equalizer, where a click opens the player.
    readonly property bool musicHovered: coverHover.hovered || equalizerHover.hovered
    readonly property real presence: clockFace.presence + osdFace.presence

    // Each face's size, weighed by how much it's there, and the height before it's rounded.
    readonly property real exactHeight: (clockFace.presence * clockFace.islandHeight + osdFace.presence * osdFace.islandHeight) / Math.max(presence, 0.001)

    // The island's size grows two pixels at a time, the one thing rounded here: centred on
    // the bar and hung from its top, it stays on whole pixels. The faces inside follow
    // their exact place (IslandFace), never the rounded size: centred on it, they stepped
    // a pixel back and forth as the island grew.
    implicitWidth: 2 * Math.round((clockFace.presence * clockFace.islandWidth + osdFace.presence * osdFace.islandWidth) / Math.max(presence, 0.001) / 2)
    implicitHeight: 2 * Math.round(exactHeight / 2)

    Timer {
        id: glanceTime

        onTriggered: view.glancing = false
    }

    Binding {
        target: view
        property: "change"
        value: view.osdInside ? "osd" : "glance"
        when: view.changeShown
        restoreMode: Binding.RestoreNone
    }

    Behavior on changeArrival {
        enabled: view.animated

        Anim {
            token: Motion.swap
        }

    }

    Connections {
        function onGlanced(content, duration) {
            if (content.screen === "" || content.screen === view.bar.screen.name)
                view.showGlance(content, duration);

        }

        target: Osd
    }

    Behavior on openWidthShare {
        enabled: view.animated

        Anim {
            id: openingWidth

            token: Motion.unfold.width
        }

    }

    Behavior on openness {
        enabled: view.animated

        Anim {
            id: opening

            token: Motion.unfold.height
        }

    }

    Behavior on timeWidth {
        enabled: view.animated && timePart.visible

        Anim {
            token: Motion.resize.small
        }

    }

    IslandFace {
        id: clockFace

        shown: view.face === "clock"
        animated: view.animated
        contentWidth: clockRow.implicitWidth
        contentHeight: clockRow.implicitHeight + view.openness * view.bandHeight
        // The cover and the equalizer hug the round ends, as near to the edge as to the
        // top and the bottom.
        padding: Metrics.pillPadding - (Metrics.pillPadding - Metrics.islandMusicInset) * coverPart.presence
        islandHeight: view.heightAt(view.openness)

        // Each part opens in the place of the one before it closes: the padlock in the
        // time's, the squares in the padlock's. Each parts itself from what's before it by as
        // much as something is open there, so the island stays centred on what's left: the
        // same gap between any two, from what one draws to what the next does.
        // At the top of the face, the music's line under it once open.
        Row {
            id: clockRow

            // The cover's place: the cover itself glides out of it as the island opens.
            IslandPart {
                id: coverPart

                shown: view.musicShown
                room: 1 - view.openWidthShare
                animated: view.animated
                openWidth: view.musicSlot
                openHeight: view.musicSlot
                gap: 0

                HoverHandler {
                    id: coverHover

                    enabled: view.interactive
                }

            }

            // A glance's ends at rest: the workspace's number on the side where your
            // workspaces are, and its app on the other, or a switch's icon and whether it's
            // on. Each keeps a fixed block, so a run of glances leaves the island as it is:
            // a workspace's disc and app are as big as each other, spaced alike around the
            // time; a switch's ends differ, the time off the middle by the same half of their
            // difference every time. What's in them rolls to the next only if it changes
            // while they're out.
            IslandPart {
                id: glanceStartPart

                shown: view.glanceShown
                animated: view.animated
                gap: Metrics.spacing.normal * coverPart.presence
                openWidth: glanceStart.implicitWidth
                openHeight: glanceStart.implicitHeight

                IslandGlanceStart {
                    id: glanceStart

                    anchors.fill: parent
                    glance: view.glance
                    workspace: workspaceSwitcher.lastFocused
                    // Only while it's in sight: as it comes, its growing is the change.
                    animated: view.animated && glanceStartPart.visible
                }

            }

            IslandSide {
                id: wallpaperSide

                shown: view.open
                animated: view.animated
                gap: Metrics.spacing.normal * Math.min(1, coverPart.presence + glanceStartPart.presence)
                openWidth: view.sideWidth
                upper: WorkspaceSwitcher {
                    id: workspaceSwitcher

                    x: Math.round((view.sideWidth - implicitWidth) / 2)
                    y: (Metrics.islandBlockHeight - implicitHeight) / 2
                    screen: view.bar.screen
                    compact: true
                    interactive: view.interactive && view.open
                    // Alone in the bar and closed, nothing else shows it: open, you see it
                    // here.
                    onSwitched: {
                        if (view.bar.islandOnly && !view.open && OsdSettings.shows("workspaces"))
                            view.showGlance({
                            "kind": "workspace"
                        }, Osd.time(1200));

                    }
                }
                lower: [
                    IslandWallpaperLine {
                        width: view.sideWidth - (themeBlock.visible ? themeBlock.width + Metrics.spacing.small : 0)
                        height: Metrics.islandBlockHeight
                        interactive: view.interactive && view.open
                        onClicked: view.bar.screenState.toggle("wallpaper")
                    },
                    // None without a wallpaper the picker knows: the wallpaper's line says so.
                    IslandThemeBlock {
                        id: themeBlock

                        x: view.sideWidth - width
                        width: implicitWidth
                        height: Metrics.islandBlockHeight
                        visible: Wallpapers.theme !== ""
                        interactive: view.interactive && view.open
                        onClicked: view.bar.screenState.toggle("theme")
                    }
                ]
            }

            IslandPart {
                id: timePart

                shown: view.timeShown
                animated: view.animated
                gap: Metrics.spacing.normal * Math.min(1, coverPart.presence + glanceStartPart.presence + wallpaperSide.presence)
                // Its place is the time's ink, so the gaps on both sides are measured from
                // what's drawn: the digits fill their cells unevenly (a 1 leaves far more
                // room on its right than a 0), and the cover and the equalizer sat unevenly
                // around it, differently from one minute to the next.
                // Rounded up to an even width, the ink in its middle. Open, its block's.
                openWidth: view.timeWidth + view.openWidthShare * (view.openTimeWidth - view.timeWidth)
                openHeight: timeLabel.implicitHeight * view.timeScale + view.openness * (dateLabel.implicitHeight + chips.presence * (Metrics.spacing.small + chips.height))
                resizes: false

                // Lit under the pointer once open: a click opens the calendar.
                IslandBlock {
                    anchors.fill: parent
                    anchors.topMargin: -Metrics.spacing.small
                    anchors.bottomMargin: -Metrics.spacing.small
                    interactive: view.interactive && view.open
                    onClicked: view.timeClicked()
                }

                RollingText {
                    id: timeLabel

                    x: (timePart.openWidth - timeInk.tightBoundingRect.width * view.timeScale) / 2 - timeInk.tightBoundingRect.x * view.timeScale
                    opacity: view.timeLifted ? 0 : 1
                    animated: view.animated
                    text: Session.shortTime(view.date)
                    transformOrigin: Item.TopLeft
                    scale: view.timeScale
                    font.pixelSize: Metrics.pill.label
                    font.features: {
                        "tnum": 1
                    }
                }

                // The day, under the time once open.
                Text {
                    id: dateLabel

                    x: (timePart.openWidth - implicitWidth) / 2
                    y: timeLabel.implicitHeight * view.timeScale
                    opacity: view.openness * view.openness
                    visible: opacity > 0
                    text: {
                        const day = view.date.toLocaleDateString(Session.regionalFormats, "ddd d MMM");
                        return day.charAt(0).toUpperCase() + day.slice(1);
                    }
                    color: Colors.secondary
                    font.family: Metrics.font
                    font.pixelSize: Metrics.text.small
                    font.weight: Font.DemiBold
                }

                TextMetrics {
                    id: timeInk

                    font: timeLabel.font
                    text: timeLabel.text
                }

            }

            IslandPart {
                id: padlockPart

                shown: view.padlock
                animated: view.animated
                gap: Metrics.spacing.normal * Math.min(1, coverPart.presence + glanceStartPart.presence + wallpaperSide.presence + timePart.presence)
                // A whole, even number of pixels, the glyph on a whole pixel inside: its cell
                // is a fraction wide, and alone in the island's circle it would be drawn a
                // pixel to the left of the middle.
                openWidth: 2 * Math.round(padlockIcon.implicitWidth / 2)
                openHeight: padlockIcon.implicitHeight

                Icon {
                    id: padlockIcon

                    x: Math.round((parent.width - implicitWidth) / 2)
                    anchors.verticalCenter: parent.verticalCenter
                    text: "lock"
                    color: Colors.primary
                    size: Metrics.pill.label
                }

            }

            PasswordSquares {
                id: squaresPart

                count: view.typed
                checking: view.checking
                alert: view.lockError !== "" && view.typed === 0
                animated: view.animated
                gap: Metrics.spacing.normal * Math.min(1, coverPart.presence + glanceStartPart.presence + wallpaperSide.presence + timePart.presence + padlockPart.presence)
            }

            // The chips' place in the row, which they leave for theirs under the date as
            // the island opens.
            Item {
                id: chipsPlace

                readonly property real presence: chips.presence * (1 - view.openAcross)

                width: chips.width * (1 - view.openAcross)
                height: chips.height
                anchors.verticalCenter: parent.verticalCenter
            }

            IslandSide {
                id: statsSide

                shown: view.open
                animated: view.animated
                gap: Metrics.spacing.normal * Math.min(1, coverPart.presence + glanceStartPart.presence + wallpaperSide.presence + timePart.presence + padlockPart.presence + squaresPart.presence + chipsPlace.presence)
                openWidth: view.sideWidth
                upper: IslandControls {
                    id: controlBlock

                    width: view.sideWidth
                    height: Metrics.islandBlockHeight
                    bar: view.bar
                    interactive: view.interactive && view.open
                    lifted: view.controlsLifted
                }
                lower: IslandStatsLine {
                    width: view.sideWidth
                    height: Metrics.islandBlockHeight
                    interactive: view.interactive && view.open
                    onClicked: view.bar.screenState.toggle("systemmonitor")
                }
            }

            IslandPart {
                id: glanceEndPart

                shown: view.glanceShown
                animated: view.animated
                gap: Metrics.spacing.normal * Math.min(1, coverPart.presence + glanceStartPart.presence + wallpaperSide.presence + timePart.presence + padlockPart.presence + squaresPart.presence + chipsPlace.presence + statsSide.presence)
                openWidth: glanceEnd.implicitWidth
                openHeight: glanceEnd.implicitHeight

                IslandGlanceEnd {
                    id: glanceEnd

                    anchors.fill: parent
                    glance: view.glance
                    workspace: workspaceSwitcher.lastFocused
                    animated: view.animated && glanceEndPart.visible
                }

            }

            // The equalizer's place, which it glides out of like the cover.
            IslandPart {
                id: equalizerPart

                shown: view.musicShown
                room: 1 - view.openWidthShare
                animated: view.animated
                openWidth: view.musicSlot
                openHeight: view.musicSlot
                gap: (Metrics.spacing.normal - equalizer.slack) * Math.min(1, coverPart.presence + glanceStartPart.presence + wallpaperSide.presence + timePart.presence + padlockPart.presence + squaresPart.presence + chipsPlace.presence + statsSide.presence + glanceEndPart.presence)

                HoverHandler {
                    id: equalizerHover

                    enabled: view.interactive
                }

            }

            LockWords {
                label: view.lockError
                animated: view.animated
                gap: Metrics.spacing.normal * Math.min(1, coverPart.presence + glanceStartPart.presence + wallpaperSide.presence + timePart.presence + padlockPart.presence + squaresPart.presence + chipsPlace.presence + statsSide.presence + glanceEndPart.presence + equalizerPart.presence)
            }

        }

        // After the time in the row, or centred under the date in the open island: the same
        // chips going from one place to the other, the updates and the notifications kept
        // in sight.
        IslandChips {
            id: chips

            // Their place in the row, as if the time kept its size: the time's block widens
            // as the island opens, and riding its edge they went the wrong way first and,
            // closing, past their place. The island stays centred, so the edge moves half as
            // far as the block widens.
            readonly property real restX: clockRow.x + chipsPlace.x - timePart.presence * (timePart.openWidth - view.timeWidth) / 2
            readonly property real restY: clockRow.y + (clockRow.height - height) / 2
            readonly property real openX: clockRow.x + (clockRow.width - width) / 2
            readonly property real openY: clockRow.y + timePart.y + timeLabel.implicitHeight * view.timeScale + dateLabel.implicitHeight + Metrics.spacing.small

            x: restX + (openX - restX) * view.openAcross
            y: restY + (openY - restY) * view.openDown
            bar: view.bar
            shown: view.chipsShown
            notificationsShown: view.chipsShown && view.timeShown
            updatesShown: view.updatesShown && view.timeShown
            animated: view.animated
            interactive: view.interactive && clockFace.shown
            // Under the date, nothing before them to part them from.
            lead: Math.min(1, coverPart.presence + glanceStartPart.presence + wallpaperSide.presence + timePart.presence + padlockPart.presence + squaresPart.presence) * (1 - view.openAcross)
        }

        // Under the sides, as wide as the open island's row: its ends are where the cover and
        // the equalizer land. Always that wide, centred on the row: following the row as it
        // widens, its words were laid out again at every frame.
        IslandMusicLine {
            id: musicLine

            // How much of the band's room the island has made, as it opens and as a player
            // or a change comes, and how much of it is the music's.
            readonly property real bandReveal: view.openDown * view.bandArrival
            readonly property real reveal: view.openDown * coverPart.arrival

            // Its room is the strip the island grows by at its bottom edge, and it grows out
            // of that strip's middle at the same rate, like the island's parts: placed where
            // it rests once open, it hung out of the island, then over the sides.
            x: clockRow.x + (clockRow.width - width) / 2
            y: (view.exactHeight + clockFace.height) / 2 - bandReveal * (Metrics.spacing.normal + height / 2) - height / 2
            width: 2 * view.sideWidth + view.openTimeWidth + 2 * Metrics.spacing.normal
            height: Metrics.islandBlockHeight
            scale: reveal
            opacity: reveal * reveal
            visible: opacity > 0
            // Its words make way for a change, the cover and the equalizer staying.
            words: 1 - view.changeArrival
            interactive: view.interactive && view.open && view.musicShown && !view.changeShown
            onClicked: view.musicClicked()
        }

        // A change while the island is open, in the band's middle: between the cover and the
        // equalizer, or alone in it. The screenshot it shows opens in its viewer.
        IslandBlock {
            id: changeLine

            readonly property real reveal: view.openDown * view.changeArrival

            x: musicLine.x
            y: musicLine.y
            width: musicLine.width
            height: musicLine.height
            scale: reveal
            opacity: reveal * reveal
            visible: opacity > 0
            interactive: view.interactive && view.osdInside && view.bar.osdShown.kind === "screenshot"
            onClicked: view.osdClicked()

            IslandOsd {
                x: (parent.width - implicitWidth) / 2
                y: (parent.height - implicitHeight) / 2
                visible: view.change === "osd"
                shown: changeLine.visible && view.change === "osd"
                content: view.bar.osdShown
            }

            Row {
                x: (parent.width - implicitWidth) / 2
                anchors.verticalCenter: parent.verticalCenter
                visible: view.change === "glance"
                spacing: Metrics.spacing.normal

                IslandGlanceStart {
                    anchors.verticalCenter: parent.verticalCenter
                    glance: view.glance
                    workspace: workspaceSwitcher.lastFocused
                    animated: view.animated && changeLine.visible
                }

                IslandGlanceEnd {
                    anchors.verticalCenter: parent.verticalCenter
                    glance: view.glance
                    workspace: workspaceSwitcher.lastFocused
                    animated: view.animated && changeLine.visible
                }

            }

        }

        // The cover and the equalizer, from their places in the row to the music line's ends,
        // across and down with the island, like the chips. They come and go with their places.
        // The line's ends are taken from the row's as it widens, the line being as wide as the
        // row once open: taken from the line, they lay outside the island all through its
        // opening, cut away, then stuck to its edge.
        IslandCover {
            id: cover

            readonly property real restX: clockRow.x + coverPart.placeX + coverPart.presence * view.musicSlot / 2
            readonly property real openX: clockRow.x + musicLine.inset + view.musicSlot / 2

            x: restX + (openX - restX) * view.openAcross - width / 2
            // Level with the equalizer: the two ends go down together.
            y: equalizer.y
            arrival: coverPart.arrival
            animated: view.animated
            lifted: view.musicLifted
        }

        IslandEqualizer {
            id: equalizer

            readonly property real restX: clockRow.x + equalizerPart.placeX + equalizerPart.presence * view.musicSlot / 2
            readonly property real openX: clockRow.x + clockRow.width - musicLine.inset - view.musicSlot / 2
            readonly property real restY: clockRow.y + clockRow.height / 2
            readonly property real openY: musicLine.y + musicLine.height / 2

            x: restX + (openX - restX) * view.openAcross - width / 2
            y: restY + (openY - restY) * view.openDown - height / 2
            arrival: equalizerPart.arrival
            lifted: view.musicLifted
            live: view.live
        }

    }

    // Its content changes at once from one OSD to the next, never fading out for it: the
    // face eases to the new size itself, and the pill around it cuts what doesn't fit yet.
    IslandFace {
        id: osdFace

        shown: view.face === "osd"
        animated: view.animated
        contentWidth: osdContent.implicitWidth
        contentHeight: osdContent.implicitHeight
        padding: Metrics.islandOsdPadding
        islandHeight: Metrics.islandOsdHeight

        IslandOsd {
            id: osdContent

            anchors.centerIn: parent
            // Kept whole while the face goes, and while a card hides the island: the card
            // folds back onto the OSD's size, not an empty island's.
            shown: osdFace.presence > 0
            content: view.bar.osdShown
        }

        Behavior on contentWidth {
            enabled: view.animated && osdFace.shown

            Anim {
                token: Motion.resize.normal
            }

        }

    }

}
