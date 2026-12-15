# shellcheck shell=bash
# Shared helpers for install.sh and modules/*/module.sh.
#
# Globals expected from install.sh:
#   DOTFILES_DIR  absolute path of the repo
#   MODE          install | uninstall
#   DRY_RUN       true | false
#   COPY          true | false   (copy files instead of symlinking)
#   ASSUME_YES    true | false   (never prompt)
#   BACKUP_DIR    where replaced files are moved (one per run)
#   BACKUP_ROOT   parent of all BACKUP_DIRs

# ---------------------------------------------------------------- output ---
if [[ -t 1 ]]; then
    C_RESET=$'\e[0m' C_BOLD=$'\e[1m' C_DIM=$'\e[2m'
    C_RED=$'\e[31m' C_GREEN=$'\e[32m' C_YELLOW=$'\e[33m' C_BLUE=$'\e[34m'
else
    C_RESET='' C_BOLD='' C_DIM='' C_RED='' C_GREEN='' C_YELLOW='' C_BLUE=''
fi

title() { printf '\n%s==> %s%s\n' "$C_BOLD$C_BLUE" "$*" "$C_RESET"; }
info()  { printf '  %s•%s %s\n' "$C_BLUE" "$C_RESET" "$*"; }
ok()    { printf '  %s✓%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn()  { printf '  %s!%s %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
err()   { printf '  %s✗%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; }
die()   { err "$*"; exit 1; }

# Pretty-print a path with $HOME shortened to ~
tilde() { printf '%s' "${1/#$HOME/\~}"; }

# Run a command, or just print it in dry-run mode.
run() {
    if $DRY_RUN; then
        printf '    %s[dry-run]%s %s\n' "$C_DIM" "$C_RESET" "$*"
    else
        "$@"
    fi
}

has() { command -v "$1" >/dev/null 2>&1; }

# Ask a yes/no question. $2 = default (y|n). Honours ASSUME_YES.
confirm() {
    local prompt=$1 default=${2:-n} reply
    if $ASSUME_YES || [[ ! -t 0 ]]; then
        [[ $default == y ]]; return
    fi
    if [[ $default == y ]]; then prompt+=" [Y/n] "; else prompt+=" [y/N] "; fi
    read -r -p "  $prompt" reply
    reply=${reply:-$default}
    [[ ${reply,,} == y* ]]
}

# ---------------------------------------------------------------- files ----

# True if $1 is a symlink that points somewhere inside the repo.
is_ours() {
    [[ -L $1 ]] || return 1
    local target
    target=$(readlink -f -- "$1" 2>/dev/null) || return 1
    [[ $target == "$DOTFILES_DIR"/* ]]
}

# Move an existing file/dir/symlink out of the way, into BACKUP_DIR,
# keeping its path relative to $HOME.
backup() {
    local path=$1
    [[ -e $path || -L $path ]] || return 0
    local rel=${path#"$HOME"/}
    local dest="$BACKUP_DIR/$rel"
    run mkdir -p -- "$(dirname -- "$dest")"
    run mv -- "$path" "$dest"
    info "backed up $(tilde "$path") → $(tilde "$dest")"
}

# Put back the most recent backup of $1, if any.
restore_latest() {
    local path=$1 rel=${1#"$HOME"/} dir
    [[ -d $BACKUP_ROOT ]] || return 0
    while IFS= read -r dir; do
        if [[ -e $dir/$rel || -L $dir/$rel ]]; then
            if [[ -e $path || -L $path ]]; then
                warn "$(tilde "$path") exists, backup left in $(tilde "$dir/$rel")"
                return 0
            fi
            run mkdir -p -- "$(dirname -- "$path")"
            run mv -- "$dir/$rel" "$path"
            ok "restored $(tilde "$path") from $(tilde "$dir")"
            return 0
        fi
    done < <(find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d | sort -r)
}

# link SRC DST
#   install:   make DST point to SRC (or copy with --copy), backing up
#              whatever was at DST before.
#   uninstall: remove DST if it is one of our symlinks, then restore the
#              latest backup of DST.
link() {
    local src=$1 dst=$2

    if [[ $MODE == uninstall ]]; then
        if is_ours "$dst"; then
            run rm -- "$dst"
            ok "removed $(tilde "$dst")"
            restore_latest "$dst"
        elif [[ -e $dst ]]; then
            warn "$(tilde "$dst") is not a symlink to this repo, left untouched"
        fi
        return 0
    fi

    [[ -e $src ]] || { err "missing source: $src"; return 1; }

    if [[ -L $dst && $(readlink -- "$dst") == "$src" ]]; then
        ok "$(tilde "$dst") already linked"
        return 0
    fi

    backup "$dst"
    run mkdir -p -- "$(dirname -- "$dst")"
    if $COPY; then
        run cp -R -- "$src" "$dst"
        ok "copied $(tilde "$dst")"
    else
        run ln -s -- "$src" "$dst"
        ok "linked $(tilde "$dst") → ${src#"$DOTFILES_DIR"/}"
    fi
}

# ------------------------------------------------------------- packages ----

detect_pkg_manager() {
    local pm
    for pm in pacman apt-get dnf zypper brew; do
        if has "$pm"; then
            [[ $pm == apt-get ]] && pm=apt
            echo "$pm"; return 0
        fi
    done
    echo none
}

# pkg_install PKG...
pkg_install() {
    (( $# )) || return 0
    local sudo=''
    [[ $EUID -ne 0 ]] && has sudo && sudo=sudo
    case $(detect_pkg_manager) in
        pacman) run $sudo pacman -S --needed --noconfirm "$@" ;;
        apt)    run $sudo apt-get update -qq && run $sudo apt-get install -y "$@" ;;
        dnf)    run $sudo dnf install -y "$@" ;;
        zypper) run $sudo zypper install -y "$@" ;;
        brew)   run brew install "$@" ;;
        *)      warn "no supported package manager found, install manually: $*"; return 1 ;;
    esac
}
