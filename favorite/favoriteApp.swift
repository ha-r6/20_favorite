import SwiftData
import SwiftUI

@main
struct favoriteApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [MatchaRecord.self])
    }
}
