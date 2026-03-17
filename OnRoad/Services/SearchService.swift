import Foundation

struct SearchService {
    func filter(tracks: [TransportTrack], using filters: SearchFilters) -> [TransportTrack] {
        let normalizedQuery = filters.query
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        return tracks
            .filter { track in
                switch filters.scope {
                case .all:
                    return true
                case .flight:
                    return track.type == .flight
                case .train:
                    return track.type == .train
                }
            }
            .filter { track in
                filters.statuses.isEmpty || filters.statuses.contains(track.status)
            }
            .filter { track in
                filters.dateFilter.matches(track.serviceDate)
            }
            .filter { track in
                guard !normalizedQuery.isEmpty else { return true }

                let haystack = [
                    track.code,
                    track.origin.code,
                    track.origin.name,
                    track.destination.code,
                    track.destination.name,
                    track.operatorInfo.name,
                    track.operatorInfo.country,
                ]
                    .joined(separator: " ")
                    .lowercased()

                return haystack.contains(normalizedQuery)
            }
            .sorted { lhs, rhs in
                if lhs.updatedAt == rhs.updatedAt {
                    return lhs.code < rhs.code
                }
                return lhs.updatedAt > rhs.updatedAt
            }
    }
}
