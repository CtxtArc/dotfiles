# shellcheck shell=bash disable=SC2034
DESC="Wallpapers, linked as ~/Pictures/wallpapers"
DEFAULT=0

module_install() {
    local pictures
    pictures=$(xdg-user-dir PICTURES 2>/dev/null) || true
    [[ -n $pictures && $pictures != "$HOME" ]] || pictures="$HOME/Pictures"
    link "$DOTFILES_DIR/modules/wallpapers/images" "$pictures/wallpapers"
}
