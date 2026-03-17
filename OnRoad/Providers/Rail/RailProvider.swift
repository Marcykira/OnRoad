import Foundation

final class RailProvider: TrackProvider {
    func fetchTracks() async throws -> [TransportTrack] {
        throw ProviderError.unavailable("Rail provider is not configured yet. Switch AppConfiguration to the mock provider.")
    }

    func fetchHistory(for trackID: String) async throws -> [TrackPoint] {
        throw ProviderError.unavailable("Rail history feed is not configured for \(trackID).")
    }

    func fetchOperators() async throws -> [OperatorInfo] {
        []
    }
}
