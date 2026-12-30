import QtQuick

Rectangle {
    id: root

    required property var state

    readonly property color layoutColor: state.kbLayout === "RU" ? theme.cPurple : theme.cBlue

    implicitWidth: kbRow.implicitWidth + 16
    implicitHeight: 28
    radius: 9
    color: "transparent"

    Theme { id: theme }

    Row {
        id: kbRow
        anchors.centerIn: parent
        spacing: 6

        Text {
            text: ""
            color: root.layoutColor
            font.family: theme.fIcon
            font.pixelSize: 13
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            text: root.state.kbLayout
            color: root.layoutColor
            font.family: theme.fMain
            font.pixelSize: 13
            font.weight: Font.Bold
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
