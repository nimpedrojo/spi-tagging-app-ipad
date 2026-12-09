import Foundation
import SwiftData
import XCTest
@testable import SoccerTagiPad
#if os(iOS) && !targetEnvironment(simulator)
import UIKit
#endif

@MainActor
final class LocalTaggingTests: XCTestCase {
    func testCatalogueMatrixRejectsMissingAndProhibitedDataThenCapturesAllTypes() async throws {
        let fixture = try Fixture()
        let store = fixture.store
        try store.startPeriod()
        let home = try XCTUnwrap(store.current?.home.id)
        for (index, type) in LocalCatalog.events.enumerated() {
            var draft = try store.draft(typeCode: type.id, teamId: type.id == "OBSERVATION" ? nil : home)
            if type.zone == .required {
                XCTAssertThrowsError(try store.capture(draft), type.id)
                draft.details.zone = PitchGeometry.touch(x: 0.26, y: 0.34)
            } else if type.zone == .unavailable {
                draft.details.zone = PitchGeometry.center(of: "5")
                XCTAssertThrowsError(try store.capture(draft), type.id)
                draft.details.zone = nil
            }
            switch type.id {
            case "SUBSTITUTION":
                XCTAssertThrowsError(try store.capture(draft))
                draft.details.attributes.outPlayerId = fixture.starter.id
                draft.details.attributes.inPlayerId = fixture.bench.id
            case "OBSERVATION":
                draft.details.attributes.text = "   "
                XCTAssertThrowsError(try store.capture(draft))
                draft.details.attributes.text = "Observación general"
            default: break
            }
            try store.capture(draft)
            XCTAssertEqual(store.currentTimeline?.events.count, index + 1)
            XCTAssertEqual(store.currentTimeline?.events.last?.sequence, index + 1)
        }
        XCTAssertThrowsError(try store.draft(typeCode: "INVALID", teamId: home))
        XCTAssertEqual(store.currentTimeline?.events.map(\.typeCode), LocalCatalog.events.map(\.id))
        XCTAssertEqual(store.currentTimeline?.events.last?.teamId, nil)
        XCTAssertEqual(store.currentTimeline?.home.goals, 1)
        XCTAssertEqual(store.currentTimeline?.home.shotsOnTarget, 2)
    }

    func testGeometryBoundariesCentreAndFixedFrameAfterDirectionChange() async throws {
        XCTAssertEqual(PitchGeometry.touch(x: 0, y: 0)?.code, "1")
        XCTAssertEqual(PitchGeometry.touch(x: 1, y: 1)?.code, "12")
        XCTAssertEqual(PitchGeometry.touch(x: 0.25, y: 0)?.code, "4")
        XCTAssertEqual(PitchGeometry.touch(x: 0, y: 1.0 / 3)?.code, "2")
        XCTAssertNil(PitchGeometry.touch(x: .nan, y: 0))
        XCTAssertNil(PitchGeometry.touch(x: 1, y: .infinity))
        XCTAssertNil(PitchGeometry.touch(x: -0.01, y: 0))
        XCTAssertNil(PitchGeometry.touch(x: 1, y: 1.01))
        XCTAssertNil(PitchGeometry.center(of: "05"))
        let five = try XCTUnwrap(PitchGeometry.center(of: "5"))
        XCTAssertEqual(five.x, 0.375)
        XCTAssertEqual(five.y, 0.5)
        XCTAssertEqual(five.coordinateSource, .cellCenter)
        XCTAssertFalse(PitchGeometry.isValid(.init(code: "3", x: 0.375, y: 0.5, coordinateSource: .touch), permitsLegacy: false))
        let legacy = LocalEvent.Zone(code: "5", x: nil, y: nil, coordinateSource: nil)
        XCTAssertTrue(PitchGeometry.isValid(legacy, permitsLegacy: true))
        XCTAssertFalse(PitchGeometry.isValid(legacy, permitsLegacy: false))
        let fixture = try Fixture()
        try fixture.store.startPeriod()
        let goal = try fixture.record("GOAL", zone: five)
        try fixture.store.correctOrientation(to: .left)
        XCTAssertEqual(fixture.store.currentTimeline?.latest?.details.zone, goal.details.zone)
    }

