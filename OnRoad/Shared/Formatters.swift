import Foundation

enum AppFormatters {
    static let shortTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    static let serviceDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    static let detailDateTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    static func coordinateString(_ value: Double) -> String {
        String(format: "%.3f", value)
    }

    static func speedString(_ speed: Double, type: TransportType) -> String {
        switch type {
        case .flight:
            return "\(Int(speed.rounded())) kt"
        case .train:
            return "\(Int(speed.rounded())) km/h"
        }
    }

    static func altitudeString(_ altitude: Double?) -> String {
        guard let altitude else { return "N/A" }
        return "\(Int(altitude.rounded())) ft"
    }
}
