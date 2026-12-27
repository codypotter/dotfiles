# dotfiles

| File | What it is |
|---|---|
| `zsh/zshrc` | My `~/.zshrc` |
| `git/gitconfig` | My `~/.gitconfig` |
| `git/ignore` | Global gitignore (`~/.config/git/ignore`) |
| `shared/big-cleanup.sh` | Clears regenerable dev/app caches for the current user. Run `--help` for options. |
| `shared/disk-space-warning.zsh` | Prints a disk-space summary when a shell starts, and warns when space is low. |
| `shared/colima-on-ssd.zsh` | Keeps Colima's VM and Docker data on the SSD's `Dev` volume. |
| `shared/runner-cleanup.plist` | Runs the cleanup weekly (Sunday 4am) as the `runner` account. |

## Install

```bash
git clone https://github.com/codypotter/dotfiles ~/Projects/dotfiles
~/Projects/dotfiles/install.sh
```

This symlinks the two shared scripts into `/Users/Shared` so every account on the Mac can use them, and links the zsh and git config for the repo owner.

## Other accounts on the same Mac

Add these lines to that account's `~/.zshrc`:

```bash
[ -r /Users/Shared/colima-on-ssd.zsh ] && source /Users/Shared/colima-on-ssd.zsh
[ -r /Users/Shared/disk-space-warning.zsh ] && source /Users/Shared/disk-space-warning.zsh
```

Then run the cleanup from that account (for example after `sudo su - codywork`):

```bash
/Users/Shared/big-cleanup.sh --dry-run
```

## One-time SSD and runner setup

```bash
sudo diskutil enableOwnership /Volumes/Dev
for u in codywork codypotter; do sudo install -d -o $u -g staff -m 700 /Volumes/Dev/colima/$u; done
sudo install -o root -g wheel -m 644 ~/Projects/dotfiles/shared/runner-cleanup.plist /Library/LaunchDaemons/local.runner-cleanup.plist
sudo launchctl bootstrap system /Library/LaunchDaemons/local.runner-cleanup.plist
```

First Colima start in each account, with the Docker disk capped at 60 GiB: `colima start --cpus 4 --memory 4 --disk 60`
