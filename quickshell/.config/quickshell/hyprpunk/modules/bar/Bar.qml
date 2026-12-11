import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.config
import qs.modules.island
import qs.modules.music
import qs.services
import qs.state
import qs.theme

// The bar along the top of each screen, a row of pills: workspaces and resources on
// the left, the dynamic island in the middle, with the music's cover and equalizer at its
// ends, the control pill on the right. A click on a pill opens its card, the workspaces
// also preview on hover. The island's cards hold the calendar with the notifications
// waiting, and the player, and the updates waiting show in it as a chip.
// You keep the pills you want, or only the island (BarSettings): then it opens under the
// pointer onto your workspaces and the control center's icons (IslandPill), and its
// cards hold the rest.
// Drawn in its screen's window (ScreenShell), with the cards.
Item {
    id: bar

    required property var screen
    readonly property var screenState: ShellState.forScreen(screen)
    // Where the screen draws its cards: the bar's own ones go there (PillPopup).
    required property Item cardLayer
    // The shape the island's cards share (IslandFrame).
    required property Item islandFrame
    // Every card on this screen (Card), whichever pill they grow out of.
    property var cards: []
    // The notifications waiting, from before a restart too.
    readonly property int notificationCount: Notifications.count
    // This screen's OSD, null while none shows here (OsdTimeline): the lock's island
    // shows it as it comes. The last one shown stays in osdShown, so the island still
    // draws it as it goes away.
    readonly property var osd: osdTimeline.current
    readonly property alias osdTimeline: osdTimeline
    readonly property bool osdVisible: osd !== null
    property var osdShown: Osd.blank
    // While the session is locked, the lock's island shows the OSD and the bar's own one
    // stays still. It isn't drawn under the lock, so it would only catch up on its
    // animations once the lock is gone.
    readonly property bool sessionLocked: Lock.locked
    // The lock has the island, from the moment you lock until you're back: it takes the
    // island as it is and gives it back the same, so nothing else may change it
    // meanwhile.
    readonly property bool lockShown: Lock.covering || Lock.islandAway
    // A card is drawn over the island (the calendar, an island panel, the notifications,
    // the AirPods), opening or folding back.
    readonly property bool islandCovered: pillHidden("island")
    // The OSD claims the island like anything that happens (ScreenState, placeOsd), and
    // the island shows it once given it. A card on the island then folds straight into
    // the OSD's shape.
    readonly property bool osdClaimed: screenState !== null && screenState.claims.some((claim) => {
        return claim.name === "osd";
    })
    readonly property bool islandOsdShown: osdClaimed && !lockShown && screenState.islandOwner === "osd"
    // Nothing moving that the lock would freeze: the bar not arriving, no card folding back
    // (but the prompts, which stay), the island not between two faces. The lock waits for
    // it (Lock.resting). Not for an arrival that hasn't started: a screen that's off draws
    // no frame to start it.
    readonly property bool resting: !arrival.running && !island.swapping && !cards.some((card) => {
        return card.covering && !card.keptUnderFullscreen;
    })
    // The island resizes at once while hidden under a card: animating it there made the
    // bar and the blur behind the card redraw every frame for nothing, and the card's own
    // animations drop frames (the calendar while a notification slides out of it). Under
    // the lock too, where it isn't drawn and would only play once the lock is gone.
    readonly property bool islandAnimated: !pillHidden("island") && !sessionLocked
    // Seconds since the recording started, for the island.
    property int recordingElapsed: 0
    // What the pills are drawn in, for the workspace previews' snapshot of the bar.
    readonly property Item content: barContent
    // Only the island: the pills fly away, and the island holds what they opened.
    readonly property bool islandOnly: BarSettings.island
    // The updates have no pill of their own: the island shows them as a chip, the lock's
    // too, which lets them go with the time and brings them back with it.
    readonly property bool islandUpdates: BarSettings.shows("updates")
    // The island and the control pill themselves, for the cards that show their content
    // while they cover them (PillContent).
    readonly property alias islandItem: island
    readonly property alias controlItem: control
    // The bar arrives as the shell starts: the island drops into its place, then the pills
    // beside it, from the middle out. Until then they wait above the screen. Not under the
    // lock, which takes the bar as it is: there it's simply in place. The screen builds
    // the island's panels once it has arrived (ScreenShell).
    property bool arrived: false
    // How far above its place the island is, 0 once there.
    property real islandLift: 0

    // Where each pill sits on screen, so the lock screen can start from there: the island it
    // keeps and the ones it lets go. Where they rest, like islandPill and controlPill.
    function lockGeometry() {
        const rect = (item) => {
            const origin = item.parent.mapToItem(null, item.x, item.y);
            return {
                "x": origin.x,
                "y": origin.y,
                "width": item.width,
                "height": item.height,
                "radius": item.radius !== undefined ? item.radius : item.height / 2
            };
        };
        const others = [];
        for (const group of [leftGroup, centerGroup, rightGroup]) {
            for (const child of group.children) {
                if (child === island || !child.visible || child.width <= 0)
                    continue;

                // A drop-in slot: the pill inside it.
                others.push(rect(child.pill !== undefined && child.pill !== null ? child.pill : child));
            }
        }
        return {
            "island": rect(island),
            "others": others
        };
    }

    // Each OSD claims the island, on top of what happened before it. One that won't come
    // back (Osd.comesBack) is passing: under a panel or a prompt, or once a card that
    // happened after it takes its place, it's gone. The others wait under the card. While
    // the lock has the island, nothing claims it.
    function placeOsd() {
        if (screenState === null)
            return ;

        if (osd === null)
            screenState.release("osd");
        else if (!lockShown)
            screenState.claim("osd", 3, !Osd.comesBack(osd));
    }

    // A pill you keep (BarSettings): none but the island when it's alone.
    function keeps(name) {
        return !islandOnly && BarSettings.shows(name);
    }

    // Hidden under a card grown out of it: the card's glass would let it through.
    function pillHidden(name) {
        return cards.some((card) => {
            return card.pillName === name && card.covering;
        });
    }

    onOsdChanged: {
        if (osd !== null)
            osdShown = osd;

        placeOsd();
    }

    // The pills kept on a side, from the bar's middle out.
    function slotsFromMiddle(group, reversed) {
        const slots = Array.from(group.children).filter((child) => {
            return child.arrive !== undefined && child.shown;
        });
        return reversed ? slots.reverse() : slots;
    }

    function arrive() {
        const left = slotsFromMiddle(leftGroup, true);
        const right = slotsFromMiddle(rightGroup, false);
        const ranks = Math.max(left.length, right.length);
        for (let rank = 0; rank < ranks; rank++) {
            for (const slot of [left[rank], right[rank]]) {
                if (slot !== undefined)
                    slot.arrive((rank + 1) * Motion.drop.arrivalStep);

            }
        }
        lastPillPause.duration = ranks * Motion.drop.arrivalStep;
        arrival.restart();
    }

    Component.onCompleted: {
        if (screenState !== null)
            screenState.bar = bar;

        if (Lock.locked) {
            arrived = true;
            return ;
        }
        islandLift = Motion.drop.height;
        for (const slot of slotsFromMiddle(leftGroup).concat(slotsFromMiddle(rightGroup)))
            slot.awaitArrival();
        arrivalStart.start();
    }
    Component.onDestruction: {
        if (screenState !== null && screenState.bar === bar)
            screenState.bar = null;

    }
    // Where its island and control pill rest in the bar, for the cards growing out of
    // them: centerOffset is how far the island sits from the middle, right and top are
    // the control pill's distances from the screen's edges. spreadX and spreadY are how
    // far its zoom draws the pill past its place, where a card starts and ends, and lit
    // tells the pill is lit under the pointer, as a card folding back onto it is. Each is
    // read on its own, so a card only follows what it uses.
    readonly property QtObject islandPill: QtObject {
        readonly property real centerOffset: barContent.x + centerGroup.x + island.x + island.width / 2 - bar.width / 2
        readonly property real top: barContent.y + centerGroup.y + island.y
        readonly property real width: island.width
        readonly property real height: island.height
        readonly property real radius: island.radius
        readonly property real spreadX: island.spreadX
        readonly property real spreadY: island.spreadY
        readonly property bool lit: island.lit
    }
    // The control pill from its slot, where it waits while you hide it: its card still
    // opens there.
    readonly property QtObject controlPill: QtObject {
        readonly property real right: bar.width - barContent.x - rightGroup.x - controlSlot.x - controlSlot.width
        readonly property real top: barContent.y + rightGroup.y + controlSlot.y
        readonly property real width: control.width
        readonly property real height: control.height
        readonly property real spreadX: control.spreadX
        readonly property real spreadY: control.spreadY
        readonly property bool lit: control.lit
    }
    // The pointer is on the control pill's spot in the control center, which keeps the
    // pill lit (Pill.spotHovered).
    property bool controlSpotHovered: false
    // The bar's own cards, for the screen to watch.
    readonly property var ownCards: [workspaces.popup, monitor.popup, calendar, player]

    // Down to the island at its tallest, open with the music's line or showing an OSD,
    // which overhangs the bar's strip.
    implicitHeight: Metrics.barTop + Math.max(Metrics.islandOsdHeight, Metrics.islandOpenHeight + Metrics.islandMusicHeight)

    Item {
        id: barContent

        anchors.fill: parent
        anchors.leftMargin: Metrics.barMargin
        anchors.rightMargin: Metrics.barMargin

        // Each pill brings its own gap (DropInSlot), and nothing is rounded: a pill making
        // room for another glides rather than stepping a pixel at a time.
        Row {
            id: leftGroup

            anchors.left: parent.left
            anchors.top: parent.top
            anchors.topMargin: Metrics.barTop

            DropInSlot {
                shown: bar.keeps("workspaces")

                WorkspacesPill {
                    id: workspaces

                    bar: bar
                }

            }

            DropInSlot {
                shown: bar.keeps("monitor") && monitor.fits

                MonitorPill {
                    id: monitor

                    bar: bar
                }

            }

        }

        // The privacy and recording dots, to the island's right on the pills' line, when it
        // can't show them: an OSD has taken it over, or it's open, where the recording
        // stays among its chips with its time and its stop. A card's shape carries them
        // instead (IslandFrame), and they cross over as soon as one opens or closes.
        PrivacyDot {
            x: Math.round(centerGroup.x + island.x + island.width + Metrics.spacing.normal)
            y: Math.round(centerGroup.y + island.y + Metrics.pillHeight / 2 - height / 2)
            camera: Privacy.cameraInUse
            microphone: Privacy.microphoneInUse
            recording: Screenshot.recording && !island.open
            opacity: active && (bar.islandOsdShown || island.open) && bar.islandFrame.owner === null ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                Anim {
                    token: Motion.color.normal
                }

            }

        }

        RowLayout {
            id: centerGroup

            // Hung from the same line as the other pills: the island grows downwards
            // to take an OSD.
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: Metrics.barTop - bar.islandLift
            spacing: Metrics.spacing.normal

            IslandPill {
                id: island

                bar: bar
                calendar: calendar
                player: player
            }

            CalendarCard {
                id: calendar

                bar: bar
                island: island
            }

            PlayerCard {
                id: player

                bar: bar
                island: island
            }

        }

        Row {
            id: rightGroup

            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: Metrics.barTop

            DropInSlot {
                id: controlSlot

                shown: bar.keeps("control")
                gapAfter: false

                ControlPill {
                    id: control

                    bar: bar
                }

            }

        }

    }

    // The time recorded, for the island.
    Timer {
        interval: 1000
        running: Screenshot.recording
        repeat: true
        triggeredOnStart: true
        onTriggered: bar.recordingElapsed = Math.max(0, Math.round((Date.now() - Screenshot.recordingStarted) / 1000))
    }

    // The OSD waits under a card for the island, or lands in it under one folding back:
    // its time waits too, so you see all of it.
    OsdTimeline {
        id: osdTimeline

        screenName: bar.screen.name
        held: bar.osdClaimed && bar.islandCovered
    }

    // Caffeine, or media playing when you asked for it (Power), keeps the computer
    // awake. On the bar because the bar is always there.
    IdleInhibitor {
        window: bar
        enabled: ShellState.caffeine || Power.awakeForMedia
    }

    // The first frame comes late, while the window is set up: a drop started with it
    // would skip its start. It starts on the second, like the lock's moves.
    FrameAnimation {
        id: arrivalStart

        onTriggered: {
            if (currentFrame < 2)
                return ;

            stop();
            bar.arrive();
        }
    }

    // The island falls like the pills, and the bar has arrived once the last pill has
    // landed after it.
    SequentialAnimation {
        id: arrival

        NumberAnimation {
            target: bar
            property: "islandLift"
            to: 0
            duration: Motion.drop.fallDuration
            easing.type: Motion.drop.fallEasing
        }

        PauseAnimation {
            id: lastPillPause
        }

        PropertyAction {
            target: bar
            property: "arrived"
            value: true
        }

    }

}
