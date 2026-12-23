#!/usr/bin/env bash
# Enable Brave's PipeWire camera feature for libcamera/IPU cameras.
# Run this only after Brave has been completely closed.

set -Eeuo pipefail

if pgrep -u "$(id -u)" -x brave >/dev/null || \
   pgrep -u "$(id -u)" -x brave-browser >/dev/null; then
    printf '%s\n' 'Brave is still running. Close every Brave window, then run this script again.' >&2
    exit 2
fi

state_file="$HOME/snap/brave/current/.config/BraveSoftware/Brave-Browser/Local State"

if [[ ! -f "$state_file" ]]; then
    printf 'Brave profile was not found: %s\n' "$state_file" >&2
    exit 1
fi

backup_file="${state_file}.before-pipewire-camera-$(date +%Y%m%d-%H%M%S)"
cp -a -- "$state_file" "$backup_file"

python3 - "$state_file" <<'PY'
import json
import os
import stat
import sys
import tempfile

path = sys.argv[1]
with open(path, encoding="utf-8") as source:
    data = json.load(source)

browser = data.setdefault("browser", {})
experiments = browser.setdefault("enabled_labs_experiments", [])
if not isinstance(experiments, list):
    raise SystemExit("Brave's enabled_labs_experiments setting has an unexpected format")

experiments[:] = [
    flag for flag in experiments
    if not isinstance(flag, str) or not flag.startswith("enable-webrtc-pipewire-camera@")
]
experiments.append("enable-webrtc-pipewire-camera@1")

mode = stat.S_IMODE(os.stat(path).st_mode)
fd, temporary = tempfile.mkstemp(prefix="Local State.", dir=os.path.dirname(path))
try:
    with os.fdopen(fd, "w", encoding="utf-8") as destination:
        json.dump(data, destination, ensure_ascii=False, separators=(",", ":"))
        destination.flush()
        os.fsync(destination.fileno())
    os.chmod(temporary, mode)
    os.replace(temporary, path)
except BaseException:
    try:
        os.unlink(temporary)
    except FileNotFoundError:
        pass
    raise
PY

printf '%s\n' 'Brave PipeWire camera support is enabled.'
printf 'Backup: %s\n' "$backup_file"
printf '%s\n' 'Start Brave again, then select “Built-in Front Camera” when a site asks for video.'