    func testFailedCapturePreservesDraftAndRetryIsAtomicAndIdempotent() async throws {
        let fixture = try Fixture(side: .away)
        let store = fixture.store
        try store.startPeriod()
        fixture.clock.monotonic = 2_500
        let home = try XCTUnwrap(store.current?.home.id)
        var draft = try store.draft(typeCode: "GOAL", teamId: home)
        draft.details.zone = PitchGeometry.center(of: "5")
        let originalState = try XCTUnwrap(store.current)
        fixture.clock.monotonic = 4_000
        fixture.clock.wall.addTimeInterval(-3_600)
        fixture.fault.fail = true
        XCTAssertThrowsError(try store.capture(draft))
        XCTAssertEqual(store.current, originalState)
        XCTAssertTrue(try fixture.repository.events(matchID: draft.matchId).isEmpty)
        fixture.fault.fail = false
        try store.capture(draft)
        let committed = try XCTUnwrap(store.current)
        XCTAssertEqual(committed.elapsedMs, 4_000)
        XCTAssertEqual(store.currentTimeline?.latest?.capturedAt, draft.capturedAt)
        XCTAssertEqual(store.currentTimeline?.latest?.matchElapsedMs, 2_500)
        XCTAssertEqual(store.currentTimeline?.latest?.teamId, home)
        try store.capture(draft)
        XCTAssertEqual(store.current, committed)
        XCTAssertEqual(store.currentTimeline?.events.count, 1)
        var differentIntent = try store.draft(typeCode: "GOAL", teamId: home)
        differentIntent.details = draft.details
        try store.capture(differentIntent)
        XCTAssertEqual(store.currentTimeline?.events.map(\.sequence), [1, 2])
        XCTAssertEqual(store.currentTimeline?.home.goals, 2)
        XCTAssertEqual(store.currentTimeline?.away.goals, 0)
        let readBack = try LocalMatchRepository.open(at: fixture.url)
        XCTAssertEqual(try readBack.events(matchID: draft.matchId).map(\.id), [draft.id, differentIntent.id])
        XCTAssertEqual(try readBack.openMatch()?.elapsedMs, 4_000)
    }

    func testDiscardedAndExpiredDraftsCannotWriteAcrossPeriods() async throws {
        let fixture = try Fixture()
        let store = fixture.store
        XCTAssertThrowsError(try store.draft(typeCode: "OBSERVATION", teamId: nil))
        try store.startPeriod()
        let teamID = try XCTUnwrap(store.current?.ownTeam.id)
        var draft = try store.draft(typeCode: "SHOT_ON", teamId: teamID)
        draft.details.zone = PitchGeometry.center(of: "12")
        XCTAssertTrue(try fixture.repository.events(matchID: draft.matchId).isEmpty)
        try store.finishPeriod()
        XCTAssertThrowsError(try store.capture(draft))
        try store.startPeriod()
        XCTAssertThrowsError(try store.capture(draft))
        try store.pause()
        _ = try fixture.record("YELLOW_CARD")
        XCTAssertEqual(store.currentTimeline?.events.map(\.periodId), ["2T"])
    }

    func testValidatesTeamAndDorsalAndEditsOwnGoalWithoutAddingShot() async throws {
        let fixture = try Fixture(side: .away)
        let store = fixture.store
        try store.startPeriod()
        let match = try XCTUnwrap(store.current)
        var unknown = try store.draft(typeCode: "YELLOW_CARD", teamId: UUID())
        XCTAssertThrowsError(try store.capture(unknown))
        unknown.teamId = nil
        XCTAssertThrowsError(try store.capture(unknown))
        let goal = try fixture.record("GOAL", teamID: match.home.id, zone: PitchGeometry.center(of: "10"))
        var edited = goal.details
        edited.playerId = fixture.starter.id
        XCTAssertThrowsError(try store.editEvent(matchID: match.id, event: goal, details: edited))
        edited.playerId = nil
        edited.attributes.observedShirtNumber = "09"
        let observed = try store.editEvent(matchID: match.id, event: goal, details: edited)
        let currentGoal = try XCTUnwrap(observed.latest)
        XCTAssertEqual(currentGoal.details.attributes.observedShirtNumber, "09")
        XCTAssertEqual(observed.home.shotsOnTarget, 1)
        edited.attributes.observedShirtNumber = nil
        edited.attributes.goalKind = .ownGoal
        edited.attributes.ownGoalAuthorPlayerId = fixture.starter.id
        let ownGoal = try store.editEvent(matchID: match.id, event: currentGoal, details: edited)
        XCTAssertEqual(ownGoal.home.goals, 1)
        XCTAssertEqual(ownGoal.home.shotsOnTarget, 0)
        XCTAssertEqual(ownGoal.latest?.revision, 3)
        XCTAssertEqual(ownGoal.latest?.id, goal.id)
        XCTAssertEqual(ownGoal.latest?.sequence, goal.sequence)
        XCTAssertEqual(ownGoal.latest?.capturedAt, goal.capturedAt)
        edited.zone = PitchGeometry.center(of: "1")
        XCTAssertThrowsError(try store.editEvent(matchID: match.id, event: XCTUnwrap(ownGoal.latest), details: edited))
    }

