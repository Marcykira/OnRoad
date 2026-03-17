import Foundation

protocol TrackProvider {
    func fetchTracks() async throws -> [TransportTrack]
    func fetchHistory(for trackID: String) async throws -> [TrackPoint]
    func fetchOperators() async throws -> [OperatorInfo]
}
