import Combine
import Foundation

@MainActor
final class PlaybackService: ObservableObject {
    @Published private(set) var activeTrackID: String?
    @Published private(set) var isReplayModeEnabled = false
    @Published private(set) var isPlaying = false
    @Published private(set) var speed: PlaybackSpeed = .x1
    @Published private(set) var currentPoint: TrackPoint?
    @Published private(set) var trail: [TrackPoint] = []
    @Published private(set) var progress: Double = 0

    private var points: [TrackPoint] = []
    private var currentIndex = 0
    private var playbackTask: Task<Void, Never>?

    func prepare(trackID: String, points: [TrackPoint]) {
        stopPlaybackTask()
        activeTrackID = trackID
        isReplayModeEnabled = false
        isPlaying = false
        speed = .x1
        self.points = points.sorted { $0.timestamp < $1.timestamp }
        currentIndex = 0
        currentPoint = self.points.first
        trail = currentPoint.map { [$0] } ?? []
        progress = 0
    }

    func togglePlayback() {
        guard points.count > 1 else { return }

        if !isReplayModeEnabled {
            isReplayModeEnabled = true
            currentIndex = 0
            updateSnapshot()
        }

        isPlaying ? pause() : play()
    }

    func pause() {
        isPlaying = false
        stopPlaybackTask()
    }

    func returnToLive() {
        pause()
        isReplayModeEnabled = false
        currentIndex = 0
        progress = 0
        currentPoint = points.first
        trail = currentPoint.map { [$0] } ?? []
    }

    func seek(to progress: Double) {
        guard !points.isEmpty else { return }

        isReplayModeEnabled = true
        pause()

        let index = Int((progress * Double(points.count - 1)).rounded())
        currentIndex = min(max(index, 0), points.count - 1)
        updateSnapshot()
    }

    func setSpeed(_ speed: PlaybackSpeed) {
        self.speed = speed
        if isPlaying {
            play()
        }
    }

    private func play() {
        guard points.count > 1 else { return }
        isPlaying = true
        stopPlaybackTask()

        playbackTask = Task { [weak self] in
            guard let self else { return }

            while !Task.isCancelled {
                let nanoseconds = UInt64((0.75 / speed.rawValue) * 1_000_000_000)
                try? await Task.sleep(nanoseconds: nanoseconds)
                guard !Task.isCancelled else { return }

                if currentIndex + 1 >= points.count {
                    isPlaying = false
                    break
                }

                currentIndex += 1
                updateSnapshot()
            }
        }
    }

    private func updateSnapshot() {
        guard !points.isEmpty else { return }

        let clampedIndex = min(max(currentIndex, 0), points.count - 1)
        currentPoint = points[clampedIndex]
        trail = Array(points.prefix(clampedIndex + 1))
        progress = points.count > 1 ? Double(clampedIndex) / Double(points.count - 1) : 0
    }

    private func stopPlaybackTask() {
        playbackTask?.cancel()
        playbackTask = nil
    }
}
