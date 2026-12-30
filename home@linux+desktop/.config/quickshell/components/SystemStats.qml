import QtQuick
import QtQuick.Layouts
import Quickshell

Rectangle {
    id: root

    required property var state
    property bool expanded: false

    implicitWidth: sysRow.implicitWidth + 16
    implicitHeight: 28
    radius: 9
    color: expanded || sysMouse.containsMouse ? theme.hoverTint(0.8) : theme.hoverTint(0.42)

    Theme { id: theme }

    RowLayout {
        id: sysRow
        anchors.centerIn: parent
        spacing: 10

        RowLayout {
            spacing: 10
            visible: root.expanded
            opacity: root.expanded ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 140 } }

            Row {
                spacing: 4
                Text { text: "󰻠"; color: theme.cGreen; font.family: theme.fIcon; font.pixelSize: 12 }
                Text { text: root.state.cpuUsage + "%"; color: theme.cGreen; font.family: theme.fMain; font.pixelSize: 12; font.weight: Font.DemiBold }
            }
            Row {
                spacing: 4
                Text { text: "󰍛"; color: theme.cBlue; font.family: theme.fIcon; font.pixelSize: 12 }
                Text { text: root.state.memUsed + "G"; color: theme.cBlue; font.family: theme.fMain; font.pixelSize: 12; font.weight: Font.DemiBold }
            }
            Row {
                spacing: 4
                Text { text: ""; color: theme.cYellow; font.family: theme.fIcon; font.pixelSize: 12 }
                Text { text: root.state.tempC + "°C"; color: theme.cYellow; font.family: theme.fMain; font.pixelSize: 12; font.weight: Font.DemiBold }
            }
            Row {
                spacing: 4
                Text { text: ""; color: theme.cPurple; font.family: theme.fIcon; font.pixelSize: 12 }
                Text { text: root.state.diskPct + "%"; color: theme.cPurple; font.family: theme.fMain; font.pixelSize: 12; font.weight: Font.DemiBold }
            }
        }

        Text {
            text: "󰒓"
            color: theme.cCyan
            font.family: theme.fIcon
            font.pixelSize: 15
        }
    }

    MouseArea {
        id: sysMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: root.expanded = true
        onExited: root.expanded = false
        onClicked: Quickshell.execDetached(["ghostty", "-e", "btop"])
    }
}
