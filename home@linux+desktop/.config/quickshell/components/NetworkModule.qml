import QtQuick

Rectangle {
    id: root

    required property var state

    readonly property string netIcon: state.netKind === "eth" ? "󰈀" : state.netKind === "wifi" ? "" : "󰤭"
    readonly property color netColor: state.netKind === "off" ? theme.cRed : theme.cCyan

    implicitWidth: netRow.implicitWidth + 16
    implicitHeight: 28
    radius: 9
    color: netMouse.containsMouse ? theme.hoverTint(0.65) : "transparent"

    Theme { id: theme }

    Row {
        id: netRow
        anchors.centerIn: parent
        spacing: 6

        Text {
            text: root.netIcon
            color: root.netColor
            font.family: theme.fIcon
            font.pixelSize: 13
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            text: root.state.netLabel
            color: root.netColor
            font.family: theme.fMain
            font.pixelSize: 13
            font.weight: Font.DemiBold
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: netMouse
        anchors.fill: parent
        hoverEnabled: true
    }
}
