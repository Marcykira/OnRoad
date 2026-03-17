import SwiftUI

struct TrackDetailPanel: View {
    let track: TransportTrack
    let routePoints: [TrackPoint]
    let activeTrail: [TrackPoint]
    let isFavorite: Bool
    let alertsEnabled: Bool
    let isReplayModeEnabled: Bool
    let onToggleFavorite: () -> Void
    let onToggleAlert: () -> Void
    let onReplayTap: () -> Void
    let onLiveTap: () -> Void

    private var historyPreview: [TrackPoint] {
        Array(routePoints.suffix(6).reversed())
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                headerSection
                actionSection
                metricGrid
                routeSection
                metadataSection
                historySection
            }
            .padding(20)
        }
        .background(TrafficTheme.panelBackground.ignoresSafeArea())
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(track.code)
                        .font(.title2.weight(.bold))
                    Text("\(track.origin.name) → \(track.destination.name)")
                        .font(.subheadline)
                        .foregroundStyle(TrafficTheme.textSecondary)
                }

                Spacer()

                Text(track.status.title)
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(TrafficTheme.statusColor(for: track.status).opacity(0.18)))
                    .foregroundStyle(TrafficTheme.statusColor(for: track.status))
            }

            HStack(spacing: 10) {
                labelPill(track.type == .flight ? "Flight" : "Train", icon: track.type.symbolName, tint: TrafficTheme.tint(for: track.type))
                labelPill(track.operatorInfo.name, icon: "building.2.fill", tint: .white)
                labelPill(AppFormatters.serviceDate.string(from: track.serviceDate), icon: "calendar", tint: .white)
            }
        }
    }

    private var actionSection: some View {
        HStack(spacing: 10) {
            Button(action: onToggleFavorite) {
                actionChip(isFavorite ? "Saved" : "Save", icon: isFavorite ? "star.fill" : "star")
            }
            .buttonStyle(.plain)

            Button(action: onToggleAlert) {
                actionChip(alertsEnabled ? "Alerts On" : "Alert Me", icon: alertsEnabled ? "bell.fill" : "bell")
            }
            .buttonStyle(.plain)

            Button(action: onReplayTap) {
                actionChip("Replay", icon: "play.circle.fill")
            }
            .buttonStyle(.plain)

            if isReplayModeEnabled {
                Button(action: onLiveTap) {
                    actionChip("Back Live", icon: "dot.radiowaves.left.and.right")
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var metricGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            MetricCard(title: "Operator", value: track.operatorInfo.name, accent: .white)
            MetricCard(title: "Speed", value: AppFormatters.speedString(track.speed, type: track.type), accent: TrafficTheme.tint(for: track.type))
            MetricCard(title: "Heading", value: "\(Int(track.heading.rounded()))°", accent: .white)
            MetricCard(title: "Updated", value: AppFormatters.detailDateTime.string(from: track.updatedAt), accent: .white)
            MetricCard(title: "Latitude", value: AppFormatters.coordinateString(track.position.latitude), accent: .white)
            MetricCard(title: "Longitude", value: AppFormatters.coordinateString(track.position.longitude), accent: .white)

            if let altitude = track.currentAltitude {
                MetricCard(title: "Altitude", value: AppFormatters.altitudeString(altitude), accent: TrafficTheme.accentFlight)
            }

            if let trainMetadata = track.trainMetadata {
                MetricCard(title: "Carriages", value: "\(trainMetadata.carriageCount)", accent: TrafficTheme.accentTrain)
            }
        }
    }

    private var routeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Route")
                .font(.headline)

            VStack(alignment: .leading, spacing: 8) {
                routeRow("Origin", track.origin.code, track.origin.name)
                routeRow("Destination", track.destination.code, track.destination.name)
                routeRow("History Points", "\(routePoints.count)", "\(activeTrail.count) shown on map")
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(TrafficTheme.cardBackground)
            )
        }
    }

    @ViewBuilder
    private var metadataSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Metadata")
                .font(.headline)

            VStack(alignment: .leading, spacing: 8) {
                if let flightMetadata = track.flightMetadata {
                    metadataRow("Airline", flightMetadata.airline)
                    metadataRow("Aircraft", flightMetadata.aircraftType)
                    metadataRow("Altitude", AppFormatters.altitudeString(flightMetadata.altitude))
                }

                if let trainMetadata = track.trainMetadata {
                    metadataRow("Category", trainMetadata.trainCategory)
                    metadataRow("Railway", trainMetadata.railwayOperator)
                    metadataRow("Carriage Count", "\(trainMetadata.carriageCount)")
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(TrafficTheme.cardBackground)
            )
        }
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("History")
                    .font(.headline)
                Spacer()
                Text("\(routePoints.count) points")
                    .font(.caption)
                    .foregroundStyle(TrafficTheme.textSecondary)
            }

            VStack(spacing: 0) {
                ForEach(historyPreview) { point in
                    HStack(alignment: .top, spacing: 12) {
                        Circle()
                            .fill(TrafficTheme.accentTrail)
                            .frame(width: 8, height: 8)
                            .padding(.top, 6)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(AppFormatters.detailDateTime.string(from: point.timestamp))
                                .font(.subheadline.weight(.semibold))
                            Text("\(AppFormatters.coordinateString(point.coordinate.latitude)), \(AppFormatters.coordinateString(point.coordinate.longitude))")
                                .font(.caption)
                                .foregroundStyle(TrafficTheme.textSecondary)
                        }

                        Spacer()

                        Text(AppFormatters.speedString(point.speed, type: track.type))
                            .font(.caption.weight(.medium))
                            .foregroundStyle(TrafficTheme.textSecondary)
                    }
                    .padding(.vertical, 10)

                    if point.id != historyPreview.last?.id {
                        Divider().background(Color.white.opacity(0.08))
                    }
                }
            }
            .padding(.horizontal, 14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(TrafficTheme.cardBackground)
            )
        }
    }

    private func routeRow(_ title: String, _ value: String, _ subtitle: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(TrafficTheme.textSecondary)
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(value)
                    .fontWeight(.semibold)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(TrafficTheme.textSecondary)
            }
        }
    }

    private func metadataRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(TrafficTheme.textSecondary)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
        }
    }

    private func labelPill(_ title: String, icon: String, tint: Color) -> some View {
        Label(title, systemImage: icon)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Capsule().fill(tint.opacity(0.18)))
            .foregroundStyle(tint)
    }

    private func actionChip(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.footnote.weight(.semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(TrafficTheme.cardBackground)
                    .overlay(Capsule().stroke(TrafficTheme.border, lineWidth: 1))
            )
    }
}

private struct MetricCard: View {
    let title: String
    let value: String
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundStyle(TrafficTheme.textSecondary)

            Text(value)
                .font(.headline.weight(.semibold))
                .foregroundStyle(accent)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(TrafficTheme.cardBackground)
        )
    }
}
