#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

make_repo() {
    local repo="$1"
    git init -q "$repo"
    git -C "$repo" symbolic-ref HEAD refs/heads/main
    mkdir -p "$repo/config"
    cp "$root/config/guard.yml" "$repo/config/guard.yml"
    cp -R "$root/bin" "$repo/bin"
}

run_guard() {
    local repo="$1"
    shift
    (cd "$repo" && bash bin/git-guard-push.sh "$@")
}

repo="$tmp/clean"
make_repo "$repo"

output=$(run_guard "$repo" --dry-run)
case "$output" in
    "dry run: git push") ;;
    *)
        echo "unexpected dry-run output: $output" >&2
        exit 1
        ;;
esac

help_output=$(run_guard "$repo" --help)
case "$help_output" in
    Usage:*) ;;
    *)
        echo "unexpected help output" >&2
        exit 1
        ;;
esac

if run_guard "$repo" --dry-run --force >/dev/null 2>&1; then
    echo "force push should be blocked" >&2
    exit 1
fi

if run_guard "$repo" --dry-run --force-with-lease >/dev/null 2>&1; then
    echo "lease force push should be blocked" >&2
    exit 1
fi

git -C "$repo" add config/guard.yml
if run_guard "$repo" --dry-run >/dev/null 2>&1; then
    echo "dirty tree should be blocked" >&2
    exit 1
fi

repo2="$tmp/protected"
make_repo "$repo2"
sed -i.bak 's/force_push: deny/force_push: allow/' "$repo2/config/guard.yml"
rm -f "$repo2/config/guard.yml.bak"
if run_guard "$repo2" --dry-run --force-with-lease >/dev/null 2>&1; then
    echo "protected branch force push should be blocked" >&2
    exit 1
fi

echo "guard tests passed"
