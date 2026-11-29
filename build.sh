#!/usr/bin/env bash
#
# Build the custom sagit (Xiaomi Mi 6) OrangeFox recovery.
#
# Usage:
#   ./build.sh [path-to-fox_12.1]
#
# Assumes you already synced OrangeFox fox_12.1 with:
#   git clone https://gitlab.com/OrangeFox/sync.git
#   cd sync && ./orangefox_sync.sh --branch 12.1 --path ~/fox_12.1
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FOX_DIR="${1:-$HOME/fox_12.1}"

if [[ ! -d "$FOX_DIR/bootable/recovery" ]]; then
  echo "ERROR: $FOX_DIR does not look like an OrangeFox fox_12.1 source tree." >&2
  echo "Sync it first, then re-run:" >&2
  echo "  git clone https://gitlab.com/OrangeFox/sync.git" >&2
  echo "  cd sync && ./orangefox_sync.sh --branch 12.1 --path ~/fox_12.1" >&2
  exit 1
fi

for tool in git python2 java repo; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "ERROR: missing build tool: $tool" >&2
    exit 1
  fi
done

echo "=== Installing device tree into $FOX_DIR/device/xiaomi/sagit ==="
mkdir -p "$FOX_DIR/device/xiaomi"
rm -rf "$FOX_DIR/device/xiaomi/sagit"

# Official sagit tree fills any files not overridden by this project.
git clone --depth=1 https://gitlab.com/OrangeFox/device/sagit.git -b fox_9.0 \
  "$FOX_DIR/device/xiaomi/sagit"

# Overlay our custom device tree.
cp -a "$SCRIPT_DIR/device/xiaomi/sagit/." "$FOX_DIR/device/xiaomi/sagit/"

echo "=== Custom flags ==="
grep -nE "TW_DEFAULT_LANGUAGE|TW_DEVICE_VERSION|TW_NO_SCREEN_BLANK|TW_NO_SCREEN_TIMEOUT|TW_INCLUDE_REPACKTOOLS|TW_EXCLUDE_TWRPAPP" \
  "$FOX_DIR/device/xiaomi/sagit/BoardConfig.mk" \
  "$FOX_DIR/device/xiaomi/sagit/device.mk" \
  "$FOX_DIR/device/xiaomi/sagit/vendorsetup.sh" || true

echo "=== Building ==="
cd "$FOX_DIR"
export ALLOW_MISSING_DEPENDENCIES=true
export FOX_BUILD_DEVICE=sagit
export LC_ALL=C

# shellcheck disable=SC1091
source build/envsetup.sh
lunch twrp_sagit-eng
mka adbd recoveryimage 2>&1 | tee build.log

echo "=== Collecting output ==="
OUT="$FOX_DIR/out/target/product/sagit"
DIST="$SCRIPT_DIR/dist"
mkdir -p "$DIST"

shopt -s nullglob
images=("$OUT"/OrangeFox-*.img)
zips=("$OUT"/OrangeFox-*.zip)

if [[ ${#images[@]} -eq 0 ]] && [[ -f "$OUT/recovery.img" ]]; then
  images=("$OUT/recovery.img")
fi

if [[ ${#images[@]} -eq 0 ]]; then
  echo "ERROR: no recovery image produced; see $FOX_DIR/build.log" >&2
  exit 1
fi

cp -f "${images[0]}" "$DIST/OrangeFox-R12.0_1-sagit-custom.img"
md5sum "$DIST/OrangeFox-R12.0_1-sagit-custom.img" \
  > "$DIST/OrangeFox-R12.0_1-sagit-custom.img.md5"
sha256sum "$DIST/OrangeFox-R12.0_1-sagit-custom.img" \
  > "$DIST/OrangeFox-R12.0_1-sagit-custom.img.sha256"

if [[ ${#zips[@]} -gt 0 ]]; then
  cp -f "${zips[0]}" "$DIST/OrangeFox-R12.0_1-sagit-custom.zip"
  md5sum "$DIST/OrangeFox-R12.0_1-sagit-custom.zip" \
    > "$DIST/OrangeFox-R12.0_1-sagit-custom.zip.md5"
  sha256sum "$DIST/OrangeFox-R12.0_1-sagit-custom.zip" \
    > "$DIST/OrangeFox-R12.0_1-sagit-custom.zip.sha256"
fi

echo "=== Done ==="
ls -lh "$DIST"
