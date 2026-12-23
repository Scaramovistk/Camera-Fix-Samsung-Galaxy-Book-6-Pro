# libcamera build

The binaries in this folder are libcamera v0.7.0 with one change: a higher
SoftISP default gamma. The stock value makes the SC200PC image too dark.

- Source: <https://git.libcamera.org/libcamera/libcamera.git>, tag `v0.7.0`
- Change: in `src/ipa/simple/algorithms/adjust.h`, set `kDefaultGamma` to `3.3`
  (tested range 3.0–3.3; 2.2 is too dark, 5.0 is washed out)
- Licenses: the libcamera libraries are LGPL-2.1-or-later; `cam` is
  GPL-2.0-or-later. See the libcamera source for the full texts.

## Rebuild from source

Install the build dependencies listed in libcamera's own documentation, then:

```bash
git clone --branch v0.7.0 https://git.libcamera.org/libcamera/libcamera.git
cd libcamera
# edit src/ipa/simple/algorithms/adjust.h: kDefaultGamma = 3.3
meson setup build -Dpipelines=simple,uvcvideo,vimc -Dipas=simple -Dcam=enabled -Dqcam=disabled
sudo ninja -C build install
sudo ldconfig
```

This installs to `/usr/local`, like `install-libcamera.sh`. A self-built IPA
module is signed with your build's key, so it will not match `SHA256SUMS`.

## Files installed by install-libcamera.sh

```
/usr/local/bin/cam
/usr/local/lib/x86_64-linux-gnu/libcamera.so.0.7.0       (+ .so.0.7, .so symlinks)
/usr/local/lib/x86_64-linux-gnu/libcamera-base.so.0.7.0  (+ .so.0.7, .so symlinks)
/usr/local/lib/x86_64-linux-gnu/libcamera/ipa/ipa_soft_simple.so
/usr/local/lib/x86_64-linux-gnu/libcamera/ipa/ipa_soft_simple.so.sign
/usr/local/libexec/libcamera/soft_ipa_proxy
/usr/local/libexec/libcamera/v4l2-compat.so
```

To remove the build, delete these files and run `sudo ldconfig`. Ubuntu's
libcamera then takes over again.
