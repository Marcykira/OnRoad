import Foundation
import SwiftData

struct AppContainer {
    let configuration: AppConfiguration
    let modelContainer: ModelContainer

    private let provider: any TrackProvider
    private let realtimeService: any RealtimeTrackStreaming

    let searchService: SearchService
    let favoritesStore: FavoritesStore
    let alertSubscriptionStore: AlertSubscriptionStore
    let recentSearchStore: RecentSearchStore

    init(modelContainer: ModelContainer, configuration: AppConfiguration = .current) {
        self.configuration = configuration
        self.modelContainer = modelContainer
        self.searchService = SearchService()
        self.favoritesStore = FavoritesStore(modelContainer: modelContainer)
        self.alertSubscriptionStore = AlertSubscriptionStore(modelContainer: modelContainer)
        self.recentSearchStore = RecentSearchStore(modelContainer: modelContainer)

        switch configuration.dataSource {
        case .mock:
            self.provider = MockTrackProvider()
        case .flightFeed:
            self.provider = FlightProvider()
        case .railFeed:
            self.provider = RailProvider()
        }

        switch configuration.realtimeSource {
        case .mock:
            self.realtimeService = MockRealtimeService()
        case .webSocket(let url):
            self.realtimeService = WebSocketRealtimeService(url: url)
        }
    }

    func makeMapScreenViewModel() -> MapScreenViewModel {
        let repository = TrackRepository(
            provider: provider,
            realtimeService: realtimeService
        )

        return MapScreenViewModel(
            repository: repository,
            searchService: searchService,
            playbackService: PlaybackService(),
            favoritesStore: favoritesStore,
            alertSubscriptionStore: alertSubscriptionStore,
            recentSearchStore: recentSearchStore
        )
    }
}

extension AppContainer {
    static var preview: AppContainer {
        let schema = Schema([
            SavedTrackRecord.self,
            AlertSubscriptionRecord.self,
            RecentSearchRecord.self,
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: schema, configurations: [configuration])
        return AppContainer(modelContainer: container)
    }
}
