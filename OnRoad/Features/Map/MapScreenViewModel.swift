import Combine
import Foundation

@MainActor
final class MapScreenViewModel: ObservableObject {
    @Published private(set) var loadingState: LoadingState = .idle
    @Published private(set) var allTracks: [TransportTrack] = []
    @Published private(set) var filteredTracks: [TransportTrack] = []
    @Published private(set) var operators: [OperatorInfo] = []
    @Published private(set) var favoriteTrackIDs: Set<String> = []
    @Published private(set) var alertTrackIDs: Set<String> = []
    @Published private(set) var recentSearches: [String] = []

    @Published var searchText = "" {
        didSet { applyFilters() }
    }

    @Published var selectedScope: TransportFilterScope = .all {
        didSet { applyFilters() }
    }

    @Published var selectedStatuses: Set<TrackStatus> = [] {
        didSet { applyFilters() }
    }

    @Published var quickDateFilter: QuickDateFilter = .any {
        didSet { applyFilters() }
    }

    @Published var selectedTrackID: String? {
        didSet {
            guard oldValue != selectedTrackID else { return }
            preparePlaybackSelection()
        }
    }

    private let repository: TrackRepository
    private let searchService: SearchService
    private let playbackService: PlaybackService
    private let favoritesStore: FavoritesStore
    private let alertSubscriptionStore: AlertSubscriptionStore
    private let recentSearchStore: RecentSearchStore

    private var realtimeTask: Task<Void, Never>?
    private var didLoad = false
    private var cancellables = Set<AnyCancellable>()

    init(
        repository: TrackRepository,
        searchService: SearchService,
        playbackService: PlaybackService,
        favoritesStore: FavoritesStore,
        alertSubscriptionStore: AlertSubscriptionStore,
        recentSearchStore: RecentSearchStore
    ) {
        self.repository = repository
        self.searchService = searchService
        self.playbackService = playbackService
        self.favoritesStore = favoritesStore
        self.alertSubscriptionStore = alertSubscriptionStore
        self.recentSearchStore = recentSearchStore

        playbackService.objectWillChange
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }

    deinit {
        realtimeTask?.cancel()
    }

    var filters: SearchFilters {
        SearchFilters(
            query: searchText,
            scope: selectedScope,
            statuses: selectedStatuses,
            dateFilter: quickDateFilter
        )
    }

    var visibleTracks: [TransportTrack] {
        filteredTracks.map { displayVersion(for: $0) }
    }

    var selectedTrack: TransportTrack? {
        guard let selectedTrackID else { return nil }
        if let displayed = visibleTracks.first(where: { $0.id == selectedTrackID }) {
            return displayed
        }
        if let raw = allTracks.first(where: { $0.id == selectedTrackID }) {
            return displayVersion(for: raw)
        }
        return nil
    }

    var selectedLiveTrack: TransportTrack? {
        guard let selectedTrackID else { return nil }
        return allTracks.first(where: { $0.id == selectedTrackID })
    }

    var selectedRoutePoints: [TrackPoint] {
        selectedLiveTrack?.history ?? []
    }

    var selectedTrailPoints: [TrackPoint] {
        guard let selectedLiveTrack else { return [] }
        if playbackService.isReplayModeEnabled, playbackService.activeTrackID == selectedLiveTrack.id {
            return playbackService.trail
        }

        let index = min(selectedLiveTrack.currentHistoryIndex, selectedLiveTrack.history.count - 1)
        guard index >= 0 else { return [] }
        return Array(selectedLiveTrack.history.prefix(index + 1))
    }

    var playbackPoint: TrackPoint? {
        playbackService.currentPoint
    }

    var playbackProgress: Double {
        playbackService.progress
    }

    var playbackSpeed: PlaybackSpeed {
        playbackService.speed
    }

    var isReplayModeEnabled: Bool {
        playbackService.isReplayModeEnabled
    }

    var isPlaybackRunning: Bool {
        playbackService.isPlaying
    }

    var canReplaySelectedTrack: Bool {
        (selectedLiveTrack?.history.count ?? 0) > 1
    }

    func loadIfNeeded() async {
        guard !didLoad else { return }
        didLoad = true
        await load()
    }

