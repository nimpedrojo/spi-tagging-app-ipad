#!/usr/bin/env python3
"""Collect only the test match's SwiftData files and its external JSON from CoreSimulator."""

import argparse
import json
from pathlib import Path
import shutil
import sqlite3
import subprocess
from uuid import UUID

BUNDLE = "com.nimpedrojo.SoccerTagiPad"


def collect(simulator, session, output):
    devices = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "-j", "devices", "available"]))["devices"]
    if not any(d["udid"] == simulator for group in devices.values() for d in group):
        raise SystemExit("The destination must be an available local simulator")
    app = Path(subprocess.check_output(["xcrun", "simctl", "get_app_container", simulator, BUNDLE, "data"], text=True).strip())
    directory = app / "tmp" / f"SoccerTagUITests-{session}"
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
    device_data = app.parents[3]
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
