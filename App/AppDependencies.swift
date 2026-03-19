import Foundation
import Observation

@MainActor
@Observable
final class AppDependencies {
    let configuration: AppConfiguration
    let persistence: PersistenceController
    let apiClient: APIClient
    let authenticationService: AuthenticationService
    let catalogService: CatalogService
    let matchService: MatchService
    let teamConfigurationStore: TeamConfigurationStore
    let activeMatchStore: ActiveMatchStore
    let pendingEventStore: PendingEventStore
    let sessionStore: SessionStore

    init(
        configuration: AppConfiguration,
        persistence: PersistenceController,
        apiClient: APIClient,
        authenticationService: AuthenticationService,
        catalogService: CatalogService,
        matchService: MatchService,
        teamConfigurationStore: TeamConfigurationStore,
        activeMatchStore: ActiveMatchStore,
        pendingEventStore: PendingEventStore,
        sessionStore: SessionStore
    ) {
        self.configuration = configuration
        self.persistence = persistence
        self.apiClient = apiClient
        self.authenticationService = authenticationService
        self.catalogService = catalogService
        self.matchService = matchService
        self.teamConfigurationStore = teamConfigurationStore
        self.activeMatchStore = activeMatchStore
        self.pendingEventStore = pendingEventStore
        self.sessionStore = sessionStore
    }

    @MainActor
    static func bootstrap() -> AppDependencies {
        let configuration = AppConfiguration.default
        let persistence = PersistenceController.shared
        let httpClient = URLSessionHTTPClient()
        let apiClient = LiveAPIClient(
            configuration: configuration,
            httpClient: httpClient,
            decoder: JSONDecoder()
        )
        let authenticationService = LiveAuthenticationService(apiClient: apiClient)
        let catalogService = LiveCatalogService(apiClient: apiClient)
        let matchService = LiveMatchService(apiClient: apiClient)
        let teamConfigurationStore = TeamConfigurationStore()
        let activeMatchStore = ActiveMatchStore(persistence: persistence)
        let pendingEventStore = PendingEventStore(persistence: persistence, apiClient: apiClient)
        let sessionStore = SessionStore(persistence: persistence)

        return AppDependencies(
            configuration: configuration,
            persistence: persistence,
            apiClient: apiClient,
            authenticationService: authenticationService,
            catalogService: catalogService,
            matchService: matchService,
            teamConfigurationStore: teamConfigurationStore,
            activeMatchStore: activeMatchStore,
            pendingEventStore: pendingEventStore,
            sessionStore: sessionStore
        )
    }
}
