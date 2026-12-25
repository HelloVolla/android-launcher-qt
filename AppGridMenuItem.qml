import QtQuick 2.0
import QtQuick.Controls 2.5

MenuItem {
    id: appGridMenuItem

    property var appLauncher
    property string appId
    property string appGroup
    property double innerSpacing
    property double labelPointSize
    property double labelWidth
    property string fontFamilyName

    anchors.margins: innerSpacing
    font.pointSize: labelPointSize
    contentItem: Label {
        width: appGridMenuItem.labelWidth
        text: appGridMenuItem.appGroup === "AAAA" ? "★ " + qsTr("Add to ") + qsTr("Favorits") : qsTr("Add to ") + appGridMenuItem.appGroup
        font: appGridMenuItem.font
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
    }
    background: Rectangle {
        anchors.fill: parent
        color: "transparent"
    }
    onClicked: {
        appLauncher.updateCustomGroupOfApp(appId, appGroup)
    }
}
