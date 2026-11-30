pragma Singleton

import QtQuick
import Quickshell

// The status icons the bar, the island and the control center share, so the same
// level always gets the same Material Symbols icon (Icon draws them by name).
Singleton {
    // Icons that change into one another, by family: Icon goes from one to the other
    // (IconMorph) rather than swapping.
    readonly property var family: {
        const families = {
            "volume": ["volume_up", "volume_down", "volume_mute", "volume_off"],
            "brightness": ["brightness_low", "brightness_medium", "brightness_high"],
            "wifi": ["signal_wifi_0_bar", "network_wifi_1_bar", "network_wifi_2_bar", "network_wifi_3_bar", "signal_wifi_4_bar", "network_wifi_1_bar_locked", "network_wifi_2_bar_locked", "network_wifi_3_bar_locked", "signal_wifi_4_bar_lock", "signal_wifi_off"],
            "battery": ["battery_android_0", "battery_android_1", "battery_android_2", "battery_android_3", "battery_android_4", "battery_android_5", "battery_android_6", "battery_android_full", "battery_android_bolt"],
            "play": ["play_arrow", "pause"],
            "shuffle": ["shuffle", "shuffle_on"],
            "repeat": ["repeat", "repeat_on", "repeat_one", "repeat_one_on"]
        };
        const family = {};
        for (const name in families) {
            for (const icon of families[name])
                family[icon] = name;

        }
        return family;
    }

    // volume in %, 0 to 100.
    function volume(volume, muted) {
        if (muted)
            return "volume_off";

        if (volume === 0)
            return "volume_mute";

        return volume < 50 ? "volume_down" : "volume_up";
    }

    // percent from 0 to 100.
    function brightness(percent) {
        return percent < 34 ? "brightness_low" : percent < 67 ? "brightness_medium" : "brightness_high";
    }

    // strength from 0 to 1. Locked while a VPN is up over the Wi-Fi. Material has no
    // empty locked Wi-Fi, so a locked one keeps at least a bar.
    function wifi(strength, locked) {
        const icons = locked ? ["network_wifi_1_bar_locked", "network_wifi_1_bar_locked", "network_wifi_2_bar_locked", "network_wifi_3_bar_locked", "signal_wifi_4_bar_lock"] : ["signal_wifi_0_bar", "network_wifi_1_bar", "network_wifi_2_bar", "network_wifi_3_bar", "signal_wifi_4_bar"];
        return icons[Math.max(0, Math.min(icons.length - 1, Math.floor(strength * icons.length)))];
    }

    // charge from 0 to 1. Plugged in, the battery is its charging bolt: Material draws no
    // level with it, and the percent beside it says how far it is.
    function battery(charge, onBattery) {
        if (!onBattery)
            return "battery_android_bolt";

        const icons = ["battery_android_0", "battery_android_1", "battery_android_2", "battery_android_3", "battery_android_4", "battery_android_5", "battery_android_6", "battery_android_full"];
        return icons[Math.min(icons.length - 1, Math.floor(Math.max(0, Math.min(1, charge)) * icons.length))];
    }

    // A battery filled up to the charge limit in %, full without one.
    function chargeLimit(limit) {
        return limit >= 100 ? "battery_android_full" : "battery_android_" + Math.max(0, Math.min(6, Math.round(limit * 7 / 100)));
    }

    // Bluetooth off, on, or linked to a device.
    function bluetooth(enabled, connected) {
        return !enabled ? "bluetooth_disabled" : connected ? "bluetooth_connected" : "bluetooth";
    }

    // A Bluetooth device by the icon name BlueZ gives it.
    function bluetoothDevice(icon) {
        if (icon.startsWith("audio-headset") || icon.startsWith("audio-headphones"))
            return "headphones";

        if (icon.startsWith("audio"))
            return "speaker";

        if (icon.startsWith("input-mouse"))
            return "mouse";

        if (icon.startsWith("input-keyboard"))
            return "keyboard";

        if (icon.startsWith("input-gaming"))
            return "sports_esports";

        if (icon.startsWith("phone"))
            return "smartphone";

        return "bluetooth";
    }

    // "power-saver", "balanced" or "performance".
    function powerProfile(profile) {
        if (profile === "performance")
            return "speed";

        if (profile === "power-saver")
            return "eco";

        return "balance";
    }
}
