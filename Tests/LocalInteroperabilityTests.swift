import XCTest
@testable import SoccerTagiPad

@MainActor
final class LocalInteroperabilityTests: XCTestCase {
    func testOwnTeamProfileSurvivesRenameAndNewMatchesWithoutBackfillingHistory() async throws {
        let fixture = try Fixture()
        let initial = try fixture.match()
        // Rewrite only the synthetic F3 snapshot to exercise backwards decoding.
        var f3Match = initial
        f3Match = .init(id: initial.id, createdAt: initial.createdAt, ownSide: .away,
                        home: initial.home, away: .init(id: initial.away.id, name: initial.away.name, players: initial.away.players),
                        initialOwnAttackDirection: .right, catalogVersion: 1, zoneLayout: LocalCatalog.zoneLayout, favoriteEventCodes: [])
        f3Match.revision = initial.revision + 1
        try fixture.repository.save(f3Match)
        let reopened = try fixture.reopen()
        XCTAssertNil(reopened.current?.ownTeam.profileId)
        _ = try reopened.close(id: initial.id)
        let profileId = try XCTUnwrap(reopened.settings.ownTeamProfileId)
        var renamed = reopened.settings
        renamed.team.teamName = "Club Ámbar"
        renamed.ownTeamProfileId = UUID()
        try reopened.saveSettings(renamed)
        let otherID = try reopened.create(own: "Club Ámbar", rival: "Este", side: .home, direction: .left)
        let second = try XCTUnwrap(reopened.current)
        XCTAssertNotEqual(second.ownTeam.id, initial.ownTeam.id)
        XCTAssertEqual(second.ownTeam.profileId, profileId)
        XCTAssertNil(second.away.profileId)
        XCTAssertEqual(second.ownTeam.players.map(\.id), initial.ownTeam.players.map(\.id))
        XCTAssertNil(try reopened.match(id: initial.id)?.ownTeam.profileId)
        XCTAssertEqual(try fixture.reopen().match(id: otherID)?.ownTeam.profileId, profileId)
    }

    func testStructuralCorrectionPreservesIntentAndRollsBackOnWriteFailure() async throws {
        let fixture = try Fixture()
        let match = try fixture.start()
        var draft = try fixture.store.draft(typeCode: "GOAL", teamId: match.ownTeam.id)
        draft.details.zone = PitchGeometry.center(of: "5")
        try fixture.store.capture(draft)
        let captured = try XCTUnwrap(fixture.store.currentTimeline?.latest)
        var corrected = captured.details
        corrected.zone = PitchGeometry.touch(x: 1, y: 1)
        let attribution = LocalEventAttribution(typeCode: "GOAL", teamId: match.home.id)
        fixture.failSave = true
        XCTAssertThrowsError(try fixture.store.editEvent(matchID: match.id, event: captured, details: corrected, correction: attribution))
        XCTAssertEqual(try fixture.reopen().currentTimeline?.latest, captured)
        fixture.failSave = false
        let result = try fixture.store.editEvent(matchID: match.id, event: captured, details: corrected, correction: attribution)
        let moved = try XCTUnwrap(result.latest)
        XCTAssertEqual(result.home.goals, 1)
        XCTAssertEqual(result.away.goals, 0)
        XCTAssertEqual(moved.id, captured.id)
        XCTAssertEqual(moved.sequence, captured.sequence)
        XCTAssertEqual(moved.capturedAt, captured.capturedAt)
        XCTAssertEqual(moved.corrections.first?.zone?.code, "5")
        XCTAssertEqual(moved.corrections.first?.teamId, match.away.id)
        XCTAssertEqual(moved.revision, 2)
        try fixture.store.capture(draft)
        XCTAssertEqual(try fixture.reopen().currentTimeline?.events, [moved])
        _ = try fixture.store.close(id: match.id)
        let retagged = try fixture.store.editEvent(matchID: match.id, event: moved, details: corrected,
                                                  correction: .init(typeCode: "SHOT_OFF", teamId: match.home.id))
        XCTAssertEqual(retagged.home.goals, 0)
        XCTAssertEqual(retagged.latest?.corrections.count, 2)
        XCTAssertEqual(try fixture.reopen().timeline(matchID: match.id), retagged)
    }

