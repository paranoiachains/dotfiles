#!/usr/bin/env zsh
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'

setopt extended_glob

typeset -U path PATH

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
if [[ -n "$ZDOTDIR/.zcompdump"(#qN.mh+24) ]]; then
    compinit
    zcompile "$ZDOTDIR/.zcompdump"
else
    compinit -C
fi

export EDITOR="${EDITOR:-nvim}"
export VISUAL="${VISUAL:-$EDITOR}"
export PAGER="${PAGER:-less}"

export NO_PROXY=localhost,127.0.0.1

if command -v systemd-detect-virt &>/dev/null && systemd-detect-virt --quiet; then
    export PHYSICAL_OR_VIRTUAL="virt"
    export STARSHIP_SHOW_HOSTNAME=1
else
    export PHYSICAL_OR_VIRTUAL="phys"
    unset STARSHIP_SHOW_HOSTNAME
fi

export UV_SYSTEM_CERTS=true

export KEYTIMEOUT=1

export PLUGINS_DIR="${PLUGINS_DIR:-$HOME/.local/share/zsh}"

typeset -ga ZSH_PLUGINS=(
    "jeffreytse/zsh-vi-mode:zsh-vi-mode.plugin.zsh"
    "zsh-users/zsh-autosuggestions:zsh-autosuggestions.zsh"
    "zsh-users/zsh-syntax-highlighting:zsh-syntax-highlighting.zsh"
)

for _spec in "${ZSH_PLUGINS[@]}"; do
    _repo="${_spec%%:*}"
    _entry="${_spec#*:}"
    if [[ -r "$PLUGINS_DIR/${_repo#*/}/$_entry" ]]; then
        source "$PLUGINS_DIR/${_repo#*/}/$_entry"
    fi
done
unset _spec _repo _entry

install-zsh-plugins() {
    local spec repo dir
    mkdir -p "$PLUGINS_DIR" || return
    for spec in "${ZSH_PLUGINS[@]}"; do
        repo="${spec%%:*}"
        dir="$PLUGINS_DIR/${repo#*/}"
        if [[ -d "$dir/.git" ]]; then
            git -C "$dir" pull --ff-only || return
        else
            git clone --depth 1 "https://github.com/$repo.git" "$dir" || return
        fi
    done
}
