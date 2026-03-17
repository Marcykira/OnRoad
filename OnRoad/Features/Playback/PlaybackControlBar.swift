import SwiftUI

struct PlaybackControlBar: View {
    let enabled: Bool
    let isReplayModeEnabled: Bool
    let isPlaying: Bool
    let progress: Double
    let speed: PlaybackSpeed
    let currentPoint: TrackPoint?
    let onTogglePlayback: () -> Void
    let onSeek: (Double) -> Void
    let onSpeedChange: (PlaybackSpeed) -> Void
    let onReturnToLive: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Playback")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(TrafficTheme.textSecondary)

                    Text(currentPoint.map { AppFormatters.detailDateTime.string(from: $0.timestamp) } ?? "Select a track to replay")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(enabled ? .white : TrafficTheme.textSecondary)
                }

                Spacer()

                if isReplayModeEnabled {
                    Button("Live", action: onReturnToLive)
                        .font(.footnote.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color.white.opacity(0.08)))
                }
            }

            HStack(spacing: 12) {
                Button(action: onTogglePlayback) {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.headline.weight(.bold))
                        .frame(width: 42, height: 42)
                        .background(Circle().fill(enabled ? TrafficTheme.accentTrail : TrafficTheme.cardMuted))
                        .foregroundStyle(.black.opacity(enabled ? 0.8 : 0.45))
                }
                .buttonStyle(.plain)
                .disabled(!enabled)

                Slider(
                    value: Binding(
                        get: { progress },
                        set: onSeek
                    ),
                    in: 0...1
                )
                .tint(TrafficTheme.accentTrail)
                .disabled(!enabled)

                Menu {
                    ForEach(PlaybackSpeed.allCases) { option in
                        Button(option.title) {
                            onSpeedChange(option)
                        }
                    }
                } label: {
                    Text(speed.title)
                        .font(.footnote.weight(.bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color.white.opacity(0.10)))
                }
                .disabled(!enabled)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(TrafficTheme.panelBackground.opacity(0.96))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(TrafficTheme.border, lineWidth: 1)
                )
        )
        .padding(.horizontal, 14)
        .padding(.bottom, 8)
    }
}
