# Chromium Browser (NetLinux build)

Chromium built from source with full media codec support for Ubuntu/Xubuntu.

## Why this build?

- **Built from source** — fully auditable, no binary blobs from Google
- **H.264/AAC codecs** — `ffmpeg_branding = "ChromeOS"` and `proprietary_codecs = true`
- **No snap confinement** — native `.deb` package, installs to `/opt/chromium.org/chromium/`
- **Widevine-ready** — DRM support compiled in (`enable_widevine = true`)
- **GTK integration** — native look on Xfce/GNOME/MATE desktops

## Install

```bash
# Add the NetLinux repository (one-time setup)
curl -fsSL https://packages.netlinux.co.uk/netlinux.gpg | sudo tee /etc/apt/trusted.gpg.d/netlinux.gpg > /dev/null
echo "deb https://packages.netlinux.co.uk/debian stable main" | sudo tee /etc/apt/sources.list.d/netlinux.list

# Install
sudo apt update
sudo apt install chromium-browser-stable
```

Or install from the `.deb` directly:

```bash
sudo dpkg -i chromium-browser-stable_*.deb
sudo apt-get install -f
```

## Build configuration

See [`args.gn`](args.gn) for the full GN build configuration.

## Building from source

Chromium is too large for GitHub Actions runners (43 GB source, 6.5 GB output, 13+ hours).
Builds happen locally using `build-and-release.sh`, which:

1. Builds chrome and the `.deb` packaging target
2. Repacks the `.deb` with xz compression
3. Creates a GitHub release with the `.deb` as an asset

The release triggers a webhook that updates the APT repository at `packages.netlinux.co.uk`.

### Prerequisites

- Chromium source checkout at `/home/graham/chromium/src/`
- Build dependencies: `sudo build/install-build-deps.sh --no-arm --no-chromeos-fonts --no-nacl`
- `gh` CLI authenticated: `gh auth login`
- 8+ cores, 16+ GB RAM, 50+ GB free disk space

### Build

```bash
./build-and-release.sh
```

## Package details

| Field | Value |
|-------|-------|
| Package | `chromium-browser-stable` |
| Install location | `/opt/chromium.org/chromium/` |
| Binary | `/usr/bin/chromium-browser-stable` |
| Desktop file | `/usr/share/applications/chromium-browser.desktop` |
| Version | 131.0.6778.264-1netlinux1 |
