
#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  init_github_repo.sh <project-directory> [options]

Options:
  --owner <username-or-org>  GitHub owner (default: authenticated user)
  --name <repo-name>         GitHub repo name (default: folder name)
  --public                   Create public repository
  --private                  Create private repository (default)
  --auto-create              Accepted for backward compatibility
  --deploy-key               Create and register a writable SSH deploy key
  --readme-title <title>     Title if README.md needs creating
  --no-readme                Do not create a README.md
  --no-gitignore             Do not create a .gitignore
  --no-push                  Create/configure but do not push
  -h, --help                 Show help

Examples:
  init_github_repo.sh . --owner wrightwells
  init_github_repo.sh ~/src/my-app --owner wrightwells
  init_github_repo.sh /opt/projects/my-app --public
  init_github_repo.sh . --name different-repo-name
  init_github_repo.sh . --deploy-key
USAGE
}

err() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

info() {
  printf '\n==> %s\n' "$*"
}

need_cmd() {
  command -v "$1" >/dev/null 2>&1 ||
    err "Missing required command: $1"
}

project_dir=""
owner=""
repo_name=""
visibility="private"
deploy_key=false
readme_title=""
create_readme=true
create_gitignore=true
push_changes=true

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    --owner|--name|--readme-title)
      option="$1"
      shift
      [[ $# -gt 0 && -n "$1" ]] ||
        err "$option requires a value"
      case "$option" in
        --owner) owner="$1" ;;
        --name) repo_name="$1" ;;
        --readme-title) readme_title="$1" ;;
      esac
      ;;
    --public)
      visibility="public"
      ;;
    --private)
      visibility="private"
      ;;
    --auto-create)
      # Creation is now automatic.
      ;;
    --deploy-key)
      deploy_key=true
      ;;
    --no-readme)
      create_readme=false
      ;;
    --no-gitignore)
      create_gitignore=false
      ;;
    --no-push)
      push_changes=false
      ;;
    --*)
      err "Unknown option: $1"
      ;;
    *)
      if [[ -z "$project_dir" ]]; then
        project_dir="$1"
      else
        err "Unexpected argument: $1"
      fi
      ;;
  esac
  shift
done

[[ -n "$project_dir" ]] || {
  usage
  exit 1
}

need_cmd git
need_cmd gh

if [[ "$deploy_key" == true ]]; then
  need_cmd ssh-keygen
fi

# Resolve the existing project directory.
[[ -d "$project_dir" ]] ||
  err "Project directory does not exist: $project_dir"

project_dir="$(cd "$project_dir" && pwd -P)"
folder_name="$(basename "$project_dir")"

[[ -n "$repo_name" ]] || repo_name="$folder_name"
[[ -n "$readme_title" ]] || readme_title="$repo_name"

# Validate GitHub identifiers.
[[ "$repo_name" =~ ^[a-zA-Z0-9._-]+$ ]] ||
  err "Invalid GitHub repository name: $repo_name"

[[ "$repo_name" != "." && "$repo_name" != ".." ]] ||
  err "Invalid repository name"

info "Checking GitHub authentication"

gh auth status >/dev/null 2>&1 ||
  err "GitHub CLI not authenticated. Run: gh auth login"

if [[ -z "$owner" ]]; then
  owner="$(gh api user --jq .login)"
fi

[[ "$owner" =~ ^[a-zA-Z0-9-]+$ ]] ||
  err "Invalid GitHub owner: $owner"

full_repo="${owner}/${repo_name}"

info "Project: $project_dir"
echo "GitHub: $full_repo"
echo "Visibility for new repository: $visibility"

cd "$project_dir"

# Ensure we are not inside a different parent repository.
if git rev-parse --is-inside-work-tree \
    >/dev/null 2>&1; then

  git_root="$(git rev-parse --show-toplevel)"
  [[ "$git_root" == "$project_dir" ]] ||
    err "Directory belongs to parent Git repository: $git_root"

  info "Existing Git repository detected"
else
  info "Initialising Git repository"
  git init -b main
fi

# Make sure the repository is not a bare Git repository.
[[ "$(git rev-parse --is-bare-repository)" == "false" ]] ||
  err "Bare repositories are not supported"

# Check commit identity, allowing local or global config.
git config user.name >/dev/null ||
  err 'Set Git user.name first'

git config user.email >/dev/null ||
  err 'Set Git user.email first'

# README - never overwrite existing content.
if [[ "$create_readme" == true && ! -e README.md ]]; then
  info "Creating README.md"
  printf '# %s\n\nProject repository.\n' \
    "$readme_title" > README.md
fi

# Gitignore - never overwrite an existing file.
if [[ "$create_gitignore" == true &&
      ! -e .gitignore ]]; then

  info "Creating .gitignore"

  cat > .gitignore <<'EOF'
