# shellcheck shell=bash disable=SC2034
DESC="tmux config (prefix C-a, status bar on top), AZERTY or QWERTY bindings"
DEFAULT=1
DEPS_pacman=(tmux)
DEPS_apt=(tmux)
DEPS_dnf=(tmux)
DEPS_zypper=(tmux)
DEPS_brew=(tmux)

detect_layout() {
    local l=''
    if command -v localectl >/dev/null 2>&1; then
        l=$(localectl status 2>/dev/null | awk -F': *' '/X11 Layout|VC Keymap/ {print $2; exit}')
    fi
    if [[ -z $l ]] && command -v setxkbmap >/dev/null 2>&1; then
        l=$(setxkbmap -query 2>/dev/null | awk '/layout/ {print $2}')
    fi
    case $l in
        fr*|be*) echo azerty ;;
        *)       echo qwerty ;;
    esac
}

module_install() {
    local here="$DOTFILES_DIR/modules/tmux" conf="$HOME/.config/tmux"
    local layout=${TMUX_LAYOUT:-}

    if [[ $MODE == install && -z $layout ]]; then
        layout=$(detect_layout)
        if [[ -t 0 ]] && ! $ASSUME_YES; then
            local reply
            read -r -p "  keyboard layout for tmux bindings [azerty/qwerty] ($layout): " reply
            [[ $reply == azerty || $reply == qwerty ]] && layout=$reply
        fi
        info "using $layout bindings"
    fi

    # ~/.tmux.conf wins over ~/.config/tmux/tmux.conf: move it out of the way.
    if [[ $MODE == install ]] && [[ -e $HOME/.tmux.conf || -L $HOME/.tmux.conf ]]; then
        backup "$HOME/.tmux.conf"
    fi

    link "$here/tmux.conf" "$conf/tmux.conf"
    link "$here/keys-${layout:-qwerty}.conf" "$conf/keys.conf"
    if [[ $MODE == install ]] && ! command -v tmux >/dev/null 2>&1; then
        warn "tmux is not installed (use --deps)"
    fi
    return 0
}

module_uninstall() {
    module_install                     # removes the links in ~/.config/tmux
    restore_latest "$HOME/.tmux.conf"  # gives back the old ~/.tmux.conf, if any
}
