#!/usr/bin/env bash
set -euo pipefail

apps=()
while IFS= read -r line; do
  apps+=("$line")
done < <(find src-tauri/gen/apple/build -maxdepth 3 -type d -name 'PawKemoViewer.app' -print)
if [[ "${#apps[@]}" -ne 1 ]]; then
  echo "Expected one iOS Simulator app, found ${#apps[@]}" >&2
  exit 1
fi
app=${apps[0]}
identifier=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")

sdk=$(xcrun --sdk iphonesimulator --show-sdk-version)
device=$(xcrun simctl list devices available -j | python3 -c '
import json
import sys
devices = json.load(sys.stdin)["devices"]
runtime = "com.apple.CoreSimulator.SimRuntime.iOS-" + sys.argv[1].replace(".", "-")
choices = [entry for entry in devices.get(runtime, []) if entry["name"].startswith("iPhone")]
if not choices:
    raise SystemExit("No available iPhone Simulator for the active iOS SDK")
print(choices[0]["udid"])
' "$sdk")

xcrun simctl bootstatus "$device" -b
xcrun simctl install "$device" "$app"
trap 'xcrun simctl terminate "$device" "$identifier" >/dev/null 2>&1 || true' EXIT
xcrun simctl launch "$device" "$identifier" --external-view-smoke
container=$(xcrun simctl get_app_container "$device" "$identifier" data)
report="$container/Documents/external-view-smoke.txt"
for ((attempt=0; attempt<150; attempt++)); do
  if [[ -s "$report" ]]; then
    cat "$report"
    grep -Fxq 'PASS: iOS Simulator external view regression' "$report"
    exit
  fi
  sleep 2
done
echo "iOS Simulator did not finish the external-view scenario" >&2
xcrun simctl spawn "$device" log show --last 5m --predicate 'eventMessage CONTAINS "external-view"' --style compact || true
exit 1
