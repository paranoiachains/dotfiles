import QtQuick

QtObject {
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

    function glassBg(alpha) {
        return Qt.rgba(26 / 255, 27 / 255, 38 / 255, alpha);
    }

    function glassBorder(alpha) {
        return Qt.rgba(122 / 255, 162 / 255, 247 / 255, alpha);
    }

    function hoverTint(alpha) {
        return Qt.rgba(41 / 255, 46 / 255, 66 / 255, alpha);
    }

    function activeTint(alpha) {
        return Qt.rgba(40 / 255, 52 / 255, 87 / 255, alpha);
    }
}
