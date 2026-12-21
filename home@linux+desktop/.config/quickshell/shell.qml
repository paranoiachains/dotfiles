//@ pragma IconTheme Papirus-Dark

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray

ShellRoot {
    id: root

    readonly property color cBg: "#1a1b26"
    readonly property color cBgDark: "#16161e"
    readonly property color cBase: "#1f2335"
    readonly property color cHighlight: "#292e42"
    readonly property color cFg: "#c0caf5"
    readonly property color cFgDim: "#a9b1d6"
    readonly property color cMuted: "#565f89"
    readonly property color cBorder: "#3b4261"
    readonly property color cBlue: "#7aa2f7"
    readonly property color cCyan: "#7dcfff"
    readonly property color cPurple: "#bb9af7"
    readonly property color cGreen: "#9ece6a"
    readonly property color cYellow: "#e0af68"
    readonly property color cOrange: "#ff9e64"
    readonly property color cRed: "#f7768e"

    readonly property string fMain: "Inter"
    readonly property string fIcon: "JetBrainsMono Nerd Font"

    property bool launcherOpen: false
    property bool powerOpen: false
    property bool idleInhibited: false
    property bool statsExpanded: false
    property string query: ""
    property int launcherIndex: 0
    property date now: new Date()
    property string wifiName: "…"
    property string weatherText: "--°C"
    property string kbLayout: "US"
    property int cpuUsage: 0
    property string memUsed: "0.0"
    property int tempC: 0
    property int diskPct: 0

    IpcHandler {
        target: "shell"
        function toggleLauncher(): void {
            root.toggleLauncher();
        }
        function togglePower(): void {
            root.togglePower();
        }
        function closeOverlays(): void {
            root.closeOverlays();
        }
    }

    function toggleLauncher() {
        powerOpen = false;
        launcherOpen = !launcherOpen;
        if (launcherOpen) {
            query = "";
            launcherIndex = 0;
        }
    }

    function togglePower() {
        launcherOpen = false;
        powerOpen = !powerOpen;
    }

    function closeOverlays() {
        launcherOpen = false;
        powerOpen = false;
    }

    function run(cmd) {
        Quickshell.execDetached(cmd);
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

    function launchEntry(entry) {
        if (!entry)
            return;
        launcherOpen = false;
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

    PwObjectTracker {
        id: pwTracker
        objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource]
    }

    readonly property var player: {
        const ps = Mpris.players.values;
        if (!ps || ps.length === 0)
            return null;
        for (let i = 0; i < ps.length; i++) {
            if (ps[i] && ps[i].isPlaying)
                return ps[i];
        }
        return ps[0];
    }

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property int volumePct: sink && sink.audio ? Math.round(sink.audio.volume * 100) : 0
    readonly property bool audioMuted: sink && sink.audio ? sink.audio.muted : false

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    Process {
        id: sysProc
        command: ["bash", Quickshell.shellPath("sysinfo.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                if (lines.length >= 4) {
                    root.cpuUsage = parseInt(lines[0]) || 0;
                    root.memUsed = lines[1] || "0.0";
                    root.tempC = parseInt(lines[2]) || 0;
                    root.diskPct = parseInt(lines[3]) || 0;
                }
            }
        }
    }
    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!sysProc.running)
            sysProc.running = true
    }

    Process {
        id: netProc
        command: ["sh", "-c", "nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev | awk -F: '$2==\"wifi\" && $3==\"connected\" {print $4; exit}'"]
        stdout: StdioCollector {
            onStreamFinished: root.wifiName = text.trim() || "LAN"
        }
    }
    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!netProc.running)
            netProc.running = true
    }

    Process {
        id: weatherProc
        command: ["sh", "-c", "curl -fsS --max-time 5 'https://wttr.in/?format=%t' 2>/dev/null || true"]
        stdout: StdioCollector {
            onStreamFinished: root.weatherText = text.trim() || "--°C"
        }
    }
    Timer {
        interval: 1800000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!weatherProc.running)
            weatherProc.running = true
    }

    Process {
        id: kbProc
        command: ["sh", "-c", "hyprctl devices 2>/dev/null | awk -F': ' '/active keymap:/ {print toupper(substr($2,1,2)); exit}'"]
        stdout: StdioCollector {
            onStreamFinished: root.kbLayout = text.trim() || "US"
        }
    }
    Timer {
        interval: 1500
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!kbProc.running)
            kbProc.running = true
    }

    function activeTitleFor(mon) {
        if (!mon || !mon.activeWorkspace)
            return "Desktop";
        const ws = mon.activeWorkspace;
        const ts = Hyprland.toplevels.values;
        let fallback = "";
        for (let i = 0; i < ts.length; i++) {
            const t = ts[i];
            if (t && t.workspace && t.workspace.id === ws.id) {
                if (t.activated)
                    return t.title || "Desktop";
                fallback = t.title || fallback;
            }
        }
        if (fallback.length > 0)
            return fallback;
        return "Desktop";
    }

    readonly property var powerActions: [
        { label: "Logout", icon: "system-log-out", color: "#ff9e64", cmd: ["sh", "-c", "hyprctl dispatch 'hl.dsp.exit()'"] },
        { label: "Suspend", icon: "system-suspend", color: "#7dcfff", cmd: ["systemctl", "suspend"] },
        { label: "Reboot", icon: "system-reboot", color: "#7aa2f7", cmd: ["systemctl", "reboot"] },
        { label: "Power Off", icon: "system-shutdown", color: "#f7768e", cmd: ["systemctl", "poweroff"] }
    ]

    Variants {
        model: Quickshell.screens
        delegate: Component {
            PanelWindow {
                id: bar
                required property var modelData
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

                readonly property var hyprMonitor: Hyprland.monitorFor(modelData)

                IdleInhibitor {
                    window: bar
                    enabled: root.idleInhibited
                }

                Rectangle {
                    id: leftIsland
                    anchors.left: parent.left
                    anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    height: 36
                    width: leftRow.implicitWidth + 14
                    radius: 16
                    color: Qt.rgba(26 / 255, 27 / 255, 38 / 255, 0.82)
                    border.width: 1
                    border.color: Qt.rgba(122 / 255, 162 / 255, 247 / 255, 0.22)

                    RowLayout {
                        id: leftRow
                        anchors.centerIn: parent
                        spacing: 3

                        Rectangle {
                            id: launcherBtn
                            implicitWidth: 34
                            implicitHeight: 28
                            radius: 11
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0.0; color: root.cBlue }
                                GradientStop { position: 1.0; color: root.cPurple }
                            }
                            Text {
                                anchors.centerIn: parent
                                text: "󰍉"
                                color: "#16161e"
                                font.family: root.fIcon
                                font.pixelSize: 16
                            }
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.toggleLauncher()
                            }
                        }

                        // Workspaces 1..5
                        Repeater {
                            model: [1, 2, 3, 4, 5]
                            delegate: Rectangle {
                                id: wsBtn
                                required property int modelData
                                readonly property var wsObj: Hyprland.workspaces.values.find(w => w.id === modelData)
                                readonly property bool active: !!(bar.hyprMonitor && bar.hyprMonitor.activeWorkspace && bar.hyprMonitor.activeWorkspace.id === modelData)
                                readonly property bool urgent: !!(wsObj && wsObj.urgent)
                                implicitWidth: active ? 36 : 28
                                implicitHeight: 26
                                radius: 9
                                color: wsMouse.containsMouse && !active ? Qt.rgba(41 / 255, 46 / 255, 66 / 255, 0.9) : "transparent"
                                Behavior on implicitWidth { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    visible: wsBtn.active
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0.0; color: root.cBlue }
                                        GradientStop { position: 1.0; color: root.cPurple }
                                    }
                                }
                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    visible: wsBtn.urgent && !wsBtn.active
                                    color: Qt.rgba(247 / 255, 118 / 255, 142 / 255, 0.18)
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: wsBtn.modelData
                                    color: wsBtn.active ? "#16161e" : wsBtn.urgent ? root.cRed : wsBtn.wsObj ? root.cFgDim : root.cMuted
                                    font.family: root.fMain
                                    font.pixelSize: 13
                                    font.weight: wsBtn.active ? Font.Bold : Font.DemiBold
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

                        // Active window title
                        Text {
                            Layout.leftMargin: 7
                            Layout.rightMargin: 7
                            Layout.maximumWidth: 300
                            text: root.activeTitleFor(bar.hyprMonitor)
                            elide: Text.ElideRight
                            color: root.cFgDim
                            font.family: root.fMain
                            font.pixelSize: 13
                            font.weight: Font.Medium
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
                    color: Qt.rgba(26 / 255, 27 / 255, 38 / 255, 0.82)
                    border.width: 1
                    border.color: Qt.rgba(122 / 255, 162 / 255, 247 / 255, 0.22)

                    RowLayout {
                        id: rightRow
                        anchors.centerIn: parent
                        spacing: 2

                        // Idle inhibitor
                        Rectangle {
                            implicitWidth: 28
                            implicitHeight: 28
                            radius: 9
                            color: root.idleInhibited ? Qt.rgba(158 / 255, 206 / 255, 106 / 255, 0.13) : (idleMouse.containsMouse ? Qt.rgba(41 / 255, 46 / 255, 66 / 255, 0.65) : "transparent")
                            Text {
                                anchors.centerIn: parent
                                text: root.idleInhibited ? "" : ""
                                color: root.idleInhibited ? root.cGreen : root.cMuted
                                font.family: root.fIcon
                                font.pixelSize: 14
                            }
                            MouseArea {
                                id: idleMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.idleInhibited = !root.idleInhibited
                            }
                        }

                        // Tray
                        RowLayout {
                            visible: SystemTray.items.values.length > 0
                            spacing: 7
                            Layout.leftMargin: 4
                            Layout.rightMargin: 4
                            Repeater {
                                model: SystemTray.items.values
                                delegate: Item {
                                    id: trayItem
                                    required property var modelData
                                    implicitWidth: 18
                                    implicitHeight: 18
                                    IconImage {
                                        anchors.fill: parent
                                        source: trayItem.modelData.icon
                                        implicitSize: 16
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                        onClicked: mouse => {
                                            if (mouse.button === Qt.LeftButton)
                                                trayItem.modelData.activate();
                                            else
                                                trayItem.modelData.secondaryActivate();
                                        }
                                    }
                                }
                            }
                        }

                        // System stats with hover drawer
                        Rectangle {
                            id: sysBox
                            implicitWidth: sysRow.implicitWidth + 16
                            implicitHeight: 28
                            radius: 9
                            color: root.statsExpanded || sysMouse.containsMouse ? Qt.rgba(41 / 255, 46 / 255, 66 / 255, 0.8) : Qt.rgba(41 / 255, 46 / 255, 66 / 255, 0.42)

                            RowLayout {
                                id: sysRow
                                anchors.centerIn: parent
                                spacing: 10

                                RowLayout {
                                    spacing: 10
                                    visible: root.statsExpanded
                                    opacity: root.statsExpanded ? 1 : 0
                                    Behavior on opacity { NumberAnimation { duration: 140 } }
                                    Row {
                                        spacing: 4
                                        Text { text: "󰻠"; color: root.cGreen; font.family: root.fIcon; font.pixelSize: 12 }
                                        Text { text: root.cpuUsage + "%"; color: root.cGreen; font.family: root.fMain; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }
                                    Row {
                                        spacing: 4
                                        Text { text: "󰍛"; color: root.cBlue; font.family: root.fIcon; font.pixelSize: 12 }
                                        Text { text: root.memUsed + "G"; color: root.cBlue; font.family: root.fMain; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }
                                    Row {
                                        spacing: 4
                                        Text { text: ""; color: root.cYellow; font.family: root.fIcon; font.pixelSize: 12 }
                                        Text { text: root.tempC + "°C"; color: root.cYellow; font.family: root.fMain; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }
                                    Row {
                                        spacing: 4
                                        Text { text: ""; color: root.cPurple; font.family: root.fIcon; font.pixelSize: 12 }
                                        Text { text: root.diskPct + "%"; color: root.cPurple; font.family: root.fMain; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }
                                }

                                Text {
                                    text: "󰒓"
                                    color: root.cCyan
                                    font.family: root.fIcon
                                    font.pixelSize: 15
                                }
                            }

                            MouseArea {
                                id: sysMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: root.statsExpanded = true
                                onExited: root.statsExpanded = false
                                onClicked: Quickshell.execDetached(["ghostty", "-e", "btop"])
                            }
                        }

                        // Network
                        Rectangle {
                            implicitWidth: netRow.implicitWidth + 16
                            implicitHeight: 28
                            radius: 9
                            color: netMouse.containsMouse ? Qt.rgba(41 / 255, 46 / 255, 66 / 255, 0.65) : "transparent"
                            Row {
                                id: netRow
                                anchors.centerIn: parent
                                spacing: 6
                                Text { text: ""; color: root.cCyan; font.family: root.fIcon; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: root.wifiName; color: root.cCyan; font.family: root.fMain; font.pixelSize: 13; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
                            }
                            MouseArea { id: netMouse; anchors.fill: parent; hoverEnabled: true }
                        }

                        // Volume
                        Rectangle {
                            implicitWidth: volRow.implicitWidth + 16
                            implicitHeight: 28
                            radius: 9
                            color: volMouse.containsMouse ? Qt.rgba(41 / 255, 46 / 255, 66 / 255, 0.65) : "transparent"
                            Row {
                                id: volRow
                                anchors.centerIn: parent
                                spacing: 6
                                Text {
                                    text: root.audioMuted ? "" : (root.volumePct < 40 ? "" : "")
                                    color: root.audioMuted ? root.cMuted : root.cFg
                                    font.family: root.fIcon
                                    font.pixelSize: 13
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                Text {
                                    text: root.audioMuted ? "muted" : root.volumePct + "%"
                                    color: root.audioMuted ? root.cMuted : root.cFg
                                    font.family: root.fMain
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
                                    if (root.sink && root.sink.audio) {
                                        const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
                                        root.sink.audio.volume = Math.max(0, Math.min(1, root.sink.audio.volume + step));
                                    }
                                }
                            }
                        }

                        // Keyboard layout
                        Rectangle {
                            implicitWidth: kbRow.implicitWidth + 16
                            implicitHeight: 28
                            radius: 9
                            color: "transparent"
                            Row {
                                id: kbRow
                                anchors.centerIn: parent
                                spacing: 6
                                Text { text: ""; color: root.kbLayout === "RU" ? root.cPurple : root.cBlue; font.family: root.fIcon; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: root.kbLayout; color: root.kbLayout === "RU" ? root.cPurple : root.cBlue; font.family: root.fMain; font.pixelSize: 13; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
                            }
                        }

                        // Weather
                        Rectangle {
                            implicitWidth: weatherRow.implicitWidth + 16
                            implicitHeight: 28
                            radius: 9
                            color: "transparent"
                            Row {
                                id: weatherRow
                                anchors.centerIn: parent
                                spacing: 6
                                Text { text: ""; color: root.cCyan; font.family: root.fIcon; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: root.weatherText; color: root.cCyan; font.family: root.fMain; font.pixelSize: 13; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
                            }
                        }

                        // Clock
                        Rectangle {
                            implicitWidth: clockRow.implicitWidth + 16
                            implicitHeight: 28
                            radius: 9
                            color: clockMouse.containsMouse ? Qt.rgba(41 / 255, 46 / 255, 66 / 255, 0.65) : "transparent"
                            Row {
                                id: clockRow
                                anchors.centerIn: parent
                                spacing: 9
                                Row {
                                    spacing: 6
                                    Text { text: ""; color: root.cCyan; font.family: root.fIcon; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                                    Text { text: Qt.formatTime(root.now, "HH:mm"); color: root.cCyan; font.family: root.fMain; font.pixelSize: 13; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
                                }
                                Row {
                                    spacing: 6
                                    Text { text: ""; color: root.cCyan; font.family: root.fIcon; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                                    Text { text: Qt.formatDate(root.now, "ddd dd MMM"); color: root.cCyan; font.family: root.fMain; font.pixelSize: 13; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
                                }
                            }
                            MouseArea {
                                id: clockMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached(["gsimplecal"])
                            }
                        }

                        // Power
                        Rectangle {
                            implicitWidth: 28
                            implicitHeight: 28
                            radius: 9
                            color: powerMouse.containsMouse ? Qt.rgba(247 / 255, 118 / 255, 142 / 255, 0.16) : "transparent"
                            Text {
                                anchors.centerIn: parent
                                text: ""
                                color: powerMouse.containsMouse ? root.cOrange : root.cRed
                                font.family: root.fIcon
                                font.pixelSize: 14
                            }
                            MouseArea {
                                id: powerMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.togglePower()
                            }
                        }
                    }
                }

                Rectangle {
                    id: mediaIsland
                    visible: root.player !== null
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    height: 36
                    width: mediaRow.implicitWidth + 18
                    radius: 16
                    color: Qt.rgba(26 / 255, 27 / 255, 38 / 255, 0.82)
                    border.width: 1
                    border.color: Qt.rgba(122 / 255, 162 / 255, 247 / 255, 0.22)

                    RowLayout {
                        id: mediaRow
                        anchors.centerIn: parent
                        spacing: 2

                        Rectangle {
                            implicitWidth: 26
                            implicitHeight: 26
                            radius: 8
                            color: prevMouse.containsMouse ? Qt.rgba(122 / 255, 162 / 255, 247 / 255, 0.15) : "transparent"
                            Text { anchors.centerIn: parent; text: ""; color: root.cBlue; font.family: root.fIcon; font.pixelSize: 11 }
                            MouseArea {
                                id: prevMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (root.player && root.player.canGoPrevious) root.player.previous()
                            }
                        }

                        Rectangle {
                            implicitWidth: playRow.implicitWidth + 16
                            implicitHeight: 26
                            radius: 8
                            color: playMouse.containsMouse ? Qt.rgba(41 / 255, 46 / 255, 66 / 255, 0.7) : "transparent"
                            Row {
                                id: playRow
                                anchors.centerIn: parent
                                spacing: 7
                                Text {
                                    text: root.player && root.player.isPlaying ? "" : ""
                                    color: root.cFg
                                    font.family: root.fIcon
                                    font.pixelSize: 11
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                Text {
                                    text: {
                                        if (!root.player)
                                            return "";
                                        const title = root.player.trackTitle || "Unknown Title";
                                        const artist = root.player.trackArtist || "";
                                        return artist ? (title + "  ·  " + artist) : title;
                                    }
                                    color: root.player && root.player.isPlaying ? root.cFg : root.cMuted
                                    font.family: root.fMain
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
                                onClicked: if (root.player && root.player.canTogglePlaying) root.player.togglePlaying()
                            }
                        }

                        Rectangle {
                            implicitWidth: 26
                            implicitHeight: 26
                            radius: 8
                            color: nextMouse.containsMouse ? Qt.rgba(122 / 255, 162 / 255, 247 / 255, 0.15) : "transparent"
                            Text { anchors.centerIn: parent; text: ""; color: root.cBlue; font.family: root.fIcon; font.pixelSize: 11 }
                            MouseArea {
                                id: nextMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (root.player && root.player.canGoNext) root.player.next()
                            }
                        }
                    }
                }
            }
        }
    }

    PanelWindow {
        id: launcherOverlay
        visible: root.launcherOpen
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
        WlrLayershell.keyboardFocus: root.launcherOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Connections {
            target: root
            function onLauncherOpenChanged() {
                if (root.launcherOpen) {
                    searchInput.text = "";
                    root.query = "";
                    root.launcherIndex = 0;
                    Qt.callLater(() => searchInput.forceActiveFocus());
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(13 / 255, 14 / 255, 22 / 255, 0.45)
            MouseArea {
                anchors.fill: parent
                onClicked: root.closeOverlays()
            }
        }

        Rectangle {
            id: launcherCard
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: 620
            height: 24 + 44 + 14 + Math.max(1, root.filteredApps.length) * 44 + 16
            radius: 20
            color: Qt.rgba(26 / 255, 27 / 255, 38 / 255, 0.94)
            border.width: 1
            border.color: Qt.rgba(122 / 255, 162 / 255, 247 / 255, 0.24)

            // Consume clicks on the card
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
                        color: root.cBlue
                        font.family: root.fIcon
                        font.pixelSize: 20
                    }
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
                        TextInput {
                            id: searchInput
                            anchors.fill: parent
                            verticalAlignment: TextInput.AlignVCenter
                            color: root.cFg
                            selectionColor: root.cBlue
                            selectedTextColor: "#16161e"
                            font.family: root.fMain
                            font.pixelSize: 18
                            font.weight: Font.Medium
                            clip: true
                            onTextChanged: {
                                root.query = text;
                                root.launcherIndex = 0;
                            }
                            Keys.onEscapePressed: root.closeOverlays()
                            Keys.onDownPressed: root.moveSelection(1)
                            Keys.onUpPressed: root.moveSelection(-1)
                            Keys.onReturnPressed: root.launchEntry(root.filteredApps[root.launcherIndex])
                            Keys.onEnterPressed: root.launchEntry(root.filteredApps[root.launcherIndex])
                            Keys.onTabPressed: root.moveSelection(1)
                            Keys.onBacktabPressed: root.moveSelection(-1)
                        }
                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            visible: searchInput.text.length === 0
                            text: "Search apps…"
                            color: root.cMuted
                            font.family: root.fMain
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
                    Layout.preferredHeight: Math.max(44, root.filteredApps.length * 44)

                    Text {
                        anchors.centerIn: parent
                        visible: root.filteredApps.length === 0
                        text: "No results"
                        color: root.cMuted
                        font.family: root.fMain
                        font.pixelSize: 14
                    }

                    Column {
                        id: resultsColumn
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        spacing: 0

                        Repeater {
                            model: root.filteredApps
                            delegate: Rectangle {
                                id: resultRow
                                required property var modelData
                                required property int index
                                width: resultsColumn.width
                                height: 44
                                radius: 10
                                color: index === root.launcherIndex ? Qt.rgba(40 / 255, 52 / 255, 87 / 255, 0.95) : (rowMouse.containsMouse ? Qt.rgba(41 / 255, 46 / 255, 66 / 255, 0.5) : "transparent")
                                border.width: 1
                                border.color: index === root.launcherIndex ? Qt.rgba(122 / 255, 162 / 255, 247 / 255, 0.25) : "transparent"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12
                                    spacing: 12

                                    IconImage {
                                        implicitWidth: 24
                                        implicitHeight: 24
                                        source: root.resolveIcon(resultRow.modelData.icon)
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: resultRow.modelData.name
                                        color: root.cFg
                                        font.family: root.fMain
                                        font.pixelSize: 15
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        visible: text.length > 0 && width > 0
                                        text: resultRow.modelData.genericName || ""
                                        color: root.cMuted
                                        font.family: root.fMain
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
                                    onEntered: root.launcherIndex = index
                                    onClicked: root.launchEntry(resultRow.modelData)
                                }
                            }
                        }
                    }
                }
            }
        }

    }

    PanelWindow {
        id: powerOverlay
        visible: root.powerOpen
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
        WlrLayershell.keyboardFocus: root.powerOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(13 / 255, 14 / 255, 22 / 255, 0.45)
            MouseArea {
                anchors.fill: parent
                onClicked: root.closeOverlays()
            }
        }

        Rectangle {
            id: powerCard
            anchors.centerIn: parent
            width: powerRow.implicitWidth + 48
            height: powerRow.implicitHeight + 48
            radius: 22
            color: Qt.rgba(26 / 255, 27 / 255, 38 / 255, 0.94)
            border.width: 1
            border.color: Qt.rgba(122 / 255, 162 / 255, 247 / 255, 0.24)

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }

            RowLayout {
                id: powerRow
                anchors.centerIn: parent
                spacing: 12

                Repeater {
                    model: root.powerActions
                    delegate: Rectangle {
                        id: actionBtn
                        required property var modelData
                        width: 108
                        height: 112
                        radius: 16
                        color: actionMouse.hovered ? Qt.rgba(40 / 255, 52 / 255, 87 / 255, 0.95) : Qt.rgba(31 / 255, 35 / 255, 53 / 255, 0.65)
                        border.width: 1
                        border.color: actionMouse.hovered ? Qt.rgba(122 / 255, 162 / 255, 247 / 255, 0.65) : Qt.rgba(59 / 255, 66 / 255, 97 / 255, 0.85)
                        Behavior on color { ColorAnimation { duration: 150 } }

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
                                color: actionMouse.hovered ? "#ffffff" : root.cFg
                                font.family: root.fMain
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
                                root.powerOpen = false;
                                Quickshell.execDetached(actionBtn.modelData.cmd);
                            }
                        }
                    }
                }
            }
        }

        Item {
            anchors.fill: parent
            focus: root.powerOpen
            Keys.onEscapePressed: root.closeOverlays()
        }
    }
}
