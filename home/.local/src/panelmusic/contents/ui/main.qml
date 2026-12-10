import QtQuick
import QtQuick.Window
import org.kde.plasma.extras as PlasmaExtras
import QtQuick.Layouts
import QtQml.Models
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris
import org.kde.plasma.plasma5support as P5Support
import org.kde.taskmanager as TaskManager

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.title: "Media"
    Plasmoid.status: root.shouldShow ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.HiddenStatus
    Plasmoid.onActivated: Plasmoid.configuration.hidden = !Plasmoid.configuration.hidden

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: Plasmoid.configuration.showViz ? "Hide visualizer" : "Show visualizer"
            icon.name: "view-media-visualization"
            onTriggered: Plasmoid.configuration.showViz = !Plasmoid.configuration.showViz
        },
        PlasmaCore.Action {
            text: "Hide media widget (Meta+Shift+M shows it again)"
            icon.name: "view-hidden"
            onTriggered: Plasmoid.configuration.hidden = true
        }
    ]

    readonly property real gu: Kirigami.Units.gridUnit
    readonly property real sp: Kirigami.Units.smallSpacing

    property var players: []
    readonly property var musicApps: ["spotify", "pear", "youtube music", "youtube-music", "soundcloud", "feishin", "supersonic", "sonixd",
        "sublime", "tauon", "strawberry", "elisa", "amberol", "rhythmbox", "cider", "nuclear", "finamp", "jellyfin", "navidrome",
        "plexamp", "tidal", "deezer"]
    readonly property var browserApps: ["brave", "firefox", "chrom", "librewolf", "waterfox", "vivaldi", "opera", "edge"]

    function kind(d) {
        var p = d.c
                var id = String(p.identity || "").toLowerCase() + " " + String(p.desktopEntry || "").toLowerCase()
        for (var i = 0; i < musicApps.length; i++) if (id.indexOf(musicApps[i]) >= 0) return musicApps[i] === "jellyfin" ? (d.musicLike ? 2 : 0) : 2
        if (Plasmoid.configuration.allowBrowsers)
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
    readonly property bool isTop: Plasmoid.location === PlasmaCore.Types.TopEdge
    readonly property bool shouldShow: player !== null && !Plasmoid.configuration.hidden && (isTop ? deskMode : !deskMode)
    readonly property bool playing: player ? player.playbackStatus === Mpris.PlaybackStatus.Playing : false


    property var levels: []
    property real lastFrame: 0

    Timer {
        interval: 50; repeat: true; running: root.playing && Plasmoid.configuration.showViz
        onTriggered: {
            var x = new XMLHttpRequest()
            x.onreadystatechange = function() {
                if (x.readyState === XMLHttpRequest.DONE && x.status === 200 && x.responseText) {
                    root.levels = x.responseText.split(";").map(Number)
                    root.lastFrame = Date.now()
                }
            }
            x.open("GET", "http://127.0.0.1:47823/")
            x.send()
        }
    }
    Timer {
        interval: 250; running: true; repeat: true
        onTriggered: if (Date.now() - root.lastFrame > 400 && root.levels.length) root.levels = []
    }

    component Viz: Item {
        id: vz
        property int count: 16
        Row {
            anchors.fill: parent
            spacing: Math.max(1, Math.round(vz.width / vz.count * 0.3))
            Repeater {
                model: vz.count
                Rectangle {
                    required property int index
                    readonly property real lv: root.levels.length ? (root.levels[Math.floor(index * root.levels.length / vz.count)] || 0) : 0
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
                    Component.onCompleted: if (c) root.players = root.players.concat([d])
            Component.onDestruction: if (c) root.players = root.players.filter(function(x) { return x !== d })
        }
    }

    toolTipMainText: player ? (player.track || "Nothing playing") : "Media"
    toolTipSubText: player ? (String(player.artist || "") + (player.identity ? "  ·  " + player.identity : "")) : ""

    Layout.minimumWidth: content.implicitWidth + sp * 4
    Layout.preferredWidth: Layout.minimumWidth
    Layout.maximumWidth: gu * 30
    Layout.fillHeight: true

    RowLayout {
        id: content
        anchors.left: parent.left
        anchors.leftMargin: root.sp * 2
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.sp * 2

        Image {
            source: root.player ? root.player.artUrl : ""
            visible: source != ""
            Layout.preferredWidth: root.height * 0.82
            Layout.preferredHeight: root.height * 0.82
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(128, 128)
            smooth: true
            asynchronous: true
        }

        ColumnLayout {
            spacing: 0
            Layout.preferredWidth: Math.min(Math.max(t1.implicitWidth, t2.implicitWidth), root.gu * 16)
            Text {
                id: t1
                Layout.fillWidth: true
                text: root.player ? (root.player.track || "Nothing playing") : ""
                color: "white"
                font.bold: true
                font.pixelSize: Math.max(9, Math.round(root.height * 0.27))
                elide: Text.ElideRight
            }
            Text {
                id: t2
                Layout.fillWidth: true
                text: root.player ? String(root.player.artist || "") : ""
                visible: text !== ""
                color: "white"
                opacity: 0.75
                font.pixelSize: Math.max(8, Math.round(root.height * 0.23))
                elide: Text.ElideRight
            }
        }

        Repeater {
            model: [["media-skip-backward", 0], [root.playing ? "media-playback-pause" : "media-playback-start", 1], ["media-skip-forward", 2]]
            Kirigami.Icon {
                required property var modelData
                source: modelData[0]
                isMask: true
                color: "white"
                Layout.preferredWidth: Math.round(root.height * 0.4)
                Layout.preferredHeight: Math.round(root.height * 0.4)
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        if (!root.player) return
                        if (parent.modelData[1] === 0) root.player.Previous()
                        else if (parent.modelData[1] === 1) root.player.PlayPause()
                        else root.player.Next()
                    }
                }
            }
        }
        Viz {
            visible: root.playing && Plasmoid.configuration.showViz
            count: 16
            Layout.preferredWidth: root.gu * 3.5
            Layout.preferredHeight: Math.round(root.height * 0.5)
        }
    }

    property var catchRects: []
    property Item catchLayer: Item {
        z: 9999
        Repeater {
            model: root.catchRects
            delegate: MouseArea {
                required property var modelData
                x: modelData.x
                y: modelData.y
                width: modelData.w
                height: modelData.h
                acceptedButtons: Qt.RightButton
                onPressed: mouse => root.openPanelMenu(this, mouse.x, mouse.y)
            }
        }
    }

    PlasmaExtras.Menu {
        id: panelMenu
        PlasmaExtras.MenuItem {
            id: miMusic
            icon: "media-playback-start"
            onClicked: Plasmoid.configuration.hidden = !Plasmoid.configuration.hidden
        }
        PlasmaExtras.MenuItem { id: miCpu; property var targets: []; onClicked: root.toggleTargets(targets) }
        PlasmaExtras.MenuItem { id: miRam; property var targets: []; onClicked: root.toggleTargets(targets) }
        PlasmaExtras.MenuItem { id: miGpu; property var targets: []; onClicked: root.toggleTargets(targets) }
        PlasmaExtras.MenuItem { id: miTemp; property var targets: []; onClicked: root.toggleTargets(targets) }
        PlasmaExtras.MenuItem { id: miDown; property var targets: []; onClicked: root.toggleTargets(targets) }
        PlasmaExtras.MenuItem { id: miUp; property var targets: []; onClicked: root.toggleTargets(targets) }
        PlasmaExtras.MenuItem { id: miLife; property var targets: []; onClicked: root.toggleTargets(targets) }
        PlasmaExtras.MenuItem { separator: true }
        PlasmaExtras.MenuItem { id: cmAdd }
        PlasmaExtras.MenuItem { id: cmColorizer }
        PlasmaExtras.MenuItem { id: cmPanel }
    }

    function toggleTargets(list) {
        if (!list || !list.length) return
        const v = !list[0].configuration.hidden
        for (let i = 0; i < list.length; i++) list[i].configuration.hidden = v
    }

    function openPanelMenu(item, x, y) {
        const c = Plasmoid.containment
        const groups = { "cpu": [], "ram": [], "gpu": [], "temp": [], "down": [], "up": [], "life": [] }
        if (c) {
            const list = c.applets
            for (let i = 0; i < list.length; i++) {
                const a = list[i]
                if (a.pluginName !== "io.github.smiiiles.sysmon") continue
                const k = String(a.configuration.sensor || "cpu")
                if (groups[k]) groups[k].push(a)
            }
        }
        miMusic.text = Plasmoid.configuration.hidden ? "Show media player" : "Hide media player"
        const names = { "cpu": "CPU", "ram": "RAM", "gpu": "GPU", "temp": "temperature", "down": "download", "up": "upload", "life": "system age" }
        const items = { "cpu": miCpu, "ram": miRam, "gpu": miGpu, "temp": miTemp, "down": miDown, "up": miUp, "life": miLife }
        for (const k in items) {
            const it = items[k]
            const t = groups[k]
            it.targets = t
            it.visible = t.length > 0
            if (t.length) it.text = (t[0].configuration.hidden ? "Show " : "Hide ") + names[k] + " widget"
        }
        cmAdd.action = c ? c.internalAction("add widgets") : null
        cmColorizer.action = root.colorizerAction()
        cmPanel.action = c ? c.internalAction("configure") : null
        panelMenu.visualParent = item
        panelMenu.open(x, y)
    }

    function colorizerAction() {
        const c = Plasmoid.containment
        if (!c) return null
        const list = c.applets
        for (let i = 0; i < list.length; i++) {
            if (list[i].pluginName === "luisbocanegra.panel.colorizer") return list[i].internalAction("configure")
        }
        return null
    }

    function centerSelf() {
        if (!root.isTop) return
        let cont = null
        for (let p = root.parent; p; p = p.parent) {
            if (p.applet && p.applet.plasmoid && p.applet.plasmoid.id === Plasmoid.id) { cont = p; break }
        }
        if (!cont || !cont.parent) return
        const kids = cont.parent.children
        let idx = -1
        for (let i = 0; i < kids.length; i++) if (kids[i] === cont) idx = i
        let l = idx - 1
        while (l >= 0 && !(kids[l].applet && kids[l].applet.plasmoid)) l--
        if (l < 0) return
        const sp = kids[l]
        if (sp.applet.plasmoid.pluginName !== "org.kde.plasma.panelspacer") return
        const cfg = sp.applet.plasmoid.configuration
        if (!cont.visible || cont.width <= 0) {
            if (cfg.expanding !== true) cfg.expanding = true
            return
        }
        const target = Math.max(0, Math.round(cont.parent.width / 2 - cont.width / 2 - sp.x))
        if (cfg.expanding !== false) cfg.expanding = false
        if (Math.abs(cfg.length - target) >= 1) cfg.length = target
    }

    function placeCatchers() {
        let cont = null
        for (let p = root.parent; p; p = p.parent) {
            if (p.applet && p.applet.plasmoid && p.applet.plasmoid.id === Plasmoid.id) { cont = p; break }
        }
        if (!cont || !cont.parent || !cont.parent.parent) return
        const lay = cont.parent
        const host = lay.parent
        if (catchLayer.parent !== host) catchLayer.parent = host
        catchLayer.x = 0
        catchLayer.y = 0
        catchLayer.width = host.width
        catchLayer.height = host.height
        const kids = lay.children
        const rects = []
        for (let i = 0; i < kids.length; i++) {
            const k = kids[i]
            if (!k.visible || k.width < 10) continue
            if (!(k.applet && k.applet.plasmoid && k.applet.plasmoid.pluginName === "org.kde.plasma.panelspacer")) continue
            const pt = k.mapToItem(host, 0, 0)
            rects.push({ "x": Math.round(pt.x), "y": Math.round(pt.y), "w": Math.round(k.width), "h": Math.round(k.height) })
        }
        if (JSON.stringify(rects) !== JSON.stringify(catchRects)) catchRects = rects
    }

    Timer {
        interval: 1000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: root.placeCatchers()
    }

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
    property bool swapArmed: false
    readonly property bool deskMode: (visibleWins.count === 0 && visibleWinsBottom.count === 0) || kwinShowingDesktop
    onDeskModeChanged: if (swapArmed) { applyPanelMode(); swapTimer.restart() }

    function findIcon(item) {
        if (!item) return null
        if (typeof item.isMask === "boolean" && item.visible && item.width > 4) return item
        const kids = item.children
        for (let i = 0; i < kids.length; i++) {
            const r = findIcon(kids[i])
            if (r) return r
        }
        return null
    }

    function publishLauncher() {
        if (root.isTop) return
        const w = root.Window.window
        let cont = null
        for (let p = root.parent; p; p = p.parent) {
            if (p.applet && p.applet.plasmoid && p.applet.plasmoid.id === Plasmoid.id) { cont = p; break }
        }
        if (!w || !cont || !cont.parent) return
        const kids = cont.parent.children
        for (let i = 0; i < kids.length; i++) {
            const k = kids[i]
            if (k.applet && k.applet.plasmoid && /kickoff|kicker|launcher/i.test(k.applet.plasmoid.pluginName)) {
                const ic = findIcon(k)
                if (!ic) return
                const pt = ic.mapToItem(null, 0, 0)
                const sy = Screen.height - w.height + pt.y
                swapRunner.connectSource("bash $HOME/.local/bin/ghost-set " + Math.round(pt.x) + " " + Math.round(sy) + " " + Math.round(ic.width) + " " + Math.round(ic.height) + " '" + String(ic.source).replace(/'/g, "") + "'")
                return
            }
        }
    }

    function applyPanelMode() {
        const w = root.Window.window
        if (!w) return
        const hide = root.isTop ? !root.deskMode : root.deskMode
        const mode = root.isTop ? 3 : 0
        if (w.visibilityMode !== undefined && w.visibilityMode !== mode) w.visibilityMode = mode
        if (!w.visible) w.visible = true
        if (w.contentItem) w.contentItem.opacity = hide ? 0 : 1
        w.flags = hide ? (w.flags | Qt.WindowTransparentForInput) : (w.flags & ~Qt.WindowTransparentForInput)
    }

    Timer {
        interval: 5000; running: true
        onTriggered: {
            root.swapArmed = true
            root.applyPanelMode()
            root.publishLauncher()
        }
    }

    Timer {
        interval: 250; repeat: true; running: true
        onTriggered: {
            var x = new XMLHttpRequest()
            x.onreadystatechange = function() {
                if (x.readyState === XMLHttpRequest.DONE && x.status === 200) root.kwinShowingDesktop = x.responseText.trim() === "1"
            }
            x.open("GET", "http://127.0.0.1:47823/desk")
            x.send()
        }
    }

    Timer {
        id: swapTimer
        interval: 150
        onTriggered: {
        }
    }

    P5Support.DataSource {
        id: swapRunner
        engine: "executable"
        onNewData: (source, data) => {
            if (String(data.stdout).indexOf("ok") >= 0) Plasmoid.configuration.hidden = source.indexOf("todesk") >= 0
            disconnectSource(source)
        }
    }
}
