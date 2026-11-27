import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.plasma.plasmoid

WallpaperItem {
    id: root

    property date now: new Date()
    property string tempText: ""
    property string iconCode: ""
    readonly property var enLocale: Qt.locale("en_GB")
    readonly property string family: root.configuration.fontFamily

    function iconFor(code, day) {
        var s = day ? "d" : "n"
        if (code === 0) return "01" + s
        if (code === 1) return "02" + s
        if (code === 2) return "03" + s
        if (code === 3) return "04" + s
        if (code === 45 || code === 48) return "50" + s
        if ((code >= 51 && code <= 57) || (code >= 80 && code <= 82)) return "09" + s
        if (code >= 61 && code <= 67) return "10" + s
        if ((code >= 71 && code <= 77) || code === 85 || code === 86) return "13" + s
        if (code >= 95) return "11" + s
        return "3200"
    }

    function fetchWeather() {
        var url = "https://api.open-meteo.com/v1/forecast?latitude=" + root.configuration.latitude
                + "&longitude=" + root.configuration.longitude
                + "&current=temperature_2m,weather_code,is_day&timezone=auto"
        var x = new XMLHttpRequest()
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE) return
            if (x.status === 200) {
                try {
                    var c = JSON.parse(x.responseText).current
                    root.tempText = Math.round(c.temperature_2m) + " °C"
                    root.iconCode = root.iconFor(c.weather_code, c.is_day === 1)
                    return
                } catch (e) {}
            }
            retryTimer.restart()
        }
        x.open("GET", url)
        x.send()
    }

    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.now = new Date() }
    Timer { interval: 900000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.fetchWeather() }
    Timer { id: retryTimer; interval: 30000; onTriggered: root.fetchWeather() }

    Image {
        anchors.fill: parent
        source: root.configuration.Image
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        sourceSize: Qt.size(root.width * Screen.devicePixelRatio, root.height * Screen.devicePixelRatio)
    }

    Item {
        id: box
        anchors.fill: parent

        readonly property real s: root.height * 0.151
        readonly property real gap: s * 0.1
        readonly property real centerY: root.height * 0.48

        FontMetrics { id: fm; font.family: root.family; font.pixelSize: box.s }
        readonly property rect digit: { fm.font; return fm.tightBoundingRect("0") }
        readonly property real clockBase: clock.y + clock.baselineOffset
        readonly property real digitTop: clockBase + digit.y

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#aa000000"
            shadowBlur: 0.7
            shadowVerticalOffset: 2
            autoPaddingEnabled: true
        }

        Text {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            y: box.centerY - baselineOffset - box.digit.y - box.digit.height / 2
            text: Qt.formatTime(root.now, "HH:mm")
            color: "white"
            font.family: root.family
            font.weight: Font.Normal
            font.pixelSize: box.s
            renderType: Text.CurveRendering
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: box.digitTop - box.gap - baselineOffset
            text: root.now.toLocaleDateString(root.enLocale, "d MMM, yyyy")
            color: "white"
            font.family: root.family
            font.weight: Font.Medium
            font.pixelSize: box.s * 0.17
            renderType: Text.CurveRendering
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: box.clockBase + box.gap * 1.2
            visible: root.tempText !== ""
            spacing: box.s * 0.05

            Image {
                anchors.verticalCenter: parent.verticalCenter
                source: root.iconCode ? Qt.resolvedUrl("../images/" + root.iconCode + ".png") : ""
                width: box.s * 0.22
                height: width
                sourceSize: Qt.size(width * 2, height * 2)
                smooth: true
                mipmap: true
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.tempText
                color: "white"
                font.family: root.family
                font.weight: Font.Medium
                font.pixelSize: box.s * 0.17
                renderType: Text.CurveRendering
            }
        }
    }
}
