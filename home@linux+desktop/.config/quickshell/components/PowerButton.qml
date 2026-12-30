import QtQuick

Rectangle {
    id: root

    signal clicked()

    implicitWidth: 28
    implicitHeight: 28
    radius: 9
    color: powerMouse.containsMouse ? Qt.rgba(247 / 255, 118 / 255, 142 / 255, 0.16) : "transparent"

    Theme { id: theme }

    Text {
        anchors.centerIn: parent
        text: ""
        color: powerMouse.containsMouse ? theme.cOrange : theme.cRed
        font.family: theme.fIcon
        font.pixelSize: 14
    }

    MouseArea {
        id: powerMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
