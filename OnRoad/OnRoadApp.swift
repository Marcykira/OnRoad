import SwiftUI
import SwiftData

@main
struct OnRoadApp: App {
    private let modelContainer: ModelContainer
    private let appContainer: AppContainer

    init() {
        let schema = Schema([
            SavedTrackRecord.self,
            AlertSubscriptionRecord.self,
            RecentSearchRecord.self,
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            let container = try ModelContainer(for: schema, configurations: [configuration])
            self.modelContainer = container
            self.appContainer = AppContainer(modelContainer: container)
        } catch {
            fatalError("Failed to create the model container: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView(container: appContainer)
                .preferredColorScheme(.dark)
        }
        .modelContainer(modelContainer)
    }
}
