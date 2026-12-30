import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: bar

    required property var modelData
    required property var state

    signal launcherRequested()
    signal powerRequested()

    readonly property var hyprMonitor: Hyprland.monitorFor(modelData)

    screen: modelData
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: 48
    exclusiveZone: 48
    color: "transparent"
    WlrLayershell.namespace: "quickshell-bar"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Theme { id: theme }

    Rectangle {
        id: leftIsland
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        height: 36
        width: leftRow.implicitWidth + 14
        radius: 16
        color: theme.glassBg(0.82)
        border.width: 1
        border.color: theme.glassBorder(0.22)

        RowLayout {
            id: leftRow
            anchors.centerIn: parent
            spacing: 5

            Rectangle {
                id: launcherBtn
                implicitWidth: 34
                implicitHeight: 28
                radius: 11
                color: theme.glassBg(0.82)

                Text {
                    anchors.centerIn: parent
                    text: "󰍉"
                    color: theme.cFg
                    font.family: theme.fIcon
                    font.pixelSize: 16
                }

                MouseArea {
                    id: launcherMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: bar.launcherRequested()
                }
            }

            HyprlandWorkspaces {
                monitor: bar.hyprMonitor
            }

            ActiveWindowTitle {
                monitor: bar.hyprMonitor
                Layout.leftMargin: 7
                Layout.rightMargin: 7
                Layout.maximumWidth: 300
            }
        }
    }

    Rectangle {
        id: rightIsland
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        height: 36
        width: rightRow.implicitWidth + 14
        radius: 16
        color: theme.glassBg(0.82)
        border.width: 1
        border.color: theme.glassBorder(0.22)

        RowLayout {
            id: rightRow
            anchors.centerIn: parent
            spacing: 2

            IdleInhibitorIndicator {
                windowHost: bar
            }

            SystemTray {
                Layout.leftMargin: 4
                Layout.rightMargin: 4
            }

            SystemStats { state: bar.state }

            NetworkModule { state: bar.state }

            VolumeModule {}

            KeyboardLayout { state: bar.state }

            WeatherModule { state: bar.state }

            ClockModule { state: bar.state }

            PowerButton {
                onClicked: bar.powerRequested()
            }
        }
    }

    MusicPlayer {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
    }
}
