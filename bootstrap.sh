#!/usr/bin/env bash
set -euo pipefail
DOTFILES="$HOME/personal/dotfiles"
command -v brew >/dev/null || /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
eval "$(/opt/homebrew/bin/brew shellenv)"
brew bundle --file="$DOTFILES/Brewfile"
mkdir -p "$HOME/.config"
cd "$DOTFILES"
stow -v --no-folding -t "$HOME" zsh git starship direnv gh helix zed marimo
echo "Done. Restore secrets manually (see README), then: exec zsh"
