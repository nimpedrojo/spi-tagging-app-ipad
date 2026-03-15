import Foundation
import SwiftData

enum PendingEventSyncStatus: String, Codable, Equatable {
    case pending
    case syncing
    case synced
    case failed
}

@Model
final class StoredSession {
    @Attribute(.unique) var userId: Int
    var username: String
    var teamName: String?
    var createdAt: Date

    init(userId: Int, username: String, teamName: String?, createdAt: Date = .now) {
        self.userId = userId
        self.username = username
        self.teamName = teamName
        self.createdAt = createdAt
    }
}

@Model
final class StoredActiveMatch {
    @Attribute(.unique) var matchId: String
    var homeTeam: String
    var awayTeam: String
    var playsAs: String
    var currentPeriod: String
    var isRunning: Bool
    var accumulatedElapsedMs: Int
    var lastStartedAt: Date?
    var scoreHomeVisible: Int
    var scoreAwayVisible: Int
    var createdAt: Date

    init(
        matchId: String,
        homeTeam: String,
        awayTeam: String,
        playsAs: String,
        currentPeriod: String = "1T",
        isRunning: Bool = false,
        accumulatedElapsedMs: Int = 0,
        lastStartedAt: Date? = nil,
        scoreHomeVisible: Int = 0,
        scoreAwayVisible: Int = 0,
        createdAt: Date = .now
    ) {
        self.matchId = matchId
        self.homeTeam = homeTeam
        self.awayTeam = awayTeam
        self.playsAs = playsAs
        self.currentPeriod = currentPeriod
        self.isRunning = isRunning
        self.accumulatedElapsedMs = accumulatedElapsedMs
        self.lastStartedAt = lastStartedAt
        self.scoreHomeVisible = scoreHomeVisible
        self.scoreAwayVisible = scoreAwayVisible
        self.createdAt = createdAt
    }
}

@Model
final class StoredPendingEvent {
    @Attribute(.unique) var localID: UUID
    var matchId: String
    var payloadJSON: String
    var createdAt: Date
    var syncStatusRawValue: String
    var remoteReference: String?
    var clientEventId: String?

    init(
        localID: UUID = UUID(),
        matchId: String,
        payloadJSON: String,
        syncStatus: PendingEventSyncStatus = .pending,
        remoteReference: String? = nil,
        clientEventId: String? = nil,
        createdAt: Date = .now
    ) {
        self.localID = localID
        self.matchId = matchId
        self.payloadJSON = payloadJSON
        self.createdAt = createdAt
        self.syncStatusRawValue = syncStatus.rawValue
        self.remoteReference = remoteReference
        self.clientEventId = clientEventId
    }

    var syncStatus: PendingEventSyncStatus {
        get { PendingEventSyncStatus(rawValue: syncStatusRawValue) ?? .pending }
        set { syncStatusRawValue = newValue.rawValue }
    }
}
