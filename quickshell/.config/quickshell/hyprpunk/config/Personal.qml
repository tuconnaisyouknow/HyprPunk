pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Your own shell settings, the ones the settings window doesn't have, from personal.conf
// next to shell.qml: "key = value" lines, # for a comment. Kept out of git, read again
// when you save it, and skipped when it doesn't exist.
Singleton {
    id: personal

    property var values: ({})
    // Where the Vim keys sit, left, down, up and right, as Qt names a press: h j k l
    // unless vim_keys moves them ("vim_keys = j k l m" on AZERTY's home row). A key
    // carries its letter in capitals, or the character itself when it has none.
    readonly property var vimKeys: {
        const keys = (values.vim_keys || "").split(/\s+/).filter((key) => {
            return key !== "";
        });
        const letters = keys.length === 4 ? keys : ["h", "j", "k", "l"];
        const codes = letters.map((letter) => {
            const capital = letter.toUpperCase();
            return (Array.from(capital).length === 1 ? capital : letter).codePointAt(0);
        });
        return {
            "left": codes[0],
            "down": codes[1],
            "up": codes[2],
            "right": codes[3]
        };
    }

    function parse(text) {
        const parsed = {
        };
        for (const line of text.split("\n")) {
            const cut = line.indexOf("=");
            if (!line.trim().startsWith("#") && cut > 0)
                parsed[line.slice(0, cut).trim()] = line.slice(cut + 1).trim();

        }
        return parsed;
    }

    FileView {
        path: Quickshell.shellPath("personal.conf")
        // Read at once: the singleton is made by the first key press, which needs it
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: personal.values = personal.parse(text())
        onLoadFailed: personal.values = ({})
    }

}
