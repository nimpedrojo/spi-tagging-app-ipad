#!/usr/bin/env python3
"""Validate the v1 JSON Schema and the integrity of exported SoccerTag matches."""

import argparse
from collections import Counter
from datetime import datetime
import json
from math import floor, isclose
from pathlib import Path
import sys

from jsonschema import Draft202012Validator

SCHEMA = Path(__file__).resolve().parents[1] / "docs/contracts/soccertag-v1.schema.json"
LEGACY_LABELS = {
    "GOAL": "Gol", "SHOT_ON": "Tiro a puerta", "SHOT_OFF": "Tiro fuera", "FOUL": "Falta",
    "YELLOW_CARD": "Tarjeta amarilla", "RED_CARD": "Tarjeta roja", "SUBSTITUTION": "Cambio",
}
PENALTY_COMPANIONS = {
    None: {"GOAL", "SHOT_ON", "SHOT_OFF"}, "scored": {"GOAL", "SHOT_ON"},
    "saved": {"SHOT_ON"}, "missed": {"SHOT_ON", "SHOT_OFF"},
}


def require(condition, explanation):
    if not condition:
        raise ValueError(explanation)


def load(path):
    text = path.read_text(encoding="utf-8")
    if path.suffix == ".md":
        text = text.split("```json\n", 1)[1].split("\n```", 1)[0]
    return json.loads(text)


def zone_integrity(zone):
    if zone is None or zone["coordinateSource"] is None:
        return
    x, y = zone["x"], zone["y"]
    col, row = min(3, floor(x * 4)), min(2, floor(y * 3))
    require(str(1 + 3 * col + row) == zone["code"], "el punto pertenece a otra zona")
    if zone["coordinateSource"] == "cellCenter":
        require(isclose(x, (col + 0.5) / 4) and isclose(y, (row + 0.5) / 3), "centro de celda incoherente")


def goal_total(event):
    return int(event["typeCode"] == "GOAL" or event["typeCode"] == "PENALTY" and event["attributes"]["penaltyOutcome"] == "scored")


def validate_timestamps(value):
    if isinstance(value, dict):
        for key, child in value.items():
            if key in {"createdAt", "closedAt", "lastStartedAt", "startedAt", "endedAt", "capturedAt", "updatedAt", "voidedAt", "correctedAt", "exportedAt"} and child is not None:
                datetime.fromisoformat(child.replace("Z", "+00:00"))
            else:
                validate_timestamps(child)
    elif isinstance(value, list):
        for element in value:
            validate_timestamps(element)