# Operating systems
.DS_Store
Thumbs.db

# Editors
.vscode/
.idea/
*.swp
*.swo

# Environment variables and secrets
.env
.env.*
!.env.example
!.env.sample
*.local
*.pem
*.key

# Python
__pycache__/
*.py[cod]
.venv/
venv/
.pytest_cache/

# Node.js
node_modules/
npm-debug.log*
dist/
build/

# Logs
*.log
logs/

# Temporary files
tmp/
temp/
.cache/
EOF
fi

info "Checking project files"

# Show a preview of the files Git considers untracked.
git status --short

# Stage the existing project.
# This honours .gitignore and any existing exclusion rules.
git add -A

if ! git diff --cached --quiet; then
  info "Creating Git commit"
  git commit -m "Initial project import / update"
else
  info "No new changes to commit"
fi

# Ensure there is at least one commit.
git rev-parse --verify HEAD >/dev/null 2>&1 ||
  err "No commits found. Add project files before pushing."

# Preserve an existing branch and its history.
branch="$(git branch --show-current)"

[[ -n "$branch" ]] ||
  err "Detached HEAD detected. Check out a branch first."

info "Using branch: $branch"

# Check whether the remote GitHub repository exists.
info "Checking GitHub repository"

if gh repo view "$full_repo" >/dev/null 2>&1; then
  info "GitHub repository already exists: $full_repo"
else
  info "Creating GitHub repository: $full_repo"

  gh repo create "$full_repo" \
    "--$visibility"

  info "GitHub repository created"
fi

remote_url="git@github.com:${full_repo}.git"

# Optional repository-specific SSH deploy key.
if [[ "$deploy_key" == true ]]; then

  info "Configuring SSH deploy key"

  mkdir -p "$HOME/.ssh"
  chmod 700 "$HOME/.ssh"

  key_name="${owner}_${repo_name}_deploy_key"
  key_path="$HOME/.ssh/$key_name"
  ssh_config="$HOME/.ssh/config"
  host_alias="github-${owner}-${repo_name}"

  if [[ ! -f "$key_path" ]]; then
    ssh-keygen \
      -t ed25519 \
      -C "${full_repo} deploy key" \
      -f "$key_path" \
      -N ""
  fi

  [[ -f "${key_path}.pub" ]] ||
    err "Deploy public key is missing"

  chmod 600 "$key_path"
  chmod 644 "${key_path}.pub"

  # Check whether this key is already installed.
  public_key="$(cat "${key_path}.pub")"

  existing_keys="$(
    gh repo deploy-key list \
      --repo "$full_repo" \
      --json key \
      --jq '.[].key'
  )"

  if grep -Fxq "$public_key" <<< "$existing_keys"; then
    info "Deploy key already registered"
  else
    info "Registering writable deploy key"

    gh repo deploy-key add "${key_path}.pub" \
      --repo "$full_repo" \
      --title "$key_name" \
      --allow-write
  fi

  touch "$ssh_config"
  chmod 600 "$ssh_config"

  # Avoid modifying an existing host definition.
  if ! grep -Eq \
      "^[[:space:]]*Host[[:space:]]+${host_alias}([[:space:]]|$)" \
      "$ssh_config"; then

    cat >> "$ssh_config" <<EOF

Host ${host_alias}
  HostName github.com
  User git
  IdentityFile ${key_path}
  IdentitiesOnly yes
EOF
  fi

  remote_url="git@${host_alias}:${full_repo}.git"
fi

# Configure origin without overwriting an unrelated remote.
info "Configuring origin"

if git remote get-url origin >/dev/null 2>&1; then

  existing_origin="$(git remote get-url origin)"

  case "$existing_origin" in
    "git@github.com:${full_repo}.git"|\
    "https://github.com/${full_repo}.git"|\
    "https://github.com/${full_repo}"|\
    "ssh://git@github.com/${full_repo}.git"|\
    "$remote_url")
      git remote set-url origin "$remote_url"
      ;;
    *)
      err "origin already points to another repository:
$existing_origin

Resolve this manually before rerunning."
      ;;
  esac

else
  git remote add origin "$remote_url"
fi

# Push branch to GitHub.
if [[ "$push_changes" == true ]]; then

  info "Pushing project to GitHub"

  git push -u origin "$branch"

  info "Push completed successfully"
else
  info "Push skipped (--no-push)"
fi

echo
echo "=============================================="
echo " GitHub repository setup complete"
echo "=============================================="
echo
echo " Local path: $project_dir"
echo " Repository: $full_repo"
echo " Branch:     $branch"
echo " Remote:     $(git remote get-url origin)"
echo " GitHub URL: https://github.com/$full_repo"
echo

if [[ "$push_changes" == false ]]; then
  echo "To push later:"
  echo "  cd \"$project_dir\""
  echo "  git push -u origin \"$branch\""
fi

