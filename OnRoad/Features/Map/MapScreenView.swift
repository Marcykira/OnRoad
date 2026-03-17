import SwiftUI

struct MapScreenView: View {
    @ObservedObject var viewModel: MapScreenViewModel

    var body: some View {
        GeometryReader { geometry in
            let usesSidePanel = geometry.size.width >= 960

            ZStack(alignment: .top) {
                HStack(spacing: 0) {
                    mapLayer

                    if usesSidePanel {
                        sidePanel
                            .frame(width: min(380, geometry.size.width * 0.34))
                            .background(TrafficTheme.panelBackground)
                    }
                }

                VStack(spacing: 12) {
                    SearchBarView(
                        text: $viewModel.searchText,
                        recentQueries: viewModel.recentSearches,
                        topResults: Array(viewModel.visibleTracks.prefix(5)),
                        onSubmit: viewModel.submitSearch,
                        onRecentTap: viewModel.applyRecentSearch(_:),
                        onSelectResult: { track in
                            viewModel.selectTrack(withID: track.id)
                        }
                    )

                    FilterBarView(
                        scope: $viewModel.selectedScope,
                        quickDateFilter: viewModel.quickDateFilter,
                        selectedStatuses: viewModel.selectedStatuses,
                        onScopeChange: { viewModel.selectedScope = $0 },
                        onDateChange: { viewModel.quickDateFilter = $0 },
                        onToggleStatus: viewModel.toggleStatus(_:),
                        onReset: viewModel.clearFilters
                    )
                }
                .padding(.horizontal, 14)
                .padding(.top, 8)
            }
            .background(TrafficTheme.background.ignoresSafeArea())
            .sheet(
                isPresented: Binding(
                    get: { !usesSidePanel && viewModel.selectedTrack != nil },
                    set: { isPresented in
                        if !isPresented {
                            viewModel.clearSelection()
                        }
                    }
                )
            ) {
                if let selectedTrack = viewModel.selectedTrack {
                    TrackDetailPanel(
                        track: selectedTrack,
                        routePoints: viewModel.selectedRoutePoints,
                        activeTrail: viewModel.selectedTrailPoints,
                        isFavorite: viewModel.favoriteTrackIDs.contains(selectedTrack.id),
                        alertsEnabled: viewModel.alertTrackIDs.contains(selectedTrack.id),
                        isReplayModeEnabled: viewModel.isReplayModeEnabled,
                        onToggleFavorite: viewModel.toggleFavorite,
                        onToggleAlert: viewModel.toggleAlertSubscription,
                        onReplayTap: viewModel.togglePlayback,
                        onLiveTap: viewModel.returnToLive
                    )
                    .presentationDetents([.fraction(0.34), .large])
                    .presentationBackground(.clear)
                }
            }
            .safeAreaInset(edge: .bottom) {
                PlaybackControlBar(
                    enabled: viewModel.canReplaySelectedTrack,
                    isReplayModeEnabled: viewModel.isReplayModeEnabled,
                    isPlaying: viewModel.isPlaybackRunning,
                    progress: viewModel.playbackProgress,
                    speed: viewModel.playbackSpeed,
                    currentPoint: viewModel.playbackPoint,
                    onTogglePlayback: viewModel.togglePlayback,
                    onSeek: viewModel.seekPlayback(to:),
                    onSpeedChange: viewModel.setPlaybackSpeed(_:),
                    onReturnToLive: viewModel.returnToLive
                )
            }
            .task {
                await viewModel.loadIfNeeded()
            }
        }
    }

    private var mapLayer: some View {
        TrackMapView(
            tracks: viewModel.visibleTracks,
            selectedTrackID: viewModel.selectedTrackID,
            routePoints: viewModel.selectedRoutePoints,
            activeTrail: viewModel.selectedTrailPoints,
            onSelection: viewModel.selectTrack(withID:)
        )
        .ignoresSafeArea()
        .overlay {
            switch viewModel.loadingState {
            case .idle, .loaded:
                EmptyView()
            case .loading:
                ProgressView("Loading transport feeds…")
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(TrafficTheme.panelBackground.opacity(0.94))
                    )
            case .empty:
                stateOverlay(
                    title: "No tracks match the current filters",
                    subtitle: "Adjust the search, status, or date filters to bring tracks back into view."
                )
            case .failed(let message):
                stateOverlay(
                    title: "Data feed unavailable",
                    subtitle: message
                )
            }
        }
    }

    @ViewBuilder
    private var sidePanel: some View {
        if let selectedTrack = viewModel.selectedTrack {
            TrackDetailPanel(
                track: selectedTrack,
                routePoints: viewModel.selectedRoutePoints,
                activeTrail: viewModel.selectedTrailPoints,
                isFavorite: viewModel.favoriteTrackIDs.contains(selectedTrack.id),
                alertsEnabled: viewModel.alertTrackIDs.contains(selectedTrack.id),
                isReplayModeEnabled: viewModel.isReplayModeEnabled,
                onToggleFavorite: viewModel.toggleFavorite,
                onToggleAlert: viewModel.toggleAlertSubscription,
                onReplayTap: viewModel.togglePlayback,
                onLiveTap: viewModel.returnToLive
            )
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("OnRoad Control")
                        .font(.title2.weight(.bold))
                    Text("A focused operations board for live flights and rail movements. Select any marker on the map to inspect history, save it, or replay the trip.")
                        .font(.subheadline)
                        .foregroundStyle(TrafficTheme.textSecondary)

                    overviewCard(title: "Visible Tracks", value: "\(viewModel.visibleTracks.count)", subtitle: "After search and filter")
                    overviewCard(title: "Favorites", value: "\(viewModel.favoriteTrackIDs.count)", subtitle: "Saved locally")
                    overviewCard(title: "Alerts", value: "\(viewModel.alertTrackIDs.count)", subtitle: "Status subscriptions")

                    if !viewModel.recentSearches.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Recent Searches")
                                .font(.headline)

                            ForEach(viewModel.recentSearches, id: \.self) { query in
                                Button {
                                    viewModel.applyRecentSearch(query)
                                } label: {
                                    HStack {
                                        Image(systemName: "clock.arrow.circlepath")
                                        Text(query.uppercased())
                                        Spacer()
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(TrafficTheme.cardBackground)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(20)
            }
        }
    }

    private func stateOverlay(title: String, subtitle: String) -> some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.headline)
            Text(subtitle)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(TrafficTheme.textSecondary)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(TrafficTheme.panelBackground.opacity(0.96))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(TrafficTheme.border, lineWidth: 1)
                )
        )
        .padding(.horizontal, 24)
    }

    private func overviewCard(title: String, value: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(TrafficTheme.textSecondary)
            Text(value)
                .font(.system(size: 30, weight: .bold, design: .rounded))
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(TrafficTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(TrafficTheme.cardBackground)
        )
    }
}
