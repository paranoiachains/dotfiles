import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Rectangle {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property int volumePct: sink && sink.audio ? Math.round(sink.audio.volume * 100) : 0
    readonly property bool audioMuted: sink && sink.audio ? sink.audio.muted : false

    implicitWidth: volRow.implicitWidth + 16
    implicitHeight: 28
    radius: 9
    color: volMouse.containsMouse ? theme.hoverTint(0.65) : "transparent"

    Theme { id: theme }

    PwObjectTracker {
        objects: {
            const arr = [];
            if (Pipewire.defaultAudioSink)
                arr.push(Pipewire.defaultAudioSink);
            if (Pipewire.defaultAudioSource)
                arr.push(Pipewire.defaultAudioSource);
            return arr;
        }
    }

    Row {
        id: volRow
        anchors.centerIn: parent
        spacing: 6

        Text {
            text: root.audioMuted ? "" : (root.volumePct < 40 ? "" : "")
            color: root.audioMuted ? theme.cMuted : theme.cFg
            font.family: theme.fIcon
            font.pixelSize: 13
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            text: root.audioMuted ? "muted" : root.volumePct + "%"
            color: root.audioMuted ? theme.cMuted : theme.cFg
            font.family: theme.fMain
            font.pixelSize: 13
            font.weight: Font.DemiBold
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: volMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                if (root.sink && root.sink.audio)
                    root.sink.audio.muted = !root.sink.audio.muted;
            } else {
                Quickshell.execDetached(["pavucontrol"]);
            }
        }
        onWheel: wheel => {
            if (!root.sink || !root.sink.audio || wheel.angleDelta.y === 0)
                return;
            const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
            root.sink.audio.volume = Math.max(0, Math.min(1, root.sink.audio.volume + step));
        }
    }
}
