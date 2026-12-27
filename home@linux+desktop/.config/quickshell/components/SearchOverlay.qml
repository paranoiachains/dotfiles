import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

PanelWindow {
    id: overlay

    property bool open: false
    property string query: ""
    property int launcherIndex: 0

    readonly property var apps: {
        const src = DesktopEntries.applications.values;
        const list = [];
        for (let i = 0; i < src.length; i++) {
            const e = src[i];
            if (e && !e.noDisplay && e.name)
                list.push(e);
        }
        list.sort((a, b) => a.name.localeCompare(b.name));
        return list;
    }

    readonly property var filteredApps: {
        const q = query.trim().toLowerCase();
        let list = apps;
        if (q.length > 0) {
            const scored = [];
            for (let i = 0; i < apps.length; i++) {
                const e = apps[i];
                const name = e.name.toLowerCase();
                const generic = (e.genericName || "").toLowerCase();
                const comment = (e.comment || "").toLowerCase();
                const id = (e.id || "").toLowerCase();
                let score = -1;
                if (name.startsWith(q))
                    score = 0;
                else if (name.includes(q))
                    score = 1;
                else if (generic.includes(q) || comment.includes(q) || id.includes(q))
                    score = 2;
                if (score >= 0)
                    scored.push({ s: score, e: e });
            }
            scored.sort((a, b) => a.s - b.s || a.e.name.localeCompare(b.e.name));
            list = scored.map(x => x.e);
        }
        return list.slice(0, 8);
    }

    visible: open
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Theme { id: theme }

    function toggle() {
        open = !open;
    }

    function close() {
        open = false;
    }

    function resolveIcon(icon) {
        if (!icon)
            return Quickshell.iconPath("application-x-executable", true);
        if (icon.startsWith("/"))
            return "file://" + icon;
        if (icon.startsWith("file://") || icon.startsWith("image://"))
            return icon;
        const found = Quickshell.iconPath(icon, true);
        if (found.length > 0)
            return found;
        return Quickshell.iconPath("application-x-executable", true);
    }

    function launchEntry(entry) {
        if (!entry)
            return;
        close();
        try {
            entry.execute();
        } catch (e) {
            if (entry.command && entry.command.length > 0)
                Quickshell.execDetached({ command: entry.command, workingDirectory: entry.workingDirectory || "" });
        }
    }

    function moveSelection(delta) {
        const n = filteredApps.length;
        if (n === 0)
            return;
        launcherIndex = Math.max(0, Math.min(n - 1, launcherIndex + delta));
    }

    onOpenChanged: {
        if (open) {
            searchInput.text = "";
            query = "";
            launcherIndex = 0;
            Qt.callLater(() => searchInput.forceActiveFocus());
        }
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
        id: launcherCard
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        width: 620
        height: 24 + 44 + 14 + Math.max(1, overlay.filteredApps.length) * 44 + 16
        radius: 20
        color: theme.glassBg(0.94)
        border.width: 1
        border.color: theme.glassBorder(0.24)

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        ColumnLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 24
            anchors.rightMargin: 24
            anchors.topMargin: 24
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Text {
                    text: "󰍉"
                    color: theme.cBlue
                    font.family: theme.fIcon
                    font.pixelSize: 20
                }

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 34

                    TextInput {
                        id: searchInput
                        anchors.fill: parent
                        verticalAlignment: TextInput.AlignVCenter
                        color: theme.cFg
                        selectionColor: theme.cBlue
                        selectedTextColor: theme.cBgDark
                        font.family: theme.fMain
                        font.pixelSize: 18
                        font.weight: Font.Medium
                        clip: true
                        onTextChanged: {
                            overlay.query = text;
                            overlay.launcherIndex = 0;
                        }
                        Keys.onEscapePressed: overlay.close()
                        Keys.onDownPressed: overlay.moveSelection(1)
                        Keys.onUpPressed: overlay.moveSelection(-1)
                        Keys.onReturnPressed: overlay.launchEntry(overlay.filteredApps[overlay.launcherIndex])
                        Keys.onEnterPressed: overlay.launchEntry(overlay.filteredApps[overlay.launcherIndex])
                        Keys.onTabPressed: overlay.moveSelection(1)
                        Keys.onBacktabPressed: overlay.moveSelection(-1)
                    }

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: searchInput.text.length === 0
                        text: "Search apps…"
                        color: theme.cMuted
                        font.family: theme.fMain
                        font.pixelSize: 18
                        font.weight: Font.Medium
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 12
                Layout.bottomMargin: 8
                height: 1
                color: Qt.rgba(59 / 255, 66 / 255, 97 / 255, 0.5)
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(44, overlay.filteredApps.length * 44)

                Text {
                    anchors.centerIn: parent
                    visible: overlay.filteredApps.length === 0
                    text: "No results"
                    color: theme.cMuted
                    font.family: theme.fMain
                    font.pixelSize: 14
                }

                Column {
                    id: resultsColumn
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    spacing: 0

                    Repeater {
                        model: overlay.filteredApps
                        delegate: Rectangle {
                            id: resultRow
                            required property var modelData
                            required property int index
                            width: resultsColumn.width
                            height: 44
                            radius: 10
                            color: index === overlay.launcherIndex ? theme.activeTint(0.95) : (rowMouse.containsMouse ? theme.hoverTint(0.5) : "transparent")
                            border.width: 1
                            border.color: index === overlay.launcherIndex ? theme.glassBorder(0.25) : "transparent"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 12

                                IconImage {
                                    id: appIcon
                                    property string requestedSource: overlay.resolveIcon(resultRow.modelData.icon)
                                    property bool failed: false
                                    readonly property string fallbackSource: overlay.resolveIcon(null)
                                    implicitWidth: 24
                                    implicitHeight: 24
                                    source: failed ? fallbackSource : requestedSource
                                    onRequestedSourceChanged: failed = false
                                    onStatusChanged: {
                                        if (status === Image.Error && !failed)
                                            failed = true;
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: resultRow.modelData.name
                                    color: theme.cFg
                                    font.family: theme.fMain
                                    font.pixelSize: 15
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                Text {
                                    visible: text.length > 0 && width > 0
                                    text: resultRow.modelData.genericName || ""
                                    color: theme.cMuted
                                    font.family: theme.fMain
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                    Layout.maximumWidth: 150
                                }
                            }

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: overlay.launcherIndex = index
                                onClicked: overlay.launchEntry(resultRow.modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
