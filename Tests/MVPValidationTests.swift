import XCTest
@testable import SoccerTagiPad

@MainActor
final class MVPValidationTests: XCTestCase {
    func testRepresentativeMatchReopensAndExportsTwoThirtyMinutePeriods() async throws {
        let scenario = try Scenario()
        let id = try scenario.start()
        let own = try XCTUnwrap(scenario.store.current?.ownTeam.id)
        let rival = try XCTUnwrap(scenario.store.current?.home.id)
        let interval = 36_000
        var firstGoal: LocalEventValue?
        for action in 0..<48 {
            scenario.clock.advance(interval)
            switch action {
            case 0:
                firstGoal = try scenario.record("GOAL", team: own, zone: PitchGeometry.touch(x: 0.91, y: 0.54))
            case 1:
                let penalty = try scenario.record("PENALTY", team: own)
                var details = penalty.details
                details.attributes.penaltyOutcome = .scored
                try scenario.store.editEvent(matchID: id, event: penalty, details: details, companionID: XCTUnwrap(firstGoal?.id))
            case 2:
                _ = try scenario.record("SUBSTITUTION", team: own, outgoing: scenario.alex.id, incoming: scenario.ines.id)
            case 3:
                let red = try scenario.record("RED_CARD", team: own)
                var detail = red.details
                detail.playerId = scenario.mar.id
                try scenario.store.editEvent(matchID: id, event: red, details: detail)
            case 4:
                let foul = try scenario.record("FOUL", team: rival, zone: PitchGeometry.center(of: "8"))
                var details = foul.details
                details.zone = PitchGeometry.touch(x: 0.99, y: 0.03)
                try scenario.store.editEvent(matchID: id, event: foul, details: details,
                                             correction: .init(typeCode: "CORNER", teamId: rival))
            case 5:
                let card = try scenario.record("YELLOW_CARD", team: rival)
                try scenario.store.undoEvent(matchID: id, id: card.id)
            case 12:
                try scenario.store.pause()
                let confirmed = scenario.store.elapsedMs()
                scenario.clock.advance(90_000)
                XCTAssertEqual(scenario.store.elapsedMs(), confirmed)
                try scenario.store.resume()
                _ = try scenario.recordBalanced(action, own: own, rival: rival)
            case 24:
                try scenario.store.checkpoint()
                let confirmed = scenario.store.elapsedMs()
                let priorEvents = try XCTUnwrap(scenario.store.currentTimeline?.events)
                scenario.clock.advance(15_000)
                scenario.clock.wall.addTimeInterval(-240)
                try scenario.reopen()
                XCTAssertTrue(scenario.store.needsClockRecovery)
                XCTAssertEqual(scenario.store.elapsedMs(), confirmed)
                XCTAssertEqual(scenario.store.currentTimeline?.events, priorEvents)
                try scenario.store.recoverClock()
                try scenario.store.resume()
                _ = try scenario.recordBalanced(action, own: own, rival: rival)
            default:
                _ = try scenario.recordBalanced(action, own: own, rival: rival)
            }
        }
        scenario.clock.advance(1_800_000 - scenario.store.elapsedMs())
        let halftime = try scenario.store.finishPeriod()
        XCTAssertEqual(halftime.elapsedMs, 1_800_000)
        XCTAssertFalse(scenario.store.canTag)
        scenario.clock.advance(300_000)
        try scenario.store.startPeriod()
        XCTAssertEqual(scenario.store.current?.activePeriod?.ownAttackDirection, .left)
        for action in 0..<48 {
            scenario.clock.advance(interval)
            if action == 0 {
                _ = try scenario.record("SUBSTITUTION", team: own, outgoing: scenario.ines.id, incoming: scenario.alex.id)
            } else if action == 6 {
                _ = try scenario.record("GOAL", team: rival, zone: PitchGeometry.center(of: "5"))
            } else if action == 27 {
                _ = try scenario.record("GOAL", team: own, zone: PitchGeometry.touch(x: 0.10, y: 0.31))
            } else {
                _ = try scenario.recordBalanced(action, own: own, rival: rival)
            }
        }
        scenario.clock.advance(3_600_000 - scenario.store.elapsedMs())
        let closed = try scenario.store.finishPeriod()
        let expected = try scenario.store.timeline(matchID: id)
        XCTAssertEqual(closed.elapsedMs, 3_600_000)
        XCTAssertEqual(closed.periods.map(\.endMatchElapsedMs), [1_800_000, 3_600_000])
        XCTAssertEqual(closed.periods.map(\.ownAttackDirection), [.right, .left])
        XCTAssertEqual(expected.events.count, 96)
        XCTAssertEqual(Set(expected.events.map(\.typeCode)), Set(LocalCatalog.events.map(\.id)))
        XCTAssertEqual(expected.home.goals, 1)
        XCTAssertEqual(expected.away.goals, 2)
        XCTAssertTrue(expected.onField.contains(scenario.alex.id))
        XCTAssertFalse(expected.onField.contains(scenario.mar.id))
        XCTAssertEqual(expected.events.filter { $0.voidedAt != nil }.count, 1)
        XCTAssertEqual(expected.events.flatMap(\.corrections).count, 1)
        try scenario.reopen()
        XCTAssertNil(scenario.store.current)
        XCTAssertEqual(try scenario.store.history(), [closed])
        let snapshot = try scenario.store.exportSnapshot(matchID: id)
        XCTAssertEqual(snapshot.match, closed)
        XCTAssertEqual(snapshot.timeline, expected)
        let external = scenario.directory.appending(path: "external-export", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: external, withIntermediateDirectories: false)
        let url = try snapshot.stage(.canonical, in: external)
        let canonical = try Data(contentsOf: url)
        XCTAssertEqual(canonical, try snapshot.data(for: .canonical))
        XCTAssertEqual(try scenario.store.exportSnapshot(matchID: id).match.revision, closed.revision)
        attach(canonical, name: "F5-representative-v1", type: "public.json")
        attach(try snapshot.data(for: .legacy), name: "F5-representative-legacy", type: "public.json")
        attach(Data(snapshot.legacy().omissions.joined(separator: "\n").utf8), name: "F5-legacy-losses", type: "public.plain-text")
    }

