import SwiftUI

struct SearchBarView: View {
    @Binding var text: String
    let recentQueries: [String]
    let topResults: [TransportTrack]
    let onSubmit: () -> Void
    let onRecentTap: (String) -> Void
    let onSelectResult: (TransportTrack) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(TrafficTheme.textSecondary)

                TextField("Search code, origin, destination, operator", text: $text)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .onSubmit(onSubmit)

                if !text.isEmpty {
                    Button {
                        text = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(TrafficTheme.textSecondary)
                    }
                    .buttonStyle(.plain)
                }

                Button("Go", action: onSubmit)
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.white.opacity(0.10)))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(TrafficTheme.panelBackground.opacity(0.92))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(TrafficTheme.border, lineWidth: 1)
                    )
            )

            if text.isEmpty, !recentQueries.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(recentQueries, id: \.self) { query in
                            Button {
                                onRecentTap(query)
                            } label: {
                                Label(query.uppercased(), systemImage: "clock.arrow.circlepath")
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(Capsule().fill(TrafficTheme.cardBackground))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 2)
                }
            }

            if !text.isEmpty, !topResults.isEmpty {
                VStack(spacing: 0) {
                    ForEach(topResults) { track in
                        Button {
                            onSelectResult(track)
                        } label: {
                            HStack {
                                Image(systemName: track.type.symbolName)
                                    .foregroundStyle(TrafficTheme.tint(for: track.type))
                                    .frame(width: 22)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(track.code)
                                        .font(.subheadline.weight(.semibold))
                                    Text("\(track.origin.code) → \(track.destination.code) • \(track.operatorInfo.name)")
                                        .font(.caption)
                                        .foregroundStyle(TrafficTheme.textSecondary)
                                }

                                Spacer()

                                Text(track.status.title)
                                    .font(.caption2.weight(.semibold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 6)
                                    .background(Capsule().fill(TrafficTheme.statusColor(for: track.status).opacity(0.18)))
                                    .foregroundStyle(TrafficTheme.statusColor(for: track.status))
                            }
                            .padding(14)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if track.id != topResults.last?.id {
                            Divider().background(Color.white.opacity(0.08))
                        }
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(TrafficTheme.panelBackground.opacity(0.95))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(TrafficTheme.border, lineWidth: 1)
                        )
                )
            }
        }
    }
}
