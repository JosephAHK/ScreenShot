#!/bin/bash
# Regenerates the README images in docs/ from the app's real views.
#
# It compiles a copy of the macOS sources together with tools/render-docs/RenderDocs.swift,
# feeds the real SelectionView, toolbar, compositor, OCR and captures popover with neutral
# demo content, and renders them offscreen. Nothing on your screen is captured, nothing is
# read from (or written to) your Desktop, and no Screen Recording permission is needed.
#
#   tools/render-docs.sh            # writes docs/*.png
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$ROOT/.build/render-docs"
OUT="$ROOT/docs"

rm -rf "$WORK"
mkdir -p "$WORK/src" "$WORK/captures" "$OUT"

# Every app source except the @main entry point.
for f in "$ROOT"/ScreenShot/*.swift; do
  [[ "$(basename "$f")" == "ScreenShotApp.swift" ]] && continue
  cp "$f" "$WORK/src/"
done

# Widen file-private views and helpers so the renderer can construct them.
perl -0pi -e 's/^private struct /struct /mg; s/fileprivate func /func /g; s/private func composite\(/func composite(/' \
  "$WORK/src/StatusBarController.swift" "$WORK/src/SelectionOverlayController.swift"

# Offscreen, AppKit-backed borderless buttons draw at 1x and in their inactive colours;
# draw the popover header buttons with SwiftUI's own plain style so they stay crisp.
perl -0pi -e 's/\.buttonStyle\(\.borderless\)/.buttonStyle(.plain)/g' "$WORK/src/StatusBarController.swift"

# Point the captures store at a demo folder instead of ~/Desktop/ScreenShot Captures.
perl -0pi -e 's/return desktop\.appendingPathComponent\("ScreenShot Captures", isDirectory: true\)/_ = desktop; return URL(fileURLWithPath: ProcessInfo.processInfo.environment["DEMO_CAPTURES"]!, isDirectory: true)/' \
  "$WORK/src/CapturesStore.swift"

# Belt and braces: the renderer must never touch the real screen.
perl -0pi -e 's/(func captureRect\(_ globalRect: CGRect\) async throws -> CGImage \{)/$1\n        throw CaptureError.emptyRegion/' \
  "$WORK/src/ScreenCapture.swift"

echo "Compiling renderer..."
swiftc -parse-as-library -O \
  -framework AppKit -framework SwiftUI -framework ScreenCaptureKit -framework Carbon \
  -framework ServiceManagement -framework Vision \
  -o "$WORK/render-docs" "$WORK"/src/*.swift "$ROOT/tools/render-docs/RenderDocs.swift" 2>&1 \
  | grep -v "warning:" | grep -vE "^\s*(\||[0-9]+ \||\`-)" || true

[[ -x "$WORK/render-docs" ]] || { echo "Compile failed"; exit 1; }

DEMO_CAPTURES="$WORK/captures" RENDER_OUT="$OUT" ICON_ICNS="$ROOT/ScreenShot/AppIcon.icns" "$WORK/render-docs"
# The full-desktop overlay shots don't need 2x in a README; keep the repo light.
for f in "$OUT"/overlay*.png; do sips --resampleWidth 1600 "$f" >/dev/null; done
echo "Wrote images to $OUT"
