import QtQuick

Rectangle {
    id: root

    required property var state

    implicitWidth: weatherRow.implicitWidth + 16
    implicitHeight: 28
    radius: 9
    color: "transparent"

    Theme { id: theme }

    Row {
        id: weatherRow
        anchors.centerIn: parent
        spacing: 6

        Text {
            text: ""
            color: theme.cCyan
            font.family: theme.fIcon
            font.pixelSize: 13
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            text: root.state.weatherText
            color: theme.cCyan
            font.family: theme.fMain
            font.pixelSize: 13
            font.weight: Font.DemiBold
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
