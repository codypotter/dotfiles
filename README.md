# dotfiles

My macOS setup. The most reusable part is [`big-cleanup.sh`](shared/big-cleanup.sh), which clears developer and app caches, skips apps that are open, and gives the space Colima's Docker disk no longer needs back to macOS.

```console
$ ./shared/big-cleanup.sh --dry-run
Cleaning caches for you (dry run)

== Node / JS ==
  would remove   176M  /Users/you/.npm/_cacache
  would remove    24M  /Users/you/.nvm/.cache

== Homebrew ==
  would remove    82M  /Users/you/Library/Caches/Homebrew
  would run: brew cleanup --prune=all -s

== Apps and browsers ==
  skipping Firefox.app caches (app is running; quit it and re-run to clear)
  would remove   284M  /Users/you/Library/Application Support/Code/CachedExtensionVSIXs
...
Dry run: nothing was deleted.
```

**Run it with `--dry-run` first.** Without that flag it deletes things:

- If Colima is running, a normal run also deletes stopped containers, including any data inside them, and unused images.
- `--deep` also empties the Trash and deletes unused anonymous Docker volumes. Named volumes are kept.
- `--nuke-colima` deletes the Colima VM and all of its Docker data, including named volumes.

## What's here

| File | What it is |
|---|---|
| `zsh/zshrc` | My `~/.zshrc` |
| `git/gitconfig` | My `~/.gitconfig` |
| `git/ignore` | Global gitignore (`~/.config/git/ignore`) |
| `shared/big-cleanup.sh` | Clears regenerable dev/app caches for the current user. Run `--help` for options. |
| `shared/disk-space-warning.zsh` | Prints a disk-space summary when a shell starts, and warns when space is low. |
| `shared/colima-on-ssd.zsh` | Keeps Colima's VM and Docker data on the SSD's `Dev` volume. |
| `claude/settings.example.json` | Claude Code settings that keep its shell commands in a sandbox. Copied by hand, not linked. |
| `shared/runner-cleanup.plist` | Runs the cleanup weekly (Sunday 4am) as the `runner` account. |

## Install

> **Not me?** Copy the scripts you want instead of running `install.sh`. It links my `.zshrc` and `.gitconfig`, so it exits without changing anything unless your git email is mine. (Me, on a new Mac: run `git config --global user.email me@codypotter.com` first.)

```bash
git clone https://github.com/codypotter/dotfiles ~/Projects/dotfiles
~/Projects/dotfiles/install.sh
```

This symlinks the shared scripts into `/Users/Shared` so every account on the Mac can use them, and links the zsh and git config for the repo owner.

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

First, create the `Dev` volume on the SSD, capped at 200 GB. The SSD must already be formatted as APFS. This adds a volume next to any existing ones without erasing them. Find the SSD's APFS container with `diskutil list external` (it's the "synthesized" disk, such as `disk5`), then:

```bash
diskutil apfs addVolume disk5 APFS Dev -quota 200g   # replace disk5 with your container
```

Then set up the folders and the weekly cleanup:

```bash
sudo diskutil enableOwnership /Volumes/Dev
for u in codywork codypotter; do sudo install -d -o $u -g staff -m 700 /Volumes/Dev/colima/$u; done
sudo install -o root -g wheel -m 644 ~/Projects/dotfiles/shared/runner-cleanup.plist /Library/LaunchDaemons/local.runner-cleanup.plist
sudo launchctl bootstrap system /Library/LaunchDaemons/local.runner-cleanup.plist
```

First Colima start in each account, with the Docker disk capped at 60 GiB: `colima start --cpus 4 --memory 4 --disk 60`

## Claude Code sandbox

[`claude/settings.example.json`](claude/settings.example.json) runs Claude Code's shell commands in a sandbox. By default, they can't read or write my home folder outside `~/Projects`, and SSH, AWS and other credential files are blocked explicitly. It also denies the `security` command that reads Keychain passwords.

It's a guardrail, not a guarantee: Claude can still ask to run a command outside the sandbox, so read those requests before approving them, especially in auto mode, where an automated check may approve them for you.

To use it, merge it into `~/.claude/settings.json` and change `~/Projects` to wherever your code lives. Copy it instead of symlinking it: sandboxed commands can write to `~/Projects`, so a linked file there could be edited to loosen its own rules.

## License

[MIT](LICENSE)
