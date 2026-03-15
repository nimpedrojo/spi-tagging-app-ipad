import Foundation
import Observation

@MainActor
@Observable
final class TeamConfigurationStore {
    private let defaults: UserDefaults
    private let defaultsKey = "soccertag_ipad.team_configuration"

    private(set) var configuration: TeamConfiguration = .empty

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() {
        guard let data = defaults.data(forKey: defaultsKey) else { return }
        guard let decoded = try? JSONDecoder().decode(TeamConfiguration.self, from: data) else { return }
        configuration = decoded
    }

    func setConfiguration(_ configuration: TeamConfiguration) {
        self.configuration = configuration
        guard let data = try? JSONEncoder().encode(configuration) else { return }
        defaults.set(data, forKey: defaultsKey)
    }

    func replaceFromLogin(teamName: String?, teamConfig: TeamConfigDTO?) {
        guard let teamConfig else {
            if let teamName, configuration.teamName.isEmpty {
                configuration.teamName = teamName
                persistCurrent()
            }
            return
        }

        let players = teamConfig.players.map {
            ConfiguredPlayer(
                name: $0.name,
                number: $0.number,
                isStarter: $0.isStarter ?? false
            )
        }
        setConfiguration(
            TeamConfiguration(
                teamName: teamConfig.teamName,
                players: players
            )
        )
    }

    private func persistCurrent() {
        guard let data = try? JSONEncoder().encode(configuration) else { return }
        defaults.set(data, forKey: defaultsKey)
    }
}
