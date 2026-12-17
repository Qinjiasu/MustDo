import SwiftUI

@main
struct MustDoApp: App {
    @StateObject private var store = MustDoStore()
    @StateObject private var storeManager = StoreManager.shared
    @StateObject private var scheduler = ReminderScheduler.shared
    @StateObject private var cycleStore = CycleAlarmStore()
    @StateObject private var cycleScheduler = CycleAlarmScheduler.shared
    @StateObject private var appearance = AppearanceStore.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(storeManager)
                .environmentObject(scheduler)
                .environmentObject(cycleStore)
                .environmentObject(cycleScheduler)
                .environmentObject(appearance)
                .preferredColorScheme(appearance.colorScheme)
                .tint(Theme.seal)
        }
    }
}
