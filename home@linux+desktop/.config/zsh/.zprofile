if [ -z "${WAYLAND_DISPLAY:-}" ] && [ -z "${DISPLAY:-}" ] && command -v start-hyprland >/dev/null 2>&1; then
    case "$(tty 2>/dev/null)" in
    /dev/tty1)
        exec start-hyprland
        ;;
    esac
fi
