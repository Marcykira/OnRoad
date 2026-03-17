import CoreLocation
import Foundation

enum TransportType: String, CaseIterable, Codable, Hashable, Sendable {
    case flight
    case train

    var title: String {
        switch self {
        case .flight:
            return "Flights"
        case .train:
            return "Trains"
        }
    }

    var symbolName: String {
        switch self {
        case .flight:
            return "airplane"
        case .train:
            return "tram.fill"
        }
    }
}

enum TransportFilterScope: String, CaseIterable, Identifiable, Sendable {
    case all
    case flight
    case train

    var id: Self { self }

    var title: String {
        switch self {
        case .all:
            return "All"
        case .flight:
            return "Flight"
        case .train:
            return "Train"
        }
    }
}

enum TrackStatus: String, CaseIterable, Codable, Hashable, Sendable {
    case scheduled
    case boarding
    case inTransit
    case delayed
    case arrived
    case cancelled

    var title: String {
        switch self {
        case .scheduled:
            return "Scheduled"
        case .boarding:
            return "Boarding"
        case .inTransit:
            return "Running"
        case .delayed:
            return "Delayed"
        case .arrived:
            return "Arrived"
        case .cancelled:
            return "Cancelled"
        }
    }
}

enum QuickDateFilter: String, CaseIterable, Identifiable, Sendable {
    case any
    case yesterday
    case today
    case tomorrow

    var id: Self { self }

    var title: String {
        switch self {
        case .any:
            return "Any Date"
        case .yesterday:
            return "Yesterday"
        case .today:
            return "Today"
        case .tomorrow:
            return "Tomorrow"
        }
    }

    func matches(_ date: Date, calendar: Calendar = .current) -> Bool {
        switch self {
        case .any:
            return true
        case .today:
            return calendar.isDateInToday(date)
        case .yesterday:
            return calendar.isDateInYesterday(date)
        case .tomorrow:
            return calendar.isDateInTomorrow(date)
        }
    }
}

enum LoadingState: Equatable {
    case idle
    case loading
    case loaded
    case empty
    case failed(String)
}

enum PlaybackSpeed: Double, CaseIterable, Identifiable, Sendable {
    case x1 = 1
    case x2 = 2
    case x4 = 4

    var id: Self { self }

    var title: String {
        "\(Int(rawValue))x"
    }
}

struct GeoCoordinate: Hashable, Codable, Sendable {
    let latitude: Double
    let longitude: Double

    var clCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    func distance(to other: GeoCoordinate) -> CLLocationDistance {
        let lhs = CLLocation(latitude: latitude, longitude: longitude)
        let rhs = CLLocation(latitude: other.latitude, longitude: other.longitude)
        return lhs.distance(from: rhs)
    }
}

struct TransportEndpoint: Hashable, Codable, Sendable {
    let code: String
    let name: String
    let country: String
    let coordinate: GeoCoordinate
}

struct OperatorInfo: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let name: String
    let country: String
    let accentHex: String
    let preferredType: TransportType?
}

struct FlightMetadata: Hashable, Codable, Sendable {
    var altitude: Double
    let aircraftType: String
    let airline: String
}

struct TrainMetadata: Hashable, Codable, Sendable {
    let trainCategory: String
    let carriageCount: Int
    let railwayOperator: String
}

struct TrackPoint: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    let trackID: String
    let timestamp: Date
    let coordinate: GeoCoordinate
    let heading: Double
    let speed: Double
    let altitude: Double?

    init(
        id: UUID = UUID(),
        trackID: String,
        timestamp: Date,
        coordinate: GeoCoordinate,
        heading: Double,
        speed: Double,
        altitude: Double? = nil
    ) {
        self.id = id
        self.trackID = trackID
        self.timestamp = timestamp
        self.coordinate = coordinate
        self.heading = heading
        self.speed = speed
        self.altitude = altitude
    }
}

struct TransportTrack: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let type: TransportType
    let code: String
    let operatorInfo: OperatorInfo
    let origin: TransportEndpoint
    let destination: TransportEndpoint
    var status: TrackStatus
    var position: GeoCoordinate
    var heading: Double
    var speed: Double
    var updatedAt: Date
    var serviceDate: Date
    let providerSource: String
    var flightMetadata: FlightMetadata?
    var trainMetadata: TrainMetadata?
    var history: [TrackPoint]

    var title: String {
        code
    }

    var subtitle: String {
        "\(origin.code) → \(destination.code)"
    }

    var currentAltitude: Double? {
        flightMetadata?.altitude
    }

    var currentHistoryIndex: Int {
        guard !history.isEmpty else { return 0 }
        if let exactIndex = history.lastIndex(where: { $0.coordinate == position }) {
            return exactIndex
        }

        let nearest = history.enumerated().min { lhs, rhs in
            lhs.element.coordinate.distance(to: position) < rhs.element.coordinate.distance(to: position)
        }
        return nearest?.offset ?? 0
    }

    mutating func apply(update: TrackLiveUpdate) {
        position = update.point.coordinate
        heading = update.point.heading
        speed = update.point.speed
        updatedAt = update.point.timestamp

        if let altitude = update.point.altitude, var metadata = flightMetadata {
            metadata.altitude = altitude
            flightMetadata = metadata
        }

        history.append(update.point)
        history = history
            .sorted(by: { $0.timestamp < $1.timestamp })
            .reduce(into: [TrackPoint]()) { result, point in
                if !result.contains(where: { $0.id == point.id }) {
                    result.append(point)
                }
            }

        if let status = update.status {
            self.status = status
        }
    }
}

struct SearchFilters: Hashable, Sendable {
    var query: String = ""
    var scope: TransportFilterScope = .all
    var statuses: Set<TrackStatus> = []
    var dateFilter: QuickDateFilter = .any
}

struct TrackLiveUpdate: Identifiable, Hashable, Sendable {
    let id = UUID()
    let trackID: String
    let point: TrackPoint
    let status: TrackStatus?
}

enum TrackStreamEvent: Sendable {
    case batch([TrackLiveUpdate])
    case statusChanged(trackID: String, status: TrackStatus)
}
