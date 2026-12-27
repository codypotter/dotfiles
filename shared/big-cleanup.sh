#!/usr/bin/env bash
# Clears regenerable dev/app caches for the CURRENT macOS user. Run once per account.
#
#   big-cleanup.sh               clean caches that re-download or rebuild. If Colima is running, also
#                                removes stopped containers (and any data inside them) and unused images
#   big-cleanup.sh --dry-run     show what would be removed and how big it is
#   big-cleanup.sh --deep        also: unused anonymous Docker volumes (named ones are kept), Playwright
#                                browsers, JetBrains caches, cargo registry, runner tool cache, Trash
#   big-cleanup.sh --nuke-colima delete the Colima VM and its Docker data disk entirely
#   big-cleanup.sh --skip-if-ci-busy  do nothing if a GitHub Actions job is running (for scheduled runs)
set -uo pipefail
shopt -s nullglob

DRY=0 DEEP=0 NUKE_COLIMA=0 SKIP_IF_BUSY=0
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY=1 ;;
    --deep) DEEP=1 ;;
    --nuke-colima) NUKE_COLIMA=1 ;;
    --skip-if-ci-busy) SKIP_IF_BUSY=1 ;;
    -h|--help) awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"; exit 0 ;;
    *) echo "unknown option: $arg (try --help)" >&2; exit 2 ;;
  esac
done

if (( EUID == 0 )); then
  echo "Don't run this as root. Log in as the user (e.g. 'sudo su - codywork') and run it there." >&2
  exit 1
fi

export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
LIB="$HOME/Library"
CACHES="$LIB/Caches"
APPSUP="$LIB/Application Support"

free_kb() { df -k /System/Volumes/Data | awk 'NR==2 {print $4}'; }
START_KB=$(free_kb)

section() { printf '\n\033[1m== %s ==\033[0m\n' "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }
running() { pgrep -u "$EUID" -f "$1" >/dev/null 2>&1; }

nuke() {
  local p size
  for p in "$@"; do
    case "$p" in ""|/|"$HOME"|"$HOME/"|"$LIB"|"$CACHES"|"$APPSUP") continue ;; esac
    [[ -e "$p" ]] || continue
    size=$(du -sh "$p" 2>/dev/null | cut -f1)
    if (( DRY )); then
      printf '  would remove %6s  %s\n' "$size" "$p"
    else
      printf '  removing     %6s  %s\n' "$size" "$p"
      # Go's module cache is read-only, so a plain rm -rf fails on it.
      rm -rf "$p" 2>/dev/null || { chmod -R u+w "$p" 2>/dev/null; rm -rf "$p" 2>/dev/null; } \
        || echo "  (could not fully remove $p)"
    fi
  done
}

run() {
  if (( DRY )); then
    printf '  would run: %s\n' "$*"
  else
    printf '  running: %s\n' "$*"
    "$@" || echo "  (failed, continuing)"
  fi
}

# Skip an app's caches while the app is open; deleting them underneath it can crash it.
app_cache() {
  local pattern=$1; shift
  if running "$pattern"; then
    echo "  skipping $pattern caches (app is running; quit it and re-run to clear)"
    return
  fi
  nuke "$@"
}

if (( SKIP_IF_BUSY )) && running "Runner.Worker"; then
  echo "$(date): a GitHub Actions job is running; skipping cleanup"
  exit 0
fi

echo "Cleaning caches for $(whoami)$( (( DRY )) && echo ' (dry run)')$( (( DEEP )) && echo ' (deep)')"

section "Go"
if have go; then
  nuke "$(go env GOCACHE)" "$(go env GOMODCACHE)"
else
  nuke "$CACHES/go-build" "$HOME/go/pkg/mod"
fi
nuke "$CACHES/goimports" "$CACHES/gopls" "$CACHES/golangci-lint"

section "Node / JS"
nuke "$HOME/.npm/_cacache" "$HOME/.npm/_npx" "$HOME/.nvm/.cache" \
     "$CACHES/node-gyp" "$CACHES/typescript" "$CACHES/Yarn" "$HOME/.yarn/berry/cache"
have pnpm && run pnpm store prune

section "Python"
nuke "$CACHES/pip" "$CACHES/pypoetry" "$HOME/.cache/pip" "$HOME/.cache/uv"

section "Homebrew"
nuke "$CACHES/Homebrew"
if have brew && [[ -w "$(brew --prefix)" ]]; then
  run brew cleanup --prune=all -s