    func load() async {
        loadingState = .loading
        refreshPersistenceCaches()

        do {
            async let trackRequest = repository.fetchTracks()
            async let operatorRequest = repository.fetchOperators()

            let tracks = try await trackRequest
            let operators = try await operatorRequest

            self.allTracks = tracks
            self.operators = operators
            applyFilters()

            loadingState = filteredTracks.isEmpty ? .empty : .loaded
            beginRealtimeStream(with: tracks)
        } catch {
            loadingState = .failed(error.localizedDescription)
        }
    }

    func submitSearch() {
        let normalized = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return }

        recentSearchStore.register(query: normalized)
        recentSearches = recentSearchStore.recentQueries()
        applyFilters()

        if filteredTracks.count == 1, let onlyTrack = filteredTracks.first {
            selectTrack(withID: onlyTrack.id)
        }
    }

    func applyRecentSearch(_ query: String) {
        searchText = query
        submitSearch()
    }

    func selectTrack(withID id: String) {
        selectedTrackID = id
    }

    func clearSelection() {
        selectedTrackID = nil
    }

    func toggleStatus(_ status: TrackStatus) {
        if selectedStatuses.contains(status) {
            selectedStatuses.remove(status)
        } else {
            selectedStatuses.insert(status)
        }
    }

    func clearFilters() {
        searchText = ""
        selectedScope = .all
        selectedStatuses = []
        quickDateFilter = .any
        applyFilters()
    }

    func toggleFavorite() {
        guard let selectedTrackID else { return }
        favoritesStore.toggle(trackID: selectedTrackID)
        favoriteTrackIDs = favoritesStore.fetchIDs()
    }

    func toggleAlertSubscription() {
        guard let selectedTrackID else { return }
        alertSubscriptionStore.toggle(trackID: selectedTrackID)
        alertTrackIDs = alertSubscriptionStore.fetchIDs()
    }

    func togglePlayback() {
        playbackService.togglePlayback()
    }

    func seekPlayback(to progress: Double) {
        playbackService.seek(to: progress)
    }

    func setPlaybackSpeed(_ speed: PlaybackSpeed) {
        playbackService.setSpeed(speed)
    }

    func returnToLive() {
        playbackService.returnToLive()
    }

    private func applyFilters() {
        filteredTracks = searchService.filter(tracks: allTracks, using: filters)

        if filteredTracks.isEmpty, loadingState != .loading {
            loadingState = .empty
        } else if !filteredTracks.isEmpty, loadingState != .loading {
            loadingState = .loaded
        }

        if let selectedTrackID, !allTracks.contains(where: { $0.id == selectedTrackID }) {
            clearSelection()
        }
    }

    private func refreshPersistenceCaches() {
        favoriteTrackIDs = favoritesStore.fetchIDs()
        alertTrackIDs = alertSubscriptionStore.fetchIDs()
        recentSearches = recentSearchStore.recentQueries()
    }

    private func preparePlaybackSelection() {
        guard let track = selectedLiveTrack else {
            playbackService.returnToLive()
            return
        }

        playbackService.prepare(trackID: track.id, points: track.history)
    }

    private func beginRealtimeStream(with seedTracks: [TransportTrack]) {
        realtimeTask?.cancel()

        realtimeTask = Task { [weak self] in
            guard let self else { return }
            let stream = repository.streamUpdates(seedTracks: seedTracks)

            for await event in stream {
                await MainActor.run {
                    self.handleRealtimeEvent(event)
                }
            }
        }
    }

    private func handleRealtimeEvent(_ event: TrackStreamEvent) {
        switch event {
        case .batch(let updates):
            for update in updates {
                guard let index = allTracks.firstIndex(where: { $0.id == update.trackID }) else { continue }
                allTracks[index].apply(update: update)
            }
            applyFilters()
        case .statusChanged(let trackID, let status):
            guard let index = allTracks.firstIndex(where: { $0.id == trackID }) else { return }
            allTracks[index].status = status
            applyFilters()
        }
    }

    private func displayVersion(for track: TransportTrack) -> TransportTrack {
        guard
            playbackService.isReplayModeEnabled,
            playbackService.activeTrackID == track.id,
            let point = playbackService.currentPoint
        else {
            return track
        }

        var copy = track
        copy.position = point.coordinate
        copy.heading = point.heading
        copy.speed = point.speed
        copy.updatedAt = point.timestamp
        if let altitude = point.altitude, var metadata = copy.flightMetadata {
            metadata.altitude = altitude
            copy.flightMetadata = metadata
        }
        return copy
    }
}
