# shellcheck shell=bash disable=SC2034
DESC="JetBrainsMono Nerd Font (downloaded from the nerd-fonts release)"
DEFAULT=0
DEPS_pacman=(curl tar xz fontconfig)
DEPS_apt=(curl tar xz-utils fontconfig)
DEPS_dnf=(curl tar xz fontconfig)
DEPS_zypper=(curl tar xz fontconfig)
DEPS_brew=()

FONT_NAME=JetBrainsMono
FONT_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/${FONT_NAME}.tar.xz"

font_dir() {
    if [[ $(uname -s) == Darwin ]]; then
        echo "$HOME/Library/Fonts/${FONT_NAME}NerdFont"
    else
        echo "${XDG_DATA_HOME:-$HOME/.local/share}/fonts/${FONT_NAME}NerdFont"
    fi
}

refresh_cache() {
    if command -v fc-cache >/dev/null 2>&1; then
        run fc-cache -f "$(dirname "$(font_dir)")" >/dev/null && ok "font cache updated"
    fi
}

module_install() {
    local dest local_files tmp
    dest=$(font_dir)
    # Offline install: drop .ttf files in modules/fonts/files/ (git-ignored).
    local_files="$DOTFILES_DIR/modules/fonts/files"

    if compgen -G "$dest/*.ttf" >/dev/null; then
        ok "already installed in $(tilde "$dest") (delete it to reinstall)"
        return 0
    fi

    run mkdir -p "$dest"
    if compgen -G "$local_files/*.ttf" >/dev/null; then
        info "installing from $(tilde "$local_files")"
        run cp "$local_files"/*.ttf "$dest"/
    else
        command -v curl >/dev/null 2>&1 || { err "curl is required (use --deps)"; return 1; }
        info "downloading $FONT_URL"
        if $DRY_RUN; then
            run curl -fL "$FONT_URL" '|' tar -xJ -C "$dest" --wildcards '*.ttf'
        else
            tmp=$(mktemp -d)
            if ! curl -fL --progress-bar "$FONT_URL" -o "$tmp/font.tar.xz"; then
                rm -rf "$tmp"; err "download failed"; return 1
            fi
            tar -xJf "$tmp/font.tar.xz" -C "$dest" --wildcards '*.ttf' || { rm -rf "$tmp"; err "extraction failed"; return 1; }
            rm -rf "$tmp"
        fi
    fi
    ok "fonts installed in $(tilde "$dest")"
    refresh_cache
    info "set your terminal font to \"JetBrainsMono Nerd Font Mono\""
}

module_uninstall() {
    local dest
    dest=$(font_dir)
    if [[ -d $dest ]]; then
        run rm -rf -- "$dest"
        ok "removed $(tilde "$dest")"
        refresh_cache
    fi
}