    func testEventVolumeMeasurements() async throws {
        let timer = ContinuousClock()
        var measurements: [Measurement] = []
        for volume in [250, 500, 1000] {
            let scenario = try Scenario()
            let id = try scenario.start()
            let own = try XCTUnwrap(scenario.store.current?.ownTeam.id)
            let rival = try XCTUnwrap(scenario.store.current?.home.id)
            var latencies: [Double] = []
            for index in 0..<volume {
                scenario.clock.advance(1_000)
                let start = timer.now
                _ = try scenario.recordBalanced(index, own: own, rival: rival)
                latencies.append(milliseconds(start.duration(to: timer.now)))
            }
            let expected = try scenario.store.timeline(matchID: id)
            _ = try scenario.store.close(id: id)
            let beforeReopen = timer.now
            try scenario.reopen()
            let reopened = try scenario.store.timeline(matchID: id)
            let reopenMS = milliseconds(beforeReopen.duration(to: timer.now))
            XCTAssertEqual(reopened, expected)
            XCTAssertEqual(reopened.events.map(\.sequence), Array(1...volume))
            XCTAssertEqual(Set(reopened.events.map(\.id)).count, volume)
            let output = scenario.directory.appending(path: "benchmark-export", directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: output, withIntermediateDirectories: false)
            let beforeExport = timer.now
            let file = try scenario.store.exportSnapshot(matchID: id).stage(.canonical, in: output)
            let exportMS = milliseconds(beforeExport.duration(to: timer.now))
            let bytes = try storedBytes(scenario.directory)
            let exportBytes = try Data(contentsOf: file).count
            let sorted = latencies.sorted()
            measurements.append(.init(events: volume, p50Ms: quantile(sorted, 0.50), p95Ms: quantile(sorted, 0.95),
                                      maxMs: try XCTUnwrap(sorted.last), reopenMs: reopenMS, exportMs: exportMS,
                                      storeBytes: bytes, exportBytes: exportBytes))
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let evidence = try encoder.encode(measurements)
        attach(evidence, name: "F5-store-measurements", type: "public.json")
        print("F5_STORE_MEASUREMENTS \(String(decoding: evidence, as: UTF8.self))")
    }

    private func milliseconds(_ duration: Duration) -> Double {
        let components = duration.components
        return Double(components.seconds) * 1000 + Double(components.attoseconds) / 1e15
    }

    private func quantile(_ sorted: [Double], _ probability: Double) -> Double {
        sorted[max(0, Int(ceil(Double(sorted.count) * probability)) - 1)]
    }

    private func storedBytes(_ folder: URL) throws -> Int {
        try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.fileSizeKey])
            .filter { $0.lastPathComponent.hasPrefix("SoccerTag.store") }
            .reduce(0) { total, file in total + (try file.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0) }
    }

    private func attach(_ data: Data, name: String, type: String) {
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: type)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private struct Measurement: Encodable {
        let events: Int
        let p50Ms: Double
        let p95Ms: Double
        let maxMs: Double
        let reopenMs: Double
        let exportMs: Double
        let storeBytes: Int
        let exportBytes: Int
    }

    @MainActor private final class InjectedClock {
        var mono = 0
        var wall = Date(timeIntervalSince1970: 1_797_000_000.125)
        func advance(_ milliseconds: Int) {
            mono += milliseconds
            wall.addTimeInterval(Double(milliseconds) / 1000)
        }
    }

    @MainActor private final class Scenario {
        let directory: URL
        let clock: InjectedClock
        var store: LocalMatchStore
        let alex = ConfiguredPlayer(name: "Álex", number: "09", isStarter: true)
        let mar = ConfiguredPlayer(name: "Mar", number: "06", isStarter: true)
        let ines = ConfiguredPlayer(name: "Inés", number: "14", isStarter: false)
        let luz = ConfiguredPlayer(name: "Luz", number: "21", isStarter: false)
        static let balanced = ["SHOT_ON", "SHOT_OFF", "RECOVERY", "TURNOVER", "SAVE", "CORNER", "FOUL", "YELLOW_CARD", "OBSERVATION"]

        init() throws {
            let directory = FileManager.default.temporaryDirectory.appending(path: "SoccerTag-F5-\(UUID().uuidString)")
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
            self.directory = directory
            let clock = InjectedClock()
            self.clock = clock
            store = try Self.open(directory, clock)
        }

        deinit { try? FileManager.default.removeItem(at: directory) }

        private static func open(_ directory: URL, _ clock: InjectedClock) throws -> LocalMatchStore {
            try LocalMatchStore(repository: LocalMatchRepository.open(at: directory.appending(path: "SoccerTag.store")),
                                time: .init(wallNow: { clock.wall }, monotonicMs: { clock.mono }))
        }

        func start() throws -> UUID {
            try store.saveSettings(.init(team: .init(teamName: "Club Norte de la Sierra", players: [alex, mar, ines, luz])))
            let id = try store.create(own: "Club Norte de la Sierra", rival: "Atlético Este del Valle", side: .away, direction: .right)
            try store.startPeriod()
            return id
        }

        func reopen() throws { store = try Self.open(directory, clock) }

        func recordBalanced(_ index: Int, own: UUID, rival: UUID) throws -> LocalEventValue {
            let code = Self.balanced[index % Self.balanced.count]
            return try record(code, team: code == "OBSERVATION" ? nil : (index.isMultiple(of: 3) ? rival : own),
                              zone: LocalCatalog.events.first { $0.id == code }?.zone == .required ? PitchGeometry.center(of: String(index % 12 + 1)) : nil)
        }

        func record(_ code: String, team: UUID?, zone: LocalEvent.Zone? = nil,
                    outgoing: UUID? = nil, incoming: UUID? = nil) throws -> LocalEventValue {
            var draft = try store.draft(typeCode: code, teamId: team)
            draft.details.zone = zone
            draft.details.attributes.outPlayerId = outgoing
            draft.details.attributes.inPlayerId = incoming
            if code == "OBSERVATION" { draft.details.attributes.text = "Presión tras pérdida bajo lluvia" }
            try store.capture(draft)
            return try XCTUnwrap(store.currentTimeline?.latest)
        }
    }
}