fi

section "Apps and browsers"
app_cache "Firefox.app"            "$CACHES/Firefox" "$CACHES/Mozilla"
app_cache "Google Chrome.app"      "$CACHES/Google"
app_cache "Spotify.app"            "$CACHES/com.spotify.client"
app_cache "Visual Studio Code.app" "$CACHES/com.microsoft.VSCode" \
  "$APPSUP/Code/"{Cache,CachedData,CachedExtensionVSIXs,"Code Cache",GPUCache,DawnGraphiteCache,DawnWebGPUCache}
app_cache "Discord.app" \
  "$APPSUP/discord/"{Cache,"Code Cache",GPUCache,DawnGraphiteCache,DawnWebGPUCache}
app_cache "Slack.app" \
  "$APPSUP/Slack/"{Cache,"Code Cache",GPUCache,"Service Worker/CacheStorage"}
app_cache "Microsoft Teams.app"    "$LIB/Containers/com.microsoft.teams2/Data/Library/Caches"
nuke "$CACHES/colima"
for updater in "$CACHES"/*.ShipIt "$CACHES"/*-updater; do nuke "$updater"; done

section "Docker / Colima"
# colima-on-ssd.zsh only loads in interactive shells, so find the SSD copy here too (e.g. under sudo -iu).
SSD_COLIMA="/Volumes/Dev/colima/$(id -un)"
[[ -z "${COLIMA_HOME:-}" && -d "$SSD_COLIMA" ]] && export COLIMA_HOME="$SSD_COLIMA"
COLIMA_DIR="${COLIMA_HOME:-$HOME/.colima}"
if have colima; then
  if (( NUKE_COLIMA )); then
    run colima delete --data --force
  elif colima status >/dev/null 2>&1; then
    if (( DEEP )); then
      run docker system prune -af --volumes
    else
      run docker system prune -af
    fi
    # Hands freed blocks back to macOS; without it the VM disk file stays the same size.
    run colima ssh -- sudo fstrim -a
  elif [[ -d "$COLIMA_DIR/_lima/colima" || -n "$(ls -A "$COLIMA_DIR/_lima/_disks" 2>/dev/null)" ]]; then
    echo "  colima is stopped; its disks use $(du -sh "$COLIMA_DIR" 2>/dev/null | cut -f1)."
    echo "  Start it and re-run to prune images, or use --nuke-colima to delete it."
  fi
fi

section "GitHub Actions runner"
RUNNER_DIR="$HOME/actions-runner"
if [[ -d "$RUNNER_DIR" ]]; then
  if running "Runner.Worker"; then
    echo "  a job is running right now; skipping"
  else
    nuke "$RUNNER_DIR/_work/_temp" "$RUNNER_DIR/_work/_actions"
    (( DEEP )) && nuke "$RUNNER_DIR/_work/_tool"
    if (( DRY )); then
      echo "  would delete $(find "$RUNNER_DIR/_diag" -type f -mtime +14 2>/dev/null | wc -l | tr -d ' ') runner logs older than 14 days"
    else
      find "$RUNNER_DIR/_diag" -type f -mtime +14 -delete 2>/dev/null
    fi
  fi
else
  echo "  none"
fi

if (( DEEP )); then
  section "Deep"
  nuke "$CACHES/ms-playwright" "$CACHES/JetBrains" \
       "$HOME/.cargo/registry/cache" "$HOME/.cargo/registry/src" "$HOME/.cargo/git/checkouts"
  nuke "$HOME/.Trash/"* "$HOME/.Trash/".[!.]*
fi

section "Not touched (check these yourself)"
for p in "$HOME/Downloads" "$HOME/.Trash" "$HOME/.rbenv/versions/"* "$HOME/.nvm/versions/node/"* \
         "$HOME/.rustup/toolchains/"* "$LIB/Developer"; do
  [[ -e "$p" ]] || continue
  size=$(du -sh "$p" 2>/dev/null | cut -f1)
  printf '  %6s  %s\n' "${size:-?}" "$p"
done

END_KB=$(free_kb)
echo
if (( DRY )); then
  echo "Dry run: nothing was deleted."
else
  date +%s > "$HOME/.big-cleanup-last"
  awk -v s="$START_KB" -v e="$END_KB" 'BEGIN { printf "Freed %.1f GB. Free space now %.1f GB.\n", (e-s)/1048576, e/1048576 }'
fi
