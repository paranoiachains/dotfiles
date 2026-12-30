import QtQuick
import Quickshell

Rectangle {
    id: root

    required property var state

    implicitWidth: clockRow.implicitWidth + 16
    implicitHeight: 28
    radius: 9
    color: clockMouse.containsMouse ? theme.hoverTint(0.65) : "transparent"

    Theme { id: theme }

    Row {
        id: clockRow
        anchors.centerIn: parent
        spacing: 9

        Row {
            spacing: 6

            Text {
                text: ""
                color: theme.cCyan
                font.family: theme.fIcon
                font.pixelSize: 13
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: Qt.formatTime(root.state.now, "HH:mm")
                color: theme.cCyan
                font.family: theme.fMain
                font.pixelSize: 13
                font.weight: Font.Bold
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Row {
            spacing: 6

            Text {
                text: ""
                color: theme.cCyan
                font.family: theme.fIcon
                font.pixelSize: 13
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: Qt.formatDate(root.state.now, "ddd dd MMM")
                color: theme.cCyan
                font.family: theme.fMain
                font.pixelSize: 13
                font.weight: Font.DemiBold
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    MouseArea {
        id: clockMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Quickshell.execDetached(["gsimplecal"])
    }
}
