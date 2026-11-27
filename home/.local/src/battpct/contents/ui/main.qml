import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    Plasmoid.title: "Power & Battery"
    Plasmoid.icon: iconName()
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.status: root.full ? PlasmaCore.Types.HiddenStatus : PlasmaCore.Types.ActiveStatus

    P5Support.DataSource {
        id: pm
        engine: "powermanagement"
        connectedSources: ["Battery", "AC Adapter", "Power Profiles"]
        interval: 0
    }

    readonly property string profileCmd: "gdbus call --system --dest net.hadess.PowerProfiles --object-path /net/hadess/PowerProfiles --method org.freedesktop.DBus.Properties.Get net.hadess.PowerProfiles ActiveProfile"
    property string polledProfile: ""
    readonly property string engineProfile: (pm.data["Power Profiles"] || {})["Current Profile"] || ""
    readonly property string profile: engineProfile || polledProfile
    readonly property string profileName: profile === "power-saver" ? "Power saving mode"
                                        : profile === "balanced" ? "Balanced mode"
                                        : profile === "performance" ? "Performance mode" : ""

    P5Support.DataSource {
        id: profileSrc
        engine: "executable"
        connectedSources: [root.profileCmd]
        interval: 15000
        onNewData: (source, data) => {
            var m = /'([a-z-]+)'/.exec(data["stdout"] || "")
            if (m) root.polledProfile = m[1]
        }
    }

    readonly property var bat: pm.data["Battery"] || {}
    readonly property int percent: bat["Percent"] !== undefined ? bat["Percent"] : -1
    readonly property string state: bat["State"] || ""
    readonly property bool plugged: (pm.data["AC Adapter"] || {})["Plugged in"] === true
    readonly property bool fullNow: plugged && percent >= 100
    property bool full: false
    onFullNowChanged: { if (fullNow) fullTimer.restart(); else { fullTimer.stop(); full = false } }
    Timer { id: fullTimer; interval: 3000; onTriggered: root.full = root.fullNow }
    readonly property string plugText: plugged ? (full ? "Fully charged" : "Plugged in") : "On battery"

    function refreshProfile() {
        profileSrc.disconnectSource(root.profileCmd)
        profileSrc.connectSource(root.profileCmd)
    }

    function iconName() {
        if (percent < 0) return "battery-missing"
        var p = percent
        var n = p >= 95 ? "100" : p >= 85 ? "090" : p >= 75 ? "080" : p >= 65 ? "070" : p >= 55 ? "060"
              : p >= 45 ? "050" : p >= 35 ? "040" : p >= 25 ? "030" : p >= 15 ? "020" : p > 5 ? "010" : "000"
        return "battery-" + n + (plugged ? "-charging" : "")
    }

    toolTipMainText: percent >= 0 ? "Battery: " + percent + "%" : "Battery"
    toolTipSubText: profileName ? profileName + "\n" + plugText : plugText

    property Item stock: null
    property Item stockFull: null

    function findStock(item) {
        if (!item) return null
        if (item !== root && item.plasmoid && item.plasmoid.pluginName === "org.kde.plasma.battery" && item.fullRepresentationItem !== undefined) return item
        var kids = item.children
        for (var i = 0; i < kids.length; i++) {
            var r = findStock(kids[i])
            if (r) return r
        }
        return null
    }

    function hideStock() {
        if (stock && stock.plasmoid.status !== PlasmaCore.Types.HiddenStatus)
            stock.plasmoid.status = PlasmaCore.Types.HiddenStatus
    }

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            if (!root.stock) {
                var top = root
                while (top.parent) top = top.parent
                root.stock = root.findStock(top)
            }
            if (root.stock && !root.stockFull) {
                root.stockFull = root.stock.fullRepresentationItem
            }
            if (root.stock && root.stockFull) {
                root.hideStock()
                running = false
            }
        }
    }

    Connections {
        target: root.stock ? root.stock.plasmoid : null
        function onStatusChanged() { root.hideStock() }
    }

    compactRepresentation: Item {
        id: comp
        implicitWidth: Kirigami.Units.iconSizes.smallMedium
        implicitHeight: Kirigami.Units.iconSizes.smallMedium

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: root.refreshProfile()
            onClicked: root.expanded = !root.expanded
        }

        Kirigami.Icon {
            anchors.fill: parent
            source: root.iconName()
        }

        Item {
            id: label
            anchors.fill: parent
            visible: root.percent >= 0 && !root.full
            readonly property real px: Math.max(7, Math.round(Math.min(comp.width, comp.height) * 0.42))
            readonly property real o: Math.max(1.5, px * 0.16)

            Repeater {
                model: [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]]
                Text {
                    required property var modelData
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: modelData[0] * label.o
                    anchors.verticalCenterOffset: modelData[1] * label.o
                    text: root.percent + "%"
                    color: "black"
                    font.bold: true
                    font.pixelSize: label.px
                }
            }

            Text {
                anchors.centerIn: parent
                text: root.percent + "%"
                color: "white"
                font.bold: true
                font.pixelSize: label.px
            }
        }
    }

    fullRepresentation: Item {
        id: host
        Layout.preferredWidth: Math.max(Kirigami.Units.gridUnit * 22, root.stockFull ? root.stockFull.implicitWidth : 0)
        Layout.preferredHeight: Math.max(Kirigami.Units.gridUnit * 18, root.stockFull ? root.stockFull.implicitHeight : 0)
        Layout.minimumWidth: Kirigami.Units.gridUnit * 18
        Layout.minimumHeight: Kirigami.Units.gridUnit * 14

        function adopt() {
            if (root.stockFull && root.stockFull.parent !== host) {
                root.stockFull.parent = host
                root.stockFull.anchors.fill = host
                root.stockFull.visible = true
            }
        }
        Component.onCompleted: adopt()
        onVisibleChanged: if (visible) adopt()
        Connections {
            target: root
            function onStockFullChanged() { host.adopt() }
        }
    }
}
