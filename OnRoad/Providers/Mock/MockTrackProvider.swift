import Foundation

final class MockTrackProvider: TrackProvider {
    private let tracks: [TransportTrack]
    private let operators: [OperatorInfo]

    init(referenceDate: Date = .now) {
        self.operators = MockTrackSeedFactory.makeOperators()
        self.tracks = MockTrackSeedFactory.makeTracks(referenceDate: referenceDate)
    }

    func fetchTracks() async throws -> [TransportTrack] {
        try await Task.sleep(for: .milliseconds(250))
        return tracks
    }

    func fetchHistory(for trackID: String) async throws -> [TrackPoint] {
        try await Task.sleep(for: .milliseconds(150))
        return tracks.first(where: { $0.id == trackID })?.history ?? []
    }

    func fetchOperators() async throws -> [OperatorInfo] {
        operators
    }
}
