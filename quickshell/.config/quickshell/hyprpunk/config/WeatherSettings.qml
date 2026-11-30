pragma Singleton

import QtQuick
import Quickshell

// Where the calendar's weather is for, saved by weatherctl.sh: where your connection
// comes from, or the city you chose, kept while you follow your connection.
Singleton {
    // "auto" or "city".
    readonly property string mode: file.values.mode || "auto"
    readonly property string city: file.values.city || ""
    // "Laval, Pays de la Loire Region, France": which of the towns with its name.
    readonly property string place: [city, file.values.region || "", file.values.country || ""].filter((part) => {
        return part !== "";
    }).join(", ")

    function setMode(mode) {
        file.run(["set", "mode", mode]);
    }

    SettingsFile {
        id: file

        fileName: "weather.conf"
        script: "weatherctl.sh"
    }

}
