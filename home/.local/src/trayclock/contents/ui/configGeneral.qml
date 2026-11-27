import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_latitude: lat.text
    property alias cfg_longitude: lon.text
    property alias cfg_fontFamily: fam.text

    Kirigami.FormLayout {
        QQC2.TextField { id: lat; Kirigami.FormData.label: "Latitude:" }
        QQC2.TextField { id: lon; Kirigami.FormData.label: "Longitude:" }
        QQC2.TextField { id: fam; Kirigami.FormData.label: "Font family:" }
    }
}
