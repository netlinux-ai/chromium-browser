#!/bin/bash
# Build Chromium .deb and create a GitHub release
#
# Prerequisites:
#   - Chromium source at /home/graham/chromium/src/
#   - Build dependencies installed (run build/install-build-deps.sh)
#   - gh CLI authenticated (gh auth login)
#
# Usage: ./build-and-release.sh

set -euo pipefail

CHROMIUM_SRC="/home/graham/chromium/src"
REPO="netlinux-ai/chromium-browser"

# Read version from source
MAJOR=$(grep '^MAJOR=' "$CHROMIUM_SRC/chrome/VERSION" | cut -d= -f2)
MINOR=$(grep '^MINOR=' "$CHROMIUM_SRC/chrome/VERSION" | cut -d= -f2)
BUILD=$(grep '^BUILD=' "$CHROMIUM_SRC/chrome/VERSION" | cut -d= -f2)
PATCH=$(grep '^PATCH=' "$CHROMIUM_SRC/chrome/VERSION" | cut -d= -f2)
VERSION="${MAJOR}.${MINOR}.${BUILD}.${PATCH}"
NETLINUX_VERSION="${VERSION}-1netlinux1"
TAG="v${NETLINUX_VERSION}"

DEB_ORIG="chromium-browser-stable_${VERSION}-1_amd64.deb"
DEB_FINAL="chromium-browser-stable_${NETLINUX_VERSION}_amd64.deb"

echo "=== Building Chromium ${VERSION} ==="

# Step 1: Ensure args.gn is in place
cp "$(dirname "$0")/args.gn" "$CHROMIUM_SRC/out/Default/args.gn"

# Step 2: Generate build files
cd "$CHROMIUM_SRC"
buildtools/linux64/gn gen out/Default

# Step 3: Build chrome and packaging targets
echo "Building chrome (this takes several hours on first build)..."
ninja -C out/Default chrome -j6

echo "Building packaging targets..."
ninja -C out/Default chrome/installer/linux:stable_deb -j6

# Step 4: Verify .deb was produced
if [ ! -f "out/Default/${DEB_ORIG}" ]; then
    echo "ERROR: .deb not found at out/Default/${DEB_ORIG}"
    exit 1
fi
echo "Built: out/Default/${DEB_ORIG} ($(du -h "out/Default/${DEB_ORIG}" | cut -f1))"

# Step 5: Repack with xz compression and netlinux version
echo "Repacking with xz compression..."
REPACK_DIR=$(mktemp -d)
cd "$REPACK_DIR"
ar x "$CHROMIUM_SRC/out/Default/${DEB_ORIG}"

# Update version in control
tar xf control.tar
sed -i "s/^Version: ${VERSION}-1$/Version: ${NETLINUX_VERSION}/" control
sed -i 's/^Maintainer: Chromium Linux Team <chromium-linux-packager@chromium.org>$/Maintainer: Graham Inggs <graham@netlinux.co.uk>/' control
rm control.tar
tar cf control.tar --format=gnu ./control ./postinst ./postrm ./prerm

# Compress with xz
xz -z9 data.tar
xz -z0 control.tar

# Assemble final .deb
ar rcs "$DEB_FINAL" debian-binary control.tar.xz data.tar.xz
mv "$DEB_FINAL" "$CHROMIUM_SRC/out/Default/"
cd "$CHROMIUM_SRC"
rm -rf "$REPACK_DIR"

echo "Repacked: out/Default/${DEB_FINAL} ($(du -h "out/Default/${DEB_FINAL}" | cut -f1))"

# Step 6: Create GitHub release
echo "Creating GitHub release ${TAG}..."
gh release create "$TAG" \
    --repo "$REPO" \
    --title "Chromium ${VERSION}" \
    --notes "Chromium ${VERSION} built from source with proprietary codecs (H.264/AAC) enabled.

Install: \`sudo dpkg -i ${DEB_FINAL} && sudo apt-get install -f\`" \
    "out/Default/${DEB_FINAL}"

echo "=== Done: https://github.com/${REPO}/releases/tag/${TAG} ==="
