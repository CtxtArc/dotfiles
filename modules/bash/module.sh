# shellcheck shell=bash disable=SC2034,SC2088
DESC="~/.bashrc: prompt, history, aliases (machine-specific stuff goes in ~/.bashrc.local)"
DEFAULT=1
DEPS_pacman=(bash-completion)
DEPS_apt=(bash-completion)
DEPS_dnf=(bash-completion)
DEPS_zypper=(bash-completion)
DEPS_brew=(bash-completion@2)

module_install() {
    link "$DOTFILES_DIR/modules/bash/bashrc" "$HOME/.bashrc"
    if [[ $MODE == install && ! -e $HOME/.bashrc.local ]]; then
        info "tip: put machine-specific settings in ~/.bashrc.local (not tracked)"
    fi
}
