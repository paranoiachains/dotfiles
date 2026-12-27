import QtQuick
import Quickshell
import Quickshell.Wayland

Rectangle {
    id: root

    property var windowHost: null
    property bool inhibited: false

    implicitWidth: 28
    implicitHeight: 28
    radius: 9
    color: inhibited ? Qt.rgba(158 / 255, 206 / 255, 106 / 255, 0.13) : (idleMouse.containsMouse ? theme.hoverTint(0.65) : "transparent")

    Theme { id: theme }

    IdleInhibitor {
        window: root.windowHost
        enabled: root.inhibited
    }

    Text {
        anchors.centerIn: parent
        text: root.inhibited ? "" : ""
        color: root.inhibited ? theme.cGreen : theme.cMuted
        font.family: theme.fIcon
        font.pixelSize: 14
    }

    MouseArea {
        id: idleMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.inhibited = !root.inhibited
    }
}
