#!/usr/bin/env bash
set -euo pipefail

# Start, inspect, or stop a background caffeinate session (macOS).
# Sessions are recognized by their flags, so other tools' caffeinate
# processes (e.g. `caffeinate -i -t 300`) are never touched.
SESSION_PATTERN='^caffeinate -d?ims -t [0-9]+$'

usage() {
  echo "Usage: keep-awake.sh start [8h|90m] [--display] | status | stop" >&2
  exit 2
}

session_pids() {
  pgrep -U "$(id -u)" -f "$SESSION_PATTERN" || true
}

print_status() {
  local pids pid started seconds end
  pids="$(session_pids)"
  if [ -z "$pids" ]; then
    echo "Not running"
    return
  fi
  for pid in $pids; do
    started="$(LC_ALL=C ps -o lstart= -p "$pid" | xargs)"
    seconds="$(ps -o args= -p "$pid" | awk '{ print $NF }')"
    end=$(($(LC_ALL=C date -j -f '%a %b %d %T %Y' "$started" +%s) + seconds))
    echo "Running (PID $pid) until $(date -r "$end" '+%a %b %d, %I:%M %p %Z')"
  done
}

start() {
  local duration="12h" flags="-ims" arg seconds old_pids pid
  for arg in "$@"; do
    case "$arg" in
      --display) flags="-dims" ;;
      *) duration="$arg" ;;
    esac
  done

  [[ "$duration" =~ ^([1-9][0-9]{0,3})([hm])$ ]] || usage
  seconds=$((BASH_REMATCH[1] * 60))
  if [ "${BASH_REMATCH[2]}" = h ]; then seconds=$((seconds * 60)); fi

  old_pids="$(session_pids)"
  nohup caffeinate "$flags" -t "$seconds" </dev/null >/dev/null 2>&1 &
  pid=$!
  sleep 0.5
  if ! kill -0 "$pid" 2>/dev/null; then
    echo "ERROR: caffeinate exited immediately" >&2
    exit 1
  fi
  # Stop the old session only after the new one is up.
  # shellcheck disable=SC2086 # One PID per word.
  if [ -n "$old_pids" ]; then kill $old_pids 2>/dev/null || true; sleep 0.2; fi

  print_status
  if pmset -g batt | grep -q 'Battery Power'; then
    echo "WARNING: on battery; full sleep prevention needs AC power"
  fi
}

stop() {
  local pids
  pids="$(session_pids)"
  if [ -z "$pids" ]; then
    echo "Not running"
    return
  fi
  # shellcheck disable=SC2086 # One PID per word.
  kill $pids
  echo "Stopped"
}

if ! command -v caffeinate >/dev/null 2>&1; then
  echo "ERROR: caffeinate not found; it is built into macOS only" >&2
  exit 1
fi

command="${1:-status}"
[ "$#" -eq 0 ] || shift
case "$command" in
  start) start "$@" ;;
  status) print_status ;;
  stop) stop ;;
  *) usage ;;
esac
