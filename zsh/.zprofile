eval "$(/opt/homebrew/bin/brew shellenv)"
autoload -U compinit && compinit

## User function

git-fetch-local-branches() {
  git fetch origin \
    $(git for-each-ref --format='%(refname:short)' refs/heads/ \
      | grep -v '^master$' \
      | sed 's|^|+refs/heads/|; s|$|:refs/remotes/origin/&|' \
      | tr '\n' ' ')
}

function set_uv() {
  # Define modes and their paths
  local -A modes=(
    def     "$HOME/venvs/.def_uv"
    test     "$HOME/venvs/.test"
    dagster "$HOME/venvs/.dagster_uv"
    batt    "$HOME/venvs/.batt"
    time    "$HOME/venvs/.time"
    root    "$PWD/.venv"
  )
  if [[ -z "$1" || "$1" == "help" ]]; then
    echo "Usage: set_uv <mode>"
    echo "Available modes: ${(k)modes}"
    return 1
  fi
  if [[ -n "${modes[$1]}" ]]; then
    export UV_PROJECT_ENVIRONMENT="${modes[$1]}"
    echo "UV_PROJECT_ENVIRONMENT set to: $UV_PROJECT_ENVIRONMENT"
  else
    echo "Invalid mode: $1"
    echo "Available modes: ${(k)modes}"
    return 1
  fi
}
_set_uv() {
  local -A modes=(
    def     "$HOME/venvs/.def_uv"
    dagster "$HOME/venvs/.dagster_uv"
    batt    "$HOME/venvs/.batt"
    time    "$HOME/venvs/.time"
    root    "$PWD/.venv"
  )
  local -a values
  for mode desc in ${(kv)modes}; do
    values+=("$mode:$desc")
  done
  _describe 'mode' values
}
compdef _set_uv set_uv

create_env_links() {
  env_dir="$HOME/env"

  create_link() {  # Helper function to create links and check for existing files
    local source="$1"
    local target="$2"

    if [[ -e "$target" ]]; then # Check if the target file (link) already exists
      echo "Warning: $target already exists. Skipping."
      return 1 # Indicate failure (link not created)
    fi

    if ! ln -s "$source" "$target"; then
      echo "Error creating link for $target. Check if $source exists."
      return 1 # Indicate failure
    fi

    return 0 # Indicate success
  }

  create_link "$env_dir/.env" ./.env
  create_link "$env_dir/.env.sg_prod" ./.env.sg_prod
  create_link "$env_dir/.env.sg_staging" ./.env.sg_staging
  create_link "$env_dir/.env.sg_accp" ./.env.sg_accp
  create_link "$env_dir/.env.au_prod" ./.env.au_prod
  create_link "$env_dir/.env.au_staging" ./.env.au_staging
  create_link "$env_dir/BOOKMARKS.md" ./BOOKMARKS.md
  create_link "$HOME/private" ./private

  echo "Link creation process finished."
}

find_git_root() {
  local dir="$PWD"
  while [[ "$dir" != "/" ]]; do
    if [[ -e "$dir/.git" ]]; then
      echo "Found git root: $dir"
      return 0
    fi
    dir="$(dirname "$dir")"
  done
  echo "Git root not found."
  return 1
}

# set_env() {
#   local region="$1"
#   local is_prod="${2:-true}"
#   if [[ -z "$region" ]]; then
#     echo "Usage: set_env <region> (sg|au) [is_prod]"
#     return 1
#   fi
#   case "$region" in
#     sg|au)
#       set -a
#       source ~/env/.env
#       if [[ "$is_prod" == true ]]; then
#         source ~/env/.env.${region}_prod
#       else
#         source ~/env/.env.${region}_staging
#       fi
#       local GIT_ROOT
#       GIT_ROOT=$(find_git_root | grep -oE '/.*')
#       if [[ -n "$GIT_ROOT" ]]; then
#         export DBT_DEPENDENCY_PROJECT_DIR="$GIT_ROOT/dbt"
#         export DBT_PROFILES_DIR="$GIT_ROOT/dbt"
#       fi
#       set +a
#       ;;
#     *)
#       echo "Invalid region: $region. Supported regions are 'sg' and 'au'."
#       return 1
#       ;;
#   esac
# }
# _set_env() {
#   local -a regions
#   regions=('sg:Singapore' 'au:Australia')
#   if (( CURRENT == 2 )); then
#     _describe 'region' regions
#   elif (( CURRENT == 3 )); then
#     compadd true false
#   fi
# }
# compdef _set_env set_env

act_env() {
  local env_dir="$HOME/env"
  local -a available
  available=($env_dir/.env.*(N:e))

  if [[ -z "$1" || "$1" == help ]]; then
    echo "Usage: act_env <environment>"
    echo "Available: ${available[*]}"
    return 1
  fi
  if [[ ! -f "$env_dir/.env.$1" ]]; then
    echo "Unknown environment: $1"
    echo "Available: ${available[*]}"
    return 1
  fi

  set -a
  source "$env_dir/.env"
  source "$env_dir/.env.$1"
  local GIT_ROOT
  GIT_ROOT=$(find_git_root | grep -oE '/.*')
  if [[ -n "$GIT_ROOT" ]]; then
    export DBT_DEPENDENCY_PROJECT_DIR="$GIT_ROOT/dbt"
    export DBT_PROFILES_DIR="$GIT_ROOT/dbt"
  fi
  set +a
  echo "Environment set to: $1"
}
_act_env() {
  local -a envs
  envs=($HOME/env/.env.*(N:e))
  compadd -a envs
}
compdef _act_env act_env

