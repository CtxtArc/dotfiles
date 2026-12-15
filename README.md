# dotfiles

My configs (bash, vim, neovim, tmux, fonts, wallpapers), installable module
by module on any Linux machine (macOS should mostly work too).

```sh
git clone https://github.com/CtxtArc/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh            # interactive menu: tick what you want
```

## Modules

| Module       | What it does                                                        | Default |
|--------------|---------------------------------------------------------------------|:-------:|
| `bash`       | `~/.bashrc`: prompt, history, aliases, `update`, `printcolors`       | ✓ |
| `vim`        | `~/.vimrc` + catppuccin mocha colorscheme                            | ✓ |
| `nvim`       | `~/.config/nvim`: lazy.nvim, LSP (clangd, rust-analyzer), telescope, oil, cmp, conform, catppuccin | ✓ |
| `tmux`       | `~/.config/tmux/tmux.conf`, prefix `C-a`, AZERTY or QWERTY bindings  | ✓ |
| `fonts`      | JetBrainsMono Nerd Font, downloaded from the nerd-fonts release      |   |
| `wallpapers` | `~/Pictures/wallpapers`                                              |   |

"Default" = pre-ticked in the menu. `./install.sh --list` prints the same thing.

## Usage

```sh
./install.sh                     # interactive menu
./install.sh bash tmux           # just these modules
./install.sh --all               # everything
./install.sh --deps nvim tmux    # also install the packages they need
./install.sh -n --all            # dry run: show what would happen
./install.sh -u nvim             # uninstall: remove links, restore backups
./install.sh --layout qwerty tmux
./install.sh --help
```

| Option            | Effect |
|-------------------|--------|
| `-a, --all`       | select every module |
| `-l, --list`      | list modules |
| `-d, --deps`      | install the packages needed by each module (pacman, apt, dnf, zypper, brew) |
| `-c, --copy`      | copy files instead of symlinking (for machines where you won't keep the repo) |
| `-u, --uninstall` | remove the module's symlinks and restore the latest backup |
| `-n, --dry-run`   | print the commands, change nothing |
| `-y, --yes`       | no questions, defaults everywhere (for scripts) |
| `--layout L`      | tmux bindings: `azerty` or `qwerty` (default: detected from `localectl`) |

### How it works

- Files are **symlinked** into the repo, so `git pull` updates every machine,
  and editing `~/.bashrc` edits the repo.
- Whatever was there before is **moved** to `~/.dotfiles-backup/<date>/`, never
  deleted. `-u` puts it back.
- Running the installer twice changes nothing.

### Machine-specific settings

`~/.bashrc.local` is sourced at the end of `.bashrc` and is not tracked:
put proxies, private aliases, extra `PATH` entries there.

## Notes per module

**nvim** needs Neovim ≥ 0.11 (native `vim.lsp.config` API). On first launch,
lazy.nvim installs the plugins and mason installs clangd / rust-analyzer.
`telescope-fzf-native` needs `make` and a C compiler (`--deps` installs them).
`lazy-lock.json` pins plugin versions: commit it after `:Lazy update`.
If `~/.config/nvim` held another config, its `~/.local/share/nvim`,
`~/.local/state/nvim` and `~/.cache/nvim` are backed up too, so no stale plugins remain.

**tmux**: config lives in `~/.config/tmux/` (tmux ≥ 3.1); an existing
`~/.tmux.conf` is backed up because it would take precedence.
`prefix r` reloads the config.

| Keys (after `C-a`) | Action |
|---|---|
| `v` / `;` | split side by side |
| `h` | split top/bottom |
| `ù` (AZERTY) / `1` (QWERTY) | split top/bottom |
| `'` | window tree |
| `M-1` (no prefix) | next window |

**fonts**: downloaded on install (~100 MB unpacked). For an offline machine,
drop the `.ttf` files in `modules/fonts/files/` (git-ignored) and they are
used instead. Then set the terminal font to *JetBrainsMono Nerd Font Mono*.

## Layout

```
install.sh              entry point
lib/common.sh           helpers: link/backup/restore, dry-run, package managers
modules/<name>/
    module.sh           DESC, DEFAULT, DEPS_<pkgmanager>, module_install()
    ...                 the actual config files
```

### Adding a module

Create `modules/foo/module.sh`:

```bash
DESC="what it does"
DEFAULT=0                       # 1 = pre-ticked in the menu
DEPS_pacman=(foo)               # optional, also DEPS_apt, DEPS_dnf, DEPS_zypper, DEPS_brew

module_install() {
    link "$DOTFILES_DIR/modules/foo/foorc" "$HOME/.foorc"
}
# module_uninstall() is optional: by default link() removes what it created.
```

It shows up in the menu automatically.

Requires bash ≥ 4.
