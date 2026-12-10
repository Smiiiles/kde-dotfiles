import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support
import org.kde.ksysguard.sensors as Sensors
import org.kde.plasma.private.mpris as Mpris
import org.kde.taskmanager as TaskManager
import QtQml.Models

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property string part: Plasmoid.configuration.part
    readonly property string family: Plasmoid.configuration.fontFamily
    readonly property real gu: Kirigami.Units.gridUnit
    readonly property bool selfHidden: Plasmoid.configuration.selfHidden

    property Item owner: part === "stats" ? root : null
    readonly property bool hudHidden: owner ? owner.plasmoid.configuration.hudHidden : false
    readonly property bool shown: !hudHidden && !selfHidden && (part !== "music" || deskMode)

    TaskManager.VirtualDesktopInfo { id: vdInfo }
    TaskManager.ActivityInfo { id: actInfo }
    TaskManager.TasksModel {
        id: visibleWins
        filterByVirtualDesktop: true
        filterByActivity: true
        filterByScreen: false
        filterHidden: true
        filterMinimized: true
        filterByRegion: TaskManager.RegionFilterMode.Intersect
        screenGeometry: Qt.rect(0, 0, Screen.width, Screen.height)
        regionGeometry: Qt.rect(0, 0, Screen.width, 46)
        virtualDesktop: vdInfo.currentDesktop
        activity: actInfo.currentActivity
        groupMode: TaskManager.TasksModel.GroupDisabled
    }
    TaskManager.TasksModel {
        id: visibleWinsBottom
        filterByVirtualDesktop: true
        filterByActivity: true
        filterByScreen: false
        filterHidden: true
        filterMinimized: true
        filterByRegion: TaskManager.RegionFilterMode.Intersect
        screenGeometry: Qt.rect(0, 0, Screen.width, Screen.height)
        regionGeometry: Qt.rect(0, Screen.height - 76, Screen.width, 76)
        virtualDesktop: vdInfo.currentDesktop
        activity: actInfo.currentActivity
        groupMode: TaskManager.TasksModel.GroupDisabled
    }
    property bool kwinShowingDesktop: false
    readonly property bool deskMode: (visibleWins.count === 0 && visibleWinsBottom.count === 0) || kwinShowingDesktop
    Timer {
        interval: 250; repeat: true; running: root.part === "music"
        onTriggered: {
            var x = new XMLHttpRequest()
            x.onreadystatechange = function() {
                if (x.readyState === XMLHttpRequest.DONE && x.status === 200) root.kwinShowingDesktop = x.responseText.trim() === "1"
            }
            x.open("GET", "http://127.0.0.1:47823/desk")
            x.send()
        }
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: root.selfHidden ? "Show this widget" : "Hide this widget"
            icon.name: root.selfHidden ? "view-visible" : "view-hidden"
            onTriggered: Plasmoid.configuration.selfHidden = !Plasmoid.configuration.selfHidden
        },
        PlasmaCore.Action {
            visible: root.part === "music"
            text: Plasmoid.configuration.showViz ? "Hide visualizer" : "Show visualizer"
            icon.name: "view-media-visualization"
            onTriggered: Plasmoid.configuration.showViz = !Plasmoid.configuration.showViz
        }
    ]

    function topItem() {
        var top = root
        while (top.parent) top = top.parent
        return top
    }

    function findHuds(item, out) {
        if (!item) return out
        if (item.plasmoid && item.plasmoid.pluginName === "io.github.smiiiles.deskhud" && item.plasmoid.configuration) out.push(item)
        var kids = item.children
        for (var i = 0; i < kids.length; i++) findHuds(kids[i], out)
        return out
    }

    Plasmoid.onActivated: {
        if (part !== "stats") return
        if (Plasmoid.configuration.hudHidden) {
            Plasmoid.configuration.hudHidden = false
            var all = findHuds(topItem(), [])
            for (var i = 0; i < all.length; i++) all[i].plasmoid.configuration.selfHidden = false
        } else {
            Plasmoid.configuration.hudHidden = true
        }
    }

    Timer {
        interval: 1000; running: root.part !== "stats" && !root.owner; repeat: true; triggeredOnStart: true
        onTriggered: {
            var all = root.findHuds(root.topItem(), [])
            for (var i = 0; i < all.length; i++) {
                if (all[i].plasmoid.configuration.part === "stats") { root.owner = all[i]; return }
            }
        }
    }

    P5Support.DataSource {
        id: launcher
        engine: "executable"
        onNewData: (source, data) => disconnectSource(source)
    }

    component Label: Text {
        color: "white"
        font.family: root.family
        font.pixelSize: root.gu * 0.8
        renderType: Text.CurveRendering
    }

    component Bar: Item {
        property real frac: 0
        Layout.fillWidth: true
        implicitHeight: Math.max(2, root.gu * 0.18)
        Rectangle { anchors.fill: parent; radius: height / 2; color: "#40ffffff" }
        Rectangle { width: parent.width * Math.max(0, Math.min(1, parent.frac)); height: parent.height; radius: height / 2; color: "white" }
    }

    component StatRow: ColumnLayout {
        property string label
        property string value
        property real frac: -1
        Layout.fillWidth: true
        spacing: root.gu * 0.15
        RowLayout {
            Layout.fillWidth: true
            Label { text: parent.parent.label; opacity: 0.7; font.weight: Font.Medium }
            Item { Layout.fillWidth: true }
            Label { text: parent.parent.value; font.weight: Font.Medium }
        }
        Bar { visible: parent.frac >= 0; frac: parent.frac }
    }

    Item {
        anchors.fill: parent
        visible: root.shown
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#aa000000"
            shadowBlur: 0.7
            shadowVerticalOffset: 2
            autoPaddingEnabled: true
        }

        Loader {
            anchors.fill: parent
            anchors.topMargin: root.part === "music" ? 0 : Plasmoid.configuration.topInset
            sourceComponent: root.part === "music" ? musicComp : root.part === "weather" ? weatherComp : statsComp
        }
    }

    Component {
        id: statsComp
        Item {
            Sensors.Sensor { id: cpu; sensorId: "cpu/all/usage"; updateRateLimit: 1000 }
            Sensors.Sensor { id: ramUsed; sensorId: "memory/physical/used"; updateRateLimit: 1000 }
            Sensors.Sensor { id: ramTotal; sensorId: "memory/physical/total"; updateRateLimit: 5000 }
            Sensors.Sensor { id: ramPct; sensorId: "memory/physical/usedPercent"; updateRateLimit: 1000 }
            Sensors.Sensor { id: gpu; sensorId: "gpu/all/usage"; updateRateLimit: 1000 }
            Sensors.Sensor { id: temp; sensorId: "cpu/all/averageTemperature"; updateRateLimit: 2000 }
            Sensors.Sensor { id: down; sensorId: "network/all/download"; updateRateLimit: 1000 }
            Sensors.Sensor { id: up; sensorId: "network/all/upload"; updateRateLimit: 1000 }

            ColumnLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                spacing: root.gu * 0.5

                StatRow { label: "CPU"; value: Math.round(cpu.value || 0) + "%"; frac: (cpu.value || 0) / 100 }
                StatRow { label: "RAM"; value: ramUsed.formattedValue + " / " + ramTotal.formattedValue; frac: (ramPct.value || 0) / 100 }
                StatRow { visible: typeof gpu.value === "number"; label: "GPU"; value: Math.round(gpu.value || 0) + "%"; frac: (gpu.value || 0) / 100 }
                StatRow { visible: typeof temp.value === "number" && temp.value > 0; label: "TEMP"; value: Math.round(temp.value || 0) + " °C" }
                StatRow { label: "NET"; value: "↓ " + down.formattedValue + "   ↑ " + up.formattedValue }
            }
        }
    }

    Component {
        id: musicComp
        Item {
            id: music
            property var players: []
            readonly property var musicApps: ["spotify", "pear", "youtube music", "youtube-music", "soundcloud", "feishin", "supersonic", "sonixd",
                "sublime", "tauon", "strawberry", "elisa", "amberol", "rhythmbox", "cider", "nuclear", "finamp", "jellyfin", "navidrome",
                "plexamp", "tidal", "deezer"]
            readonly property var browserApps: ["brave", "firefox", "chrom", "librewolf", "waterfox", "vivaldi", "opera", "edge"]
            function kind(d) {
                var p = d.c
                var id = String(p.identity || "").toLowerCase() + " " + String(p.desktopEntry || "").toLowerCase()
                for (var i = 0; i < musicApps.length; i++) if (id.indexOf(musicApps[i]) >= 0) return musicApps[i] === "jellyfin" ? (d.musicLike ? 2 : 0) : 2
                for (var j = 0; j < browserApps.length; j++) if (id.indexOf(browserApps[j]) >= 0) return d.musicLike ? 1 : 0
                return 0
            }
            function pick() {
                var best = null, bs = 0
                for (var i = 0; i < players.length; i++) {
                    var d = players[i]
                    if (!d || !d.c) continue
                    var p = d.c
                    if (String(p.track || "") === "") continue
                    var k = kind(d)
                    if (k === 0) continue
                    var playing = p.playbackStatus === Mpris.PlaybackStatus.Playing
                    var sc = playing ? (k === 2 ? 4 : 3) : (k === 2 ? 2 : 1)
                    if (sc > bs) { bs = sc; best = p }
                }
                return best
            }
            readonly property var player: pick()
            readonly property bool running: player !== null
            readonly property bool playing: player ? player.playbackStatus === Mpris.PlaybackStatus.Playing : false
            readonly property string title: player ? player.track : ""
            readonly property bool hasTrack: running && title !== ""


            property var levels: []
            property real lastFrame: 0

            Timer {
                interval: 50; repeat: true; running: music.playing && Plasmoid.configuration.showViz
                onTriggered: {
                    var x = new XMLHttpRequest()
                    x.onreadystatechange = function() {
                        if (x.readyState === XMLHttpRequest.DONE && x.status === 200 && x.responseText) {
                            music.levels = x.responseText.split(";").map(Number)
                            music.lastFrame = Date.now()
                        }
                    }
                    x.open("GET", "http://127.0.0.1:47823/")
                    x.send()
                }
            }
            Timer {
                interval: 250; running: true; repeat: true
                onTriggered: if (Date.now() - music.lastFrame > 400 && music.levels.length) music.levels = []
            }

            Mpris.Mpris2Model { id: mpris }

            Instantiator {
                model: mpris
                delegate: QtObject {
                    id: d
                    required property var model
                    property var c: model.isMultiplexer === true ? null : model.container
                    property Image probe: Image { source: d.c ? d.c.artUrl : ""; asynchronous: true }
                    readonly property bool realMusicArt: probe.status === Image.Ready && probe.implicitWidth >= 150 && probe.implicitHeight > 0 && Math.abs(probe.implicitWidth / probe.implicitHeight - 1) < 0.1
                    readonly property bool musicLike: d.c ? (realMusicArt && String(d.c.artist || "") !== "" && !/^[^\s]+\.[a-z]{2,}$/i.test(String(d.c.artist || "")) && !/lillewatch|jellyfin/i.test(String(d.c.track || "") + " " + String(d.c.artist || "") + " " + String(d.c.album || "")) && !(d.c.length > 1200000000)) : false
                    Component.onCompleted: if (c) music.players = music.players.concat([d])
                    Component.onDestruction: if (c) music.players = music.players.filter(function(x) { return x !== d })
                }
            }

            Timer {
                interval: 500; repeat: true; running: music.playing
                onTriggered: if (music.player) music.player.updatePosition()
            }

            RowLayout {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                visible: music.running && !music.hasTrack
                spacing: root.gu * 0.6
                Kirigami.Icon {
                    source: music.player && music.player.iconName ? music.player.iconName : "media-playback-start"
                    Layout.preferredWidth: root.gu * 1.6
                    Layout.preferredHeight: root.gu * 1.6
                }
                Label { text: "Nothing playing"; opacity: 0.7 }
            }

            RowLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                visible: music.hasTrack
                spacing: root.gu * 0.8

                Image {
                    source: music.player ? music.player.artUrl : ""
                    Layout.preferredWidth: root.gu * 4.5
                    Layout.preferredHeight: root.gu * 4.5
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(256, 256)
                    smooth: true
                    asynchronous: true
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: root.gu * 0.2

                    Label { Layout.fillWidth: true; text: music.title; font.weight: Font.Bold; font.pixelSize: root.gu * 0.95; elide: Text.ElideRight }
                    Label { Layout.fillWidth: true; text: music.player ? music.player.artist : ""; opacity: 0.75; elide: Text.ElideRight }
                    Bar { frac: music.player && music.player.length > 0 ? music.player.position / music.player.length : 0 }

                    RowLayout {
                        spacing: root.gu * 0.6
                        Repeater {
                            model: [["media-skip-backward", 0], [music.playing ? "media-playback-pause" : "media-playback-start", 1], ["media-skip-forward", 2]]
                            Kirigami.Icon {
                                required property var modelData
                                source: modelData[0]
                                isMask: true
                                color: "white"
                                Layout.preferredWidth: root.gu * 1.3
                                Layout.preferredHeight: root.gu * 1.3
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        if (!music.player) return
                                        if (parent.modelData[1] === 0) music.player.Previous()
                                        else if (parent.modelData[1] === 1) music.player.PlayPause()
                                        else music.player.Next()
                                    }
                                }
                            }
                        }

                        Item {
                            id: vz
                            visible: music.playing && Plasmoid.configuration.showViz
                            Layout.fillWidth: true
                            Layout.preferredHeight: root.gu * 1.3
                            Layout.leftMargin: root.gu * 0.6
                            readonly property int count: 24
                            Row {
                                anchors.fill: parent
                                spacing: Math.max(1, Math.round(vz.width / vz.count * 0.3))
                                Repeater {
                                    model: vz.count
                                    Rectangle {
                                        required property int index
                                        readonly property real lv: music.levels.length ? (music.levels[Math.floor(index * music.levels.length / vz.count)] || 0) : 0
                                        width: (vz.width - (vz.count - 1) * parent.spacing) / vz.count
                                        height: Math.max(2, vz.height * Math.min(1, lv / 100))
                                        anchors.bottom: parent.bottom
                                        radius: width / 2
                                        color: "white"
                                        opacity: 0.85
                                        Behavior on height { NumberAnimation { duration: 60 } }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: weatherComp
        Item {
            id: wx
            readonly property real sz: 0.8
            readonly property real pt: 1.333
            readonly property string wfont: "ITC Avant Garde Gothic Pro"
            property real temp: NaN
            property int code: -1
            property bool isDay: true
            property string next6: ""
            property string sunrise: ""
            property string sunset: ""
            property string aqi: ""
            property string uv: ""
            property string today: ""

            function cond(c) {
                if (c === 0) return "Clear"
                if (c === 1) return "Mostly Clear"
                if (c === 2) return "Partly Cloudy"
                if (c === 3) return "Cloudy"
                if (c === 45 || c === 48) return "Fog"
                if (c >= 51 && c <= 55) return "Drizzle"
                if (c === 56 || c === 57) return "Freezing Drizzle"
                if (c === 61) return "Light Rain"
                if (c === 63) return "Rain"
                if (c === 65) return "Heavy Rain"
                if (c === 66 || c === 67) return "Freezing Rain"
                if (c === 71) return "Light Snow"
                if (c === 73) return "Snow"
                if (c === 75) return "Heavy Snow"
                if (c === 77) return "Snow Grains"
                if (c >= 80 && c <= 82) return "Rain Showers"
                if (c === 85 || c === 86) return "Snow Showers"
                if (c >= 95) return "Thunderstorms"
                return ""
            }
            function icon(c, d) {
                if (c === 0) return d ? "32" : "31"
                if (c === 1) return d ? "34" : "33"
                if (c === 2) return d ? "30" : "29"
                if (c === 3) return "26"
                if (c === 45 || c === 48) return "20"
                if (c >= 51 && c <= 55) return "9"
                if (c === 56 || c === 57) return "8"
                if (c === 61) return "11"
                if (c === 63 || c === 65 || c === 82) return "12"
                if (c === 66 || c === 67) return "10"
                if (c === 71) return "14"
                if (c === 73 || c === 75) return "16"
                if (c === 77) return "13"
                if (c === 80 || c === 81) return d ? "39" : "45"
                if (c === 85 || c === 86) return d ? "41" : "46"
                if (c === 95) return "4"
                if (c >= 96) return "3"
                return "na"
            }
            function aqiCat(v) {
                if (v < 20) return "Good"
                if (v < 40) return "Fair"
                if (v < 60) return "Moderate"
                if (v < 80) return "Poor"
                if (v < 100) return "Very Poor"
                return "Extremely Poor"
            }
            function uvCat(v) {
                if (v < 3) return "Low"
                if (v < 6) return "Moderate"
                if (v < 8) return "High"
                if (v < 11) return "Very High"
                return "Extreme"
            }
            function hhmm(iso) { return iso ? iso.slice(11, 16) : "" }

            function fetch() {
                var lat = Plasmoid.configuration.latitude
                var lon = Plasmoid.configuration.longitude
                var x = new XMLHttpRequest()
                x.onreadystatechange = function() {
                    if (x.readyState !== XMLHttpRequest.DONE) return
                    if (x.status !== 200) { wxRetry.restart(); return }
                    try {
                        var j = JSON.parse(x.responseText)
                        var c = j.current
                        wx.temp = c.temperature_2m
                        wx.code = c.weather_code
                        wx.isDay = c.is_day === 1
                        wx.uv = wx.uvCat(c.uv_index || 0)
                        var hour = c.time.slice(0, 13)
                        var idx = -1
                        for (var i = 0; i < j.hourly.time.length; i++) if (j.hourly.time[i].slice(0, 13) === hour) { idx = i; break }
                        var msg = "No precipitation expected in the next 6 hours"
                        if (idx >= 0) {
                            for (var k = idx + 1; k <= idx + 6 && k < j.hourly.time.length; k++) {
                                if ((j.hourly.precipitation_probability[k] || 0) >= 50) {
                                    var hc = j.hourly.weather_code[k]
                                    var kind = (hc >= 71 && hc <= 77) || hc === 85 || hc === 86 ? "Snow" : hc >= 95 ? "Thunderstorms" : "Rain"
                                    msg = kind + " likely around " + wx.hhmm(j.hourly.time[k])
                                    break
                                }
                            }
                        }
                        wx.next6 = msg
                        wx.sunrise = wx.hhmm(j.daily.sunrise[0])
                        wx.sunset = wx.hhmm(j.daily.sunset[0])
                        wx.today = wx.cond(j.daily.weather_code[0]) + ", high " + Math.round(j.daily.temperature_2m_max[0]) + "°, low " + Math.round(j.daily.temperature_2m_min[0]) + "°"
                    } catch (e) { wxRetry.restart() }
                }
                x.open("GET", "https://api.open-meteo.com/v1/forecast?latitude=" + lat + "&longitude=" + lon
                       + "&current=temperature_2m,weather_code,is_day,uv_index&hourly=precipitation_probability,weather_code"
                       + "&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset&forecast_days=2&timezone=auto")
                x.send()

                var a = new XMLHttpRequest()
                a.onreadystatechange = function() {
                    if (a.readyState !== XMLHttpRequest.DONE || a.status !== 200) return
                    try { wx.aqi = wx.aqiCat(JSON.parse(a.responseText).current.european_aqi || 0) } catch (e) {}
                }
                a.open("GET", "https://air-quality-api.open-meteo.com/v1/air-quality?latitude=" + lat + "&longitude=" + lon + "&current=european_aqi")
                a.send()
            }

            Timer { interval: 900000; running: true; repeat: true; triggeredOnStart: true; onTriggered: wx.fetch() }
            Timer { id: wxRetry; interval: 60000; onTriggered: wx.fetch() }

            component WText: Text {
                color: "white"
                font.family: wx.wfont
                renderType: Text.CurveRendering
                textFormat: Text.StyledText
            }

            Column {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.topMargin: -Math.round(20 * wx.sz)
                visible: !isNaN(wx.temp)
                spacing: 4 * wx.sz

                Row {
                    spacing: 10 * wx.sz
                    Image {
                        source: wx.code >= 0 ? Qt.resolvedUrl("../images/rw/" + wx.icon(wx.code, wx.isDay) + ".png") : ""
                        width: 80 * wx.sz
                        height: width
                        sourceSize: Qt.size(256, 256)
                        smooth: true
                        mipmap: true
                    }
                    WText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Math.round(wx.temp) + "°"
                        font.pixelSize: 40 * wx.sz * wx.pt
                    }
                }
                WText { text: wx.cond(wx.code); font.pixelSize: 22 * wx.sz * wx.pt }
                WText { text: wx.next6; font.pixelSize: 14 * wx.sz * wx.pt; opacity: 0.9 }
                WText { text: "☀↑ " + wx.sunrise + "    ☀↓ " + wx.sunset; font.pixelSize: 16 * wx.sz * wx.pt }
                WText {
                    text: (wx.aqi ? "<u>Air Quality</u>: " + wx.aqi + "<br>" : "") + "<u>UV Index</u>: " + wx.uv + "<br><u>Today</u>: " + wx.today
                    font.pixelSize: 16 * wx.sz * wx.pt
                    lineHeight: 1.1
                }
            }
        }
    }
}
