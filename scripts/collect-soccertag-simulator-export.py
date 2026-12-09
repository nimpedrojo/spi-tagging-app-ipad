#!/usr/bin/env python3
"""Collect only the test match's SwiftData files and its external JSON from CoreSimulator."""

import argparse
import json
from pathlib import Path
import plistlib
import shutil
import sqlite3
import subprocess
from uuid import UUID

BUNDLE = "com.nimpedrojo.SoccerTagiPad"


def collect(simulator, session, output):
    devices = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "-j", "devices", "available"]))["devices"]
    device = next((d for group in devices.values() for d in group if d["udid"] == simulator), None)
    if not device:
        raise SystemExit("The destination must be an available local simulator")
    device_data = Path(device["dataPath"])
    containers = device_data / "Containers/Data/Application"
    sessions = list(containers.glob(f"*/tmp/SoccerTagUITests-{session}"))
    if len(sessions) != 1:
        raise SystemExit("Expected one isolated SoccerTag XCTest store")
    directory = sessions[0]
    app = directory.parents[1]
    metadata = plistlib.loads((app / ".com.apple.mobile_container_manager.metadata.plist").read_bytes())
    if metadata.get("MCMMetadataIdentifier") != BUNDLE:
        raise SystemExit("The isolated store is outside the SoccerTag application's container")
    store = directory / "SoccerTagLocal.store"
    output.mkdir(parents=True, exist_ok=True)
    copied = output / store.name
    for suffix in ("", "-wal", "-shm"):
        source = directory / (store.name + suffix)
        if source.exists():
            shutil.copyfile(source, output / source.name)
    with sqlite3.connect(copied.resolve().as_uri() + "?mode=ro", uri=True) as db:
        matches = [json.loads(row[0]) for row in db.execute("SELECT ZSNAPSHOT FROM ZLOCALMATCH")]
    if len(matches) != 1 or matches[0].get("phase") != "closed":
        raise SystemExit("The isolated store does not contain a single closed match")
    match_id = str(UUID(matches[0]["id"]))
    filename = f"{match_id}.soccertag-v1.json"
    matches = [p for p in device_data.rglob(filename) if not p.is_relative_to(app)]
    if len(matches) != 1:
        raise SystemExit(f"Expected a single file saved outside the app container for this match, got {len(matches)}")
    exported = output / filename
    shutil.copyfile(matches[0], exported)
    return exported


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("simulator", type=UUID)
    parser.add_argument("session", type=UUID)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    print(collect(str(args.simulator).upper(), str(args.session).upper(), args.output))
