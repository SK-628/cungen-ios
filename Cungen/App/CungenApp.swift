import SwiftUI

@main
struct CungenApp: App {
    @State private var store = SubscriptionStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .preferredColorScheme(.light)
                .task {
                    await NotificationManager.shared.reconcileReminders(for: store.subscriptions)
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        Task {
                            await NotificationManager.shared.reconcileReminders(for: store.subscriptions)
                        }
                    }
                }
        }
    }
}
