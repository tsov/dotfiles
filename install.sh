#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_HOME="$HOME/.config"
DATA_HOME="$HOME/.local/share"

COMMON_PACKAGES="zsh git vim tmux starship atuin bat fastfetch"
MACOS_PACKAGES="ghostty ssh gpg"

ZSH_PLUGINS="
  zsh-users/zsh-completions
  Aloxaf/fzf-tab
  zsh-users/zsh-autosuggestions
  zdharma-continuum/fast-syntax-highlighting
"
ZSH_PLUGIN_DIR="$DATA_HOME/zsh/plugins"
TPM_DIR="$CONFIG_HOME/tmux/plugins/tpm"
GIT_LOCAL_CONFIG="$CONFIG_HOME/git/config.local"
EDITOR_SETTINGS="$DOTFILES_DIR/vscode/settings.json"
EDITOR_EXTENSIONS="$DOTFILES_DIR/vscode/extensions.txt"

REQUIRED_TOOLS="starship atuin zoxide fzf eza bat fd rg delta fastfetch tmux"

usage() {
  cat <<USAGE
Usage: install.sh [--backup | --dry-run | --unlink | --extensions]

  (no flag)      link the config into \$HOME, install zsh and tmux plugins
  --backup       move conflicting files to ~/.dotfiles-backup-<timestamp> first
  --dry-run      show what would be linked and which files conflict
  --unlink       remove the symlinks again
  --extensions   install the VS Code and Cursor extensions from vscode/extensions.txt
USAGE
}

log() {
  printf '\033[1;33m==>\033[0m %s\n' "$*"
}

is_macos() {
  [[ "$(uname -s)" == "Darwin" ]]
}

packages() {
  local list="$COMMON_PACKAGES"

  is_macos && list="$list $MACOS_PACKAGES"

  echo "$list"
}

editor_dirs() {
  if is_macos; then
    printf '%s\n' "$HOME/Library/Application Support/Code/User" "$HOME/Library/Application Support/Cursor/User"
  else
    printf '%s\n' "$CONFIG_HOME/Code/User" "$CONFIG_HOME/Cursor/User"
  fi
}

editor_settings_targets() {
  local dir

  while IFS= read -r dir; do
    if [[ -d "$dir" ]]; then
      echo "$dir/settings.json"
    fi
  done < <(editor_dirs)
}

conflicting_targets() {
  local package file target

  for package in $(packages); do
    while IFS= read -r file; do
      target="$HOME/${file#"$DOTFILES_DIR/$package/"}"

      if [[ -e "$target" && ! -L "$target" ]]; then
        echo "$target"
      fi
    done < <(find "$DOTFILES_DIR/$package" -type f)
  done

  while IFS= read -r target; do
    if [[ -e "$target" && ! -L "$target" ]]; then
      echo "$target"
    fi
  done < <(editor_settings_targets)
}

backup_conflicts() {
  local backup_dir target relative

  backup_dir="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"

  while IFS= read -r target; do
    [[ -n "$target" ]] || continue

    relative="${target#"$HOME/"}"
    mkdir -p "$backup_dir/$(dirname "$relative")"
    mv "$target" "$backup_dir/$relative"
    log "moved $target to $backup_dir/$relative"
  done < <(conflicting_targets)
}

run_stow() {
  # shellcheck disable=SC2046
  stow --dir="$DOTFILES_DIR" --target="$HOME" --no-folding "$@" $(packages)
}

clone_or_update() {
  local url="$1" dir="$2"

  if [[ -d "$dir/.git" ]]; then
    git -C "$dir" pull --quiet --ff-only
  else
    git clone --quiet --depth 1 "$url" "$dir"
  fi
}

install_zsh_plugins() {
  local plugin

  for plugin in $ZSH_PLUGINS; do
    clone_or_update "https://github.com/$plugin.git" "$ZSH_PLUGIN_DIR/${plugin#*/}"
  done
}

link_editor_settings() {
  local target

  while IFS= read -r target; do
    [[ -n "$target" ]] || continue

    ln -sfn "$EDITOR_SETTINGS" "$target"
    log "linked ${target#"$HOME/"}"
  done < <(editor_settings_targets)
}

