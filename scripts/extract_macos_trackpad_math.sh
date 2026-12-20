#!/usr/bin/env bash
# extract_macos_trackpad_math.sh
# Extracts macOS trackpad pointer/scroll acceleration tables, momentum disassembly,
# and deterministic post-lift scroll momentum telemetry into a tiny (~200 KB) archive.
# Cleans up all temporary extracted binaries automatically.
#
# Usage on macOS:
#   chmod +x extract_macos_trackpad_math.sh
#   ./extract_macos_trackpad_math.sh

set -euo pipefail

OUT_DIR="$(mktemp -d /tmp/macos_trackpad_math.XXXXXX)"
BIN_TMP="$(mktemp -d /tmp/macos_dyld_bin.XXXXXX)"
trap 'rm -rf "$BIN_TMP"' EXIT

ARCHIVE="$HOME/macos_trackpad_math.tar.gz"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> [1/4] Reading macOS settings and IOKit HID acceleration tables..."
{
  echo "sw_vers: $(sw_vers -productVersion) ($(sw_vers -buildVersion))"
  echo "model: $(sysctl -n hw.model)"
  echo "com.apple.trackpad.scaling: $(defaults read -g com.apple.trackpad.scaling 2>/dev/null || echo unset)"
  echo "com.apple.scrollwheel.scaling: $(defaults read -g com.apple.scrollwheel.scaling 2>/dev/null || echo unset)"
  echo "com.apple.trackpad.scrolling: $(defaults read -g com.apple.trackpad.scrolling 2>/dev/null || echo unset)"
  echo "AppleEnableSwipeNavigateWithScrolls: $(defaults read -g AppleEnableSwipeNavigateWithScrolls 2>/dev/null || echo unset)"
} > "$OUT_DIR/settings.txt"

# Full IOKit HID properties for Apple Multitouch & HID Event Services (includes binary accel tables)
ioreg -r -c AppleMultitouchDevice -l -a > "$OUT_DIR/ioreg_multitouch.plist" 2>/dev/null || true
ioreg -r -c AppleMultitouchDevice -l | grep -iE 'HIDPointerAcceleration|HIDScrollAcceleration|Resolution|Trackpad|Momentum|Actuation|Surface|Sensor' > "$OUT_DIR/ioreg_hid_summary.txt" 2>/dev/null || true
ioreg -r -c IOHIDEventDriver -l | grep -iE 'HIDPointerAcceleration|HIDScrollAcceleration|Momentum|Scroll' > "$OUT_DIR/ioreg_hiddriver_summary.txt" 2>/dev/null || true

echo "==> [2/4] Extracting momentum/scroll disassembly from dyld_shared_cache (temp only, ~40 MB peak)..."
CACHE=""
for candidate in \
  "/System/Volumes/Preboot/Cryptexes/OS/System/Library/dyld/dyld_shared_cache_arm64e" \
  "/System/Library/dyld/dyld_shared_cache_arm64e"; do
  if [[ -f "$candidate" ]]; then
    CACHE="$candidate"
    break
  fi
done

if [[ -n "$CACHE" ]] && command -v ipsw >/dev/null 2>&1; then
  echo "    Found cache: $CACHE"
  ipsw dyld extract "$CACHE" MultitouchSupport --output "$BIN_TMP" >/dev/null 2>&1 || true
  ipsw dyld extract "$CACHE" AppKit --output "$BIN_TMP" >/dev/null 2>&1 || true

  MT_BIN="$(find "$BIN_TMP" -type f -name 'MultitouchSupport*' | head -n1 || true)"
  AK_BIN="$(find "$BIN_TMP" -type f -name 'AppKit*' | head -n1 || true)"

  if [[ -n "$MT_BIN" ]]; then
    nm -a "$MT_BIN" 2>/dev/null | grep -iE 'momentum|scroll|inertia|accel|velocity|decel' > "$OUT_DIR/mt_symbols.txt" || true
    otool -tV "$MT_BIN" 2>/dev/null | awk '
      /^[A-Za-z0-9_+-\[\] :]+:$/ { show = (tolower($0) ~ /momentum|scroll|inertia|accel|decel/) }
      show { print }
    ' > "$OUT_DIR/mt_disasm.txt" || true
    echo "    MultitouchSupport: $(wc -l < "$OUT_DIR/mt_symbols.txt") matching symbols"
  fi

  if [[ -n "$AK_BIN" ]]; then
    nm -a "$AK_BIN" 2>/dev/null | grep -iE 'NSScrollingMomentumCalculator|Momentum' > "$OUT_DIR/appkit_momentum_symbols.txt" || true
    otool -tV "$AK_BIN" 2>/dev/null | awk '
      /^[A-Za-z0-9_+-\[\] :]+:$/ { show = ($0 ~ /NSScrollingMomentumCalculator/) }
      show { print }
    ' > "$OUT_DIR/appkit_momentum_disasm.txt" || true
    echo "    AppKit: $(wc -l < "$OUT_DIR/appkit_momentum_symbols.txt") matching symbols"
  fi
  rm -rf "$BIN_TMP"
else
  echo "    Skipping dyld disassembly (install ipsw with 'brew install blacktop/tap/ipsw' to include it)."
fi

echo "==> [3/4] Capturing 15s of deterministic post-lift scroll momentum frames..."
SWIFT_SCRIPT="$SCRIPT_DIR/capture_macos_feel.swift"
if [[ -f "$SWIFT_SCRIPT" ]]; then
  if swift "$SWIFT_SCRIPT" 15; then
    [[ -f "$HOME/macos_trackpad_capture.json" ]] && mv "$HOME/macos_trackpad_capture.json" "$OUT_DIR/capture.json"
  else
    echo "    (CGEventTap capture skipped — grant Terminal Accessibility permission if you want post-lift verification.)"
  fi
else
  echo "    (capture_macos_feel.swift not found next to this script; skipping live capture.)"
fi

echo "==> [4/4] Packaging into $ARCHIVE..."
tar -czf "$ARCHIVE" -C "$OUT_DIR" .
rm -rf "$OUT_DIR"
ls -lh "$ARCHIVE"
echo "Done! Copy $ARCHIVE over to Linux."
