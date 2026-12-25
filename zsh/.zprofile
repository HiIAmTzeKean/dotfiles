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

