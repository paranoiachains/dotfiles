//@ pragma IconTheme Papirus-Dark

import QtQuick
import Quickshell
import Quickshell.Io
import "components"

ShellRoot {
    id: root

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
        powerOverlay.close();
        searchOverlay.toggle();
    }

    function togglePower() {
        searchOverlay.close();
        powerOverlay.toggle();
    }

    function closeOverlays() {
        searchOverlay.close();
        powerOverlay.close();
    }

    MonitorState {
        id: monitorState
    }

    Variants {
        model: Quickshell.screens

        delegate: Component {
            TopBar {
                state: monitorState
                onLauncherRequested: root.toggleLauncher()
                onPowerRequested: root.togglePower()
            }
        }
    }

    SearchOverlay {
        id: searchOverlay
    }

    PowerOverlay {
        id: powerOverlay
    }
}




