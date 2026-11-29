pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// The weather over the calendar: now, today's low and high, and the hours ahead.
// weatherctl.sh fetches it into a cache this reads, so the last forecast shows at once
// after a restart. Fetched every half hour whoever looks, so the card always opens on
// a fresh one, and as soon as the network comes back. Open-Meteo answers in metric: the
// regional formats decide what you read.
Singleton {
    id: weather

    readonly property var data: {
        try {
            return JSON.parse(cache.text());
        } catch (error) {
            return null;
        }
    }
    // A forecast older than this says nothing true about now any more.
    readonly property int maxAge: 3 * 60 * 60
    readonly property string place: data ? data.place : ""
    readonly property var current: data ? data.current : null
    readonly property bool fahrenheit: Session.regionalFormats.measurementSystem === Locale.ImperialUSSystem
    readonly property bool miles: Session.regionalFormats.measurementSystem !== Locale.MetricSystem

    // Each WMO code Open-Meteo sends: what it's called and its icons by day and by night.
    readonly property var conditions: ({
        "0": ["Clear", "sunny", "clear_night"],
        "1": ["Mostly clear", "partly_cloudy_day", "partly_cloudy_night"],
        "2": ["Partly cloudy", "partly_cloudy_day", "partly_cloudy_night"],
        "3": ["Overcast", "cloud", "cloud"],
        "45": ["Fog", "foggy", "foggy"],
        "48": ["Icy fog", "foggy", "foggy"],
        "51": ["Light drizzle", "rainy_light", "rainy_light"],
        "53": ["Drizzle", "rainy_light", "rainy_light"],
        "55": ["Heavy drizzle", "rainy", "rainy"],
        "56": ["Freezing drizzle", "weather_mix", "weather_mix"],
        "57": ["Freezing drizzle", "weather_mix", "weather_mix"],
        "61": ["Light rain", "rainy_light", "rainy_light"],
        "63": ["Rain", "rainy", "rainy"],
        "65": ["Heavy rain", "rainy_heavy", "rainy_heavy"],
        "66": ["Freezing rain", "weather_mix", "weather_mix"],
        "67": ["Freezing rain", "weather_mix", "weather_mix"],
        "71": ["Light snow", "weather_snowy", "weather_snowy"],
        "73": ["Snow", "snowing", "snowing"],
        "75": ["Heavy snow", "snowing_heavy", "snowing_heavy"],
        "77": ["Snow grains", "grain", "grain"],
        "80": ["Light showers", "rainy_light", "rainy_light"],
        "81": ["Showers", "rainy", "rainy"],
        "82": ["Violent showers", "rainy_heavy", "rainy_heavy"],
        "85": ["Snow showers", "weather_snowy", "weather_snowy"],
        "86": ["Heavy snow showers", "snowing_heavy", "snowing_heavy"],
        "95": ["Thunderstorm", "thunderstorm", "thunderstorm"],
        "96": ["Thunderstorm, hail", "weather_hail", "weather_hail"],
        "99": ["Thunderstorm, hail", "weather_hail", "weather_hail"]
    })

    // Whether the forecast still tells about now, by the clock of whoever shows it.
    function availableAt(now) {
        return data !== null && now.getTime() / 1000 - data.fetched < maxAge;
    }

    // The hours from the one now is in: Open-Meteo starts at the place's midnight.
    function hoursFrom(now) {
        if (!data)
            return [];

        const hourStart = now.getTime() / 1000 - 3600;
        return data.hours.filter((hour) => {
            return hour.time > hourStart;
        });
    }

    function conditionName(code) {
        const condition = conditions[code];
        return condition ? condition[0] : "";
    }

    function icon(code, day) {
        const condition = conditions[code];
        return condition ? condition[day ? 1 : 2] : "cloud";
    }

    // "7°", the unit left to the place you read it.
    function temperature(celsius) {
        return Math.round(fahrenheit ? celsius * 9 / 5 + 32 : celsius) + "°";
    }

    function wind(kilometers) {
        return miles ? Math.round(kilometers / 1.609) + " mph" : Math.round(kilometers) + " km/h";
    }

    function fetch() {
        fetcher.running = true;
    }

    FileView {
        id: cache

        path: Session.cacheDir + "/weather.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    Process {
        id: fetcher

        command: [Session.scripts + "/weatherctl.sh", "fetch"]
    }

    Timer {
        interval: 30 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: weather.fetch()
    }

    // Back online: a failed fetch would otherwise wait for the next half hour.
    Connections {
        function onLinkChanged() {
            if (NetworkStatus.link !== null)
                weather.fetch();

        }

        target: NetworkStatus
    }

}
