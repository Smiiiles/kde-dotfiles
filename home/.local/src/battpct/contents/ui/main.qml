import QtQuick
import QtQuick.Layouts
import org.kde.kitemmodels as KItemModels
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
    preferredRepresentation: compactRepresentation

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

    property Item tray: null
    property Item stock: null

    function findTray() {
        var p = root.parent
        while (p) {
            if (p.systemTrayState !== undefined && p.hiddenModel !== undefined) {
                root.tray = p
                return p
            }
            p = p.parent
        }
        return null
    }

    function patchPopup() {
        var dlg = root.stock ? root.stock.fullRepresentationItem : null
        if (!dlg || !dlg.model || dlg.model === filteredBatteries) return
        filteredBatteries.sourceModel = dlg.model
        dlg.model = filteredBatteries
    }

    function togglePopup() {
        if (!root.tray) root.findTray()
        if (!root.tray || !root.stock) return
        if (root.tray.systemTrayState.expanded && root.tray.systemTrayState.activeApplet === root.stock) {
            root.tray.systemTrayState.expanded = false
        } else {
            root.tray.systemTrayState.setActiveApplet(root.stock)
            root.patchPopup()
        }
    }

    KItemModels.KSortFilterProxyModel {
        id: filteredBatteries
        filterRoleName: "PrettyName"
        filterRowCallback: (sourceRow, sourceParent) => {
            var idx = sourceModel.index(sourceRow, 0, sourceParent)
            var name = String(sourceModel.data(idx, filterRole) || "")
            return name.indexOf("ELAN2514") === -1
        }
    }

    Component.onCompleted: findTray()
    onParentChanged: findTray()
    onStockChanged: patchPopup()
    Timer { interval: 500; running: root.tray === null; repeat: true; onTriggered: root.findTray() }

    Connections {
        target: root.stock
        function onFullRepresentationItemChanged() { root.patchPopup() }
    }

    Connections {
        target: Plasmoid
        function onActivated() { root.togglePopup() }
    }

    Instantiator {
        active: root.tray !== null
        model: root.tray ? (root.tray.hiddenModel.sourceModel || root.tray.hiddenModel) : null
        delegate: QtObject {
            required property var applet
            function check() {
                if (applet && applet !== root && applet.plasmoid && applet.plasmoid.pluginName === "org.kde.plasma.battery") {
                    root.stock = applet
                }
            }
            Component.onCompleted: check()
            onAppletChanged: check()
        }
    }

    compactRepresentation: Item {
        id: comp
        implicitWidth: Kirigami.Units.iconSizes.smallMedium
        implicitHeight: Kirigami.Units.iconSizes.smallMedium

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: root.refreshProfile()
            onClicked: root.togglePopup()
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

    fullRepresentation: Item {}
}
