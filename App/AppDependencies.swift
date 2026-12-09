import Foundation
import Observation

@MainActor
@Observable
final class AppDependencies {
    let matches: LocalMatchStore

    private init(matches: LocalMatchStore) {
        self.matches = matches
    }

    static func bootstrap(
        directory: URL = URL.applicationSupportDirectory.appending(path: "SoccerTagiPad", directoryHint: .isDirectory),
        defaults: UserDefaults = .standard,
        time: LocalMatchStore.TimeSource = .live()
    ) throws -> AppDependencies {
        let repository = try LocalMatchRepository.open(at: directory.appending(path: "SoccerTagLocal.store"))
        let migration = LegacyMigration(
            originalURL: directory.appending(path: "SoccerTag.store"),
            stagingDirectory: directory.appending(path: "SoccerTag-Legacy-Stage", directoryHint: .isDirectory),
            settingsData: defaults.data(forKey: LegacyMigration.settingsKey)
        )
        try migration.run(into: repository)
        return try AppDependencies(matches: LocalMatchStore(repository: repository, time: time))
    }
}
