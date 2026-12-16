import SwiftUI

@main
struct MustDoApp: App {
    @StateObject private var store = MustDoStore()
    @StateObject private var storeManager = StoreManager.shared
    @StateObject private var scheduler = ReminderScheduler.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(storeManager)
                .environmentObject(scheduler)
                .tint(Theme.seal)
        }
    }
}