    func testSubstitutionCorrectionValidatesLaterReentry() async throws {
        let fixture = try Fixture()
        let match = try fixture.start()
        let first = try fixture.record("SUBSTITUTION", out: fixture.starter.id, incoming: fixture.bench.id)
        let second = try fixture.record("SUBSTITUTION", out: fixture.bench.id, incoming: fixture.starter.id)
        let attribution = LocalEventAttribution(typeCode: "SUBSTITUTION", teamId: match.away.id)
        var replacement = first.details
        replacement.attributes.inPlayerId = fixture.secondBench.id
        let revision = fixture.store.current?.revision
        XCTAssertThrowsError(try fixture.store.editEvent(matchID: match.id, event: first, details: replacement, correction: attribution))
        XCTAssertEqual(try fixture.reopen().current?.revision, revision)
        try fixture.store.undoEvent(matchID: match.id, id: second.id)
        let result = try fixture.store.editEvent(matchID: match.id, event: first, details: replacement, correction: attribution)
        XCTAssertEqual(result.onField, [fixture.secondBench.id])
        XCTAssertEqual(result.latest?.corrections.first?.inPlayerId, fixture.bench.id)
    }

    func testPenaltySuggestionsBothOrdersAndExplicitLinkRecalculation() async throws {
        for before in [true, false] {
            let fixture = try Fixture()
            let match = try fixture.start()
            let goalBefore = try before ? fixture.record("GOAL") : nil
            let penalty = try fixture.record("PENALTY")
            var scored = penalty.details
            scored.attributes.penaltyOutcome = .scored
            let outcome = try fixture.store.editEvent(matchID: match.id, event: penalty, details: scored)
            let goal = try goalBefore ?? fixture.record("GOAL")
            let separate = try fixture.store.timeline(matchID: match.id)
            let savedPenalty = try XCTUnwrap(outcome.events.first { $0.id == penalty.id })
            XCTAssertEqual(separate.penaltySuggestions(for: goal).map(\.id), [penalty.id])
            XCTAssertEqual(separate.penaltySuggestions(for: savedPenalty).map(\.id), [goal.id])
            XCTAssertEqual(separate.away.goals, 2)
            var link = goal.details
            link.linkedPenaltyEventId = penalty.id
            let linked = try fixture.store.editEvent(matchID: match.id, event: goal, details: link)
            XCTAssertEqual(linked.away.goals, 1)
            XCTAssertEqual(linked.away.shotsOnTarget, 1)
            XCTAssertEqual(linked.penaltySuggestions(for: savedPenalty).count, 0)
            let revision = fixture.store.current?.revision
            XCTAssertThrowsError(try fixture.store.editEvent(matchID: match.id, event: savedPenalty, details: scored,
                                                               correction: .init(typeCode: "PENALTY", teamId: match.home.id),
                                                               priorCompanionID: goal.id, companionID: goal.id))
            XCTAssertEqual(try fixture.reopen().current?.revision, revision)
            let shot = try fixture.record("SHOT_ON")
            XCTAssertTrue(try fixture.store.timeline(matchID: match.id).penaltySuggestions(for: shot).isEmpty)
            let saved = try fixture.record("PENALTY")
            var stopped = saved.details
            stopped.attributes.penaltyOutcome = .saved
            let savedOnly = try fixture.store.editEvent(matchID: match.id, event: saved, details: stopped)
            XCTAssertEqual(savedOnly.penaltySuggestions(for: try XCTUnwrap(savedOnly.latest)).map(\.id), [shot.id])
            let combined = try fixture.store.editEvent(matchID: match.id, event: XCTUnwrap(savedOnly.latest), details: stopped, companionID: shot.id)
            XCTAssertEqual(combined.away.goals, 1)
            XCTAssertEqual(combined.away.shotsOnTarget, 2)
        }
    }