set_env_file () {
    set -a
    source "$1"
    set +a
}

terraform_validate_scheme () {
	terraform init -backend=false
	terraform validate
}

dbt_run() {
  local cmd="$1"
  shift
  local use_defer=1
  local use_favor=1
  while [[ "$1" == "nodefer" || "$1" == "nofavor" ]]; do
    if [[ "$1" == "nodefer" ]]; then
      use_defer=0
    elif [[ "$1" == "nofavor" ]]; then
      use_favor=0
    fi
    shift
  done
  local selector="$1"
  shift
  local base_args=('-t' 'key-pair' '--profile' 'local' '-s' "$selector")
  local defer_args=("--defer" "--state" "target/prod-run-artifacts/" "--favor-state")
  if (( use_defer )); then
    if (( ! use_favor )); then
      defer_args=("--defer" "--state" "target/prod-run-artifacts/")
    fi
  fi
  case "$cmd" in
    build)
      if (( use_defer )); then
        echo "dbt build ${base_args[*]} $* ${defer_args[*]}"
        dbt build "${base_args[@]}" "$@" "${defer_args[@]}"
      else
        echo "dbt build ${base_args[*]} $*"
        dbt build "${base_args[@]}" "$@"
      fi
      ;;
    build_modified)
      echo "dbt build -s state:modified+ --state target/prod-run-artifacts/ -t key-pair --profile local"
      dbt build -s state:modified+ --state target/prod-run-artifacts/ "${base_args[@]}"
      ;;
    compile)
      if (( use_defer )); then
        echo "dbt compile ${base_args[*]} $* ${defer_args[*]}"
        dbt compile "${base_args[@]}" "$@" "${defer_args[@]}"
      else
        echo "dbt compile ${base_args[*]} $*"
        dbt compile "${base_args[@]}" "$@"
      fi
      ;;
    run)
      if (( use_defer )); then
        echo "dbt run ${base_args[*]} $* ${defer_args[*]}"
        dbt run "${base_args[@]}" "$@" "${defer_args[@]}"
      else
        echo "dbt run ${base_args[*]} $*"
        dbt run "${base_args[@]}" "$@"
      fi
      ;;
    test)
      if (( use_defer )); then
        echo "dbt test ${base_args[*]} $* ${defer_args[*]}"
        dbt test "${base_args[@]}" "$@" "${defer_args[@]}"
      else
        echo "dbt test ${base_args[*]} $*"
        dbt test "${base_args[@]}" "$@"
      fi
      ;;
    ls)
      echo "dbt ls ${base_args[*]} $*"
      dbt ls "${base_args[@]}" "$@"
      ;;
    run-operation)
      echo "dbt run-operation $selector $*"
      dbt run-operation "$selector" "$@"
      ;;
    *)
      echo "Usage: dbt_run <build|build_modified|compile|run|test|ls|run-operation> [nodefer] [nofavor] <selector> [--exclude model1 model2 ...] [extra args...]"
      return 1
      ;;
  esac
}
_dbt_run() {
  local -a commands
  commands=('build:dbt build' 'build_modified:dbt build -s state:modified+' 'compile:dbt compile' 'test:dbt test' 'ls:dbt ls')
  if (( CURRENT == 2 )); then
    _describe 'command' commands
  elif (( CURRENT == 3 )); then
    compadd nodefer nofavor
  elif (( CURRENT == 4 )); then
    _message 'type your selector'
  elif (( CURRENT == 5 )); then
    compadd --exclude
  elif (( CURRENT > 5 )); then
    # If --exclude is present, suggest models after it
    if (( CURRENT > 6 )) && [[ "${words[CURRENT-1]}" == "--exclude" ]]; then
      _message 'type model names to exclude'
    fi
  fi
}
compdef _dbt_run dbt_run

pt() {
  pytest -k "$1" -vv --color=yes -s --log-cli-level=INFO
}

update_prod_manifest() {
  local region="$1"
  if [[ -z "$region" ]]; then
    echo "Usage: update_prod_manifest <region> (sg|au)"
    return 1
  fi
  local bucket
  case "$region" in
    sg)
      bucket="floenergy-data-analytics-prod"
      ;;
    au)
      bucket="floenergy-data-analytics-au-prod"
      ;;
    *)
      echo "Invalid region: $region. Supported regions are 'sg' and 'au'."
      return 1
      ;;
  esac
  local s3_path="s3://$bucket/github-actions-artifacts/$region/manifest.json"
  local run_results_s3_path="s3://$bucket/github-actions-artifacts/$region/run_results.json"
  local GIT_ROOT
  GIT_ROOT=$(find_git_root | grep -oE '/.*')
  if [[ -z "$GIT_ROOT" ]]; then
    echo "Git root not found. Cannot determine destination path."
    return 1
  fi
  local dest_dir="$GIT_ROOT/dbt/$region/target/prod-run-artifacts"
  local dest_file="$dest_dir/manifest.json"
  local run_results_dest_file="$dest_dir/run_results.json"

  mkdir -p "$dest_dir"
  if aws s3 cp "$s3_path" "$dest_file" && aws s3 cp "$run_results_s3_path" "$run_results_dest_file"; then
    echo "Downloaded manifest.json and run_results.json to $dest_dir"
  else
    echo "Failed to download production dbt artifacts from s3://$bucket/github-actions-artifacts/$region/"
    return 1
  fi
}

