# Sourced from ~/.zshrc: prints a one-line disk summary at shell startup, and a warning when space is low.
# Override the low-space threshold with BIG_CLEANUP_THRESHOLD_GB=40 (set it before sourcing this file).
() {
  [[ -o interactive && -t 1 ]] || return
  zmodload -F zsh/datetime p:EPOCHSECONDS 2>/dev/null

  local threshold_gb=${BIG_CLEANUP_THRESHOLD_GB:-25}
  local -a df_kb
  df_kb=(${=$(df -k /System/Volumes/Data 2>/dev/null | awk 'NR==2 {print $2, $4}')})
  (( ${#df_kb} == 2 )) || return

  # Decimal GB, to match Finder and System Settings > Storage.
  local total_gb=$(( df_kb[1] * 1024 / 1000000000 ))
  local free_gb=$(( df_kb[2] * 1024 / 1000000000 ))
  local used_pct=$(( (df_kb[1] - df_kb[2]) * 100 / df_kb[1] ))

  local color=green
  (( free_gb < threshold_gb * 2 )) && color=yellow
  (( free_gb < threshold_gb )) && color=red

  local last="never" last_color=yellow stamp_file=$HOME/.big-cleanup-last
  if [[ -r $stamp_file ]]; then
    local days=$(( (EPOCHSECONDS - $(<$stamp_file)) / 86400 ))
    case $days in
      0) last="today" ;;
      1) last="yesterday" ;;
      *) last="$days days ago" ;;
    esac
    (( days < 30 )) && last_color=8
  fi

  print -P "%F{$color}disk: ${free_gb}GB free of ${total_gb}GB (${used_pct}%% used)%f%F{8} · %f%F{$last_color}last big clean up: $last%f"
  if (( free_gb < threshold_gb )); then
    print -P "%F{red}warning: low on space. Might be time for a big clean up: /Users/Shared/big-cleanup.sh --dry-run%f"
  fi
}
