import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    readonly property int padWidth: 5
    Layout.minimumWidth: padWidth
    Layout.preferredWidth: padWidth
    Layout.maximumWidth: padWidth
    Layout.fillHeight: true

    property Item container: null
    property Item clockC: null
    property Item kickoff: null

    P5Support.DataSource {
        id: launcher
        engine: "executable"
        onNewData: (source, data) => disconnectSource(source)
    }

    PlasmaCore.Action {
        id: sysmonAction
        text: "System Monitor"
        icon.name: "/home/USER/.local/share/icons/rice/system-monitor-white.svg"
        onTriggered: launcher.connectSource("setsid -f plasma-systemmonitor")
    }

    function findPlugin(item, name) {
        if (!item) return null
        if (item !== root && item.plasmoid && item.plasmoid.pluginName === name) return item
        var kids = item.children
        for (var i = 0; i < kids.length; i++) {
            var r = findPlugin(kids[i], name)
            if (r) return r
        }
        return null
    }

    function locate() {
        let it = root
        container = null
        while (it.parent) {
            it = it.parent
            if (it.isAppletContainer) { container = it; break }
        }
        if (!container || !container.parent) return
        let kids = container.parent.children
        for (let i = 0; i < kids.length; i++) {
            let a = kids[i].applet
            if (a && a.plasmoid && a.plasmoid.pluginName === "io.github.smiiiles.trayclock") { clockC = kids[i]; return }
        }
    }

    function ensureSysmon() {
        if (!kickoff) {
            var top = root
            while (top.parent) top = top.parent
            kickoff = findPlugin(top, "org.kde.plasma.kickoff")
        }
        if (!kickoff) return
        var acts = kickoff.plasmoid.contextualActions
        for (var i = 0; i < acts.length; i++) {
            if (acts[i] === sysmonAction) return
        }
        kickoff.plasmoid.contextualActions.push(sysmonAction)
    }

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: if (!root.clockC || !root.container) root.locate()
    }

    Timer {
        interval: 3000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: root.ensureSysmon()
    }

    property real bgY: 0
    property real bgH: root.height
    property real bgR: 10
    property color bgC: Qt.rgba(44 / 255, 44 / 255, 44 / 255, 0.75)

    function findBg(item, depth) {
        if (!item || depth > 4) return null
        if (item.bgColorCfg !== undefined && item.target !== undefined && item.color !== undefined && item.color.a > 0 && item.height > 0) return item
        const kids = item.children
        for (let i = 0; i < kids.length; i++) {
            const r = findBg(kids[i], depth + 1)
            if (r) return r
        }
        return null
    }

    function sampleBg() {
        if (!root.container || !root.container.parent) return
        const kids = root.container.parent.children
        for (let i = 0; i < kids.length; i++) {
            const k = kids[i]
            if (k === root.container || !k.visible || !(k.applet && k.applet.plasmoid)) continue
            const bg = findBg(k, 0)
            if (!bg) continue
            const p = bg.mapToItem(root, 0, 0)
            root.bgY = p.y
            root.bgH = bg.height
            if (bg.topLeftRadius !== undefined && bg.topLeftRadius > 0) root.bgR = bg.topLeftRadius
            root.bgC = bg.color
            return
        }
    }

    Timer {
        interval: 2000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: root.sampleBg()
    }

    Rectangle {
        x: 0
        y: root.bgY
        width: (root.clockC && root.container) ? (root.clockC.x + root.clockC.width - root.container.x) : root.width
        height: root.bgH
        radius: root.bgR
        antialiasing: true
        color: root.bgC
    }
}
