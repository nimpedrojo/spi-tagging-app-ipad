#!/usr/bin/env python3
"""Print a usable xcodebuild destination for a device family in the active Xcode."""

import argparse
import json
import subprocess


def simctl(*args):
    return json.loads(subprocess.check_output(["xcrun", "simctl", "list", "-j", *args], text=True))


def version(value):
    return tuple(map(int, value.split(".")))


def destination(family):
    sdk = subprocess.check_output(["xcrun", "--sdk", "iphonesimulator", "--show-sdk-version"], text=True).strip()
    runtime_candidates = [r for r in simctl("runtimes")["runtimes"]
                          if r["isAvailable"] and r["identifier"].startswith("com.apple.CoreSimulator.SimRuntime.iOS-")]
    runtime_candidates.sort(key=lambda r: (version(r["version"])[:2] == version(sdk)[:2], version(r["version"])), reverse=True)
    devices = simctl("devices", "available")["devices"]
    prefix = f"com.apple.CoreSimulator.SimDeviceType.{family}"
    for runtime in runtime_candidates:
        eligible = [d for d in devices.get(runtime["identifier"], [])
                    if d["isAvailable"] and d.get("deviceTypeIdentifier", "").startswith(prefix)]
        if eligible:
            device = sorted(eligible, key=lambda d: (d["name"], d["udid"]))[0]
            return f"platform=iOS Simulator,id={device['udid']}", f"{device['name']} · iOS {runtime['version']} · SDK {sdk}"
    raise SystemExit(f"No installed iOS simulator is available for {family} with the active Xcode (SDK {sdk})")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("family", choices=("iPhone", "iPad"))
    args = parser.parse_args()
    selected, description = destination(args.family)
    import sys
    print(description, file=sys.stderr)
    print(selected)
