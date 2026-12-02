import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.config
import qs.theme
import qs.services

// The settings' screenshots and recordings page: where a screenshot goes, the folders
// they're saved to, and what a recording hears and how smoothly it records.
SettingsPage {
    id: page

    title: "Screenshots and recordings"
    description: "Screenshots are saved to Screenshots in your pictures folder, recordings to Recordings in your videos folder, unless you choose others."

    // The shell's file picker, to choose the folders.

    // "~/Pictures/Screenshots" rather than the full path.
    function shortPath(path) {
        const home = Quickshell.env("HOME");
        return path.startsWith(home + "/") ? "~" + path.slice(home.length) : path;
    }

    // Opens in the folder holding the current one, which may not exist yet. Picking the
    // usual folder again is how you go back to it.
    function chooseFolder(key, title, current) {
        FileChooser.ask({
            "title": title,
            "directory": true,
            "folder": current.slice(0, current.lastIndexOf("/")) || "/"
        }, (paths) => {
            return CaptureSettings.set(key, paths[0]);
        });
    }

    SettingRow {
        Layout.fillWidth: true
        icon: "screenshot_monitor"
        title: "After a screenshot"
        description: "Copied, it's ready to paste. Only copied, it's gone once you copy something else."

        SegmentedControl {
            width: parent.width
            compact: true
            options: [{
                "value": "both",
                "icon": "content_copy",
                "label": "Copy and save"
            }, {
                "value": "copy",
                "icon": "content_paste",
                "label": "Copy only"
            }, {
                "value": "save",
                "icon": "save",
                "label": "Save only"
            }]
            value: CaptureSettings.screenshots
            onSelected: (value) => {
                return CaptureSettings.set("screenshots", value);
            }
        }

    }

    SettingRow {
        Layout.fillWidth: true
        enabled: CaptureSettings.saves
        opacity: enabled ? 1 : Colors.offOpacity
        icon: "photo_library"
        title: "Screenshots folder"
        description: page.shortPath(CaptureSettings.screenshotsFolder)

        ActionRow {
            width: parent.width
            icon: "folder"
            label: "Choose a folder"
            onTriggered: page.chooseFolder("screenshots.folder", "Screenshots folder", CaptureSettings.screenshotsFolder)
        }

    }

    SettingRow {
        Layout.fillWidth: true
        icon: "volume_up"
        title: "Sound in recordings"
        description: "What plays on the computer, or your voice through the microphone."

        SegmentedControl {
            width: parent.width
            compact: true
            options: [{
                "value": "system",
                "icon": "speaker",
                "label": "Computer"
            }, {
                "value": "microphone",
                "icon": "mic",
                "label": "Microphone"
            }, {
                "value": "none",
                "icon": "volume_off",
                "label": "No sound"
            }]
            value: CaptureSettings.audio
            onSelected: (value) => {
                return CaptureSettings.set("audio", value);
            }
        }

    }

    SettingRow {
        Layout.fillWidth: true
        icon: "videocam"
        title: "Frame rate"
        description: "Recording only what changes keeps files small. A steady rate plays smoother and suits video editors better."

        SegmentedControl {
            width: parent.width
            compact: true
            options: [{
                "value": 0,
                "icon": "timer",
                "label": "As it changes"
            }, {
                "value": 30,
                "icon": "videocam",
                "label": "30 fps"
            }, {
                "value": 60,
                "icon": "videocam",
                "label": "60 fps"
            }]
            value: CaptureSettings.framerate
            onSelected: (value) => {
                return CaptureSettings.set("framerate", value);
            }
        }

    }

    SettingRow {
        Layout.fillWidth: true
        icon: "photo_library"
        title: "Recordings folder"
        description: page.shortPath(CaptureSettings.recordingsFolder)

        ActionRow {
            width: parent.width
            icon: "folder"
            label: "Choose a folder"
            onTriggered: page.chooseFolder("recordings.folder", "Recordings folder", CaptureSettings.recordingsFolder)
        }

    }

}
