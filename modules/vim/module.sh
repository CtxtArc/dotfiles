# shellcheck shell=bash disable=SC2034,SC2088
DESC="~/.vimrc + catppuccin mocha colorscheme"
DEFAULT=1
DEPS_pacman=(vim)
DEPS_apt=(vim)
DEPS_dnf=(vim-enhanced)
DEPS_zypper=(vim)
DEPS_brew=(vim)

module_install() {
    local here="$DOTFILES_DIR/modules/vim"
    link "$here/vimrc" "$HOME/.vimrc"
    link "$here/colors/catppuccin_mocha.vim" "$HOME/.vim/colors/catppuccin_mocha.vim"
    # persistent undo lives here instead of littering every folder with .un~ files
    [[ $MODE == install ]] && run mkdir -p "$HOME/.vim/undo"
    return 0
}
