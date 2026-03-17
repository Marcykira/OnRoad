import SwiftUI
import UIKit

enum TrafficTheme {
    static let background = Color(red: 0.03, green: 0.05, blue: 0.09)
    static let panelBackground = Color(red: 0.07, green: 0.10, blue: 0.15)
    static let cardBackground = Color(red: 0.10, green: 0.14, blue: 0.20)
    static let cardMuted = Color(red: 0.13, green: 0.18, blue: 0.25)
    static let border = Color.white.opacity(0.10)
    static let textSecondary = Color.white.opacity(0.72)
    static let accentFlight = Color(red: 0.36, green: 0.76, blue: 1.0)
    static let accentTrain = Color(red: 0.26, green: 0.90, blue: 0.56)
    static let accentRoute = Color.white.opacity(0.22)
    static let accentTrail = Color(red: 1.0, green: 0.67, blue: 0.20)
    static let warning = Color(red: 1.0, green: 0.73, blue: 0.25)
    static let danger = Color(red: 1.0, green: 0.38, blue: 0.38)

    static func tint(for type: TransportType) -> Color {
        switch type {
        case .flight:
            return accentFlight
        case .train:
            return accentTrain
        }
    }

    static func tintUIColor(for type: TransportType) -> UIColor {
        UIColor(tint(for: type))
    }

    static func statusColor(for status: TrackStatus) -> Color {
        switch status {
        case .scheduled:
            return Color.white.opacity(0.75)
        case .boarding:
            return warning
        case .inTransit:
            return accentTrail
        case .delayed:
            return warning
        case .arrived:
            return accentTrain
        case .cancelled:
            return danger
        }
    }
}
