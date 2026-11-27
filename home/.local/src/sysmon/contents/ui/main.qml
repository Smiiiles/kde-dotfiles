import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.ksysguard.sensors as Sensors
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    readonly property var table: ({
        "cpu": { "sid": "cpu/all/usage", "icon": "sysmon-cpu", "suffix": "%", "name": "CPU usage" },
        "ram": { "sid": "memory/physical/usedPercent", "icon": "ram", "suffix": "%", "name": "RAM usage" },
        "gpu": { "sid": "gpu/all/usage", "icon": "gpu", "suffix": "%", "name": "GPU usage" },
        "temp": { "sid": "cpu/all/averageTemperature", "icon": "temp", "suffix": "°", "name": "CPU temperature" },
        "down": { "sid": "network/all/download", "icon": "down", "suffix": "", "name": "Download speed" },
        "up": { "sid": "network/all/upload", "icon": "up", "suffix": "", "name": "Upload speed" },
        "life": { "sid": "", "icon": "heart", "suffix": " days", "name": "System age" }
    })
    readonly property var info: table[Plasmoid.configuration.sensor] || table["cpu"]

    Sensors.Sensor {
        id: sensor
        sensorId: root.info.sid
        updateRateLimit: 1500
    }

    readonly property bool isLife: Plasmoid.configuration.sensor === "life"
    readonly property bool isNet: Plasmoid.configuration.sensor === "down" || Plasmoid.configuration.sensor === "up"
    property real lifeDays: -1
    readonly property real val: isLife ? lifeDays : (typeof sensor.value === "number" ? sensor.value : NaN)
    readonly property bool ok: !isNaN(val) && val >= 0
    property bool grace: true
    Timer { interval: 8000; running: true; onTriggered: root.grace = false }

    Plasmoid.status: (!Plasmoid.configuration.hidden && (ok || grace)) ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.HiddenStatus
    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: "Hide this widget"
            icon.name: "view-hidden"
            onTriggered: Plasmoid.configuration.hidden = true
        }
    ]
    Plasmoid.title: info.name
    Component.onCompleted: Plasmoid.removeInternalAction("configure")
    toolTipMainText: info.name
    toolTipSubText: ok ? root.fmt(root.val) : ""

    Layout.minimumWidth: row.implicitWidth + Kirigami.Units.smallSpacing * 4
    Layout.preferredWidth: Layout.minimumWidth
    Layout.maximumWidth: Layout.minimumWidth
    Layout.fillHeight: true

    P5Support.DataSource {
        id: runner
        engine: "executable"
        onNewData: (source, data) => disconnectSource(source)
    }

    P5Support.DataSource {
        id: lifeSrc
        engine: "executable"
        interval: 3600000
        connectedSources: root.isLife ? ["bash $HOME/.local/bin/install-date"] : []
        onNewData: (source, data) => {
            const t = parseInt(String(data.stdout).trim())
            if (t > 0) root.lifeDays = Math.floor((Date.now() / 1000 - t) / 86400)
        }
    }

    function fmt(v) {
        if (!root.isNet) return Math.round(v) + root.info.suffix
        if (v >= 1048576) return (v / 1048576).toFixed(v >= 10485760 ? 0 : 1) + "M"
        if (v >= 1024) return Math.round(v / 1024) + "K"
        return Math.round(v) + "B"
    }

    function syncGap() {
        let cont = null
        for (let p = root.parent; p; p = p.parent) {
            if (p.applet && p.applet.plasmoid && p.applet.plasmoid.id === Plasmoid.id) { cont = p; break }
        }
        if (!cont || !cont.parent) return
        const kids = cont.parent.children
        let idx = -1
        for (let i = 0; i < kids.length; i++) if (kids[i] === cont) idx = i
        let r = idx + 1
        while (r < kids.length && !(kids[r].applet && kids[r].applet.plasmoid)) r++
        if (r >= kids.length) return
        const pl = kids[r].applet.plasmoid
        if (pl.pluginName !== "org.kde.plasma.panelspacer") return
        const cfg = pl.configuration
        if (cfg.expanding) return
        const shown = Plasmoid.status !== PlasmaCore.Types.HiddenStatus
        if (Plasmoid.configuration.gap < 0 && cfg.length > 0) Plasmoid.configuration.gap = cfg.length
        const g = Plasmoid.configuration.gap >= 0 ? Plasmoid.configuration.gap : 8
        if (shown) {
            if (pl.status === PlasmaCore.Types.HiddenStatus) pl.status = PlasmaCore.Types.PassiveStatus
            if (cfg.length !== g) cfg.length = g
        } else if (pl.status !== PlasmaCore.Types.HiddenStatus) {
            pl.status = PlasmaCore.Types.HiddenStatus
        }
    }

    Timer { interval: 200; repeat: true; running: true; triggeredOnStart: true; onTriggered: root.syncGap() }

    Connections {
        target: Plasmoid
        function onStatusChanged() { root.syncGap() }
    }

    TextMetrics {
        id: tm
        font: valueText.font
        text: root.isLife ? "9999 days" : (root.isNet ? "99.9M" : (root.info.suffix === "%" ? "100%" : "100°"))
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Kirigami.Units.smallSpacing * 1.5

        Kirigami.Icon {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.round(root.height * 0.42)
            height: width
            source: Qt.resolvedUrl("../images/" + root.info.icon + ".svg")
            isMask: true
            color: Kirigami.Theme.textColor
        }

        Text {
            id: valueText
            anchors.verticalCenter: parent.verticalCenter
            width: Math.ceil(tm.width)
            horizontalAlignment: Text.AlignHCenter
            text: root.ok ? root.fmt(root.val) : "–"
            color: Kirigami.Theme.textColor
            font.pixelSize: Math.max(9, Math.round(root.height * 0.3))
            font.weight: Font.Medium
            font.features: { "tnum": 1 }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: if (!root.isLife) runner.connectSource("setsid plasma-systemmonitor > /dev/null 2>&1 &")
    }
}
