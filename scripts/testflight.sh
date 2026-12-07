#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ $# -gt 1 || ( $# -eq 1 && "$1" != --upload ) ]]; then
    echo "Usage: bash scripts/testflight.sh [--upload]" >&2
    exit 2
fi

mkdir -p .build/archives
archive="$PWD/.build/archives/Thor-$(date +%Y%m%d-%H%M%S).xcarchive"
xcodebuild -project Thor.xcodeproj -scheme Thor -configuration Release \
    -destination 'generic/platform=iOS' -derivedDataPath .build \
    -archivePath "$archive" -allowProvisioningUpdates archive
echo "Archive: $archive"

if [[ "${1:-}" == --upload ]]; then
    xcodebuild -exportArchive -archivePath "$archive" -allowProvisioningUpdates \
        -exportOptionsPlist scripts/TestFlightExport.plist -exportPath .build/testflight
else
    open -a Xcode "$archive"
fi
