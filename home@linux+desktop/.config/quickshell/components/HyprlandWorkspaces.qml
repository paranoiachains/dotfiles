import QtQuick
import Quickshell
import Quickshell.Hyprland

Item {
    id: root

    property var monitor: null

    readonly property int focusedWorkspaceId: {
        const fw = Hyprland.focusedWorkspace;
        if (fw)
            return fw.id;
        if (root.monitor && root.monitor.activeWorkspace)
            return root.monitor.activeWorkspace.id;
        return -1;
    }

    readonly property int focusedIndex: workspaceIds.indexOf(focusedWorkspaceId)

    readonly property var workspaceIds: {
        const ids = [1, 2, 3, 4, 5];
        const ws = Hyprland.workspaces.values;
        for (let i = 0; i < ws.length; i++) {
            const id = ws[i] ? ws[i].id : -1;
            if (id > 5 && ids.indexOf(id) === -1)
                ids.push(id);
        }
        if (root.focusedWorkspaceId > 5 && ids.indexOf(root.focusedWorkspaceId) === -1)
            ids.push(root.focusedWorkspaceId);
        ids.sort((a, b) => a - b);
        return ids;
    }

    implicitWidth: wsRow.implicitWidth
    implicitHeight: wsRow.implicitHeight

    Theme { id: theme }

    Row {
        id: wsRow
        spacing: 5

        Repeater {
            model: root.workspaceIds
            delegate: Rectangle {
                id: wsBtn
                required property int modelData
                readonly property var wsObj: Hyprland.workspaces.values.find(w => w && w.id === modelData)
                readonly property bool focused: root.focusedWorkspaceId === modelData
                readonly property bool urgent: !!(wsObj && wsObj.urgent)
                width: 28
                height: 26
                radius: 9
                color: wsMouse.containsMouse && !focused ? theme.hoverTint(0.9) : "transparent"

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    visible: wsBtn.urgent && !wsBtn.focused
                    color: Qt.rgba(247 / 255, 118 / 255, 142 / 255, 0.18)
                }

                Text {
                    anchors.centerIn: parent
                    text: wsBtn.modelData
                    color: wsBtn.focused ? theme.cFg : wsBtn.urgent ? theme.cRed : wsBtn.wsObj ? theme.cFgDim : theme.cMuted
                    font.family: theme.fMain
                    font.pixelSize: 13
                    font.weight: wsBtn.focused ? Font.Bold : Font.DemiBold
                }

                MouseArea {
                    id: wsMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsBtn.modelData + " })")
                }
            }
        }
    }

    Rectangle {
        id: underline
        visible: root.focusedIndex >= 0
        opacity: root.focusedIndex >= 0 ? 1 : 0
        x: root.focusedIndex >= 0 ? root.focusedIndex * 33 + (28 - width) / 2 : 0
        y: wsRow.y + wsRow.height - 3
        width: 20
        height: 2
        radius: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: theme.cBlue }
            GradientStop { position: 1.0; color: theme.cPurple }
        }
        Behavior on x { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }
}
