import QtQuick 2.15
import QtQuick.Layouts 1.15
import QtQuick.Controls 2.15

RowLayout {
    id: sysRow
    spacing: Math.round(root.font.pointSize * 1.2)

    property ComboBox exposedSession
    readonly property int size: Math.round(root.font.pointSize * 3.4)

    Repeater {
        model: [
            ["Shutdown", "Power", config.TranslateShutdown || textConstants.shutdown, sddm.canPowerOff],
            ["Reboot", "Restart", config.TranslateReboot || textConstants.reboot, sddm.canReboot],
            ["Suspend", "Sleep", config.TranslateSuspend || textConstants.suspend, sddm.canSuspend]
        ]

        RoundButton {
            id: btn
            Layout.preferredWidth: sysRow.size
            Layout.preferredHeight: sysRow.size
            Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
            visible: config.HideSystemButtons != "true" && (config.BypassSystemButtonsChecks == "true" || modelData[3])
            hoverEnabled: true
            focusPolicy: Qt.TabFocus
            display: AbstractButton.IconOnly
            icon.source: Qt.resolvedUrl("../Assets/" + modelData[1] + ".svg")
            icon.width: Math.round(sysRow.size * 0.46)
            icon.height: Math.round(sysRow.size * 0.46)
            icon.color: btn.hovered || btn.activeFocus ? "white" : config.SystemButtonsIconsColor

            background: Rectangle {
                radius: width / 2
                color: btn.down ? Qt.rgba(1, 1, 1, 0.30) : btn.hovered || btn.activeFocus ? Qt.rgba(1, 1, 1, 0.20) : Qt.rgba(1, 1, 1, 0.08)
                border.width: 1
                border.color: btn.hovered || btn.activeFocus ? Qt.rgba(1, 1, 1, 0.45) : Qt.rgba(1, 1, 1, 0.18)
                Behavior on color { ColorAnimation { duration: 150 } }
                Behavior on border.color { ColorAnimation { duration: 150 } }
            }

            ToolTip.visible: btn.hovered
            ToolTip.delay: 400
            ToolTip.text: modelData[2]

            Keys.onReturnPressed: clicked()
            onClicked: {
                if (modelData[0] == "Shutdown") sddm.powerOff()
                else if (modelData[0] == "Reboot") sddm.reboot()
                else sddm.suspend()
            }
        }
    }
}
