#!/usr/bin/env bash
# One-way: live $HOME configs -> this repo. Never writes to $HOME.
set -euo pipefail
R="$HOME/personal/dotfiles"
cp -p ~/.zshrc ~/.zprofile ~/.zsh_plugins.txt ~/.zshrc.agent "$R/zsh/"
sed -i '' "s|/Users/$USER|\$HOME|g" "$R/zsh/.zshrc"
sed -i '' 's|^alias dbtf=\$HOME/\(.*\)$|alias dbtf="$HOME/\1"|' "$R/zsh/.zshrc"
cp -p ~/.gitconfig ~/.gitconfig-flo ~/.gitconfig-gatech ~/.gitconfig-personal ~/.gitignore_global "$R/git/"
cp -p ~/.config/git/ignore "$R/git/.config/git/ignore"
cp -p ~/.config/starship.toml "$R/starship/.config/starship.toml"
cp -p ~/.config/direnv/direnvrc "$R/direnv/.config/direnv/direnvrc"
cp -p ~/.config/gh/config.yml "$R/gh/.config/gh/config.yml"
cp -p ~/.config/helix/languages.toml "$R/helix/.config/helix/languages.toml"
cp -p ~/.config/zed/settings.json "$R/zed/.config/zed/settings.json"
cp -p ~/.config/marimo/marimo.toml "$R/marimo/.config/marimo/marimo.toml"
brew bundle dump --file="$R/Brewfile" --force
git -C "$R" status --short
