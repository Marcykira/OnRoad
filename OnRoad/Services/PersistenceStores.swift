import Foundation
import SwiftData

@MainActor
final class FavoritesStore {
    private let modelContainer: ModelContainer

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    func fetchIDs() -> Set<String> {
        let context = ModelContext(modelContainer)
        let descriptor = FetchDescriptor<SavedTrackRecord>(
            sortBy: [SortDescriptor(\SavedTrackRecord.createdAt, order: .reverse)]
        )
        let records = (try? context.fetch(descriptor)) ?? []
        return Set(records.map(\.trackID))
    }

    func toggle(trackID: String) {
        let context = ModelContext(modelContainer)
        let predicate = #Predicate<SavedTrackRecord> { $0.trackID == trackID }
        let descriptor = FetchDescriptor<SavedTrackRecord>(predicate: predicate)

        if let record = try? context.fetch(descriptor).first {
            context.delete(record)
        } else {
            context.insert(SavedTrackRecord(trackID: trackID))
        }

        try? context.save()
    }
}

@MainActor
final class AlertSubscriptionStore {
    private let modelContainer: ModelContainer

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    func fetchIDs() -> Set<String> {
        let context = ModelContext(modelContainer)
        let descriptor = FetchDescriptor<AlertSubscriptionRecord>(
            sortBy: [SortDescriptor(\AlertSubscriptionRecord.createdAt, order: .reverse)]
        )
        let records = (try? context.fetch(descriptor)) ?? []
        return Set(records.map(\.trackID))
    }

    func toggle(trackID: String) {
        let context = ModelContext(modelContainer)
        let predicate = #Predicate<AlertSubscriptionRecord> { $0.trackID == trackID }
        let descriptor = FetchDescriptor<AlertSubscriptionRecord>(predicate: predicate)

        if let record = try? context.fetch(descriptor).first {
            context.delete(record)
        } else {
            context.insert(AlertSubscriptionRecord(trackID: trackID))
        }

        try? context.save()
    }
}

@MainActor
final class RecentSearchStore {
    private let modelContainer: ModelContainer

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    func recentQueries(limit: Int = 8) -> [String] {
        let context = ModelContext(modelContainer)
        var descriptor = FetchDescriptor<RecentSearchRecord>(
            sortBy: [SortDescriptor(\RecentSearchRecord.updatedAt, order: .reverse)]
        )
        descriptor.fetchLimit = limit

        return ((try? context.fetch(descriptor)) ?? []).map(\.query)
    }

    func register(query: String) {
        let normalized = query
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        guard !normalized.isEmpty else { return }

        let context = ModelContext(modelContainer)
        let predicate = #Predicate<RecentSearchRecord> { $0.query == normalized }
        let descriptor = FetchDescriptor<RecentSearchRecord>(predicate: predicate)

        if let existing = try? context.fetch(descriptor).first {
            existing.updatedAt = .now
        } else {
            context.insert(RecentSearchRecord(query: normalized))
        }

        try? context.save()
    }
}
