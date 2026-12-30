import QtQuick
import Quickshell
import Quickshell.Hyprland

Item {
    id: root

    property var monitor: null

    readonly property string windowTitle: activeTitleFor(monitor)

    implicitWidth: Math.min(titleText.implicitWidth, 300)
    implicitHeight: titleText.implicitHeight

    Theme { id: theme }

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

    Text {
        id: titleText
        width: Math.min(implicitWidth, 300)
        text: root.windowTitle
        elide: Text.ElideRight
        color: theme.cFgDim
        font.family: theme.fMain
        font.pixelSize: 13
        font.weight: Font.Medium
    }
}
