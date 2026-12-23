# Samsung Galaxy Book6 Pro built-in camera on Ubuntu

Drivers, a libcamera build, colour tuning and scripts that make the built-in
camera of the Samsung Galaxy Book6 Pro work on Ubuntu, including in Brave and
Firefox.

Result: 1920x1088 at 30 fps, calibrated colour.

## Requirements

- Samsung Galaxy Book6 Pro whose ACPI tables contain the `SSLC2000` sensor.
  Tested on model NP960XJG, BIOS PAMB.1.5.74.371, Intel Panther Lake IPU7
  (PCI ID `8086:b05d`).
- Ubuntu 26.10, kernel 7.3 (tested on 7.3.0-9-generic).
- x86_64. The libcamera build installs to `/usr/local/lib/x86_64-linux-gnu`.
- sudo access. One reboot.

## How it works

```
ACPI SSLC2000 ─► sc200pc driver ─► IPU7 CSI-2/ISYS ─► libcamera (Simple pipeline + SoftISP)
                                                    ─► PipeWire/WirePlumber ─► browser / apps
```

The sensor is a raw MIPI camera, not a USB webcam. Apps cannot open
`/dev/video*` directly. They go through libcamera via PipeWire.
Only one app can use the camera at a time.

## Installation

Clone the repo and run every command from its root folder:

```bash
git clone <repository-url> definit-fix
cd definit-fix
```

Steps 1–3 end with one reboot. Steps 4–7 do not need a reboot.

### 1. Expose the camera in ACPI

The BIOS only declares the sensor when the OS identifies as Windows 2022.
In `/etc/default/grub`, add `acpi_osi="Windows 2022"` to
`GRUB_CMDLINE_LINUX_DEFAULT`. Keep your existing options and escape the inner
quotes:

```
GRUB_CMDLINE_LINUX_DEFAULT="quiet splash acpi_osi=\"Windows 2022\""
```

Then run:

```bash
sudo update-grub
```

`Windows 2021` does not work. Do not replace the DSDT/SSDT tables or write to
ACPI NVS memory.

### 2. Install Ubuntu packages

```bash
sudo apt install intel-ipu7-dkms linux-firmware-intel-graphics dkms \
  libcamera-tools libcamera-ipa libcamera-v4l2 gstreamer1.0-libcamera \
  libspa-0.2-libcamera pipewire wireplumber v4l-utils \
  xdg-desktop-portal xdg-desktop-portal-gnome
```

### 3. Install the sensor drivers (DKMS)

Only do this on a laptop that exposes `SSLC2000`.

```bash
sudo cp -r drivers/sc200pc             /usr/src/sc200pc-0.9.0
sudo cp -r drivers/ipu-bridge-sslc2000 /usr/src/ipu-bridge-sslc2000-1.0
sudo dkms install -m ipu-bridge-sslc2000 -v 1.0
sudo dkms install -m sc200pc -v 0.9.0
```

DKMS rebuilds both modules on kernel updates.

Reboot now.

### 4. Allow DMA-heap access and join the `video` group

SoftISP needs access to `/dev/dma_heap`.

```bash
sudo cp config/99-dma-heap.rules /etc/udev/rules.d/
sudo udevadm control --reload && sudo udevadm trigger --subsystem-match=dma_heap
sudo usermod -aG video "$USER"
```

If you were not already in the `video` group, log out and back in.

### 5. Install the libcamera build

Ubuntu's libcamera works, but its SoftISP default gamma makes this sensor too
dark. This build (libcamera 0.7.0, gamma 3.3) installs to `/usr/local`, which
takes precedence over Ubuntu's libcamera. The distro packages stay untouched.

```bash
sudo ./libcamera/install-libcamera.sh
cam --list
```

The script checks `libcamera/SHA256SUMS` first. `cam --list` should show
`1: Internal front camera (\_SB_.LNK0)`.

These warnings are expected and harmless:
`No static properties available for 'sc200pc'` and
`Failed to create camera sensor helper`.

The library and `ipa_soft_simple.so` / `.so.sign` must always be installed
together, because libcamera checks the IPA signature against the library.
To build libcamera yourself, see [libcamera/BUILD.md](libcamera/BUILD.md).

### 6. Install the colour tuning (no sudo)

The `/usr/local` libcamera does not search `/usr/share/libcamera/ipa`, so a
WirePlumber drop-in sets `LIBCAMERA_IPA_CONFIG_PATH` to
`~/.config/libcamera-tuning`. Without it, libcamera falls back to
`uncalibrated.yaml` and the image is grey and washed out.

```bash
mkdir -p ~/.config/libcamera-tuning/simple ~/.config/systemd/user/wireplumber.service.d
cp config/sc200pc.yaml ~/.config/libcamera-tuning/simple/
cp config/wireplumber-libcamera-tuning.conf ~/.config/systemd/user/wireplumber.service.d/libcamera-tuning.conf
systemctl --user daemon-reload && systemctl --user restart wireplumber
journalctl --user -u wireplumber -b | grep 'Using tuning'
```

The last command must show a path under `~/.config/libcamera-tuning/`.

