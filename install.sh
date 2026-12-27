#!/usr/bin/env bash
# Symlinks this repo's files into place. Safe to re-run; anything it replaces is kept as *.bak.
set -euo pipefail
DOTFILES="$(cd "$(dirname "$0")" && pwd)"

link() {
  local src="$DOTFILES/$1" dest=$2
  if [[ -L "$dest" && "$(readlink "$dest")" == "$src" ]]; then
    echo "ok         $dest"
    return
  fi
  if [[ -f "$dest" && ! -L "$dest" ]] && cmp -s "$src" "$dest"; then
    rm "$dest"
  elif [[ -e "$dest" || -L "$dest" ]]; then
    mv "$dest" "$dest.bak"
    echo "backed up  $dest -> $dest.bak"
  fi
  ln -s "$src" "$dest"
  echo "linked     $dest -> $src"
}

link shared/big-cleanup.sh         /Users/Shared/big-cleanup.sh
link shared/disk-space-warning.zsh /Users/Shared/disk-space-warning.zsh
link shared/colima-on-ssd.zsh      /Users/Shared/colima-on-ssd.zsh

# zsh/zshrc is the repo owner's personal config; other accounts just source the shared summary.
if [[ "$(id -un)" == "$(stat -f %Su "$DOTFILES")" ]]; then
  mkdir -p "$HOME/.config/git"
  link zsh/zshrc     "$HOME/.zshrc"
  link git/gitconfig "$HOME/.gitconfig"
  link git/ignore    "$HOME/.config/git/ignore"
else
  echo "skipping   ~/.zshrc (not $(stat -f %Su "$DOTFILES")); add this line to your own ~/.zshrc instead:"
  echo "           [ -r /Users/Shared/disk-space-warning.zsh ] && source /Users/Shared/disk-space-warning.zsh"
fi
