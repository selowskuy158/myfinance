#!/bin/zsh
set -euo pipefail

ROOT="/Users/Chris/Desktop/myfinance/MyFinance"
DEVICE_ID="${1:-138AE9EA-D071-4F52-B73E-D9F4B68718E1}"
RESULT_BUNDLE="$ROOT/tmp/xcresults/myfinance-screenshots.xcresult"
ATTACHMENT_EXPORT_DIR="$ROOT/tmp/xcresults/attachments"
OUTPUT_DIR="$ROOT/tmp/screenshots"

mkdir -p "$ROOT/tmp/xcresults" "$OUTPUT_DIR"
rm -rf "$RESULT_BUNDLE" "$ATTACHMENT_EXPORT_DIR"

xcrun simctl boot "$DEVICE_ID" >/dev/null 2>&1 || true

xcodebuild \
  -project "$ROOT/MyFinance.xcodeproj" \
  -scheme MyFinance \
  -destination "platform=iOS Simulator,id=$DEVICE_ID" \
  -only-testing:MyFinanceUITests/MyFinanceScreenshotTests \
  -resultBundlePath "$RESULT_BUNDLE" \
  test

xcrun xcresulttool export attachments \
  --path "$RESULT_BUNDLE" \
  --output-path "$ATTACHMENT_EXPORT_DIR"

python3 - <<'PY'
import json
import shutil
from pathlib import Path

root = Path("/Users/Chris/Desktop/myfinance/MyFinance")
manifest_path = root / "tmp/xcresults/attachments/manifest.json"
output_dir = root / "tmp/screenshots"

manifest = json.loads(manifest_path.read_text())

tests = manifest if isinstance(manifest, list) else manifest.get("tests", [])

for test in tests:
    for attachment in test.get("attachments", []):
        exported_name = attachment.get("exportedFileName")
        suggested_name = attachment.get("suggestedHumanReadableName", "")
        if not exported_name:
            continue

        base_name = suggested_name.split("_0_", 1)[0] or Path(exported_name).stem
        source = manifest_path.parent / exported_name
        target = output_dir / f"{base_name}.png"
        if source.exists():
            shutil.copy2(source, target)
            print(f"copied {source.name} -> {target.name}")
PY
