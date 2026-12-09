#!/usr/bin/env python3
"""Compare a closed, isolated SoccerTag XCTest store with the JSON saved in Files."""

import argparse
from datetime import datetime, timezone
import json
from pathlib import Path
import sqlite3
from uuid import UUID

COCOA_EPOCH = 978307200


def identity(value):
    if value is None:
        return None
    if isinstance(value, bytes):
        return str(UUID(bytes=value))
    return str(UUID(value))


def instant(number, value):
    if number is None or value is None:
        return number is None and value is None
    parsed = datetime.fromisoformat(value.replace("Z", "+00:00")).astimezone(timezone.utc).timestamp()
    return abs(parsed - (number + COCOA_EPOCH)) <= 0.001


def equal(observed, expected, label):
    if observed != expected:
        raise ValueError(f"{label}: {observed!r} difiere de {expected!r}")


def compare_event(row, event):
    tag = f"secuencia {event['sequence']}"
    for key, column in {
        "sequence": "ZSEQUENCE", "typeCode": "ZTYPECODE", "periodId": "ZPERIODID", "revision": "ZREVISION",
        "matchElapsedMs": "ZMATCHELAPSEDMS", "periodElapsedMs": "ZPERIODELAPSEDMS", "notes": "ZNOTES",
    }.items():
        equal(row[column], event[key], f"{tag}.{key}")
    for key in ("id", "teamId", "playerId", "linkedPenaltyEventId"):
        equal(identity(row['Z' + key.upper()]), event[key], f"{tag}.{key}")
    for key in ("capturedAt", "updatedAt", "voidedAt"):
        equal(instant(row['Z' + key.upper()], event[key]), True, f"{tag}.{key}")
    zone = json.loads(row["ZZONEDATA"]) if row["ZZONEDATA"] else None
    equal(None if zone is None else {k: zone.get(k) for k in ("code", "x", "y", "coordinateSource")}, event["zone"], f"{tag}.zone")
    payload = json.loads(row["ZATTRIBUTESDATA"])
    attributes = payload.get("attributes", payload)
    normalized = {k: identity(v) if k.endswith("Id") else v for k, v in attributes.items()}
    for key in set(normalized) | set(event["attributes"]):
        equal(normalized.get(key), event["attributes"].get(key), f"{tag}.attributes.{key}")
    corrections = payload.get("corrections", [])
    equal(len(corrections), len(event["corrections"]), f"{tag}.corrections")
    for stored, exported in zip(corrections, event["corrections"], strict=True):
        equal(stored["replacedRevision"], exported["replacedRevision"], f"{tag}.correction.revision")
        equal(instant(stored["correctedAt"], exported["correctedAt"]), True, f"{tag}.correction.correctedAt")
        for key, expected in exported["previous"].items():
            value = stored.get(key)
            if key.endswith("Id"):
                value = identity(value)
            elif key == "zone" and value is not None:
                value = {k: value.get(k) for k in ("code", "x", "y", "coordinateSource")}
            equal(value, expected, f"{tag}.correction.previous.{key}")


def compare(store_path, exported_path, score):
    data = json.loads(exported_path.read_bytes())
    match = data["match"]
    # mode=ro reads the coherent copied store, including any WAL, without opening SwiftData.
    with sqlite3.connect(store_path.resolve().as_uri() + "?mode=ro", uri=True) as db:
        db.row_factory = sqlite3.Row
        matches = [r for r in db.execute("SELECT ZID, ZSNAPSHOT FROM ZLOCALMATCH") if identity(r["ZID"]) == match["id"]]
        equal(len(matches), 1, "partido persistido único")
        stored_match = json.loads(matches[0]["ZSNAPSHOT"])
        equal(stored_match["phase"], match["status"], "estado")
        equal(stored_match["ownSide"], match["ownSide"], "lado propio")
        equal(stored_match["elapsedMs"], match["clock"]["elapsedMs"], "reloj confirmado")
        equal(stored_match["revision"], data["metadata"]["revision"], "revisión confirmada")
        equal(match["score"], dict(zip(("home", "away"), score, strict=True)), "marcador comprobado en UI")
        for side in ("home", "away"):
            actual, expected = stored_match[side], data["teams"][side]
            equal(identity(actual["id"]), expected["id"], f"{side}.id")
            equal(identity(actual.get("profileId")), expected["profileId"], f"{side}.profileId")
            equal(actual["name"], expected["name"], f"{side}.name")
            roster = [{**p, "id": identity(p["id"])} for p in actual["players"]]
            equal(roster, expected["players"], f"{side}.players")
        equal(len(stored_match["periods"]), len(data["periods"]), "recuento de periodos")
        for actual, expected in zip(stored_match["periods"], data["periods"], strict=True):
            for key, value in expected.items():
                observed = actual.get(key)
                equal(instant(observed, value) if key.endswith("At") else observed,
                      True if key.endswith("At") else value, f"periodo {expected['id']}.{key}")
        rows = [r for r in db.execute("SELECT * FROM ZLOCALEVENT ORDER BY ZSEQUENCE") if identity(r["ZMATCHID"]) == match["id"]]
        equal(len(rows), len(data["events"]), "recuento de eventos")
        for row, event in zip(rows, data["events"], strict=True):
            compare_event(row, event)
    print(f"UI, store y fichero coinciden: {len(rows)} eventos, revisión {data['metadata']['revision']}, marcador {score[0]}–{score[1]}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("store", type=Path)
    parser.add_argument("export", type=Path)
    parser.add_argument("--score", nargs=2, type=int, required=True, metavar=("HOME", "AWAY"))
    args = parser.parse_args()
    compare(args.store, args.export, args.score)
