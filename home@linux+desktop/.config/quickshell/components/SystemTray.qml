import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets

RowLayout {
    id: root

    visible: SystemTray.items.values.length > 0
    spacing: 7

    Repeater {
        model: SystemTray.items.values
        delegate: Item {
            id: trayItem
            required property var modelData
            readonly property string iconSource: {
                const raw = trayItem.modelData && trayItem.modelData.icon ? String(trayItem.modelData.icon) : "";
                if (!raw)
                    return "";
                if (raw.startsWith("/"))
                    return "file://" + raw;
                if (raw.includes("://"))
                    return raw;
                const found = Quickshell.iconPath(raw, true);
                return found.length > 0 ? found : Quickshell.iconPath("application-x-executable", true);
            }

            implicitWidth: 18
            implicitHeight: 18

            IconImage {
                id: trayIcon
                anchors.fill: parent
                source: trayItem.iconSource
                implicitSize: 16
                visible: status !== Image.Error && trayItem.iconSource.length > 0
            }

            Text {
                anchors.centerIn: parent
                visible: !trayIcon.visible
                text: "󰀻"
                color: "#c0caf5"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 13
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    if (!trayItem.modelData)
                        return;
                    if (mouse.button === Qt.LeftButton)
                        trayItem.modelData.activate();
                    else
                        trayItem.modelData.secondaryActivate();
                }
                onWheel: wheel => {
                    if (trayItem.modelData && wheel.angleDelta.y !== 0)
                        trayItem.modelData.scroll(wheel.angleDelta.y > 0 ? 1 : -1, false);
                }
            }
        }
    }
}
