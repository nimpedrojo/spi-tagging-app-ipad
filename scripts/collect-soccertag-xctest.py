#!/usr/bin/env python3
"""Copy only the named F5 synthetic evidence from exported XCTest attachments."""

import argparse
import json
from pathlib import Path
import shutil

NAMES = {
    "F5-representative-v1": "representative.soccertag-v1.json",
    "F5-representative-legacy": "representative.soccertag-legacy.json",
    "F5-legacy-losses": "legacy-losses.txt",
    "F5-store-measurements": "store-measurements.json",
    "F5-isolated-session": "isolated-session.txt",
}


def collect(source, output):
    groups = json.loads((source / "manifest.json").read_text())
    output.mkdir(parents=True, exist_ok=True)
    extracted = []
    for group in groups:
        for item in group["attachments"]:
            name = item["suggestedHumanReadableName"].split("_0_", 1)[0].split(".", 1)[0]
            if name in NAMES:
                shutil.copyfile(source / item["exportedFileName"], output / NAMES[name])
                extracted.append(NAMES[name])
    if not extracted:
        raise SystemExit("No named F5 attachments found")
    return extracted


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    print(", ".join(collect(args.source, args.output)))
