source ${HOMEBREW_PREFIX:-/opt/homebrew}/opt/antidote/share/antidote/antidote.zsh
antidote load

[[ -f ~/.zsh/aliases.zsh ]] && source ~/.zsh/aliases.zsh

zstyle ':omz:plugins:alias-finder' autoload yes # disabled by default
zstyle ':omz:plugins:alias-finder' longer yes # disabled by default
zstyle ':omz:plugins:alias-finder' exact yes # disabled by default

source ~/.dbt-completion.bash

eval "$(starship init zsh)"

# --- Modern CLI integrations: guarded so a missing tool never breaks startup ---

# fzf: Ctrl-R fuzzy history, Ctrl-T file picker, Alt-C fuzzy cd.
if (( $+commands[fzf] )); then
  source <(fzf --zsh)
  export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border'
  if (( $+commands[fd] )); then
    export FZF_DEFAULT_COMMAND='fd -t f -H -L -E .git'
    export FZF_CTRL_T_COMMAND=$FZF_DEFAULT_COMMAND
    export FZF_ALT_C_COMMAND='fd -t d -H -L -E .git'
  fi
  (( $+commands[bat] )) && export FZF_CTRL_T_OPTS="--preview 'bat -n --color=always --line-range=:200 {}'"
  (( $+commands[eza] )) && export FZF_ALT_C_OPTS="--preview 'eza --tree --level=2 --color=always {}'"
fi

# zoxide: frecency-ranked `z`; `zi` = interactive pick.
(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"

# direnv: auto-load per-directory env from .envrc on cd.
(( $+commands[direnv] )) && eval "$(direnv hook zsh)"

(( $+commands[bat] )) && export BAT_THEME='ansi'

# Cortex CLI completion (disable via /settings in cortex)
[[ -s ~/.zsh/completions/cortex.zsh ]] && source ~/.zsh/completions/cortex.zsh

# PATH (deduped). Order matches the old prepend sequence.
typeset -U path
path=(
  /opt/homebrew/opt/libiodbc/bin
  $HOME/.cargo/bin
  $HOME/.local/bin
  /Library/TeX/texbin
  $path
)

# Word motion: Alt-f/Alt-b are already bound by default; only the word style is needed.
autoload -Uz select-word-style
select-word-style whitespace

# history-substring-search: Up/Down cycle history matching typed prefix
for k in '^[[A' '^[OA'; do bindkey $k history-substring-search-up; done
for k in '^[[B' '^[OB'; do bindkey $k history-substring-search-down; done

# autosuggestions: also complete from live completion, accept with Ctrl-Space
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
bindkey '^ ' autosuggest-accept
