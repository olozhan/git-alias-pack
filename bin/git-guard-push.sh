#!/usr/bin/env bash
set -euo pipefail

usage() {
    cat <<'USAGE'
Usage: git-guard-push.sh [--dry-run] [git push options] [remote] [branch]

Checks config/guard.yml before running git push. Force flags are refused when
force_push is deny or the current branch is protected.
USAGE
}

dry_run=0
push_args=()

for arg in "$@"; do
    case "$arg" in
        --dry-run)
            dry_run=1
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            push_args+=("$arg")
            ;;
    esac
done

force=0
for arg in "${push_args[@]}"; do
    case "$arg" in
        --force|-f|--force-with-lease|--force-with-lease=*)
            force=1
            ;;
    esac
done

root=$(git rev-parse --show-toplevel 2>/dev/null) || {
    echo "not inside a git repository" >&2
    exit 2
}

config="$root/config/guard.yml"
if [ ! -f "$config" ]; then
    echo "missing config/guard.yml in $root" >&2
    exit 2
fi

protected=$(awk '
    /^protected_branches:/ { in_list = 1; next }
    /^[A-Za-z_]+:/ { in_list = 0 }
    in_list && /^[[:space:]]*-[[:space:]]*/ {
        sub(/^[[:space:]]*-[[:space:]]*/, "")
        print
    }
' "$config")

force_policy=$(awk -F': *' '/^force_push:/ { print $2; exit }' "$config")
require_clean=$(awk -F': *' '/^require_clean:/ { print $2; exit }' "$config")
force_policy=${force_policy:-deny}
require_clean=${require_clean:-true}

branch=$(git symbolic-ref --short HEAD 2>/dev/null || true)
if [ -z "$branch" ]; then
    branch=$(git rev-parse --short HEAD)
fi

if [ "$require_clean" = "true" ]; then
    if ! git diff --quiet || ! git diff --cached --quiet; then
        echo "working tree has uncommitted changes" >&2
        exit 3
    fi
fi

if [ "$force" -eq 1 ]; then
    if [ "$force_policy" = "deny" ]; then
        echo "force pushes are disabled" >&2
        exit 4
    fi
    while IFS= read -r protected_branch; do
        if [ "$branch" = "$protected_branch" ]; then
            echo "force push to protected branch $branch blocked" >&2
            exit 4
        fi
    done <<< "$protected"
fi

if [ "$dry_run" -eq 1 ]; then
    printf 'dry run: git push'
    for arg in "${push_args[@]}"; do
        printf ' %s' "$arg"
    done
    printf '\n'
    exit 0
fi

git push "${push_args[@]}"
