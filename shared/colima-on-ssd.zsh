# Sourced from ~/.zshrc: keeps Colima's VM and Docker data on the external SSD's "Dev" volume.
# Each account gets its own folder. If the SSD isn't mounted, colima refuses to run.
export COLIMA_HOME="/Volumes/Dev/colima/${USER:-$(id -un)}"

colima() {
  if [[ ! -d $COLIMA_HOME || ! -w $COLIMA_HOME ]]; then
    print -u2 "colima: $COLIMA_HOME is missing or not writable. Is the SSD plugged in? (setup: dotfiles README)"
    return 1
  fi
  command colima "$@"
}
