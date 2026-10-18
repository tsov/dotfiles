# dotfiles

![Terminal demo: eza listing, fzf-tab completion, bat and a delta diff](demo.gif)

[![CI](https://github.com/tsov/dotfiles/actions/workflows/ci.yml/badge.svg)](https://github.com/tsov/dotfiles/actions/workflows/ci.yml)

Shell and tool config for macOS and Debian, linked into `$HOME` with [GNU Stow](https://www.gnu.org/software/stow/). No shell framework, Gruvbox Dark across every tool, one script to apply it.

## What's inside

Each top-level directory is a Stow package that mirrors `$HOME`. The exception is `vscode`, which `install.sh` links into both editors by hand because one file lands in two places.

| Package     | Links to                           | What it does                                                                                                          |
| ----------- | ---------------------------------- | --------------------------------------------------------------------------------------------------------------------- |
| `zsh`       | `~/.zshenv`, `~/.config/zsh/`      | XDG layout, sane options, completion. Sources fzf-tab, zsh-autosuggestions and fast-syntax-highlighting in that order |
| `starship`  | `~/.config/starship.toml`          | Gruvbox rainbow prompt with git state, runtimes, docker and kubernetes context                                        |
| `ghostty`   | `~/.config/ghostty/config`         | Operator Mono, Gruvbox Dark, blur and padding. macOS only                                                             |
| `git`       | `~/.config/git/`                   | Signed commits, delta side-by-side, zdiff3 conflicts, histogram diff, rerere, auto remote setup                                       |
| `tmux`      | `~/.config/tmux/tmux.conf`         | TPM with sensible, yank and gruvbox. Splits open in the current path                                                  |
| `atuin`     | `~/.config/atuin/config.toml`      | History search on Ctrl-R. Up arrow is left alone                                                                      |
| `bat`       | `~/.config/bat/config`             | Gruvbox theme, line numbers                                                                                           |
| `fastfetch` | `~/.config/fastfetch/config.jsonc` | The greeting on a fresh shell                                                                                         |
| `vim`       | `~/.vimrc`                         | Vim defaults plus mouse and paste mode                                                                                |
| `vscode` | `Code/User/settings.json`, `Cursor/User/settings.json` | One settings file for VS Code and Cursor: Operator Mono, Gruvbox Dark Hard, Prettier. Extensions listed in `extensions.txt` |
| `ssh` | `~/.ssh/config` | Keychain-backed agent, host entries read from `~/.ssh/config.d/`. macOS only |
| `gpg` | `~/.gnupg/gpg.conf`, `~/.gnupg/gpg-agent.conf` | pinentry-mac and cache timeouts for signing with a YubiKey. macOS only |

The shell also wires up zoxide, fzf, eza, fd, ripgrep and mise when they are installed. Every tool is guarded, so a host that lacks one still gets a working shell.

## Install

macOS:

```sh
git clone https://github.com/tsov/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
brew bundle
./install.sh
```

Debian:

```sh
sudo apt install stow zsh tmux fzf ripgrep fd-find bat eza zoxide git-delta fastfetch
curl -sS https://starship.rs/install.sh | sh
curl --proto '=https' --tlsv1.2 -LsSf https://setup.atuin.sh | sh
git clone https://github.com/tsov/dotfiles.git ~/.dotfiles
~/.dotfiles/install.sh
```

`install.sh` links every package with `stow --no-folding`, clones the zsh and tmux plugins, and creates `~/.config/git/config.local` from a template on first run. Run it again any time to pick up new files and update the plugins.

| Flag        |                                                                   |
| ----------- | ----------------------------------------------------------------- |
| `--dry-run` | Show what would be linked and which existing files are in the way |
| `--backup`  | Move those files to `~/.dotfiles-backup-<timestamp>`, then link   |
| `--unlink`  | Remove the symlinks                                               |
| `--extensions` | Install the VS Code and Cursor extensions from `vscode/extensions.txt` |

## Per-machine settings

Three files live outside the repo and are picked up when they exist:

- `~/.config/git/config.local` holds machine overrides. Signing is on in the tracked config; the macOS template points git at Homebrew's gpg for the key on the YubiKey, the Linux template turns signing off.
- `~/.config/zsh/local.zsh` is sourced last by `.zshrc`. Tokens and work-specific paths go here.
- `~/.ssh/config.d/*` holds host entries.

Editing `vscode/settings.json` outside the editor needs a window reload (Cmd+Shift+P, Developer: Reload Window). Changes made in the editor's own settings UI apply instantly and write through the symlink into the repo.

On a new Mac, signing needs the public key and the card stubs before the first commit:

```sh
gpg --import max-hoffmann.asc
gpg --card-status
```

## macOS defaults

`macos.sh` sets the system preferences that matter on a fresh Mac: dark mode and the accent colour, fast key repeat, tap to click and three-finger drag, column view and the path bar in Finder, an auto-hiding Dock with hot corners, screenshots as PNG on the Desktop, and a few power settings. It asks for sudo once and restarts Finder and the Dock when done.

```sh
./macos.sh
```

Run it once per machine, not from `install.sh`. A logout picks up the rest.

## Linux

Same repo, same shell. The installer skips the `ghostty`, `ssh` and `gpg` packages on Linux, and `aliases.zsh` maps `bat` and `fd` to Debian's `batcat` and `fdfind`. atuin ships no armv7 build, so 32-bit Pis run without it.

## Provisioning

Machines are provisioned by a separate Ansible repo: Homebrew packages and apps, fonts, certificates, macOS defaults. Its last step is cloning this repo and running `install.sh`. Everything under `$HOME` is owned here.

## Demo

The GIF at the top is recorded from `demo.tape` with [vhs](https://github.com/charmbracelet/vhs):

```sh
vhs demo.tape
```
