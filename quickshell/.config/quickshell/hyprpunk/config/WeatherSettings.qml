pragma Singleton

import QtQuick
import Quickshell

// Where the calendar's weather is for, saved by weatherctl.sh: the city you typed, or
// nothing to follow where your connection comes from.
Singleton {
    readonly property string city: file.values.city || ""

    SettingsFile {
        id: file

        fileName: "weather.conf"
        script: "weatherctl.sh"
    }

}
