# shellcheck shell=bash disable=SC2034
DESC="Neovim (>= 0.11): lazy.nvim, LSP (clangd, rust-analyzer), telescope, oil, catppuccin"
DEFAULT=1
DEPS_pacman=(neovim git gcc make unzip curl ripgrep)
DEPS_apt=(neovim git build-essential unzip curl ripgrep)
DEPS_dnf=(neovim git gcc make unzip curl ripgrep)
DEPS_zypper=(neovim git gcc make unzip curl ripgrep)
DEPS_brew=(neovim ripgrep)

NVIM_DIRS=(
    "$HOME/.local/share/nvim"
    "$HOME/.local/state/nvim"
    "$HOME/.cache/nvim"
)

module_install() {
    local src="$DOTFILES_DIR/modules/nvim/config" dst="$HOME/.config/nvim" d

    # Switching from another config: also move its plugins/state away,
    # otherwise lazy.nvim inherits a stale plugin tree.
    if [[ $MODE == install ]] && [[ -e $dst || -L $dst ]] && ! is_ours "$dst"; then
        for d in "${NVIM_DIRS[@]}"; do backup "$d"; done
    fi

    link "$src" "$dst"

    if [[ $MODE == install ]]; then
        if command -v nvim >/dev/null 2>&1; then
            if ! nvim --headless -c 'if !has("nvim-0.11") | cquit | endif' -c 'qa' >/dev/null 2>&1; then
                warn "this config needs Neovim >= 0.11 ($(nvim --version | head -1) found)"
            fi
            info "first launch of nvim installs the plugins (lazy.nvim) and LSP servers (mason)"
        else
            warn "nvim is not installed (use --deps)"
        fi
    fi
    return 0
}

module_uninstall() {
    module_install   # removes the link and restores ~/.config/nvim
    local d
    for d in "${NVIM_DIRS[@]}"; do restore_latest "$d"; done
}