### 7. Enable the camera in browsers

- **Brave (Snap):** close Brave completely, then run
  `./browsers/enable-brave-pipewire-camera.sh`. It backs up the profile's
  `Local State` file and turns on `brave://flags/#enable-webrtc-pipewire-camera`.
- **Firefox (Snap):** append `browsers/firefox-user.js` to your profile's
  `user.js` (`~/snap/firefox/common/.mozilla/firefox/<profile>/user.js`), then
  restart Firefox.

On a website, pick **Built-in Front Camera**.

## Usage

Check every layer of the stack:

```bash
./tools/verify.sh
```

Every line should show `[OK]`. To check real frames, first close the camera in
all apps, then run:

```bash
cam -c1 --capture=30 --file=/tmp/frame#.ppm
```

Expect about 30 fps at 1920x1088.

If the camera freezes (black video, "in use by another process"), run
`./tools/camera-reset.sh` and reload the page. It restarts WirePlumber, which
causes about one second of audio interruption. No reboot is needed.

### Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Black video; `cam` prints "Pipeline handler in use by another process" | The libcamera source in WirePlumber froze while holding the camera | `./tools/camera-reset.sh`, then reload the page |
| Camera missing after a kernel update | DKMS modules not rebuilt | `dkms status`; `sudo dkms autoinstall`; reboot |
| `cam --list` shows nothing | ACPI option missing or sensor driver not loaded | Sections 1–2 of `./tools/verify.sh` |
| Grey, washed-out or magenta image | Tuning not loaded | Step 6; check the `Using tuning` log line |
| Green/yellow cast or dull colours | Old tuning in use | Copy `config/sc200pc.yaml` again (step 6) |
| Camera not offered in Brave | PipeWire camera flag off | Step 7 |
| Noise or coloured specks in low light | Sensor limit; SoftISP has no denoise stage | Add light. Do not raise the gain further. |
| `Device or resource busy` when testing with `cam` | Another app is streaming | Close the camera in all apps |

### Adjusting colour

`tools/make-ccm-candidate.py OUTDIR GREEN_SCALE SATURATION` writes a test
tuning to `OUTDIR/simple/sc200pc.yaml`.

1. Generate a candidate:
   `python3 tools/make-ccm-candidate.py /tmp/try 0.8 1.4`
2. Close the camera in all apps, then test it without touching your setup:
   `LIBCAMERA_IPA_CONFIG_PATH=/tmp/try cam -c1 --capture=60 --file=/tmp/f#.ppm`.
   Judge the last frames, after exposure and white balance settle.
3. If it looks better, copy `/tmp/try/simple/sc200pc.yaml` to
   `~/.config/libcamera-tuning/simple/` and restart WirePlumber.

The shipped `config/sc200pc.yaml` uses green 0.8 and saturation 1.6, and also
scales red by 0.93. The script has no red option, so it cannot reproduce the
red scaling. Saturation preserves luma, so whites and greys stay neutral.

### Rollback

- **Colour tuning:** delete
  `~/.config/systemd/user/wireplumber.service.d/libcamera-tuning.conf`, then run
  `systemctl --user daemon-reload && systemctl --user restart wireplumber`.
- **libcamera build:** delete the files listed in
  [libcamera/BUILD.md](libcamera/BUILD.md#files-installed-by-install-libcamerash),
  then run `sudo ldconfig`. Ubuntu's libcamera takes over again.
- **Drivers:** run `sudo dkms remove sc200pc/0.9.0 --all` and
  `sudo dkms remove ipu-bridge-sslc2000/1.0 --all`, then reboot.

## Project structure

| Path | Contents |
|---|---|
| `drivers/sc200pc/` | DKMS source of the SC200PC sensor driver (195 MHz link, total gain up to 0x800) |
| `drivers/ipu-bridge-sslc2000/` | DKMS ipu-bridge that knows the `SSLC2000` ACPI ID |
| `libcamera/` | libcamera 0.7.0 binaries, installer, checksums, build notes |
| `config/99-dma-heap.rules` | udev rule giving the `video` group access to DMA heaps |
| `config/sc200pc.yaml` | Colour tuning: black level 4096, CCM, 1.6x saturation |
| `config/wireplumber-libcamera-tuning.conf` | WirePlumber drop-in that loads the tuning |
| `browsers/` | Brave PipeWire-camera enabler, Firefox pref |
| `tools/` | `verify.sh` health check, `camera-reset.sh`, tuning generator |

## License

MIT for this repository's own files (scripts, configs, docs). See `LICENSE`.

Some parts come from other projects and keep their own licenses:

- `drivers/ipu-bridge-sslc2000/`: GPL-2.0, from the Linux kernel.
- `drivers/sc200pc/`: declares GPL (`MODULE_LICENSE("GPL")`). Based on
  <https://github.com/Jabbslad/sc200pc-linux>, which does not state a license.
- `libcamera/` binaries: libcamera, LGPL-2.1-or-later (`cam`: GPL-2.0-or-later).
  See [libcamera/BUILD.md](libcamera/BUILD.md) for the source and the change.
- `config/sc200pc.yaml`: CC0-1.0.
