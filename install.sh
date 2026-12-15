#!/usr/bin/env bash
# Dotfiles installer — pick the modules you want, the rest is left alone.
#
#   ./install.sh                  interactive menu
#   ./install.sh bash tmux        install only these modules
#   ./install.sh --all            install every module
#   ./install.sh -u nvim          uninstall a module (restores your backup)
#
# Run ./install.sh --help for every option.

set -uo pipefail

DOTFILES_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
MODULES_DIR="$DOTFILES_DIR/modules"

# shellcheck source=lib/common.sh
source "$DOTFILES_DIR/lib/common.sh"

MODE=install
DRY_RUN=false
COPY=false
ASSUME_YES=false
INSTALL_DEPS=false
ALL=false
export TMUX_LAYOUT=${TMUX_LAYOUT:-}
BACKUP_ROOT="$HOME/.dotfiles-backup"
BACKUP_DIR="$BACKUP_ROOT/$(date +%Y%m%d-%H%M%S)"
SELECTED=()

# ------------------------------------------------------------- modules -----

# Every directory in modules/ with a module.sh is a module.
MODULES=()
for f in "$MODULES_DIR"/*/module.sh; do
    [[ -f $f ]] && MODULES+=("$(basename -- "$(dirname -- "$f")")")
done
unset f

# Read a variable from a module without polluting our environment.
module_var() {
    ( # shellcheck disable=SC1090
      source "$MODULES_DIR/$1/module.sh"; eval "printf '%s' \"\${$2:-}\"" )
}

module_exists() { [[ -f $MODULES_DIR/$1/module.sh ]]; }

list_modules() {
    local m
    printf '%sAvailable modules%s (* = selected by default in the menu)\n\n' "$C_BOLD" "$C_RESET"
    for m in "${MODULES[@]}"; do
        printf '  %-12s %s %s\n' "$m" "$( [[ $(module_var "$m" DEFAULT) == 1 ]] && echo '*' || echo ' ')" \
            "$(module_var "$m" DESC)"
    done
}

show_help() {
    cat <<EOF
${C_BOLD}Usage:${C_RESET} $0 [OPTIONS] [MODULE...]

Without MODULE, an interactive menu lets you tick what to install.

${C_BOLD}Options${C_RESET}
  -a, --all            select every module
  -l, --list           list the modules and exit
  -d, --deps           also install the packages each module needs
                       (pacman / apt / dnf / zypper / brew)
  -c, --copy           copy files instead of symlinking them
                       (symlinks are the default: a 'git pull' updates everything)
  -u, --uninstall      remove the selected modules' links and restore backups
  -n, --dry-run        show what would be done, change nothing
  -y, --yes            never ask questions, use defaults
      --layout L       tmux keyboard layout: azerty | qwerty (default: detected)
  -h, --help           show this help

Replaced files are moved to $(tilde "$BACKUP_ROOT")/<date>/, never deleted.

EOF
    list_modules
}

# Interactive checklist. Fills SELECTED.
menu() {
    local -A on=()
    local m i reply
    for m in "${MODULES[@]}"; do
        [[ $(module_var "$m" DEFAULT) == 1 ]] && on[$m]=1
    done

    while true; do
        printf '\n%sSelect the modules to %s%s\n\n' "$C_BOLD" "$MODE" "$C_RESET"
        i=1
        for m in "${MODULES[@]}"; do
            printf '  %2d) [%s] %-12s %s%s%s\n' "$i" "$( [[ -n ${on[$m]:-} ]] && echo "${C_GREEN}x${C_RESET}" || echo ' ')" \
                "$m" "$C_DIM" "$(module_var "$m" DESC)" "$C_RESET"
            ((i++))
        done
        printf '\n  %snumbers%s toggle (e.g. "1 3")  %sa%s all  %sn%s none  %sEnter%s confirm  %sq%s quit\n' \
            "$C_BOLD" "$C_RESET" "$C_BOLD" "$C_RESET" "$C_BOLD" "$C_RESET" "$C_BOLD" "$C_RESET" "$C_BOLD" "$C_RESET"
        read -r -p "  > " reply || exit 1

        case $reply in
            '') break ;;
            q|Q) exit 0 ;;
            a|A) for m in "${MODULES[@]}"; do on[$m]=1; done ;;
            n|N) on=() ;;
            *)
                for i in $reply; do
                    if [[ $i =~ ^[0-9]+$ ]] && (( i >= 1 && i <= ${#MODULES[@]} )); then
                        m=${MODULES[i-1]}
                        if [[ -n ${on[$m]:-} ]]; then unset "on[$m]"; else on[$m]=1; fi
                    else
                        warn "ignored: $i"
                    fi
                done ;;
        esac
    done

    for m in "${MODULES[@]}"; do
        [[ -n ${on[$m]:-} ]] && SELECTED+=("$m")
    done
}

# Run one module in a subshell so its functions/vars don't leak.
run_module() {
    local m=$1
    (
        # shellcheck disable=SC1090
        source "$MODULES_DIR/$m/module.sh"

        if [[ $MODE == install ]] && $INSTALL_DEPS; then
            local pm deps
            pm=$(detect_pkg_manager)
            deps=$(eval "printf '%s ' \"\${DEPS_${pm}[@]:-}\"" 2>/dev/null)
            deps=${deps//  / }
            if [[ -n ${deps// /} ]]; then
                info "packages ($pm): $deps"
                # shellcheck disable=SC2086
                pkg_install $deps || warn "package installation failed, continuing"
            fi
        fi

        if [[ $MODE == install ]]; then
            module_install
        elif declare -F module_uninstall >/dev/null; then
            module_uninstall
        else
            # Default uninstall: replay install, where link() now removes.
            module_install
        fi
    )
}

# ---------------------------------------------------------------- main -----

while (( $# )); do
    case $1 in
        -a|--all)       ALL=true ;;
        -l|--list)      list_modules; exit 0 ;;
        -d|--deps)      INSTALL_DEPS=true ;;
        -c|--copy)      COPY=true ;;
        -u|--uninstall) MODE=uninstall ;;
        -n|--dry-run)   DRY_RUN=true ;;
        -y|--yes)       ASSUME_YES=true ;;
        --layout)       shift; TMUX_LAYOUT=${1:-} ;;
        --layout=*)     TMUX_LAYOUT=${1#*=} ;;
        -h|--help)      show_help; exit 0 ;;
        -*)             err "unknown option: $1"; echo "Try: $0 --help"; exit 1 ;;
        *)              module_exists "$1" || die "unknown module: $1 (see --list)"
                        SELECTED+=("$1") ;;
    esac
    shift
done

if [[ -n $TMUX_LAYOUT && $TMUX_LAYOUT != azerty && $TMUX_LAYOUT != qwerty ]]; then
    die "--layout must be azerty or qwerty"
fi

if $ALL; then
    SELECTED=("${MODULES[@]}")
elif (( ${#SELECTED[@]} == 0 )); then
    if [[ -t 0 ]] && ! $ASSUME_YES; then
        menu
    else
        show_help; exit 1
    fi
fi

(( ${#SELECTED[@]} )) || { info "nothing selected"; exit 0; }

export DOTFILES_DIR MODE DRY_RUN COPY ASSUME_YES BACKUP_DIR BACKUP_ROOT

$DRY_RUN && printf '\n%sDry run: nothing will be changed.%s\n' "$C_YELLOW" "$C_RESET"

declare -A STATUS=()
for m in "${SELECTED[@]}"; do
    title "$m"
    if run_module "$m"; then STATUS[$m]=ok; else STATUS[$m]=failed; fi
done

title "Summary"
for m in "${SELECTED[@]}"; do
    if [[ ${STATUS[$m]} == ok ]]; then ok "$m"; else err "$m"; fi
done
if [[ -d $BACKUP_DIR ]]; then
    info "previous files saved in $(tilde "$BACKUP_DIR")"
fi

[[ ! ${STATUS[*]} =~ failed ]]
