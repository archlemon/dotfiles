#!/usr/bin/env bash

set -euo pipefail

WAYBAR_SIG="${WAYBAR_SIG:-12}"
OUTPUT_DIR="${OUTPUT_DIR:-$HOME/Videos/Captures}"
ICON=$'\uf030'

PID_FILE="${XDG_RUNTIME_DIR:-/run}/hyprcap_rec.pid"
CAPTURE="${XDG_CACHE_HOME:-$HOME/.cache}/hyprcap/capture.mp4"

usage() {
  cat <<EOF
Usage: $(basename "$0") [command]

Commands:
  status            Print waybar JSON for the module (default)
  click <mode>      Stop a running recording, else run 'hyprshot -m <mode>'
  rec <selection>   Toggle a hyprcap recording of <selection>
  stop              Stop the running recording
EOF
}

refresh() {
  pkill -SIGRTMIN+"$WAYBAR_SIG" waybar 2>/dev/null || true
}

rec_pid() {
  local pid
  [[ -r "$PID_FILE" ]] || return 1
  pid="$(<"$PID_FILE")"
  [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null || return 1
  echo "$pid"
}

holds_capture() {
  find "/proc/$1/fd" -lname "$CAPTURE" 2>/dev/null | grep -q .
}

make_json() {
  local pid elapsed
  if pid="$(rec_pid)"; then
    elapsed="$(ps -o etime= -p "$pid" | tr -d ' ')"
    printf '{"text":"%s","tooltip":"Recording %s\\nLMB/MMB: stop","class":"recording"}\n' "$ICON" "$elapsed"
  else
    printf '{"text":"%s","tooltip":"LMB: screenshot monitor\\nMMB: screenshot window\\nRMB: menu","class":"idle"}\n' "$ICON"
  fi
}

stop_recording() {
  local pid i
  pid="$(rec_pid)" || return 0

  hyprcap rec-stop >/dev/null 2>&1 || kill -INT "$pid" 2>/dev/null || true

  # wf-recorder can hang after finalising the file; kill it once the file is closed.
  for ((i = 0; i < 600; i++)); do
    kill -0 "$pid" 2>/dev/null || break
    if ((i >= 30)) && ! holds_capture "$pid"; then
      kill -KILL "$pid" 2>/dev/null || true
      break
    fi
    sleep 0.1
  done

  refresh
}

start_recording() {
  local selection="$1" name since hpid rc=0

  if [[ -e "$PID_FILE" ]] && ! rec_pid >/dev/null; then
    rm -f "$PID_FILE"
  fi

  name="capture_$(date +%F_%H-%M-%S).mp4"
  since="$(date +%s)"
  mkdir -p "$OUTPUT_DIR"

  hyprcap rec "$selection" -w -o "$OUTPUT_DIR" -f "$name" &
  hpid=$!

  while kill -0 "$hpid" 2>/dev/null && ! rec_pid >/dev/null; do
    sleep 0.2
  done
  refresh

  wait "$hpid" || rc=$?
  refresh

  if ((rc != 0)) && [[ -s "$CAPTURE" ]] && (($(stat -c %Y "$CAPTURE") >= since)); then
    mv "$CAPTURE" "$OUTPUT_DIR/$name"
    notify-send "Screen recording saved" "$OUTPUT_DIR/$name" 2>/dev/null || true
  fi
}

case "${1:-status}" in
  status)
    make_json
    ;;
  click)
    if rec_pid >/dev/null; then
      stop_recording
    else
      hyprshot -m "${2:?mode required}"
    fi
    ;;
  rec)
    if rec_pid >/dev/null; then
      stop_recording
    else
      start_recording "${2:?selection required}"
    fi
    ;;
  stop)
    stop_recording
    ;;
  -h | --help)
    usage
    ;;
  *)
    usage >&2
    exit 1
    ;;
esac
