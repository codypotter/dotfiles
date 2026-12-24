# dotfiles

| File | What it is |
|---|---|
| `zsh/zshrc` | My `~/.zshrc` |
| `git/gitconfig` | My `~/.gitconfig` |
| `git/ignore` | Global gitignore (`~/.config/git/ignore`) |
| `shared/big-cleanup.sh` | Clears regenerable dev/app caches for the current user. Run `--help` for options. |
| `shared/disk-space-warning.zsh` | Prints a disk-space summary when a shell starts, and warns when space is low. |

## Install

```bash
git clone https://github.com/codypotter/dotfiles ~/Projects/dotfiles
~/Projects/dotfiles/install.sh
```

This symlinks the two shared scripts into `/Users/Shared` so every account on the Mac can use them, and links the zsh and git config for the repo owner.

## Other accounts on the same Mac

Add this line to that account's `~/.zshrc`:

```bash
[ -r /Users/Shared/disk-space-warning.zsh ] && source /Users/Shared/disk-space-warning.zsh
```

Then run the cleanup from that account (for example after `sudo su - codywork`):

```bash
/Users/Shared/big-cleanup.sh --dry-run
```