unlink_editor_settings() {
  local target

  while IFS= read -r target; do
    if [[ -L "$target" && "$(readlink "$target")" == "$EDITOR_SETTINGS" ]]; then
      rm "$target"
    fi
  done < <(editor_settings_targets)
}

install_editor_extensions() {
  local cli extension

  for cli in code cursor; do
    command -v "$cli" >/dev/null || continue

    log "installing extensions for $cli"

    while IFS= read -r extension; do
      [[ -n "$extension" ]] || continue

      "$cli" --install-extension "$extension" --force >/dev/null 2>&1 || log "$cli could not install $extension"
    done < "$EDITOR_EXTENSIONS"
  done
}

install_tmux_plugins() {
  command -v tmux >/dev/null || return 0

  clone_or_update "https://github.com/tmux-plugins/tpm.git" "$TPM_DIR"

  # TPM reads its settings from a running server, so give it a private one instead of
  # whatever the user has open. The dummy user in TPM's clone URLs would otherwise make
  # git store an empty credential in the keychain.
  tmux -L dotfiles-install kill-server 2>/dev/null || true
  GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=credential.helper GIT_CONFIG_VALUE_0='' \
    tmux -L dotfiles-install -f "$CONFIG_HOME/tmux/tmux.conf" new-session -d
  tmux -L dotfiles-install run-shell "$TPM_DIR/bin/install_plugins" >/dev/null \
    || log "tmux plugins did not install, run prefix + I inside tmux"
  tmux -L dotfiles-install kill-server
}

create_git_local_config() {
  local flavour=linux

  [[ -e "$GIT_LOCAL_CONFIG" ]] && return 0
  is_macos && flavour=macos

  cp "$DOTFILES_DIR/templates/git/config.local.$flavour" "$GIT_LOCAL_CONFIG"
  log "created $GIT_LOCAL_CONFIG for machine-specific git settings"
}

report_missing_tools() {
  local tool missing=""

  for tool in $REQUIRED_TOOLS; do
    case "$tool" in
      bat) command -v bat >/dev/null || command -v batcat >/dev/null || missing="$missing $tool" ;;
      fd) command -v fd >/dev/null || command -v fdfind >/dev/null || missing="$missing $tool" ;;
      *) command -v "$tool" >/dev/null || missing="$missing $tool" ;;
    esac
  done

  [[ -n "$missing" ]] || return 0

  log "not installed yet:$missing"

  if is_macos; then
    log "run: brew bundle --file=$DOTFILES_DIR/Brewfile"
  else
    log "see the Linux section of the README"
  fi
}

require() {
  command -v "$1" >/dev/null && return 0

  echo "install.sh needs $1. $2" >&2
  exit 1
}

main() {
  local mode="${1:-install}"

  case "$mode" in
    -h | --help)
      usage
      return 0
      ;;
    install | --backup | --dry-run | --unlink | --extensions) ;;
    *)
      usage >&2
      return 1
      ;;
  esac

  require stow "On macOS: brew install stow. On Debian: apt install stow."
  require git "Install git first."

  if [[ "$mode" == "--extensions" ]]; then
    install_editor_extensions
    return 0
  fi

  if [[ "$mode" == "--unlink" ]]; then
    run_stow --delete --verbose
    unlink_editor_settings
    return 0
  fi

  if [[ "$mode" == "--dry-run" ]]; then
    conflicting_targets | sed 's/^/conflict: /'
    editor_settings_targets | sed 's/^/editor settings: /'
    run_stow --simulate --verbose || true
    return 0
  fi

  if [[ "$mode" == "--backup" ]]; then
    backup_conflicts
  elif [[ -n "$(conflicting_targets)" ]]; then
    conflicting_targets | sed 's/^/conflict: /' >&2
    echo "re-run with --backup to move these aside, or remove them yourself" >&2
    return 1
  fi

  log "linking $(packages)"
  run_stow --restow
  link_editor_settings

  log "installing zsh plugins"
  install_zsh_plugins

  log "installing tmux plugins"
  install_tmux_plugins

  create_git_local_config
  report_missing_tools

  log "done, open a new shell"
}

main "$@"
