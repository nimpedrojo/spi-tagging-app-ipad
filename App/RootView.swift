import SwiftUI

struct RootView: View {
    var body: some View {
        NavigationStack {
            MainMenuView()
                .navigationDestination(for: UUID.self) { matchID in
                    LiveMatchView(matchID: matchID)
                }
        }
    }
}
