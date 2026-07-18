#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")" && pwd)
target="${HOME}/.config/git-aliases"
backup="${target}.backup.$(date +%Y%m%d%H%M%S)"

if [ -e "$target" ]; then
    mv "$target" "$backup"
    echo "backup: $backup"
fi

mkdir -p "$target"
cp "$root/.gitconfig" "$target/.gitconfig"
cp -R "$root/git" "$target/git"
cp -R "$root/config" "$target/config"
cp -R "$root/bin" "$target/bin"
chmod +x "$target/bin/git-guard-push.sh"

include_path="$target/.gitconfig"
if ! git config --global --get-all include.path | grep -Fxq "$include_path"; then
    git config --global --add include.path "$include_path"
fi

echo "installed git aliases in $target"
echo "open a new shell or run: git push-safe --dry-run"
