import Foundation
import SwiftData

@Model
final class SavedTrackRecord {
    @Attribute(.unique) var trackID: String
    var createdAt: Date

    init(trackID: String, createdAt: Date = .now) {
        self.trackID = trackID
        self.createdAt = createdAt
    }
}

@Model
final class AlertSubscriptionRecord {
    @Attribute(.unique) var trackID: String
    var createdAt: Date

    init(trackID: String, createdAt: Date = .now) {
        self.trackID = trackID
        self.createdAt = createdAt
    }
}

@Model
final class RecentSearchRecord {
    @Attribute(.unique) var query: String
    var updatedAt: Date

    init(query: String, updatedAt: Date = .now) {
        self.query = query
        self.updatedAt = updatedAt
    }
}
