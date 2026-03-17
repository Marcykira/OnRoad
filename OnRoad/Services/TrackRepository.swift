import Foundation

final class TrackRepository {
    private let provider: any TrackProvider
    private let realtimeService: any RealtimeTrackStreaming

    init(provider: any TrackProvider, realtimeService: any RealtimeTrackStreaming) {
        self.provider = provider
        self.realtimeService = realtimeService
    }

    func fetchTracks() async throws -> [TransportTrack] {
        try await provider.fetchTracks()
    }

    func fetchHistory(for trackID: String) async throws -> [TrackPoint] {
        try await provider.fetchHistory(for: trackID)
    }

    func fetchOperators() async throws -> [OperatorInfo] {
        try await provider.fetchOperators()
    }

    func streamUpdates(seedTracks: [TransportTrack]) -> AsyncStream<TrackStreamEvent> {
        realtimeService.connect(initialTracks: seedTracks)
    }

    func disconnectRealtime() {
        realtimeService.disconnect()
    }
}
