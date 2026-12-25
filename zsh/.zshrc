source $(brew --prefix)/opt/antidote/share/antidote/antidote.zsh

antidote load

if [ -f "$HOME/.zsh/aliases.zsh" ]; then
  source "$HOME/.zsh/aliases.zsh"
fi

zstyle ':omz:plugins:alias-finder' autoload yes # disabled by default
zstyle ':omz:plugins:alias-finder' longer yes # disabled by default
zstyle ':omz:plugins:alias-finder' exact yes # disabled by default

export CDPATH=".:$HOME/venvs"

source ~/.dbt-completion.bash

alias ptsg="parquet-tools show --head 5"
alias act_uv="source .venv/bin/activate"

eval "$(starship init zsh)"

# ---------------------------------------------------------------------------
# Modern CLI integrations — all guarded so a missing tool never breaks startup.
# ---------------------------------------------------------------------------

# fzf: Ctrl-R fuzzy history, Ctrl-T file picker, Alt-C fuzzy cd.
if command -v fzf >/dev/null; then
  source <(fzf --zsh)
  export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border'
  if command -v fd >/dev/null; then
    export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow --exclude .git'
    export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
    export FZF_ALT_C_COMMAND='fd --type d --hidden --follow --exclude .git'
  fi
  command -v bat >/dev/null && \
    export FZF_CTRL_T_OPTS="--preview 'bat --color=always --style=numbers --line-range=:200 {}'"
  command -v eza >/dev/null && \
    export FZF_ALT_C_OPTS="--preview 'eza --tree --level=2 --color=always {}'"
fi

# zoxide: frecency-ranked `z` (replaces omz z plugin). `zi` = interactive pick.
command -v zoxide >/dev/null && eval "$(zoxide init zsh)"

# direnv: auto-load per-directory env from .envrc on cd.
command -v direnv >/dev/null && eval "$(direnv hook zsh)"

# eza / bat convenience aliases
if command -v eza >/dev/null; then
  alias ls='eza --group-directories-first'
  alias ll='eza -lah --group-directories-first --git'
  alias lt='eza --tree --level=2 --group-directories-first'
fi
if command -v bat >/dev/null; then
  alias cat='bat --paging=never'
  export BAT_THEME='ansi'
fi


alias gp_vpn="sudo openconnect --background --protocol=gp vpn.gatech.edu"
# WireGuard (config: ~/.config/wireguard/wg0.conf)
alias wgup="sudo wg-quick up ~/.config/wireguard/wg0.conf"
alias wgdown="sudo wg-quick down ~/.config/wireguard/wg0.conf"
alias wgs="sudo wg show"
alias dbtbuild="dbt build -t key-pair --profile local --defer --state target/prod-run-artifacts --favor-state -s "

# Cortex CLI completion (disable via /settings in cortex)
[[ -s ~/.zsh/completions/cortex.zsh ]] && source ~/.zsh/completions/cortex.zsh
export PATH="/Library/TeX/texbin:$PATH"
# Added by codebase-memory-mcp install
export PATH="$HOME/.local/bin:$PATH"
# Added by sqlfluff-lsp install: cargo bin on PATH
export PATH="$HOME/.cargo/bin:$PATH"
export PATH="/opt/homebrew/opt/libiodbc/bin:$PATH"

# Added by dbt installer
export PATH="$PATH:$HOME/flo-repo/forecast_1/.venv/bin"

# dbt aliases
alias dbtf="$HOME/flo-repo/forecast_1/.venv/bin/dbt"

# jumps the entire word
autoload -Uz select-word-style
select-word-style whitespace
bindkey '^[f' forward-word
bindkey '^[b' backward-word

# --- history-substring-search: bind arrow keys (was loaded but unused) ---
# Type part of a command, press Up/Down to cycle matching history entries.
bindkey '^[[A' history-substring-search-up
bindkey '^[[B' history-substring-search-down
bindkey '^[OA' history-substring-search-up    # application cursor mode
bindkey '^[OB' history-substring-search-down

# --- autosuggestions: also complete from live completion, accept with Ctrl-Space ---
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
bindkey '^ ' autosuggest-accept