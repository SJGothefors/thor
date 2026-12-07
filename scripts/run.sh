#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

developer_dir="${DEVELOPER_DIR:-$(xcode-select -p)}"
device_hub="${developer_dir%/Developer}/Applications/DeviceHub.app"
if [[ ! -d "$device_hub" ]]; then
    echo "Select Xcode 27 or later in Xcode → Settings → Locations → Command Line Tools." >&2
    exit 1
fi

device_id="${THOR_DEVICE_ID:-}"
if [[ -z "$device_id" ]]; then
    device_id="$(xcrun simctl list devices available -j | /usr/bin/python3 -c '
import json, sys
devices = []
for runtime, entries in json.load(sys.stdin)["devices"].items():
    version = runtime.rsplit(".iOS-", 1)
    if len(version) == 2 and int(version[1].split("-")[0]) >= 18:
        devices.extend(d for d in entries if d["name"].startswith("iPhone"))
devices.sort(key=lambda d: d["state"] != "Booted")
if not devices:
    sys.exit("Install an iPhone simulator in Xcode → Settings → Components.")
print(devices[0]["udid"])
')"
fi

if ! xcrun simctl list devices booted | /usr/bin/grep -F "$device_id" >/dev/null; then
    xcrun simctl boot "$device_id"
fi
xcrun simctl bootstatus "$device_id" -b

echo "Building Thor…"
xcodebuild -quiet -project Thor.xcodeproj -scheme Thor -configuration Debug \
    -destination "platform=iOS Simulator,id=$device_id" \
    -derivedDataPath .build CODE_SIGNING_ALLOWED=NO build

app_path="$PWD/.build/Build/Products/Debug-iphonesimulator/Thor.app"
bundle_id="$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app_path/Info.plist")"
xcrun simctl install "$device_id" "$app_path"
open -a "$device_hub" --args -CurrentDeviceUDID "$device_id"
xcrun simctl launch --terminate-running-process "$device_id" "$bundle_id"
echo "Thor is running in Device Hub."
