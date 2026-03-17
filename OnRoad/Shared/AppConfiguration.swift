import Foundation

enum DataSource {
    case mock
    case flightFeed
    case railFeed
}

enum RealtimeSource {
    case mock
    case webSocket(URL)
}

struct AppConfiguration {
    let dataSource: DataSource
    let realtimeSource: RealtimeSource
    let searchResultLimit: Int

    static let current = AppConfiguration(
        dataSource: .mock,
        realtimeSource: .mock,
        searchResultLimit: 5
    )
}
