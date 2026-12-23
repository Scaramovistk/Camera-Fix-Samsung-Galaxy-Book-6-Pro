#!/bin/sh
# Install the tested libcamera 0.7.0 Simple/SoftISP build into /usr/local.
# /usr/local/lib takes precedence over Ubuntu's libcamera, so the distro
# packages stay installed and untouched. Run with sudo.
set -eu
[ "$(id -u)" -eq 0 ] || { echo "Run with sudo." >&2; exit 1; }
cd "$(dirname "$0")"
sha256sum -c --quiet SHA256SUMS
L=/usr/local/lib/x86_64-linux-gnu
install -d "$L/libcamera/ipa" /usr/local/libexec/libcamera /usr/local/bin
install -m 0755 lib/libcamera.so.0.7.0 lib/libcamera-base.so.0.7.0 "$L/"
ln -sf libcamera.so.0.7.0 "$L/libcamera.so.0.7";       ln -sf libcamera.so.0.7 "$L/libcamera.so"
ln -sf libcamera-base.so.0.7.0 "$L/libcamera-base.so.0.7"; ln -sf libcamera-base.so.0.7 "$L/libcamera-base.so"
# The IPA module and its .sign must match the library (signature check).
install -m 0755 lib/libcamera/ipa/ipa_soft_simple.so "$L/libcamera/ipa/"
install -m 0644 lib/libcamera/ipa/ipa_soft_simple.so.sign "$L/libcamera/ipa/"
install -m 0755 libexec/soft_ipa_proxy libexec/v4l2-compat.so /usr/local/libexec/libcamera/
install -m 0755 cam /usr/local/bin/cam
ldconfig
echo "libcamera installed. Check: cam --list"
