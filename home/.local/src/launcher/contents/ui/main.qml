import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC3
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.components as KirigamiComponents
import org.kde.coreaddons as KCoreAddons
import org.kde.milou as Milou
import org.kde.plasma.private.sessions
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    readonly property real gu: Kirigami.Units.gridUnit
    property color islandColor: "#e6141820"
    property real islandRadius: gu * 0.8
    property real lastHide: 0
    property Item anchorItem: compact

    activationTogglesExpanded: false

    Plasmoid.icon: Plasmoid.configuration.icon || "start-here-kde-symbolic"
    Plasmoid.title: "Start"
    toolTipMainText: ""
    toolTipSubText: ""
    Plasmoid.onActivated: root.toggle()

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: "System Monitor"
            icon.name: "utilities-system-monitor"
            onTriggered: runner.connectSource("setsid plasma-systemmonitor > /dev/null 2>&1 &")
        }
    ]

    Component.onCompleted: Plasmoid.removeInternalAction("configure")

    P5Support.DataSource {
        id: runner
        engine: "executable"
        onNewData: (source, data) => disconnectSource(source)
    }

    SessionManagement { id: session }
    KCoreAddons.KUser { id: kuser }

    function toggle() {
        if (dlg.visible) {
            dlg.visible = false
            return
        }
        if (Date.now() - root.lastHide < 300) return
        root.sampleIsland()
        root.measureIsland()
        root.powerOpen = false
        field.text = ""
        dlg.visible = true
        dlg.requestActivate()
        field.forceActiveFocus()
    }

    property bool powerOpen: false

    function findBg(item, depth) {
        if (!item || depth > 4) return null
        if (item.bgColorCfg !== undefined && item.target !== undefined && item.color !== undefined && item.color.a > 0) return item
        const kids = item.children
        for (let i = 0; i < kids.length; i++) {
            const r = findBg(kids[i], depth + 1)
            if (r) return r
        }
        return null
    }

    function measureIsland() {
        if (Plasmoid.configuration.popupWidth > 0) return
        let cont = null
        for (let p = root.parent; p; p = p.parent) {
            if (p.applet && p.applet.plasmoid && p.applet.plasmoid.id === Plasmoid.id) { cont = p; break }
        }
        if (!cont || !cont.parent) return
        const lay = cont.parent
        const kids = lay.children
        let idx = -1
        for (let i = 0; i < kids.length; i++) if (kids[i] === cont) idx = i
        let last = cont
        for (let i = idx + 1; i < kids.length; i++) {
            const k = kids[i]
            if (!(k.applet && k.applet.plasmoid)) continue
            if (k.applet.plasmoid.pluginName === "org.kde.plasma.panelspacer") break
            if (k.visible) last = k
        }
        let left = cont.mapToItem(lay, 0, 0).x
        let right = last.mapToItem(lay, 0, 0).x + last.width
        const b1 = findBg(cont, 0)
        if (b1) left = b1.mapToItem(lay, 0, 0).x
        const b2 = findBg(last, 0)
        if (b2) right = b2.mapToItem(lay, 0, 0).x + b2.width
        const w = Math.round(right - left)
        if (w > root.gu * 8) Plasmoid.configuration.popupWidth = w
    }

    function sampleIsland() {
        let cont = null
        for (let p = root.parent; p; p = p.parent) {
            if (p.applet && p.applet.plasmoid && p.applet.plasmoid.id === Plasmoid.id) { cont = p; break }
        }
        if (!cont || !cont.parent) return
        let bg = findBg(cont, 0)
        if (!bg) {
            const kids = cont.parent.children
            for (let i = 0; i < kids.length && !bg; i++) bg = findBg(kids[i], 0)
        }
        if (bg) {
            root.islandColor = bg.color
            if (bg.topLeftRadius !== undefined && bg.topLeftRadius > 0) root.islandRadius = bg.topLeftRadius
        }
    }

    Layout.minimumWidth: root.height > 0 ? root.height : Kirigami.Units.iconSizes.medium
    Layout.preferredWidth: Layout.minimumWidth
    Layout.maximumWidth: Layout.minimumWidth
    Layout.fillHeight: true

    MouseArea {
        id: compact
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.toggle()
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.round(Math.min(parent.width, parent.height) * Plasmoid.configuration.iconScale)
            height: width
            source: Plasmoid.icon
            active: compact.containsMouse
            roundToIconSize: false
        }
    }

    PlasmaCore.Dialog {
        id: dlg
        visualParent: root.anchorItem
        location: Plasmoid.location
        type: PlasmaCore.Dialog.AppletPopup
        backgroundHints: PlasmaCore.Dialog.NoBackground
        hideOnWindowDeactivate: true
        flags: Qt.WindowStaysOnTopHint
        onVisibleChanged: if (!visible) root.lastHide = Date.now()

        mainItem: Item {
            id: panelBox
            width: Plasmoid.configuration.popupWidth > 0 ? Plasmoid.configuration.popupWidth : root.gu * 24
            height: column.implicitHeight + root.gu * 2
            Keys.onEscapePressed: dlg.visible = false

            Rectangle {
                anchors.fill: parent
                color: root.islandColor
                radius: root.islandRadius
            }

            ColumnLayout {
                id: column
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: root.gu
                spacing: root.gu * 0.8

                PC3.ScrollView {
                    id: scroller
                    visible: field.text.length > 0 && results.count > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(results.contentHeight, root.gu * 18)

                    Milou.ResultsView {
                        id: results
                        queryString: field.text
                        queryField: field
                        keyNavigationWraps: false
                        delegate: Milou.ResultDelegate {
                            width: ListView.view.width
                            typeText: ""
                            categoryWidth: 0
                        }
                        section.delegate: PC3.Label {
                            required property string section
                            width: ListView.view ? ListView.view.width : 0
                            text: section
                            font.weight: Font.DemiBold
                            opacity: 0.7
                            leftPadding: Kirigami.Units.smallSpacing
                            topPadding: Kirigami.Units.smallSpacing
                            bottomPadding: Kirigami.Units.smallSpacing
                        }
                        Keys.onEscapePressed: dlg.visible = false
                        onActivated: dlg.visible = false
                        onUpdateQueryString: (text, cursorPosition) => {
                            field.text = text
                            field.cursorPosition = cursorPosition
                            field.forceActiveFocus()
                        }
                    }
                }

                PC3.TextField {
                    id: field
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.gu * 2.4
                    leftPadding: root.gu * 2.2
                    placeholderText: "Search for apps, settings, and files"
                    background: Rectangle {
                        radius: root.islandRadius
                        color: Qt.rgba(0, 0, 0, 0.25)
                        border.width: 1
                        border.color: field.activeFocus ? Kirigami.Theme.highlightColor : Qt.rgba(1, 1, 1, 0.12)
                    }
                    Kirigami.Icon {
                        anchors.left: parent.left
                        anchors.leftMargin: root.gu * 0.6
                        anchors.verticalCenter: parent.verticalCenter
                        width: root.gu
                        height: root.gu
                        source: "search"
                    }
                    Keys.onEscapePressed: dlg.visible = false
                    Keys.onUpPressed: if (results.count > 0) { results.forceActiveFocus(); results.currentIndex = results.count - 1 }
                    Keys.onDownPressed: if (results.count > 0) { results.forceActiveFocus(); results.currentIndex = 0 }
                    Keys.onReturnPressed: event => { if (results.count > 0) results.runCurrentIndex(event) }
                    Keys.onEnterPressed: event => { if (results.count > 0) results.runCurrentIndex(event) }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.gu * 2.2
                    spacing: root.gu * 0.5

                    KirigamiComponents.Avatar {
                        Layout.preferredWidth: root.gu * 2
                        Layout.preferredHeight: root.gu * 2
                        name: kuser.fullName || kuser.loginName
                        source: kuser.faceIconUrl
                        color: Kirigami.Theme.highlightColor
                        cache: false
                    }

                    PC3.Label {
                        Layout.fillWidth: true
                        text: kuser.fullName || kuser.loginName
                        elide: Text.ElideRight
                    }

                    PC3.ToolButton {
                        visible: session.canLock
                        icon.name: "system-lock-screen"
                        onClicked: { dlg.visible = false; session.lock() }
                        QQC2.ToolTip.text: "Lock"
                        QQC2.ToolTip.visible: hovered
                        QQC2.ToolTip.delay: 400
                    }

                    PC3.ToolButton {
                        visible: session.canReboot
                        icon.name: "system-reboot"
                        onClicked: { dlg.visible = false; session.requestReboot() }
                        QQC2.ToolTip.text: "Restart"
                        QQC2.ToolTip.visible: hovered
                        QQC2.ToolTip.delay: 400
                    }

                    PC3.ToolButton {
                        visible: session.canShutdown
                        icon.name: "system-shutdown"
                        onClicked: { dlg.visible = false; session.requestShutdown() }
                        QQC2.ToolTip.text: "Shut down"
                        QQC2.ToolTip.visible: hovered
                        QQC2.ToolTip.delay: 400
                    }
                }
            }
        }
    }
}
