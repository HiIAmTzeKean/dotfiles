# dotfiles

zsh (antidote), git, starship, direnv, gh, helix, zed, marimo configs + Brewfile. Packages are GNU Stow packages mirroring `$HOME`.

## New machine (Apple Silicon macOS)
1. `xcode-select --install`
2. Install Homebrew (https://brew.sh)
3. `brew install git gh && gh auth login`
4. `gh repo clone dotfiles ~/personal/dotfiles`
5. `~/personal/dotfiles/bootstrap.sh` (Stow aborts on conflicting existing files; move them aside first)
6. Restore secrets (below), then `exec zsh`

`git/.gitconfig-flo` has an absolute `signingkey` path; edit it if the username differs.

## Updating (original machine)
Live files in `$HOME` are the source of truth. After changing a config run `./sync.sh`, review `git diff`, commit. `sync.sh` rewrites `/Users/$USER` to `$HOME` in `.zshrc`.

## Never commit (restore from password manager)
`~/.ssh`, `~/.aws`, `~/.snowflake`, `~/.dbt`, `~/.config/wireguard`, `~/.config/gh/hosts.yml`, `~/.config/acli`, `~/.config/raycast`, `~/.config/containers`, `~/env` (`.env*`, needed by `act_env`/`create_env_links`), `~/private`, `~/venvs`.
