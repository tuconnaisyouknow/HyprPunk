import QtQuick
import qs.modules.airpods
import qs.modules.capture
import qs.modules.controlcenter
import qs.modules.island
import qs.modules.notifications

// The panels that open out of the island on one screen, from the control center to the
// prompts the apps wait on. Nobody looks at them as the shell starts, so its screen
// builds them only once its bar has arrived, in the background (ScreenShell): loaded by
// their path, they're even compiled only then.
Item {
    id: panels

    required property var screen
    // The screen's bar, whose island they grow out of.
    required property var bar
    // The island's card shape, which they share.
    required property Item islandFrame
    // Every one of them, for the screen to watch like its other cards (Card).
    readonly property var cards: [controlCenter, sessionMenu, wallpaperPicker, themePicker, appLauncher, clipboardPanel, emojiPanel, keybindingsPanel, configPanel, screenshotMenu, polkitPrompt, fileChooserPanel, screenSharePanel, notifications, airPodsCard]

    ControlCenter {
        id: controlCenter

        screen: panels.screen
        bar: panels.bar
        islandFrame: panels.islandFrame
    }

    SessionMenu {
        id: sessionMenu

        screen: panels.screen
        bar: panels.bar
        islandFrame: panels.islandFrame
    }

    WallpaperPicker {
        id: wallpaperPicker

        screen: panels.screen
        bar: panels.bar
        islandFrame: panels.islandFrame
    }

    ThemePicker {
        id: themePicker

        screen: panels.screen
        bar: panels.bar
        islandFrame: panels.islandFrame
    }

    AppLauncher {
        id: appLauncher

        screen: panels.screen
        bar: panels.bar
        islandFrame: panels.islandFrame
    }

    ClipboardPanel {
        id: clipboardPanel

        screen: panels.screen
        bar: panels.bar
        islandFrame: panels.islandFrame
    }

    EmojiPanel {
        id: emojiPanel

        screen: panels.screen
        bar: panels.bar
        islandFrame: panels.islandFrame
    }

    KeybindingsPanel {
        id: keybindingsPanel

        screen: panels.screen
        bar: panels.bar
        islandFrame: panels.islandFrame
    }

    ConfigPanel {
        id: configPanel

        screen: panels.screen
        bar: panels.bar
        islandFrame: panels.islandFrame
    }

    ScreenshotMenu {
        id: screenshotMenu

        screen: panels.screen
        bar: panels.bar
        islandFrame: panels.islandFrame
    }

    PolkitPrompt {
        id: polkitPrompt

        screen: panels.screen
        bar: panels.bar
        islandFrame: panels.islandFrame
    }

    FileChooserPanel {
        id: fileChooserPanel

        screen: panels.screen
        bar: panels.bar
        islandFrame: panels.islandFrame
    }

    ScreenSharePanel {
        id: screenSharePanel

        screen: panels.screen
        bar: panels.bar
        islandFrame: panels.islandFrame
    }

    IslandNotifications {
        id: notifications

        screen: panels.screen
        bar: panels.bar
        islandFrame: panels.islandFrame
    }

    AirPodsPopup {
        id: airPodsCard

        screen: panels.screen
        bar: panels.bar
        islandFrame: panels.islandFrame
    }

}