    func testReentryRedCardAndRetroactiveEditDoNotBreakLaterSubstitution() async throws {
        let fixture = try Fixture()
        let store = fixture.store
        try store.startPeriod()
        let anonymous = try fixture.record("RED_CARD")
        XCTAssertEqual(store.currentTimeline?.onField, [fixture.starter.id])
        try fixture.substitute(out: fixture.starter.id, incoming: fixture.bench.id)
        try fixture.substitute(out: fixture.bench.id, incoming: fixture.starter.id)
        XCTAssertEqual(store.currentTimeline?.onField, [fixture.starter.id])
        let matchID = try XCTUnwrap(store.current?.id)
        let before = store.current
        var retroactive = anonymous.details
        retroactive.playerId = fixture.starter.id
        XCTAssertThrowsError(try store.editEvent(matchID: matchID, event: anonymous, details: retroactive))
        XCTAssertEqual(store.current, before)
        XCTAssertNil(store.currentTimeline?.events.first?.details.playerId)
        let red = try fixture.record("RED_CARD")
        var identified = red.details
        identified.playerId = fixture.bench.id
        _ = try store.editEvent(matchID: matchID, event: red, details: identified)
        XCTAssertEqual(store.currentTimeline?.expelled, [fixture.bench.id])
        XCTAssertThrowsError(try fixture.substitute(out: fixture.starter.id, incoming: fixture.bench.id))
        try store.undoEvent(matchID: matchID, id: red.id)
        try fixture.substitute(out: fixture.starter.id, incoming: fixture.bench.id)
        XCTAssertEqual(store.currentTimeline?.onField, [fixture.bench.id])
    }

    func testPenaltyContributionsLinksAndUndoAreDeterministic() async throws {
        let fixture = try Fixture()
        let store = fixture.store
        try store.startPeriod()
        let id = try XCTUnwrap(store.current?.id)
        let goal = try fixture.record("GOAL", zone: PitchGeometry.center(of: "5"))
        let penalty = try fixture.record("PENALTY")
        XCTAssertEqual(store.currentTimeline?.home.goals, 1)
        var result = penalty.details
        result.attributes.penaltyOutcome = .scored
        let linked = try store.editEvent(matchID: id, event: penalty, details: result, companionID: goal.id)
        XCTAssertEqual(linked.home.goals, 1)
        XCTAssertEqual(linked.home.shotsOnTarget, 1)
        XCTAssertEqual(linked.events.first?.details.linkedPenaltyEventId, penalty.id)
        var wrong = result
        wrong.attributes.penaltyOutcome = .saved
        XCTAssertThrowsError(try store.editEvent(matchID: id, event: XCTUnwrap(linked.latest), details: wrong,
                                                 priorCompanionID: goal.id, companionID: goal.id))
        try store.undoEvent(matchID: id, id: penalty.id)
        try store.undoEvent(matchID: id, id: penalty.id)
        XCTAssertEqual(store.currentTimeline?.home.goals, 1)
        XCTAssertEqual(store.currentTimeline?.events.first?.details.linkedPenaltyEventId, penalty.id)
        XCTAssertNotNil(store.currentTimeline?.events.last?.voidedAt)
        let saved = try fixture.record("PENALTY")
        result.attributes.penaltyOutcome = .saved
        _ = try store.editEvent(matchID: id, event: saved, details: result)
        let missed = try fixture.record("PENALTY")
        result.attributes.penaltyOutcome = .missed
        _ = try store.editEvent(matchID: id, event: missed, details: result)
        _ = try fixture.record("SAVE")
        _ = try fixture.record("SHOT_OFF", zone: PitchGeometry.center(of: "5"))
        XCTAssertEqual(store.currentTimeline?.home.goals, 1)
        XCTAssertEqual(store.currentTimeline?.home.shotsOnTarget, 2)
    }

    func testEditAndUndoRollbackAndEditClosedMatch() async throws {
        let fixture = try Fixture()
        let store = fixture.store
        try store.startPeriod()
        let event = try fixture.record("RECOVERY")
        let id = event.matchId
        let before = try XCTUnwrap(store.current)
        fixture.fault.fail = true
        XCTAssertThrowsError(try store.undoEvent(matchID: id, id: event.id))
        var details = event.details
        details.notes = "Nota posterior"
        details.zone = PitchGeometry.center(of: "11")
        XCTAssertThrowsError(try store.editEvent(matchID: id, event: event, details: details))
        XCTAssertEqual(store.current, before)
        XCTAssertEqual(store.currentTimeline?.latest, event)
        fixture.fault.fail = false
        let closed = try store.close(id: id)
        let updated = try store.editEvent(matchID: id, event: event, details: details)
        XCTAssertEqual(updated.latest?.details.notes, "Nota posterior")
        XCTAssertNotNil(updated.latest?.updatedAt)
        XCTAssertEqual(updated.latest?.revision, 2)
        XCTAssertThrowsError(try store.undoEvent(matchID: id, id: event.id))
        let readBack = try LocalMatchRepository.open(at: fixture.url)
        let stored = try XCTUnwrap(readBack.match(id: id))
        XCTAssertEqual(stored.phase, .closed)
        XCTAssertEqual(stored.elapsedMs, closed.elapsedMs)
        XCTAssertEqual(stored.revision, closed.revision + 1)
        XCTAssertEqual(try readBack.timeline(for: stored), updated)
    }

