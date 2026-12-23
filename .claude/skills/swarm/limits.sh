#!/usr/bin/env bash
# Print how many agents this machine can run right now. Read-only.
# Usage: bash limits.sh [MB per agent, default 600]
# An agent CLI uses about 100-300 MB; the rest is room for the tests and builds it runs.
set -euo pipefail
per=${1:-600}
case $per in ''|*[!0-9]*|0*) echo "Usage: limits.sh [MB per agent]" >&2; exit 2 ;; esac

case $(uname -s) in
  Linux)
    total=$(awk '/^MemTotal:/ {print int($2/1024)}' /proc/meminfo)
    avail=$(awk '/^MemAvailable:/ {print int($2/1024)}' /proc/meminfo)
    cores=$(nproc) ;;
  Darwin)
    total=$(( $(sysctl -n hw.memsize) / 1048576 ))
    avail=$(vm_stat | awk '
      /page size of/ { for (i = 1; i <= NF; i++) if ($i == "of") size = $(i+1) }
      /^Pages (free|inactive|speculative):/ { gsub(/\./, "", $NF); pages += $NF }
      END { print int(pages * size / 1048576) }')
    cores=$(sysctl -n hw.ncpu) ;;
  *) echo "Unsupported system: $(uname -s). Ask the human for a pane cap." >&2; exit 1 ;;
esac

# Keep a quarter of memory free, and never less than 1 GB.
reserve=$(( total / 4 )); [ "$reserve" -ge 1024 ] || reserve=1024
cap=$(( (avail - reserve) / per )); limit=memory
[ "$cap" -ge 0 ] || cap=0
if [ "$cap" -gt "$cores" ]; then cap=$cores; limit=cores; fi

echo "panes: $cap"
echo "limited_by: $limit"
echo "memory_mb: $avail available of $total, $reserve kept free, $per per agent"
echo "cores: $cores"
echo "disk_free_gb: $(df -Pk . | awk 'NR==2 {print int($4/1048576)}')"
