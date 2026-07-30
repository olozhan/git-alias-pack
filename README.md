# git-alias-pack

Small Git alias pack for everyday branch work, plus a guard script that stops accidental force pushes to protected branches. It is aimed at people learning Git configuration: everything is plain Git config, Bash, and one YAML settings file.

## Quick start

```sh
git clone https://github.com/olozhan/git-alias-pack.git
cd git-alias-pack
./install.sh
git push-safe --dry-run
```

`install.sh` copies the pack into `~/.config/git-aliases` and adds one include entry to your global Git config. The repo-level `.gitconfig` includes `git/aliases.gitconfig`, so the aliases are easy to inspect before installing.

## Command reference

| Command | Purpose |
| --- | --- |
| `git st` | Short status |
| `git co <branch>` | Checkout |
| `git br` | Branches by committer date |
| `git lg` | One-line graph log |
| `git unstage <path>` | Remove from index |
| `git staged` | Staged diff stats |
| `git last` | Show last commit stats |
| `git amend` | Amend without changing message |
| `git find <text>` | Pickaxe commit search |
| `git push-safe` | Guarded push |

### Guard flags

| Flag | Effect |
| --- | --- |
| `--dry-run` | Print the push command and exit |
| `--force`, `-f` | Request a force push; blocked for protected branches |
| `--force-with-lease` | Also treated as a force push |
| `-h`, `--help` | Show usage |

### Settings in `config/guard.yml`

| Key | Values | Default in this pack |
| --- | --- | --- |
| `protected_branches` | YAML list | `main`, `release` |
| `force_push` | `deny` or `allow` | `deny` |
| `require_clean` | `true` or `false` | `true` |

### Exit codes

| Code | Meaning |
| --- | --- |
| `0` | Dry run or push completed |
| `2` | Not a Git repo or missing settings |
| `3` | Working tree has uncommitted changes |
| `4` | Force push blocked |

## Sample run

```console
$ git push-safe --dry-run
dry run: git push
$ git push-safe --dry-run --force
force pushes are disabled
$ echo $?
4
```

## Tests

```sh
bash tests/test_guard.sh
```

The tests create temporary repositories and check the clean-tree rule, protected branches, and force-push refusal without contacting a remote.

The guard is a local safety net, not a server-side policy. Keep branch protection enabled on the remote as well.
