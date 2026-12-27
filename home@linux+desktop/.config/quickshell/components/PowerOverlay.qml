import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

PanelWindow {
    id: overlay

    property bool open: false

    readonly property var powerActions: [
        { label: "Logout", icon: "system-log-out", color: "#ff9e64", cmd: ["sh", "-c", "hyprctl dispatch 'hl.dsp.exit()'"] },
        { label: "Suspend", icon: "system-suspend", color: "#7dcfff", cmd: ["systemctl", "suspend"] },
        { label: "Reboot", icon: "system-reboot", color: "#7aa2f7", cmd: ["systemctl", "reboot"] },
        { label: "Power Off", icon: "system-shutdown", color: "#f7768e", cmd: ["systemctl", "poweroff"] }
    ]

    visible: open
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-power"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Theme { id: theme }

    function toggle() {
        open = !open;
    }

    function close() {
        open = false;
    }

    Shortcut {
        sequence: "Escape"
        enabled: overlay.open
        onActivated: overlay.close()
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(13 / 255, 14 / 255, 22 / 255, 0.45)
        MouseArea {
            anchors.fill: parent
            onClicked: overlay.close()
        }
    }

    Rectangle {
        id: powerCard
        anchors.centerIn: parent
        width: powerRow.implicitWidth + 48
        height: powerRow.implicitHeight + 48
        radius: 22
        color: theme.glassBg(0.94)
        border.width: 1
        border.color: theme.glassBorder(0.24)

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        RowLayout {
            id: powerRow
            anchors.centerIn: parent
            spacing: 12

            Repeater {
                model: overlay.powerActions
                delegate: Rectangle {
                    id: actionBtn
                    required property var modelData
                    width: 108
                    height: 112
                    radius: 16
                    color: actionMouse.containsMouse ? theme.activeTint(0.95) : Qt.rgba(31 / 255, 35 / 255, 53 / 255, 0.65)
                    border.width: 1
                    border.color: actionMouse.containsMouse ? theme.glassBorder(0.65) : Qt.rgba(59 / 255, 66 / 255, 97 / 255, 0.85)
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Behavior on border.color { ColorAnimation { duration: 150 } }

                    Column {
                        anchors.centerIn: parent
                        spacing: 10

                        IconImage {
                            anchors.horizontalCenter: parent.horizontalCenter
                            implicitWidth: 42
                            implicitHeight: 42
                            source: Quickshell.iconPath(actionBtn.modelData.icon, "application-exit")
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: actionBtn.modelData.label
                            color: actionMouse.containsMouse ? "#ffffff" : theme.cFg
                            font.family: theme.fMain
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }
                    }

                    MouseArea {
                        id: actionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            overlay.close();
                            Quickshell.execDetached(actionBtn.modelData.cmd);
                        }
                    }
                }
            }
        }
    }

    Item {
        anchors.fill: parent
        focus: overlay.open
        Keys.onEscapePressed: overlay.close()
    }
}
