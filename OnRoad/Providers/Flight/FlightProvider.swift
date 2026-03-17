import Foundation

final class FlightProvider: TrackProvider {
    func fetchTracks() async throws -> [TransportTrack] {
        throw ProviderError.unavailable("Flight provider is not configured yet. Switch AppConfiguration to the mock provider.")
    }

    func fetchHistory(for trackID: String) async throws -> [TrackPoint] {
        throw ProviderError.unavailable("Flight history feed is not configured for \(trackID).")
    }

    func fetchOperators() async throws -> [OperatorInfo] {
        []
    }
}

enum ProviderError: LocalizedError {
    case unavailable(String)

    var errorDescription: String? {
        switch self {
        case .unavailable(let message):
            return message
        }
    }
}
