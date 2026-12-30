import SwiftUI

@main
struct KaloLensApp: App {
    @StateObject private var store = SessionStore()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(store)
                .tint(Color(red: 0.063, green: 0.725, blue: 0.506)) // Emerald #10B981
        }
    }
}