def validate(document):
    validate_timestamps(document)
    match, metadata = document["match"], document["metadata"]
    teams = {side: document["teams"][side] for side in ("home", "away")}
    sides = {team["id"]: side for side, team in teams.items()}
    require(len(sides) == 2, "los equipos comparten UUID")
    players = {}
    for team in teams.values():
        roster = team["players"]
        require(len({p["id"] for p in roster}) == len(roster), "UUID de jugador duplicado")
        require(len({p["shirtNumber"] for p in roster}) == len(roster), "dorsal inicial duplicado")
        players[team["id"]] = {p["id"]: p for p in roster}
    own = document["teams"][match["ownSide"]]
    rival = next(key for key in sides if key != own["id"])
    require(document["teams"][sides[rival]]["profileId"] is None, "el rival referencia el perfil propio")
    elapsed = match["clock"]["elapsedMs"]
    periods = {}
    next_start = 0
    for order, period in enumerate(document["periods"], start=1):
        start, end = period["startMatchElapsedMs"], period["endMatchElapsedMs"]
        require(period["index"] == order and start == next_start and start <= elapsed, "límites u orden de periodos incoherentes")
        require(end is None or start <= end <= elapsed, "fin de periodo fuera del reloj confirmado")
        require(period["revision"] <= metadata["revision"], "revisión de periodo superior a la del partido")
        periods[period["id"]] = period
        next_start = end
    active = [p["id"] for p in periods.values() if p["endedAt"] is None]
    require(active == ([match["clock"]["activePeriodId"]] if match["clock"]["activePeriodId"] else []), "periodo activo incoherente")
    require(active or elapsed == next_start, "acumulado final incoherente")
    events = document["events"]
    by_id = {e["id"]: e for e in events}
    order = [e["sequence"] for e in events]
    require(len(by_id) == len(events) and order == sorted(set(order)), "UUID o secuencia duplicados o desordenados")
    on_field = {p["id"] for p in own["players"] if p["initialRole"] == "starter"}
    bench = set(players[own["id"]]) - on_field
    score, actions, occupied = Counter(home=0, away=0), {}, set()
    last_time = 0
    for event in events:
        try:
            period = periods.get(event["periodId"])
            require(period is not None, "periodo inexistente")
            start, end = period["startMatchElapsedMs"], period["endMatchElapsedMs"]
            at = event["matchElapsedMs"]
            require(max(start, last_time) <= at <= (elapsed if end is None else end), "instante deportivo fuera de secuencia o periodo")
            require(event["periodElapsedMs"] == at - start, "parcial incoherente")
            last_time = at
            require(event["revision"] <= metadata["revision"], "revisión de evento superior a la del partido")
            revisions = [c["replacedRevision"] for c in event["corrections"]]
            require(revisions == sorted(set(revisions)) and all(r < event["revision"] for r in revisions), "rectificaciones desordenadas")
            for correction in event["corrections"]:
                previous = correction["previous"]
                require(previous["teamId"] is None or previous["teamId"] in sides, "equipo anterior inexistente")
                zone_integrity(previous["zone"])
            zone_integrity(event["zone"])
            team_id, player = event["teamId"], event["playerId"]
            require(team_id is None or team_id in sides, "equipo inexistente")
            require(player is None or player in players.get(team_id, {}), "jugador ajeno al equipo")
            attrs = event["attributes"]
            kind = attrs.get("goalKind")
            own_goal_author = attrs.get("ownGoalAuthorPlayerId")
            require(own_goal_author is None or kind == "ownGoal" and own_goal_author in players[rival if team_id == own["id"] else own["id"]],
                    "autor de propia puerta ajeno al rival")
            require(kind != "ownGoal" or player is None, "autor de propia puerta asignado al beneficiario")
            require(attrs.get("observedShirtNumber") is None or team_id == rival and not players[rival], "dorsal observado incoherente")
            if event["voidedAt"]:
                continue
            if event["typeCode"] == "SUBSTITUTION":
                out, into = attrs["outPlayerId"], attrs["inPlayerId"]
                require(team_id == own["id"] and out in on_field and into in bench, "sustitución incompatible con alineación")
                on_field.remove(out)
                on_field.add(into)
                bench.remove(into)
                bench.add(out)
            if event["typeCode"] == "RED_CARD" and team_id == own["id"] and player:
                on_field.discard(player)
                bench.discard(player)
            linked = event["linkedPenaltyEventId"]
            action = event["id"]
            if linked:
                penalty = by_id.get(linked)
                require(penalty and penalty["typeCode"] == "PENALTY" and penalty["teamId"] == team_id
                        and penalty["periodId"] == event["periodId"] and kind != "ownGoal", "vínculo de penalti incoherente")
                require(event["typeCode"] in PENALTY_COMPANIONS[penalty["attributes"]["penaltyOutcome"]], "resultado de penalti incompatible")
                if not penalty["voidedAt"]:
                    require(linked not in occupied, "dos acompañantes vigentes para un penalti")
                    occupied.add(linked)
                    action = linked
            if team_id:
                side = sides[team_id]
                actions[action] = (side, max(goal_total(event), actions.get(action, (side, 0))[1]))
        except ValueError as error:
            raise ValueError(f"secuencia {event['sequence']} ({event['typeCode']}): {error}") from error
    for side, goals in actions.values():
        score[side] += goals
    require(dict(score) == match["score"], "marcador incompatible con la cronología vigente")
    return len(events)


def validate_legacy(canonical, legacy):
    match = canonical["match"]
    meta = legacy["meta"]
    reference = canonical["metadata"]["remoteMatchId"] or match["id"]
    require(meta["matchId"] == reference and meta["playsAs"] == match["ownSide"] and meta["score"] == match["score"],
            "metadatos legados distintos de la instantánea canónica")
    eligible = [e for e in canonical["events"] if e["typeCode"] in LEGACY_LABELS and not e["voidedAt"] and e["capturedAt"]]
    require(len(legacy["events"]) == len(eligible), "recuento de proyección legada incorrecto")
    own = canonical["teams"][match["ownSide"]]
    for key, role in [("starting", "starter"), ("bench", "bench")]:
        require(legacy["lineup"]["ownTeam"][key] == [p["shirtNumber"] for p in own["players"] if p["initialRole"] == role],
                f"alineación inicial legada incorrecta: {key}")
    for event, projection in zip(eligible, legacy["events"], strict=True):
        selections = projection["selections"]
        require(projection["matchId"] == reference and projection["tMatchMs"] == event["matchElapsedMs"]
                and projection["period"] == event["periodId"] and projection["tWall"] == event["capturedAt"]
                and selections["evento"] == [LEGACY_LABELS[event["typeCode"]]], "evento legado difiere del canónico")
        require(selections["equipo"] == ["Equipo propio" if event["teamId"] == own["id"] else "Equipo rival"], "equipo legado incorrecto")
        require(selections.get("zona") == ([event["zone"]["code"]] if event["zone"] else None), "zona legada incorrecta")
    return len(eligible)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("canonical", nargs="+", type=Path)
    parser.add_argument("--legacy", type=Path, help="compare one legacy projection with its canonical file")
    args = parser.parse_args()
    if args.legacy and len(args.canonical) != 1:
        parser.error("--legacy requires exactly one canonical file")
    schema = load(SCHEMA)
    Draft202012Validator.check_schema(schema)
    validator = Draft202012Validator(schema)
    for path in args.canonical:
        data = load(path)
        try:
            validator.validate(data)
            count = validate(data)
            print(f"{path.name}: válido, {count} eventos")
            if args.legacy:
                print(f"{args.legacy.name}: {validate_legacy(data, load(args.legacy))} filas representables")
        except Exception as error:
            print(f"{path}: {error}", file=sys.stderr)
            return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