    func testExportIncludesEveryTypeCorrectionAndLegacyLossesWithoutMutatingMatch() async throws {
        let fixture = try Fixture()
        let match = try fixture.start()
        let goal = try fixture.record("GOAL")
        var moved = goal.details
        moved.zone = PitchGeometry.touch(x: 0.88, y: 0.53)
        _ = try fixture.store.editEvent(matchID: match.id, event: goal, details: moved,
                                        correction: .init(typeCode: "GOAL", teamId: match.away.id))
        for code in LocalCatalog.events.map(\.id) where !["GOAL", "SUBSTITUTION", "RED_CARD", "YELLOW_CARD"].contains(code) {
            _ = try fixture.record(code)
        }
        let penalty = try XCTUnwrap(fixture.store.currentTimeline?.events.first { $0.typeCode == "PENALTY" })
        var outcome = penalty.details
        outcome.attributes.penaltyOutcome = .scored
        _ = try fixture.store.editEvent(matchID: match.id, event: penalty, details: outcome, companionID: goal.id)
        _ = try fixture.record("SUBSTITUTION", out: fixture.starter.id, incoming: fixture.bench.id)
        let partial = try fixture.store.exportSnapshot(matchID: match.id)
        XCTAssertEqual(try object(partial.data(for: .canonical))["metadata"].flatMap { ($0 as? [String: Any])?["isPartial"] as? Bool }, true)
        _ = try fixture.store.finishPeriod()
        try fixture.store.startPeriod()
        _ = try fixture.record("SUBSTITUTION", out: fixture.bench.id, incoming: fixture.starter.id)
        _ = try fixture.record("RED_CARD")
        let yellow = try fixture.record("YELLOW_CARD")
        try fixture.store.undoEvent(matchID: match.id, id: yellow.id)
        _ = try fixture.store.finishPeriod()
        let snapshot = try fixture.store.exportSnapshot(matchID: match.id)
        let canonical = try snapshot.data(for: .canonical)
        let payload = try object(canonical)
        let events = try XCTUnwrap(payload["events"] as? [[String: Any]])
        XCTAssertEqual(Set(events.compactMap { $0["typeCode"] as? String }), Set(LocalCatalog.events.map(\.id)))
        XCTAssertEqual(events.compactMap { $0["sequence"] as? Int }, Array(1...events.count))
        XCTAssertEqual(events.first?["id"] as? String, goal.id.uuidString.lowercased())
        XCTAssertEqual((events.first?["corrections"] as? [[String: Any]])?.count, 1)
        XCTAssertEqual(events.first?["linkedPenaltyEventId"] as? String, penalty.id.uuidString.lowercased())
        XCTAssertEqual((events.first?["zone"] as? [String: Any])?["coordinateSource"] as? String, "touch")
        XCTAssertNotNil(events.last?["voidedAt"] as? String)
        XCTAssertTrue(events.contains { $0["typeCode"] as? String == "OBSERVATION" && $0["teamId"] is NSNull })
        XCTAssertEqual((payload["periods"] as? [[String: Any]])?.compactMap { $0["ownAttackDirection"] as? String }, ["right", "left"])
        XCTAssertNotNil(payload["schemaVersion"] as? Int)
        XCTAssertNotNil(String(data: canonical, encoding: .utf8)?.range(of: "Álex"))
        XCTAssertNotNil((events.first?["capturedAt"] as? String)?.range(of: #"\.\d{3}Z$"#, options: .regularExpression))
        let legacy = try snapshot.data(for: .legacy)
        let dto = try JSONDecoder().decode(MatchExportResponseDTO.self, from: legacy)
        XCTAssertEqual(dto.meta.playsAs, "away")
        XCTAssertEqual(dto.lineup.ownTeam.starting, ["09"])
        XCTAssertEqual(dto.events.filter { $0.selections["evento"] == ["Cambio"] }.map { $0.selections["cambio_in"] ?? [] }, [["14"], ["09"]])
        XCTAssertTrue(snapshot.legacy().omissions.contains { $0.contains("OBSERVATION") })
        XCTAssertTrue(snapshot.legacy().omissions.contains { $0.contains("anulados omitidos: 1") })
        let before = try FileManager.default.contentsOfDirectory(atPath: fixture.directory.path)
        XCTAssertThrowsError(try snapshot.stage(.canonical, in: fixture.directory) { _, _ in throw CocoaError(.fileWriteOutOfSpace) })
        XCTAssertEqual(Set(try FileManager.default.contentsOfDirectory(atPath: fixture.directory.path)), Set(before))
        let staged = try snapshot.stage(.canonical, in: fixture.directory)
        XCTAssertTrue(staged.lastPathComponent.hasSuffix(".soccertag-v1.json"))
        XCTAssertEqual(try Data(contentsOf: staged), canonical)
        try FileManager.default.removeItem(at: staged.deletingLastPathComponent())
        XCTAssertEqual(try fixture.reopen().exportSnapshot(matchID: match.id).match, snapshot.match)
        for (name, data) in [("soccertag-v1-example", canonical), ("soccertag-legacy-example", legacy)] {
            let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.json")
            attachment.name = name
            attachment.lifetime = .keepAlways
            add(attachment)
        }
    }

    func testExportRetainsKnownLegacyZoneWithoutInventingCoordinatesOrCaptureTime() async throws {
        let fixture = try Fixture()
        let match = try fixture.start()
        let event = try LocalEvent(id: UUID(), matchId: match.id, sequence: 1, typeCode: "FOUL", teamId: match.away.id,
                                   periodId: "1T", matchElapsedMs: 0, periodElapsedMs: 0, capturedAt: nil,
                                   zone: .init(code: "3", x: nil, y: nil, coordinateSource: nil))
        try fixture.repository.persistence.transaction { $0.insert(event) }
        let snapshot = try fixture.store.exportSnapshot(matchID: match.id)
        let events = try XCTUnwrap(try object(snapshot.data(for: .canonical))["events"] as? [[String: Any]])
        let encoded = try XCTUnwrap(events.first)
        let zone = try XCTUnwrap(encoded["zone"] as? [String: Any])
        XCTAssertEqual(zone["code"] as? String, "3")
        XCTAssertTrue([zone["x"], zone["y"], zone["coordinateSource"], encoded["capturedAt"]].allSatisfy { $0 is NSNull })
        XCTAssertTrue(snapshot.legacy().document.events.isEmpty)
        XCTAssertTrue(snapshot.legacy().omissions.contains { $0.contains("sin marca UTC") })
    }

    private func object(_ data: Data) throws -> [String: Any] {
        try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    @MainActor private final class Fixture {
        let directory: URL
        let repository: LocalMatchRepository
        let store: LocalMatchStore
        let starter = ConfiguredPlayer(name: "Álex", number: "09", isStarter: true)
        let bench = ConfiguredPlayer(name: "Inés", number: "14", isStarter: false)
        let secondBench = ConfiguredPlayer(name: "Luz", number: "21", isStarter: false)
        var failSave = false { didSet { failure.isEnabled = failSave } }
        private let failure = FailureSwitch()
        private static let time = LocalMatchStore.TimeSource(wallNow: { Date(timeIntervalSince1970: 1_767_129_000.456) }, monotonicMs: { 0 })

        init() throws {
            directory = FileManager.default.temporaryDirectory.appending(path: "F4-\(UUID().uuidString)")
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
            repository = try LocalMatchRepository.open(at: directory.appending(path: "test.store")) { [failure] context in
                if failure.isEnabled { throw CocoaError(.fileWriteOutOfSpace) }
                try context.save()
            }
            store = try LocalMatchStore(repository: repository, time: Self.time)
            try store.saveSettings(.init(team: .init(teamName: "Club Norte", players: [starter, bench, secondBench])))
        }

        deinit { try? FileManager.default.removeItem(at: directory) }

        func match() throws -> LocalMatchState {
            _ = try store.create(own: "Club Norte", rival: "Atlético Este", side: .away, direction: .right)
            return try XCTUnwrap(store.current)
        }

        func start() throws -> LocalMatchState {
            let match = try match()
            try store.startPeriod()
            return match
        }

        func record(_ type: String, out: UUID? = nil, incoming: UUID? = nil) throws -> LocalEventValue {
            var draft = try store.draft(typeCode: type, teamId: type == "OBSERVATION" ? nil : store.current?.ownTeam.id)
            if LocalCatalog.events.first(where: { $0.id == type })?.zone == .required { draft.details.zone = PitchGeometry.center(of: "5") }
            if type == "OBSERVATION" { draft.details.attributes.text = "Presión tras pérdida" }
            draft.details.attributes.outPlayerId = out
            draft.details.attributes.inPlayerId = incoming
            try store.capture(draft)
            return try XCTUnwrap(store.currentTimeline?.latest)
        }

        func reopen() throws -> LocalMatchStore {
            try LocalMatchStore(repository: LocalMatchRepository.open(at: directory.appending(path: "test.store")), time: Self.time)
        }

        private final class FailureSwitch { var isEnabled = false }
    }
}
