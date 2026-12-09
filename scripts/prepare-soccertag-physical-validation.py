#!/usr/bin/env python3
"""Prepare an isolated iPad validation build from a committed revision."""

import argparse
import io
from pathlib import Path
import re
import subprocess
import tarfile

BUNDLE = "com.nimpedrojo.SoccerTagiPad"


def prepare(revision, output):
    data = subprocess.check_output(["git", "archive", revision])
    output.mkdir(parents=True, exist_ok=False)
    with tarfile.open(fileobj=io.BytesIO(data)) as archive:
        archive.extractall(output, filter="data")
    project = output / "SoccerTagiPad.xcodeproj/project.pbxproj"
    content = project.read_text()
    team = re.search(r"DEVELOPMENT_TEAM = ([A-Z0-9]+);", content)[1]
    content = re.sub(rf"PRODUCT_BUNDLE_IDENTIFIER = {re.escape(BUNDLE)}(Tests|UITests)?;",
                     lambda match: (f"PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE}.F5Validation"
                                    + (f".{match[1]}" if match[1] else "") + ";"), content)
    content = content.replace('DEVELOPMENT_TEAM = "";', f"DEVELOPMENT_TEAM = {team};")
    content = re.sub(r"INFOPLIST_KEY_CFBundleDisplayName = [^;]+;", 'INFOPLIST_KEY_CFBundleDisplayName = "SoccerTag F5";', content)
    content = content.replace("CURRENT_PROJECT_VERSION = 1;", "CURRENT_PROJECT_VERSION = 105;")
    project.write_text(content)
    app = output / "App/SoccerTagiPadApp.swift"
    if ".F5Validation" not in app.read_text():
        app.write_text(app.read_text().replace(".F3Validation", ".F5Validation"))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("revision")
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    prepare(args.revision, args.output)
    print(args.output)
