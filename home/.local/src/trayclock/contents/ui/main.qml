import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.workspace.calendar as PlasmaCalendar
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: compactRepresentation

    property date now: new Date()
    property date today: new Date()
    property string tempText: ""
    property bool peekHover: false
    readonly property var enLocale: Qt.locale("en_GB")

    toolTipMainText: peekHover ? "Peek at Desktop" : now.toLocaleDateString(enLocale, "dddd d MMMM yyyy")
    toolTipSubText: peekHover ? "Temporarily shows the desktop by moving windows away" : ""

    function fetchWeather() {
        var url = "https://api.open-meteo.com/v1/forecast?latitude=" + Plasmoid.configuration.latitude
                + "&longitude=" + Plasmoid.configuration.longitude
                + "&current=temperature_2m&timezone=auto"
        var x = new XMLHttpRequest()
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE) return
            if (x.status === 200) {
                try {
                    var t = Math.round(JSON.parse(x.responseText).current.temperature_2m)
                    root.tempText = (t > 0 ? "+" : "") + t + "°C"
                    return
                } catch (e) {}
            }
            retryTimer.restart()
        }
        x.open("GET", url)
        x.send()
    }

    function peek() {
        runner.connectSource("gdbus call --session --dest org.kde.kglobalaccel --object-path /component/kwin --method org.kde.kglobalaccel.Component.invokeShortcut 'Show Desktop'")
    }

    P5Support.DataSource {
        id: runner
        engine: "executable"
        onNewData: (source, data) => disconnectSource(source)
    }

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            root.now = new Date()
            if (root.now.toDateString() !== root.today.toDateString()) root.today = root.now
        }
    }
    Timer { interval: 900000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.fetchWeather() }
    Timer { id: retryTimer; interval: 30000; onTriggered: root.fetchWeather() }

    Connections {
        target: Plasmoid.configuration
        function onLatitudeChanged() { root.fetchWeather() }
        function onLongitudeChanged() { root.fetchWeather() }
    }

    compactRepresentation: Item {
        id: compact
        readonly property real leftPad: Kirigami.Units.smallSpacing
        readonly property real stripGap: 4
        readonly property real rightPad: 17

        Layout.minimumWidth: leftPad + col.implicitWidth + rightPad
        Layout.preferredWidth: Layout.minimumWidth
        Layout.fillHeight: true

        MouseArea {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: compact.leftPad + col.implicitWidth + compact.stripGap / 2
            onClicked: root.expanded = !root.expanded
        }

        Column {
            id: col
            x: compact.leftPad
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            Text {
                anchors.right: parent.right
                text: root.now.toLocaleDateString(root.enLocale, "ddd, MMM dd yyyy")
                color: Kirigami.Theme.textColor
                font.pixelSize: Math.max(9, Math.round(compact.height * 0.34))
            }
            Text {
                anchors.right: parent.right
                text: (root.tempText ? root.tempText + " | " : "") + Qt.formatTime(root.now, "HH:mm:ss")
                color: Kirigami.Theme.textColor
                font.pixelSize: Math.max(9, Math.round(compact.height * 0.34))
                font.features: { "tnum": 1 }
            }
        }

        MouseArea {
            id: peekArea
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            x: col.x + col.implicitWidth + compact.stripGap / 2
            width: compact.width - x + 20
            hoverEnabled: true
            onContainsMouseChanged: root.peekHover = containsMouse
            onClicked: root.peek()
        }

        Rectangle {
            width: 3
            height: compact.height * 0.65
            x: (col.x + col.implicitWidth + compact.width) / 2 - width / 2
            anchors.verticalCenter: parent.verticalCenter
            radius: width / 2
            antialiasing: true
            color: "white"
            opacity: peekArea.containsMouse ? 0.85 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
    }

    fullRepresentation: Item {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 22
        Layout.preferredHeight: Kirigami.Units.gridUnit * 22

        PlasmaCalendar.MonthView {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.smallSpacing
            today: root.today
            firstDayOfWeek: Qt.locale().firstDayOfWeek
            showWeekNumbers: true
            borderOpacity: 0.25
        }
    }
}
