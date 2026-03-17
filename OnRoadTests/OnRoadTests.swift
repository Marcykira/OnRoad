import Foundation
import Testing
@testable import OnRoad

struct OnRoadTests {

    @MainActor
    @Test
    func searchFiltersByTypeAndQuery() async throws {
        let tracks = MockTrackSeedFactory.makeTracks(referenceDate: .now)
        let service = SearchService()

        let filtered = service.filter(
            tracks: tracks,
            using: SearchFilters(
                query: "tokyo",
                scope: .flight,
                statuses: [],
                dateFilter: .any
            )
        )

        #expect(filtered.allSatisfy { $0.type == .flight })
        #expect(filtered.contains(where: { $0.origin.name.lowercased().contains("tokyo") }))
    }

}
