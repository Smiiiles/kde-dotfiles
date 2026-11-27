import QtQuick
import QtQuick.Window
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: "Sync pinned apps from taskbar"
            icon.name: "view-refresh"
            onTriggered: runner.connectSource("bash $HOME/.local/bin/dock-sync")
        }
    ]

    P5Support.DataSource {
        id: runner
        engine: "executable"
        onNewData: (source, data) => disconnectSource(source)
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

    TaskManager.TasksModel {
        id: tasks
        filterByVirtualDesktop: true
        filterByActivity: true
        virtualDesktop: vdInfo.currentDesktop
        activity: actInfo.currentActivity
        groupMode: TaskManager.TasksModel.GroupApplications
        groupInline: false
        separateLaunchers: false
        launchInPlace: true
        sortMode: TaskManager.TasksModel.SortManual
        launcherList: Plasmoid.configuration.launchers
    }

    property bool kwinShowingDesktop: false
    readonly property bool deskMode: (visibleWins.count === 0 && visibleWinsBottom.count === 0) || kwinShowingDesktop
    readonly property real s: Plasmoid.configuration.iconSize
    property real drop: 0

    function updateDrop() {
        const p = root.mapToItem(null, 0, root.height)
        root.drop = Math.max(0, Screen.height - 20 - p.y)
    }

    function adopt() {
        const w = root.Window.window
        if (!w || !w.contentItem) return
        if (pill.parent !== w.contentItem) pill.parent = w.contentItem
        if (ghost.parent !== w.contentItem) ghost.parent = w.contentItem
    }

    Timer {
        interval: 500; repeat: true; triggeredOnStart: true
        running: pill.parent === root || ghost.parent === root
        onTriggered: root.adopt()
    }

    Item {
        id: ghost
        visible: root.deskMode && Plasmoid.configuration.ghostW > 0
        x: Plasmoid.configuration.ghostX
        y: Plasmoid.configuration.ghostY
        width: Plasmoid.configuration.ghostW
        height: Plasmoid.configuration.ghostH
        z: 10
        Kirigami.Icon {
            anchors.fill: parent
            source: Plasmoid.configuration.ghostIcon
            roundToIconSize: false
        }
        MouseArea {
            anchors.fill: parent
            anchors.margins: -Math.round(parent.width * 0.25)
            onClicked: runner.connectSource("bash $HOME/.local/bin/launcher-open")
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

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Plasmoid.configuration.bottomGap
        width: row.implicitWidth + root.s * 0.5
        height: root.s + root.s * 0.5
        radius: height / 2
        color: Qt.rgba(44 / 255, 44 / 255, 44 / 255, 0.75)
        border.width: 0
        opacity: root.deskMode ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 150 } }


        QQC2.Menu {
            id: taskMenu
            property int taskRow: -1
            property url appUrl
            property bool launcherOnly: false
            property bool pinned: false
            property int winCount: 1

            QQC2.MenuItem {
                text: "New window"
                icon.name: "window-new"
                visible: !taskMenu.launcherOnly
                height: visible ? implicitHeight : 0
                onTriggered: tasks.requestNewInstance(tasks.makeModelIndex(taskMenu.taskRow))
            }
            QQC2.MenuItem {
                text: taskMenu.pinned ? "Unpin from dock" : "Pin to dock"
                icon.name: taskMenu.pinned ? "window-unpin" : "window-pin"
                onTriggered: {
                    if (taskMenu.pinned) tasks.requestRemoveLauncher(taskMenu.appUrl)
                    else tasks.requestAddLauncher(taskMenu.appUrl)
                    Plasmoid.configuration.launchers = tasks.launcherList
                }
            }
            QQC2.MenuSeparator {
                visible: !taskMenu.launcherOnly
                height: visible ? implicitHeight : 0
            }
            QQC2.MenuItem {
                text: taskMenu.winCount > 1 ? "Close all" : "Close"
                icon.name: "window-close"
                visible: !taskMenu.launcherOnly
                height: visible ? implicitHeight : 0
                onTriggered: tasks.requestClose(tasks.makeModelIndex(taskMenu.taskRow))
            }
        }
        Row {
            id: row
            anchors.centerIn: parent
            spacing: Math.round(root.s * 0.25)

            Repeater {
                model: tasks
                delegate: Item {
                    id: cell
                    required property var model
                    required property int index
                    width: root.s
                    height: root.s

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: parent.width * (ma.containsMouse ? 1.15 : 1)
                        height: width
                        source: cell.model.decoration
                        Behavior on width { NumberAnimation { duration: 90 } }
                    }

                    Rectangle {
                        visible: cell.model.IsLauncher !== true
                        width: Math.max(4, Math.round(root.s * 0.1))
                        height: width
                        radius: width / 2
                        color: cell.model.IsActive === true ? "#60a5fa" : "white"
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.bottom
                        anchors.topMargin: Math.round(root.s * 0.06)
                    }

                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                        readonly property bool act: cell.model.IsActive === true
                        property real lostAt: 0
                        onActChanged: if (!act) lostAt = Date.now()
                        onClicked: mouse => {
                            const idx = tasks.makeModelIndex(cell.index)
                            if (mouse.button === Qt.RightButton) {
                               taskMenu.taskRow = cell.index
                               taskMenu.appUrl = cell.model.LauncherUrlWithoutIcon
                               taskMenu.launcherOnly = cell.model.IsLauncher === true
                               taskMenu.winCount = Math.max(1, cell.model.ChildCount || 0)
                               taskMenu.pinned = tasks.launcherPosition(taskMenu.appUrl) >= 0
                               taskMenu.popup()
                           }
                           else if (mouse.button === Qt.MiddleButton) tasks.requestNewInstance(idx)
                            else if (cell.model.IsGroupParent === true) {
                               const c = tasks.makeModelIndex(cell.index, 0)
                               if (tasks.data(c, TaskManager.AbstractTasksModel.IsActive) === true || Date.now() - lostAt < 500) tasks.requestToggleMinimized(c)
                               else tasks.requestActivate(c)
                           }
                           else if (cell.model.IsLauncher !== true && (act || Date.now() - lostAt < 500)) tasks.requestToggleMinimized(idx)
                            else tasks.requestActivate(idx)
                        }
                    }

                    QQC2.ToolTip.visible: ma.containsMouse
                    QQC2.ToolTip.delay: 400
                    QQC2.ToolTip.text: cell.model.AppName || cell.model.display || ""
                }
            }
        }
    }
}
