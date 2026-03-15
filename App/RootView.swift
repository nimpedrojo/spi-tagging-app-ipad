import SwiftUI

struct RootView: View {
    @Environment(AppDependencies.self) private var dependencies

    var body: some View {
        NavigationStack {
            Group {
                if dependencies.sessionStore.hasSession {
                    MainMenuView()
                } else {
                    AccessView()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
