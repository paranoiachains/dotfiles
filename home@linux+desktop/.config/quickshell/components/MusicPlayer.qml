import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris

Rectangle {
    id: root

    readonly property var player: {
        const ps = Mpris.players.values;
        if (!ps || ps.length === 0)
            return null;
        for (let i = 0; i < ps.length; i++) {
            if (ps[i] && ps[i].isPlaying)
                return ps[i];
        }
        for (let i = 0; i < ps.length; i++) {
            if (ps[i])
                return ps[i];
        }
        return null;
    }

    function trackLabel(p) {
        if (!p)
            return "";
        const title = p.trackTitle || "Unknown Title";
        const artist = p.trackArtist || "";
        return artist ? (title + "  ·  " + artist) : title;
    }

    visible: player !== null
    height: 36
    width: mediaRow.implicitWidth + 18
    radius: 16
    color: theme.glassBg(0.82)
    border.width: 1
    border.color: theme.glassBorder(0.22)

    Theme { id: theme }

    RowLayout {
        id: mediaRow
        anchors.centerIn: parent
        spacing: 2

        Rectangle {
            implicitWidth: 26
            implicitHeight: 26
            radius: 8
            color: prevMouse.containsMouse ? theme.glassBorder(0.15) : "transparent"

            Text {
                anchors.centerIn: parent
                text: ""
                color: theme.cBlue
                font.family: theme.fIcon
                font.pixelSize: 11
            }

            MouseArea {
                id: prevMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (root.player && root.player.canGoPrevious)
                    root.player.previous()
            }
        }

        Rectangle {
            implicitWidth: playRow.implicitWidth + 16
            implicitHeight: 26
            radius: 8
            color: playMouse.containsMouse ? theme.hoverTint(0.7) : "transparent"

            Row {
                id: playRow
                anchors.centerIn: parent
                spacing: 7

                Text {
                    text: root.player && root.player.isPlaying ? "" : ""
                    color: theme.cFg
                    font.family: theme.fIcon
                    font.pixelSize: 11
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    text: root.trackLabel(root.player)
                    color: root.player && root.player.isPlaying ? theme.cFg : theme.cMuted
                    font.family: theme.fMain
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    width: Math.min(implicitWidth, 280)
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            MouseArea {
                id: playMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (root.player && root.player.canTogglePlaying)
                    root.player.togglePlaying()
            }
        }

        Rectangle {
            implicitWidth: 26
            implicitHeight: 26
            radius: 8
            color: nextMouse.containsMouse ? theme.glassBorder(0.15) : "transparent"

            Text {
                anchors.centerIn: parent
                text: ""
                color: theme.cBlue
                font.family: theme.fIcon
                font.pixelSize: 11
            }

            MouseArea {
                id: nextMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (root.player && root.player.canGoNext)
                    root.player.next()
            }
        }
    }
}
