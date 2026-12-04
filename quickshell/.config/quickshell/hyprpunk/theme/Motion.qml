pragma Singleton

import QtQuick
import Quickshell

// How the shell moves. Every animation takes its timing from here, named by what the
// element does, so two moves of the same kind feel the same everywhere and the shell's
// rhythm changes in one place. Anim and ColorFade read these for you.
Singleton {
    id: motion

    // Something going somewhere, or a shape changing size, starting fast so it answers
    // right away.
    readonly property var move: tokens(Easing.OutCubic, 1)
    readonly property var resize: move
    // Appearing: decelerates into place.
    readonly property var enter: move
    // Going away: accelerates out, and quicker than it came, so it never holds up
    // what comes next.
    readonly property var leave: tokens(Easing.InCubic, 0.75)
    // A color or an opacity changing in place.
    readonly property var color: tokens(Easing.OutCubic, 1)
    // The island's content changing where it stands (its faces, the parts that come and
    // go in it): it eases in as well as out, so a change that follows another move flows
    // on from it instead of cutting in.
    readonly property var swap: ({
        "duration": 300,
        "easing": Easing.InOutQuad
    })
    // Something going back to rest once the pointer has left it: no answer to give, so
    // it eases in as well as out, slower than it grew, and settles instead of snapping.
    readonly property var settle: ({
        "duration": 320,
        "easing": Easing.InOutCubic
    })

    // The answer to a press: squeezed a little, then springing back a touch too far
    // (BounceAnimation).
    readonly property QtObject bounce: QtObject {
        readonly property int pressDuration: 90
        readonly property int pressEasing: Easing.OutQuad
        readonly property int releaseDuration: 450
        readonly property int releaseEasing: Easing.OutBack
        readonly property real overshoot: 4
    }

    // A card unfolding out of its pill, or folding back onto it (Unfold, IslandFrame): its
    // width and its height head there each on their own, going past and coming back, the
    // height a moment longer, so the card stretches open like something elastic. A card
    // already open that changes size or takes the island from another glides there
    // instead (glide). The pill's content and the card's cross over quicker, while the
    // shape is still on its way.
    readonly property QtObject unfold: QtObject {
        readonly property var width: ({
            "duration": 360,
            "easing": Easing.OutBack,
            "overshoot": 0.9
        })
        readonly property var height: ({
            "duration": 400,
            "easing": Easing.OutBack,
            "overshoot": 0.7
        })
        readonly property var glideWidth: ({
            "duration": 360,
            "easing": Easing.OutCubic
        })
        readonly property var glideHeight: ({
            "duration": 400,
            "easing": Easing.OutCubic
        })
        readonly property var content: ({
            "duration": 160,
            "easing": Easing.Linear
        })
    }

    // A pill that comes and goes from above the bar (DropInSlot): it falls into place and
    // bounces, and flies back up when it's over.
    readonly property QtObject drop: QtObject {
        // High enough to be off screen.
        readonly property int height: 60
        readonly property int fallDuration: 700
        readonly property int fallEasing: Easing.OutBounce
        readonly property int riseDuration: 300
        readonly property int riseEasing: Easing.InBack
        // As the shell starts, the island drops in first, then the pills beside it from
        // the middle out, this far apart.
        readonly property int arrivalStep: 110
    }

    // Going from one page of a panel into another, through the glass you opened it from:
    // that glass opens up to the panel's edges with the new page inside it, the old page
    // growing past you by as much. The new page shows in the door from the start, as the
    // old one fades around it (PageStack).
    readonly property QtObject page: QtObject {
        readonly property int duration: 380
        // The size the new page comes up from: the old one grows by the same share.
        readonly property real into: 0.5
        // The share of the way in over which the door's glass shows on its block, and the
        // one over which it melts into the panel.
        readonly property real doorIn: 0.15
        readonly property real doorOut: 0.3
    }
    // How long the time takes between the island and the lock screen's clock, the same
    // both ways.
    readonly property int clockTravel: 450
    // The time leaving the island for the lock screen's clock, growing as it goes: it
    // sets off at once and lands a touch past its place, like the shell's other moves,
    // only gentler over that distance.
    readonly property var clockFlight: ({
        "duration": clockTravel,
        "easing": Easing.OutBack,
        "overshoot": 0.7
    })
    // Its way back home into the island: it sets off gently and falls into its place,
    // still moving as it lands, without going past. The island takes the impact.
    readonly property var clockReturn: ({
        "duration": clockTravel,
        "easing": Easing.InQuad
    })
    // The island under the time as it lands from below: a heavy blow lifts it, and it
    // falls back a touch past its place and settles, in one move. Nothing holds it at the
    // top, so it turns back there without stopping.
    readonly property QtObject impact: QtObject {
        readonly property int duration: 450
        // How far up the blow sends it, in pixels.
        readonly property real height: 6

        // How far up it is along the way: 1 at its highest, below 0 past its place, 0 at
        // rest.
        function lift(progress) {
            return Math.sin(2 * Math.PI * progress) * (1 - progress) / 0.766;
        }

    }

    // No, with a shake of the head (a wrong password, a name you can't save under): each
    // swing smaller than the last, where the element goes from its place (Shake).
    readonly property QtObject shake: QtObject {
        readonly property var swings: [-12, 10, -6, 0]
        readonly property int swingDuration: 60
    }

    // Something taking its size with a touch past it, then settling: a hovered emoji or
    // icon, a workspace button, a dot that appears.
    readonly property var pop: ({
        "duration": 200,
        "easing": Easing.OutBack
    })

    // A question coming up from a window's edge over what it's about: it lands a touch
    // past its place and comes back.
    readonly property var sheet: ({
        "duration": 450,
        "easing": Easing.OutBack,
        "overshoot": 1.7
    })

    // Something let go taking its place (a screen dropped in the displays' drawing): it
    // lands a touch past it and comes back.
    readonly property var place: ({
        "duration": 400,
        "easing": Easing.OutBack,
        "overshoot": 1.2
    })

    // A light going from one place to another (the workspace you're on): its front edge
    // sets off at once and its back lingers before catching up, so it stretches toward
    // where it's going.
    readonly property QtObject stretch: QtObject {
        readonly property var front: motion.move.normal
        readonly property var back: ({
            "duration": 340,
            "easing": Easing.InOutQuad
        })
    }

    // A character of the time or a count turning to the next (RollingText): the new one
    // comes in from below, or from above for a count that drops, and lands a touch past
    // its place.
    readonly property var roll: ({
        "duration": 450,
        "easing": Easing.OutBack,
        "overshoot": 1
    })

    // Words arriving on the machine (Decode): how long they take to settle, how often
    // they scramble anew on the way, and what they're scrambled into.
    readonly property QtObject decode: QtObject {
        readonly property int duration: 350
        readonly property int pace: 35
        readonly property string signs: "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
    }

    // Something breathing on its own while a state lasts (a recording, a critical
    // battery): down to its faintest and back (Pulse).
    readonly property QtObject pulse: QtObject {
        readonly property int duration: 700
        readonly property int easing: Easing.InOutSine
        readonly property real low: 0.3
    }

    // A text field's block cursor, blinking while you can type: out and back each half.
    readonly property QtObject blink: QtObject {
        readonly property int duration: 400
        readonly property real low: 0.1
    }

    // Something waiting on the machine (the network connecting): a turning arc that
    // stretches and shrinks as it goes.
    readonly property QtObject spin: QtObject {
        readonly property int turn: 900
        readonly property var stretch: ({
            "duration": 700,
            "easing": Easing.InOutCubic
        })
    }

    // A line too long for its place (MarqueeText): how long you read its start before it
    // goes round.
    readonly property int marqueePause: 1800

    // The island's cover on a track change, like a record (IslandCover): the old one rolls
    // out as the next one rolls in, and the cover pops.
    readonly property QtObject disc: QtObject {
        readonly property var roll: ({
            "duration": 520,
            "easing": Easing.OutCubic
        })
        readonly property var popOut: ({
            "duration": 120,
            "easing": Easing.OutQuad
        })
        readonly property var popBack: ({
            "duration": 480,
            "easing": Easing.OutBack,
            "overshoot": 3
        })
        readonly property real popScale: 1.16
    }

    // The lyrics following the song (LyricsView): the view glides to the line sung, the
    // old lines slide away, the new ones rise one after another from the line sung.
    readonly property QtObject lyrics: QtObject {
        readonly property var follow: ({
            "duration": 560,
            "easing": Easing.OutCubic
        })
        readonly property var leave: ({
            "duration": 260,
            "easing": Easing.InCubic
        })
        readonly property var arrive: ({
            "duration": 420,
            "easing": Easing.OutCubic
        })
        readonly property int arriveStagger: 45
        // The line sung growing to its size.
        readonly property var line: ({
            "duration": 360,
            "easing": Easing.OutCubic
        })
    }

    // How long the pointer rests on a pill before its card opens on hover (sweeping
    // across the bar doesn't flash it), and how long the card waits once it has left.
    readonly property int hoverOpenDelay: 350
    readonly property int hoverCloseDelay: 220
    // Between items going one after another (clearing the notifications), so you see
    // them go in order without waiting on each.
    readonly property int stagger: 70
    // How long the desktop's music wave takes to settle into the floor or rise from it,
    // around the lock screen: the lock waits for it before its snapshot.
    readonly property int waveSettle: 150
    // The wave coming in as the music plays and going as it stops, gently both ways.
    readonly property var waveFade: ({
        "duration": 600,
        "easing": Easing.InOutSine
    })

    // The lock screen coming and going (LockSurface): it's revealed slowly over the
    // desktop, the pills move between the bar's places and the lock's, and a beat lets the
    // time's place in the island open before the clock heads back to it.
    readonly property QtObject lock: QtObject {
        readonly property var reveal: ({
            "duration": 1100,
            "easing": Easing.OutQuad
        })
        readonly property var morph: ({
            "duration": 550,
            "easing": Easing.InOutCubic
        })
        readonly property int beat: 200
    }

    // How far a press squeezes something that big (bounce): the same few pixels for every
    // size, at most 10% for the small ones.
    function squeeze(size) {
        return Math.max(0.9, 1 - 8 / Math.max(size, 1));
    }

    // Three sizes, by how far the element travels.
    function tokens(easing, scale) {
        return {
            "small": {
                "duration": Math.round(140 * scale),
                "easing": easing
            },
            "normal": {
                "duration": Math.round(220 * scale),
                "easing": easing
            },
            "large": {
                "duration": Math.round(280 * scale),
                "easing": easing
            }
        };
    }

}
