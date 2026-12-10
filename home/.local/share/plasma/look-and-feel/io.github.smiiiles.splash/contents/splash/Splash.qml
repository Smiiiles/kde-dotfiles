import QtQuick

Rectangle {
    id: root
    property int stage

    gradient: Gradient {
        GradientStop { position: 0.0; color: "#0b1d31" }
        GradientStop { position: 0.55; color: "#050c15" }
        GradientStop { position: 1.0; color: "#000102" }
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: 0
        Behavior on opacity { OpacityAnimator { duration: 600; easing.type: Easing.InOutQuad } }

        Image {
            id: logo
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -height * 0.3
            source: "images/logo.png"
            width: Math.round(Math.min(root.width, root.height) * 0.09)
            height: width
            sourceSize.width: 256
            sourceSize.height: 256
            smooth: true
            mipmap: true
        }

        Rectangle {
            id: track
            anchors.top: logo.bottom
            anchors.topMargin: Math.round(logo.height * 0.6)
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.round(logo.width * 1.8)
            height: Math.max(2, Math.round(logo.height * 0.04))
            radius: height / 2
            color: Qt.rgba(1, 1, 1, 0.08)

            Rectangle {
                height: parent.height
                radius: parent.radius
                color: "#0066d3"
                width: parent.width * Math.min(1, Math.max(0.04, root.stage / 6))
                Behavior on width { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
            }
        }
    }

    Component.onCompleted: content.opacity = 1
}
