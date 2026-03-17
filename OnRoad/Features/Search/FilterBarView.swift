import SwiftUI

struct FilterBarView: View {
    @Binding var scope: TransportFilterScope
    let quickDateFilter: QuickDateFilter
    let selectedStatuses: Set<TrackStatus>
    let onScopeChange: (TransportFilterScope) -> Void
    let onDateChange: (QuickDateFilter) -> Void
    let onToggleStatus: (TrackStatus) -> Void
    let onReset: () -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                Picker("Mode", selection: Binding(
                    get: { scope },
                    set: onScopeChange
                )) {
                    ForEach(TransportFilterScope.allCases) { item in
                        Text(item.title).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 220)

                Menu {
                    ForEach(TrackStatus.allCases, id: \.self) { status in
                        Button {
                            onToggleStatus(status)
                        } label: {
                            Label(
                                status.title,
                                systemImage: selectedStatuses.contains(status) ? "checkmark.circle.fill" : "circle"
                            )
                        }
                    }
                } label: {
                    filterChip(
                        title: selectedStatuses.isEmpty ? "Status" : "\(selectedStatuses.count) Status",
                        systemImage: "line.3.horizontal.decrease.circle"
                    )
                }

                Menu {
                    ForEach(QuickDateFilter.allCases) { item in
                        Button {
                            onDateChange(item)
                        } label: {
                            Label(
                                item.title,
                                systemImage: item == quickDateFilter ? "checkmark.circle.fill" : "circle"
                            )
                        }
                    }
                } label: {
                    filterChip(title: quickDateFilter.title, systemImage: "calendar")
                }

                Button(action: onReset) {
                    filterChip(title: "Reset", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 2)
        }
    }

    private func filterChip(title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .font(.footnote.weight(.semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(TrafficTheme.panelBackground.opacity(0.94))
                    .overlay(
                        Capsule().stroke(TrafficTheme.border, lineWidth: 1)
                    )
            )
    }
}
