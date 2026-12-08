import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.theme

// Quick access to your own config files, opened in your editor. HyprPunk's own files
// stay out, since editing them would clash with the next git pull.
SearchPanel {
    id: config

    readonly property string home: Quickshell.env("HOME")
    readonly property int rowHeight: 48
    readonly property int rowSpacing: 4
    // $EDITOR on the path, in your terminal. A folder in Neovim opens its file picker.
    readonly property string editScript: "if [ -d \"$1\" ] && [ \"${EDITOR:-nvim}\" = nvim ]; then exec nvim \"+lua Snacks.dashboard.pick('files', { cwd = '$1' })\"; fi; exec ${EDITOR:-nvim} \"$1\""
    readonly property var files: [{
        "icon": "settings",
        "name": "Hyprland",
        "path": "~/.config/hypr/personal"
    }, {
        "icon": "keyboard",
        "name": "Hyprland keybindings",
        "path": "~/.config/hypr/personal/keybindings.lua"
    }, {
        "icon": "select_window_2",
        "name": "Window rules",
        "path": "~/.config/hypr/personal/rules.lua"
    }, {
        "icon": "mouse",
        "name": "Mouse and touchpad",
        "path": "~/.config/hypr/personal/input.lua"
    }, {
        "icon": "data_object",
        "name": "Environment variables",
        "path": "~/.config/hypr/personal/env.lua"
    }, {
        "icon": "rocket_launch",
        "name": "Autostart",
        "path": "~/.config/hypr/personal/autostart.lua"
    }, {
        "icon": "code",
        "name": "Zsh",
        "path": "~/.personalrc"
    }, {
        "icon": "format_list_bulleted",
        "name": "Zsh completions",
        "path": "~/.completionrc"
    }, {
        "icon": "splitscreen_right",
        "name": "Tmux",
        "path": "~/.config/tmux/personal.conf"
    }, {
        "icon": "terminal",
        "name": "Kitty",
        "path": "~/.config/kitty/personal.conf"
    }, {
        "icon": "edit_note",
        "name": "Neovim",
        "path": "~/.config/nvim/lua/personal.lua"
    }, {
        "icon": "folder_open",
        "name": "Yazi keys",
        "path": "~/.config/yazi/keymap.toml"
    }, {
        "icon": "space_dashboard",
        "name": "Shell",
        "path": "~/.config/quickshell/hyprpunk/personal.conf"
    }, {
        "icon": "palette",
        "name": "Your apps' colors",
        "path": "~/.config/matugen/personal.toml"
    }]
    readonly property var results: {
        const words = query.toLowerCase().split(/\s+/).filter((word) => {
            return word !== "";
        });
        return files.filter((file) => {
            const text = (file.name + " " + file.path).toLowerCase();
            return words.every((word) => {
                return text.includes(word);
            });
        });
    }

    function edit(file) {
        close();
        Session.launchInTerminal(["sh", "-c", editScript, "sh", file.path.replace(/^~/, home)]);
    }

    panelName: "config"
    searchIcon: "settings"
    placeholder: "Search configuration files"
    count: results.length
    view: list
    cardWidth: 520
    bodyHeight: results.length > 0 ? results.length * (rowHeight + rowSpacing) - rowSpacing : 40
    onActivated: (index) => {
        return edit(results[index]);
    }

    Text {
        anchors.centerIn: parent
        visible: config.results.length === 0
        text: "No file"
        color: Colors.secondary
        font.family: Metrics.font
        font.pixelSize: Metrics.text.emphasis
    }

    ListView {
        id: list

        anchors.fill: parent
        interactive: false
        spacing: config.rowSpacing
        model: config.results
        currentIndex: config.selectedIndex
        highlightFollowsCurrentItem: true
        highlightMoveDuration: 0
        highlightResizeDuration: 0
        highlight: SelectionHighlight {
            view: list
        }

        delegate: Rectangle {
            id: row

            required property var modelData
            required property int index
            readonly property bool selected: config.selectedIndex === index

            width: ListView.view.width
            height: config.rowHeight
            radius: Metrics.radius.normal
            color: "transparent"

            Icon {
                id: fileIcon

                anchors.left: parent.left
                anchors.leftMargin: Metrics.spacing.huge
                anchors.verticalCenter: parent.verticalCenter
                width: 22
                text: row.modelData.icon
                color: row.selected ? Colors.primary : Colors.secondary
                size: Metrics.text.title
            }

            Column {
                anchors.left: fileIcon.right
                anchors.leftMargin: Metrics.spacing.large
                anchors.right: parent.right
                anchors.rightMargin: Metrics.spacing.large
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: row.modelData.name
                    textFormat: Text.PlainText
                    color: row.selected ? Colors.primary : Colors.secondary
                    font.family: Metrics.font
                    font.pixelSize: Metrics.text.emphasis
                    font.weight: row.selected ? Font.Bold : Font.Normal
                }

                Text {
                    width: parent.width
                    elide: Text.ElideMiddle
                    text: row.modelData.path
                    textFormat: Text.PlainText
                    color: Colors.secondary
                    font.family: Metrics.font
                    font.pixelSize: Metrics.text.small
                }

            }

            HoverHandler {
                cursorShape: Qt.PointingHandCursor
                onHoveredChanged: {
                    if (hovered)
                        config.selectedIndex = row.index;

                }
            }

            TapHandler {
                onTapped: config.edit(row.modelData)
            }

        }

    }

}
