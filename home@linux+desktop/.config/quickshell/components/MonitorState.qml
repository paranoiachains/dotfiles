import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Item {
    id: root

    visible: false
    width: 0
    height: 0

    property date now: new Date()
    property int cpuUsage: 0
    property string memUsed: "0.0"
    property int tempC: 0
    property int diskPct: 0
    property string netKind: "off"
    property string netLabel: "…"
    property string weatherText: "--°C"
    property string kbLayout: "…"

    function shortLayout(raw) {
        if (!raw)
            return "?";
        const s = String(raw).trim().toLowerCase();
        if (s.startsWith("russian") || s === "ru")
            return "RU";
        if (s.startsWith("english") || s === "us" || s.startsWith("us"))
            return "EN";
        return s.slice(0, 2).toUpperCase();
    }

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
        command: ["bash", Quickshell.shellPath("netinfo.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                if (lines.length >= 2) {
                    root.netKind = lines[0].trim();
                    root.netLabel = lines[1].trim();
                } else {
                    root.netKind = "off";
                    root.netLabel = "Offline";
                }
            }
        }
    }

    Timer {
        interval: 4000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!netProc.running)
            netProc.running = true
    }

    Process {
        id: weatherProc
        command: ["sh", "-c", "curl -fsS --max-time 8 'https://wttr.in/?format=%t' 2>/dev/null || true"]
        stdout: StdioCollector {
            onStreamFinished: {
                const value = text.trim();
                if (value.length > 0)
                    root.weatherText = value;
            }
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
        id: layoutProc
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    const kbs = data.keyboards || [];
                    const main = kbs.find(k => k && k.main) || kbs[0];
                    if (main)
                        root.kbLayout = root.shortLayout(main.active_keymap || main.layout || "");
                } catch (e) {
                    // Ignore transient hyprctl output while Hyprland is reloading.
                }
            }
        }
    }

    Timer {
        interval: 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!layoutProc.running)
            layoutProc.running = true
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (!event || event.name !== "activelayout")
                return;
            const parts = event.parse(2);
            if (parts && parts.length > 1)
                root.kbLayout = root.shortLayout(parts[1]);
        }
    }
}
