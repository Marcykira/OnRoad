import Foundation

protocol RealtimeTrackStreaming: AnyObject {
    func connect(initialTracks: [TransportTrack]) -> AsyncStream<TrackStreamEvent>
    func disconnect()
}

final class MockRealtimeService: RealtimeTrackStreaming {
    private var workerTask: Task<Void, Never>?

    func connect(initialTracks: [TransportTrack]) -> AsyncStream<TrackStreamEvent> {
        disconnect()

        return AsyncStream { continuation in
            let seedTracks = initialTracks
            var progressByTrack = Dictionary(uniqueKeysWithValues: seedTracks.map { ($0.id, $0.currentHistoryIndex) })

            let workerTask = Task {
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(2))

                    let updates = seedTracks.compactMap { track -> TrackLiveUpdate? in
                        guard !track.history.isEmpty else { return nil }

                        let currentIndex = progressByTrack[track.id] ?? 0
                        let nextIndex = currentIndex + 1 >= track.history.count ? 0 : currentIndex + 1
                        progressByTrack[track.id] = nextIndex

                        let point = track.history[nextIndex]
                        let status = Self.status(for: track, at: nextIndex)
                        return TrackLiveUpdate(trackID: track.id, point: point, status: status)
                    }

                    guard !updates.isEmpty else { continue }
                    continuation.yield(.batch(updates))

                    for update in updates {
                        if let status = update.status {
                            continuation.yield(.statusChanged(trackID: update.trackID, status: status))
                        }
                    }
                }

                continuation.finish()
            }

            self.workerTask = workerTask

            continuation.onTermination = { _ in
                workerTask.cancel()
            }
        }
    }

    func disconnect() {
        workerTask?.cancel()
        workerTask = nil
    }

    private static func status(for track: TransportTrack, at index: Int) -> TrackStatus {
        if index == 0 {
            return track.type == .flight ? .boarding : .scheduled
        }

        if index == track.history.count - 1 {
            return .arrived
        }

        if track.code == "AVE301" || track.code == "JL91" {
            return .delayed
        }

        return .inTransit
    }
}

final class WebSocketRealtimeService: RealtimeTrackStreaming {
    private let url: URL
    private let session: URLSession
    private let decoder = JSONDecoder()

    private var socketTask: URLSessionWebSocketTask?
    private var workerTask: Task<Void, Never>?

    init(url: URL, session: URLSession = .shared) {
        self.url = url
        self.session = session
    }

    func connect(initialTracks: [TransportTrack]) -> AsyncStream<TrackStreamEvent> {
        disconnect()

        return AsyncStream { continuation in
            let socketTask = session.webSocketTask(with: url)
            self.socketTask = socketTask
            socketTask.resume()

            let workerTask = Task {
                while !Task.isCancelled {
                    do {
                        let message = try await socketTask.receive()
                        if let event = try decode(message: message) {
                            continuation.yield(event)
                        }
                    } catch {
                        continuation.finish()
                        break
                    }
                }
            }

            self.workerTask = workerTask

            continuation.onTermination = { _ in
                workerTask.cancel()
                socketTask.cancel(with: .goingAway, reason: nil)
            }
        }
    }

    func disconnect() {
        workerTask?.cancel()
        workerTask = nil
        socketTask?.cancel(with: .goingAway, reason: nil)
        socketTask = nil
    }

    private func decode(message: URLSessionWebSocketTask.Message) throws -> TrackStreamEvent? {
        let data: Data

        switch message {
        case .data(let rawData):
            data = rawData
        case .string(let rawString):
            data = Data(rawString.utf8)
        @unknown default:
            return nil
        }

        let envelope = try decoder.decode(WebSocketEnvelope.self, from: data)

        switch envelope.event {
        case "track:update", "track:batch":
            let updates = envelope.updates.map { update in
                TrackLiveUpdate(
                    trackID: update.trackID,
                    point: TrackPoint(
                        trackID: update.trackID,
                        timestamp: update.timestamp,
                        coordinate: GeoCoordinate(latitude: update.latitude, longitude: update.longitude),
                        heading: update.heading,
                        speed: update.speed,
                        altitude: update.altitude
                    ),
                    status: update.status
                )
            }
            return .batch(updates)
        case "track:status_changed":
            guard let trackID = envelope.trackID, let status = envelope.status else {
                return nil
            }
            return .statusChanged(trackID: trackID, status: status)
        default:
            return nil
        }
    }
}

private struct WebSocketEnvelope: Decodable {
    let event: String
    let trackID: String?
    let status: TrackStatus?
    let updates: [WebSocketUpdateEnvelope]
}

private struct WebSocketUpdateEnvelope: Decodable {
    let trackID: String
    let timestamp: Date
    let latitude: Double
    let longitude: Double
    let heading: Double
    let speed: Double
    let altitude: Double?
    let status: TrackStatus?
}