    func testSustainedSessionPersistsHundredsOfEventsAndReopens() async throws {
        #if os(iOS) && !targetEnvironment(simulator)
        let device = UIDevice.current
        let wasMonitoring = device.isBatteryMonitoringEnabled
        device.isBatteryMonitoringEnabled = true
        defer { device.isBatteryMonitoringEnabled = wasMonitoring }
        print("F3_DEVICE_METRIC begin battery=\(device.batteryLevel) state=\(device.batteryState.rawValue) thermal=\(ProcessInfo.processInfo.thermalState.rawValue)")
        defer {
            print("F3_DEVICE_METRIC end battery=\(device.batteryLevel) state=\(device.batteryState.rawValue) thermal=\(ProcessInfo.processInfo.thermalState.rawValue)")
        }
        #endif
        let fixture = try Fixture()
        let store = fixture.store
        try store.startPeriod()
        let clock = ContinuousClock()
        let start = clock.now
        var durations: [Duration] = []
        for index in 0..<240 {
            if index == 120 {
                try store.finishPeriod()
                try store.startPeriod()
            }
            fixture.clock.monotonic += 300
            let begin = clock.now
            _ = try fixture.record(index.isMultiple(of: 10) ? "GOAL" : "TURNOVER",
                                   zone: index.isMultiple(of: 10) ? PitchGeometry.center(of: "5") : nil)
            durations.append(begin.duration(to: clock.now))
        }
        let total = start.duration(to: clock.now)
        let p95 = durations.sorted()[227]
        print("F3_METRIC count=240 total=\(total) p95_capture=\(p95)")
        let closed = try store.finishPeriod()
        let reopened = try LocalMatchRepository.open(at: fixture.url)
        let timeline = try reopened.timeline(for: XCTUnwrap(reopened.match(id: closed.id)))
        XCTAssertEqual(timeline.events.map(\.sequence), Array(1...240))
        XCTAssertEqual(timeline.home.goals, 24)
        XCTAssertEqual(timeline.away.goals, 0)
        XCTAssertEqual(closed.periods.map(\.id), ["1T", "2T"])
        XCTAssertEqual(Set(timeline.events.map(\.id)).count, 240)
    }

    private final class Clock {
        var monotonic = 0
        var wall = Date(timeIntervalSince1970: 1_000)
    }

    private final class Fault {
        var fail = false
        func save(_ context: ModelContext) throws {
            if fail { throw CocoaError(.fileWriteOutOfSpace) }
            try context.save()
        }
    }

    @MainActor private final class Fixture {
        let directory = FileManager.default.temporaryDirectory.appending(path: "tagging-\(UUID())", directoryHint: .isDirectory)
        let url: URL
        let clock = Clock()
        let fault = Fault()
        let starter = ConfiguredPlayer(name: "Titular", number: "09", isStarter: true)
        let bench = ConfiguredPlayer(name: "Suplente", number: "14", isStarter: false)
        let repository: LocalMatchRepository
        let store: LocalMatchStore

        init(side: LocalMatchState.Side = .home) throws {
            url = directory.appending(path: "SoccerTagLocal.store")
            repository = try LocalMatchRepository.open(at: url, saveChanges: fault.save)
            let clock = clock
            store = try LocalMatchStore(repository: repository, time: .init(wallNow: { clock.wall }, monotonicMs: { clock.monotonic }))
            try store.saveSettings(LocalTeamSettings(team: .init(teamName: "Propio", players: [starter, bench])))
            _ = try store.create(own: "Propio", rival: "Rival", side: side, direction: .right)
        }

        deinit { try? FileManager.default.removeItem(at: directory) }

        func record(_ type: String, teamID: UUID? = nil, zone: LocalEvent.Zone? = nil) throws -> LocalEventValue {
            let team = teamID ?? store.current?.ownTeam.id
            var draft = try store.draft(typeCode: type, teamId: team)
            draft.details.zone = zone
            try store.capture(draft)
            return try XCTUnwrap(store.currentTimeline?.latest)
        }

        func substitute(out: UUID, incoming: UUID) throws {
            var draft = try store.draft(typeCode: "SUBSTITUTION", teamId: nil)
            draft.details.attributes.outPlayerId = out
            draft.details.attributes.inPlayerId = incoming
            try store.capture(draft)
        }
    }
}
