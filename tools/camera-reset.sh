#!/bin/sh
# Recover a frozen camera (app shows black, "in use by another process").
# No sudo, no reboot. Close or reload the app using the camera afterwards.
set -eu
systemctl --user restart wireplumber.service
sleep 3
wpctl status | grep -q 'Built-in Front Camera' \
  && echo "Camera released and re-published. Reload the page/app." \
  || echo "Camera source not visible yet; run tools/verify.sh" >&2
