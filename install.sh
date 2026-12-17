#!/usr/bin/env bash
#
# install.sh — Manage symlinks for skills and selected config/scripts.
#
# Usage:
#   ./install.sh             # create symlinks
#   ./install.sh --with-wsl  # also enable Beyond Compare for jj on WSL
#   ./install.sh --remove    # remove symlinks owned by this checkout
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SKILLS_DIR="${HOME}/.copilot/skills"

remove=false
with_wsl=false
case "$#:${1:-}" in
    0:) ;;
    1:--with-wsl) with_wsl=true ;;
    1:--remove) remove=true ;;
    *)
        echo "Usage: $0 [--with-wsl | --remove]" >&2
        exit 2
        ;;
esac

ensure_link() {
    local source="$1"
    local target="$2"
    local label="$3"

    if [[ -L "$target" ]]; then
        local current
        current="$(readlink "$target")"

        if [[ "$current" != "$source" ]]; then
            echo "WARN:    $target points to $current (leaving alone)" >&2
        elif $remove; then
            rm "$target"
            echo "removed: $target"
        else
            echo "exists:  $label -> $current"
        fi
    elif [[ -e "$target" ]]; then
        echo "WARN:    $target exists and is not a symlink (leaving alone)" >&2
    elif ! $remove; then
        mkdir -p "$(dirname "$target")"
        ln -s "$source" "$target"
        echo "linked:  $label -> $source"
    fi
}

for skill_dir in "$SCRIPT_DIR"/*/; do
    skill_name="$(basename "$skill_dir")"

    # Skip non-skill directories
    [[ -f "$skill_dir/SKILL.md" ]] || continue

    target="$SKILLS_DIR/$skill_name"

    ensure_link "$skill_dir" "$target" "$skill_name"
done

ensure_link "$SCRIPT_DIR/bc-wsl-diff" "${HOME}/bin/bc-wsl-diff" "bc-wsl-diff"
ensure_link "$SCRIPT_DIR/bc-wsl-edit" "${HOME}/bin/bc-wsl-edit" "bc-wsl-edit"
ensure_link "$SCRIPT_DIR/bc-wsl-merge" "${HOME}/bin/bc-wsl-merge" "bc-wsl-merge"
ensure_link "$SCRIPT_DIR/find-cargo.py" "${HOME}/bin/find-cargo" "find-cargo"
ensure_link "$SCRIPT_DIR/.jjconfig.toml" "${HOME}/.jjconfig.toml" ".jjconfig.toml"
ensure_link "$SCRIPT_DIR/.bash_aliases" "${HOME}/.bash_aliases" ".bash_aliases"
ensure_link "$SCRIPT_DIR/.inputrc" "${HOME}/.inputrc" ".inputrc"
ensure_link "$SCRIPT_DIR/bash-completion/jj" \
    "${XDG_DATA_HOME:-$HOME/.local/share}/bash-completion/completions/jj" "jj bash completion"
ensure_link "$SCRIPT_DIR/.gitignore" "${HOME}/.gitignore" ".gitignore"
ensure_link "$SCRIPT_DIR/.gitconfig.shared" "${HOME}/.gitconfig.shared" ".gitconfig.shared"

agency_dir="${AGENCY_GLOBAL_CONFIG_PATH:-$HOME/.local/agency}"
agency_yaml="$agency_dir/agency.yaml"
if ! $remove && [[ -e "$agency_yaml" || -L "$agency_yaml" ]]; then
    echo "WARN:    $agency_yaml already configures Agency (skipping Agency profile)" >&2
else
    ensure_link "$SCRIPT_DIR/agency/agency.toml" "$agency_dir/agency.toml" "Agency profile"
fi

if $with_wsl || $remove; then
    ensure_link "$SCRIPT_DIR/jj-wsl.toml" \
        "${XDG_CONFIG_HOME:-$HOME/.config}/jj/conf.d/90-beyond-compare.toml" "jj Beyond Compare"
fi
