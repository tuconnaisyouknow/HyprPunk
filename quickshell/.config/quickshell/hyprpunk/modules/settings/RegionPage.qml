import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.services
import qs.theme

// The settings' keyboard and region page: the keyboard layout, any Latin one, where the
// Vim keys sit on it, the regional formats, any locale glibc has, and where the weather is
// for. The interface itself is in English, so there's no language to pick. The scripts
// apply them (keyboard-layoutctl.sh, locale-profilectl.sh, weatherctl.sh).
SettingsPage {
    id: page

    title: "Keyboard and region"
    description: "New apps follow a change of formats right away. Log out and back in for the apps already open."

    // Every locale, listed when the page opens like the layouts. Until then, the one
    // you're on.
    property var regions: [{
        "label": Session.regionalName || Session.regionalLocale,
        "keywords": Session.regionalLocale,
        "locale": Session.regionalLocale
    }]
    readonly property int currentRegion: Math.max(0, regions.findIndex((entry) => {
        return entry.locale === Session.regionalLocale;
    }))
    // What the formats make of a date, a time and a number, shown as you pick them.
    readonly property date sample: new Date()
    // Every Latin layout and variant, as the selector's options, listed when the page
    // opens. Until then, the one you're on.
    property var layouts: [{
        "label": Session.keyboardLayoutName,
        "keywords": Session.keyboardLayout + " " + Session.keyboardVariant,
        "layout": Session.keyboardLayout,
        "variant": Session.keyboardVariant
    }]
    readonly property int currentLayout: Math.max(0, layouts.findIndex((entry) => {
        return entry.layout === Session.keyboardLayout && entry.variant === Session.keyboardVariant;
    }))

    // Why the city you last typed wasn't saved, until you type another.
    property string cityError: ""
    // The towns called what you typed, when there's more than one to pick from.
    property var cityMatches: []

    // Done typing: the field lets go, to show the town as it's saved.
    function setCity(match) {
        page.cityMatches = [];
        cityField.input.focus = false;
        citySetter.command = [Session.scripts + "/weatherctl.sh", "set", "city", match.name, match.region, match.country, match.latitude, match.longitude];
        citySetter.running = true;
    }

    function keysLabel(keys) {
        return keys.map((key) => {
            return key.toUpperCase();
        }).join(" ");
    }

    SettingRow {
        Layout.fillWidth: true
        icon: "keyboard"
        title: "Keyboard layout"
        description: "Any Latin layout, found by its name or its code. The login screen and the TTYs take it too."

        FormSelect {
            id: layoutSelect

            width: parent.width
            searchable: true
            placeholder: "Find a layout"
            options: page.layouts
            onActivated: (index) => {
                const entry = page.layouts[index];
                Quickshell.execDetached([Session.scripts + "/keyboard-layoutctl.sh", "set", entry.layout, entry.variant]);
            }

            // Choosing moves the selector at once: this brings it back to the layout
            // really in use, changed from here or from a terminal.
            Binding {
                target: layoutSelect
                property: "currentIndex"
                value: page.currentLayout
            }

        }

    }

    SettingRow {
        Layout.fillWidth: true
        icon: "keyboard_alt"
        title: "Vim keys"
        description: "The arrows of every panel, window and terminal app. On the home row they start under your right index, whatever the layout writes there, and the keys they take move to the letters left free."

        SegmentedControl {
            width: parent.width
            compact: true
            options: [{
                "value": "vim",
                "icon": "keyboard",
                "label": "Vim's letters  " + page.keysLabel(["h", "j", "k", "l"])
            }, {
                "value": "home",
                "icon": "home",
                "label": "Home row  " + page.keysLabel(Session.homeKeys)
            }]
            value: Session.vimKeysPlace
            onSelected: (value) => {
                return Quickshell.execDetached([Session.scripts + "/keyboard-layoutctl.sh", "keys", value]);
            }
        }

    }

    SettingRow {
        Layout.fillWidth: true
        icon: "calendar_month"
        title: "Regional formats"
        description: "Dates, times, numbers and money, found by country, language or code. Here: " + page.sample.toLocaleDateString(Session.regionalFormats, Locale.ShortFormat) + ", " + Session.shortTime(page.sample) + ", " + (1234.56).toLocaleString(Session.regionalFormats, "f", 2) + "."

        FormSelect {
            id: regionSelect

            width: parent.width
            searchable: true
            placeholder: "Find a country or a language"
            options: page.regions
            onActivated: (index) => {
                return Quickshell.execDetached([Session.scripts + "/locale-profilectl.sh", "set", page.regions[index].locale]);
            }

            // As for the layout, brought back to the formats really in use.
            Binding {
                target: regionSelect
                property: "currentIndex"
                value: page.currentRegion
            }

        }

    }

    SettingRow {
        Layout.fillWidth: true
        icon: "partly_cloudy_day"
        title: "Weather"
        description: {
            if (page.cityError !== "")
                return page.cityError;

            if (weatherMode.shownValue === "auto")
                return "The calendar shows the weather where you connect from" + (Weather.place !== "" ? ", " + Weather.place + " now" : "") + ". It can be a city away when your provider routes you through it.";

            if (page.cityMatches.length > 0)
                return "Several towns go by that name: pick yours.";

            if (WeatherSettings.city === "")
                return "Type a city and press Enter.";

            return "The calendar shows the weather in " + WeatherSettings.place + ". Type another city and press Enter to move it.";
        }

        Column {
            width: parent.width
            spacing: Metrics.spacing.normal

            SegmentedControl {
                id: weatherMode

                width: parent.width
                compact: true
                options: [{
                    "value": "auto",
                    "icon": "my_location",
                    "label": "Where you connect from"
                }, {
                    "value": "city",
                    "icon": "location_city",
                    "label": "A city"
                }]
                value: WeatherSettings.mode
                onSelected: (value) => {
                    page.cityError = "";
                    page.cityMatches = [];
                    WeatherSettings.setMode(value);
                    // Nothing typed yet: straight to the field
                    if (value === "city" && WeatherSettings.city === "")
                        cityField.input.forceActiveFocus();

                }
            }

            // Looked up by weatherctl.sh, which writes the city back by its own name. Kept
            // while you follow your connection, ready for when you come back to it.
            FormField {
                id: cityField

                width: parent.width
                enabled: weatherMode.shownValue === "city"
                placeholder: "Type a city"
                // What you're typing isn't what the towns below were found for any more
                onTextChanged: page.cityMatches = []
                onAccepted: {
                    if (text.trim() === "")
                        return ;

                    page.cityError = "";
                    citySearch.command = [Session.scripts + "/weatherctl.sh", "search", text.trim()];
                    citySearch.running = true;
                }

                // The city really saved, changed from here or from a terminal.
                Binding {
                    target: cityField
                    property: "text"
                    value: WeatherSettings.city
                    when: !cityField.input.activeFocus && !citySetter.running && page.cityMatches.length === 0
                }

            }

            // Yours first: the country you connect from, then the biggest.
            Fold {
                width: parent.width
                open: page.cityMatches.length > 0

                Column {
                    width: parent.width
                    spacing: Metrics.spacing.hairline

                    Repeater {
                        model: page.cityMatches

                        ActionRow {
                            required property var modelData

                            width: parent.width
                            icon: "location_on"
                            label: modelData.name + (modelData.region !== "" ? ", " + modelData.region : "")
                            detail: modelData.country
                            onTriggered: page.setCity(modelData)
                        }

                    }

                }

            }

        }

    }

    // One town goes straight in, several wait for you to pick.
    Process {
        id: citySearch

        stdout: StdioCollector {
            id: citySearchOutput
        }

        onExited: (exitCode) => {
            if (exitCode === 1) {
                page.cityError = "No place called " + command[2] + ". Try its name in English, or a bigger town nearby.";
                return ;
            }
            if (exitCode !== 0) {
                page.cityError = "The weather service can't be reached. Try again once you're online.";
                return ;
            }
            const matches = citySearchOutput.text.split("\n").filter((line) => {
                return line !== "";
            }).map((line) => {
                const parts = line.split("\t");
                return {
                    "name": parts[0],
                    "region": parts[1],
                    "country": parts[2],
                    "latitude": parts[3],
                    "longitude": parts[4]
                };
            });
            if (matches.length === 1)
                page.setCity(matches[0]);
            else
                page.cityMatches = matches;
        }
    }

    Process {
        id: citySetter
    }

    Process {
        command: [Session.scripts + "/locale-profilectl.sh", "list"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                const regions = text.split("\n").filter((line) => {
                    return line !== "";
                }).map((line) => {
                    const parts = line.split("\t");
                    // Found by its whole code, or its language's or country's alone ("de", "ch").
                    const codes = parts[0].replace(".UTF-8", "").split(/[_@]/);
                    return {
                        "label": parts[1],
                        "keywords": [parts[0]].concat(codes).join(" ").toLowerCase(),
                        "locale": parts[0]
                    };
                });
                if (regions.length > 0)
                    page.regions = regions;

            }
        }

    }

    Process {
        command: [Session.scripts + "/keyboard-layoutctl.sh", "list"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                const layouts = text.split("\n").filter((line) => {
                    return line !== "";
                }).map((line) => {
                    const parts = line.split("\t");
                    return {
                        "label": parts[2],
                        "keywords": parts[0] + " " + parts[1],
                        "layout": parts[0],
                        "variant": parts[1]
                    };
                });
                if (layouts.length > 0)
                    page.layouts = layouts;

            }
        }

    }

}
