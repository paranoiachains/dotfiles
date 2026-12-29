#!/usr/bin/env zsh

typeset -g ZINIT_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/zinit/zinit.git"

zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'

if [[ ! -r "$ZINIT_HOME/zinit.zsh" ]]; then
    if command -v git >/dev/null 2>&1; then
        mkdir -p -- "${ZINIT_HOME:h}"
        git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
    else
        print -u2 "zsh: git is required to install zinit"
    fi
fi

if [[ -r "$ZINIT_HOME/zinit.zsh" ]]; then
    source "$ZINIT_HOME/zinit.zsh"
fi

if command -v zinit >/dev/null 2>&1; then
    zinit ice depth=1
    export ZVM_SYSTEM_CLIPBOARD_ENABLED=true

    function zvm_config {
        local normal_cursor insert_cursor visual_cursor visual_line_cursor oppend_cursor

        normal_cursor="$(zvm_cursor_style "$ZVM_NORMAL_MODE_CURSOR")"
        insert_cursor="$(zvm_cursor_style "$ZVM_INSERT_MODE_CURSOR")"
        visual_cursor="$(zvm_cursor_style "$ZVM_VISUAL_MODE_CURSOR")"
        visual_line_cursor="$(zvm_cursor_style "$ZVM_VISUAL_LINE_MODE_CURSOR")"
        oppend_cursor="$(zvm_cursor_style "$ZVM_OPPEND_MODE_CURSOR")"

        ZVM_NORMAL_MODE_CURSOR="${normal_cursor}"$'\e\e]12;#c0caf5\a'
        ZVM_INSERT_MODE_CURSOR="${insert_cursor}"$'\e\e]12;#c0caf5\a'
        ZVM_VISUAL_MODE_CURSOR="${visual_cursor}"$'\e\e]12;#c0caf5\a'
        ZVM_VISUAL_LINE_MODE_CURSOR="${visual_line_cursor}"$'\e\e]12;#c0caf5\a'
        ZVM_OPPEND_MODE_CURSOR="${oppend_cursor}"$'\e\e]12;#c0caf5\a'

        ZVM_VI_HIGHLIGHT_BACKGROUND="#283457"
        ZVM_VI_HIGHLIGHT_FOREGROUND="#c0caf5"
    }

    zinit light jeffreytse/zsh-vi-mode

    zinit light zdharma-continuum/fast-syntax-highlighting

    zinit ice wait lucid
    zinit light zsh-users/zsh-autosuggestions

    zinit ice wait lucid
    zinit light hlissner/zsh-autopair
fi

# TokyoNight theme for fast-syntax-highlighting. On first load (or after
# clearing the cache) default to Night; use `fast-theme XDG:tokyonight-storm`
# to switch permanently, or `fast-theme -t XDG:tokyonight-night` to preview.
if (( $+functions[fast-theme] )) \
    && [[ ! -e "$FAST_WORK_DIR/current_theme.zsh" ]] \
    && [[ -r "${XDG_CONFIG_HOME:-$HOME/.config}/fsh/tokyonight-night.ini" ]]; then
    fast-theme -q "${XDG_CONFIG_HOME:-$HOME/.config}/fsh/tokyonight-night.ini"
fi

export STARSHIP_CONFIG="$XDG_CONFIG_HOME/starship/starship.toml"

if command -v starship >/dev/null 2>&1; then
    eval "$(starship init zsh)"
fi

if command -v fzf >/dev/null 2>&1; then
    source <(fzf --zsh)
fi

function lg() {
    local newdir_file="${LAZYGIT_NEW_DIR_FILE:-$HOME/.lazygit/newdir}"

    export LAZYGIT_NEW_DIR_FILE="$newdir_file"

    lazygit "$@"

    if [[ -f "$newdir_file" ]]; then
        cd -- "$(cat "$newdir_file")" || return
        rm -f -- "$newdir_file"
    fi
}

[[ -r "$XDG_CONFIG_HOME/zsh/private.zsh" ]] && source "$XDG_CONFIG_HOME/zsh/private.zsh"
[[ -r "$XDG_CONFIG_HOME/zsh/aliases.zsh" ]] && source "$XDG_CONFIG_HOME/zsh/aliases.zsh"
[[ -r "$XDG_CONFIG_HOME/zsh/exports.zsh" ]] && source "$XDG_CONFIG_HOME/zsh/exports.zsh"

function proxy {
    local action="${1:-}"
    local proxy_url="${2:-}"

    case "$action" in
    enable)
        if [[ -z "$proxy_url" ]]; then
            print -u2 "usage: proxy enable host:port"
            return 2
        fi

        [[ "$proxy_url" == *://* ]] || proxy_url="http://$proxy_url"

        export HTTP_PROXY="$proxy_url"
        export HTTPS_PROXY="$proxy_url"
        export ALL_PROXY="$proxy_url"

        echo "enabled $proxy_url proxy"
        ;;

    disable)
        unset HTTP_PROXY HTTPS_PROXY ALL_PROXY http_proxy https_proxy

        echo "disabled proxy"
        ;;
    *)
        print -u2 "usage: proxy enable host:port|disable"
        return 2
        ;;
    esac
}

function ssh {
    if [[ -n "${SSH_PROXY:-}" ]]; then
        command ssh -o "ProxyCommand=nc -X 5 -x $SSH_PROXY %h %p" "$@"
    else
        command ssh "$@"
    fi
}

autoload -Uz compinit
compinit

export EDITOR="${EDITOR:-nvim}"
export VISUAL="${VISUAL:-$EDITOR}"
export PAGER="${PAGER:-less}"

export NO_PROXY=localhost,127.0.0.1

if command -v systemd-detect-virt &>/dev/null && systemd-detect-virt --quiet; then
    export PHYSICAL_OR_VIRTUAL="virt"
else
    export PHYSICAL_OR_VIRTUAL="phys"
fi

export UV_SYSTEM_CERTS=true

export KEYTIMEOUT=1
