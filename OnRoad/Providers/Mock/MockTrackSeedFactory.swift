import Foundation

enum MockTrackSeedFactory {
    static func makeTracks(referenceDate: Date = .now) -> [TransportTrack] {
        let operators = makeOperators()
        let services = flightSeedRoutes(referenceDate: referenceDate, operators: operators)
            + trainSeedRoutes(referenceDate: referenceDate, operators: operators)

        return services.sorted { lhs, rhs in
            if lhs.type == rhs.type {
                return lhs.code < rhs.code
            }
            return lhs.type.rawValue < rhs.type.rawValue
        }
    }

    static func makeOperators() -> [OperatorInfo] {
        [
            OperatorInfo(id: "ua", name: "United Airlines", country: "United States", accentHex: "#5BC5FF", preferredType: .flight),
            OperatorInfo(id: "ba", name: "British Airways", country: "United Kingdom", accentHex: "#47A2FF", preferredType: .flight),
            OperatorInfo(id: "jl", name: "Japan Airlines", country: "Japan", accentHex: "#74D1FF", preferredType: .flight),
            OperatorInfo(id: "db", name: "Deutsche Bahn", country: "Germany", accentHex: "#42E38E", preferredType: .train),
            OperatorInfo(id: "sncf", name: "SNCF", country: "France", accentHex: "#39E0A0", preferredType: .train),
            OperatorInfo(id: "jr", name: "JR Central", country: "Japan", accentHex: "#59F0AF", preferredType: .train),
        ]
    }

    private static func flightSeedRoutes(referenceDate: Date, operators: [OperatorInfo]) -> [TransportTrack] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: referenceDate)

        let sfo = TransportEndpoint(code: "SFO", name: "San Francisco", country: "United States", coordinate: .init(latitude: 37.6213, longitude: -122.3790))
        let jfk = TransportEndpoint(code: "JFK", name: "New York JFK", country: "United States", coordinate: .init(latitude: 40.6413, longitude: -73.7781))
        let lhr = TransportEndpoint(code: "LHR", name: "London Heathrow", country: "United Kingdom", coordinate: .init(latitude: 51.4700, longitude: -0.4543))
        let cdg = TransportEndpoint(code: "CDG", name: "Paris Charles de Gaulle", country: "France", coordinate: .init(latitude: 49.0097, longitude: 2.5479))
        let hnd = TransportEndpoint(code: "HND", name: "Tokyo Haneda", country: "Japan", coordinate: .init(latitude: 35.5494, longitude: 139.7798))
        let icn = TransportEndpoint(code: "ICN", name: "Seoul Incheon", country: "South Korea", coordinate: .init(latitude: 37.4602, longitude: 126.4407))
        let dxb = TransportEndpoint(code: "DXB", name: "Dubai International", country: "United Arab Emirates", coordinate: .init(latitude: 25.2532, longitude: 55.3657))
        let sin = TransportEndpoint(code: "SIN", name: "Singapore Changi", country: "Singapore", coordinate: .init(latitude: 1.3644, longitude: 103.9915))
        let fra = TransportEndpoint(code: "FRA", name: "Frankfurt Main", country: "Germany", coordinate: .init(latitude: 50.0379, longitude: 8.5622))
        let ist = TransportEndpoint(code: "IST", name: "Istanbul Airport", country: "Turkey", coordinate: .init(latitude: 41.2753, longitude: 28.7519))

        let seeds: [(String, TransportEndpoint, TransportEndpoint, String, String, String, Int, TrackStatus)] = [
            ("UA882", sfo, jfk, "ua", "Boeing 777-300ER", "United", 0, .inTransit),
            ("BA304", lhr, cdg, "ba", "Airbus A321neo", "British Airways", 1, .boarding),
            ("JL91", hnd, icn, "jl", "Boeing 787-9", "Japan Airlines", 0, .delayed),
            ("UA163", dxb, sin, "ua", "Boeing 787-10", "United", -1, .inTransit),
            ("BA676", fra, ist, "ba", "Airbus A320", "British Airways", 0, .scheduled),
        ]

        return seeds.enumerated().map { offset, seed in
            let serviceDate = calendar.date(byAdding: .day, value: seed.6, to: today) ?? today
            let history = makeHistory(
                trackID: seed.0.lowercased(),
                from: seed.1.coordinate,
                to: seed.2.coordinate,
                pointCount: 18,
                startingAt: serviceDate.addingTimeInterval(TimeInterval((offset + 1) * 1800)),
                interval: 540,
                baseSpeed: 485,
                altitudeRange: 31_000...39_000,
                arcOffset: Double(offset + 1) * 0.8
            )

            let currentIndex = min(5 + offset * 2, history.count - 4)
            let currentPoint = history[currentIndex]

            return TransportTrack(
                id: seed.0.lowercased(),
                type: .flight,
                code: seed.0,
                operatorInfo: operators.first(where: { $0.id == seed.3 })!,
                origin: seed.1,
                destination: seed.2,
                status: seed.7,
                position: currentPoint.coordinate,
                heading: currentPoint.heading,
                speed: currentPoint.speed,
                updatedAt: currentPoint.timestamp,
                serviceDate: serviceDate,
                providerSource: "mock-flight",
                flightMetadata: FlightMetadata(
                    altitude: currentPoint.altitude ?? 35_000,
                    aircraftType: seed.4,
                    airline: seed.5
                ),
                trainMetadata: nil,
                history: history
            )
        }
    }

    private static func trainSeedRoutes(referenceDate: Date, operators: [OperatorInfo]) -> [TransportTrack] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: referenceDate)

        let berlin = TransportEndpoint(code: "BER", name: "Berlin Hbf", country: "Germany", coordinate: .init(latitude: 52.5251, longitude: 13.3694))
        let munich = TransportEndpoint(code: "MUC", name: "Munich Hbf", country: "Germany", coordinate: .init(latitude: 48.1402, longitude: 11.5586))
        let paris = TransportEndpoint(code: "PAR", name: "Paris Gare de Lyon", country: "France", coordinate: .init(latitude: 48.8443, longitude: 2.3730))
        let lyon = TransportEndpoint(code: "LYN", name: "Lyon Part-Dieu", country: "France", coordinate: .init(latitude: 45.7601, longitude: 4.8599))
        let tokyo = TransportEndpoint(code: "TKY", name: "Tokyo Station", country: "Japan", coordinate: .init(latitude: 35.6812, longitude: 139.7671))
        let osaka = TransportEndpoint(code: "OSA", name: "Shin-Osaka", country: "Japan", coordinate: .init(latitude: 34.7335, longitude: 135.5000))
        let madrid = TransportEndpoint(code: "MAD", name: "Madrid Atocha", country: "Spain", coordinate: .init(latitude: 40.4066, longitude: -3.6890))
        let barcelona = TransportEndpoint(code: "BCN", name: "Barcelona Sants", country: "Spain", coordinate: .init(latitude: 41.3791, longitude: 2.1408))
        let beijing = TransportEndpoint(code: "BJS", name: "Beijing South", country: "China", coordinate: .init(latitude: 39.8652, longitude: 116.3784))
        let shanghai = TransportEndpoint(code: "SHA", name: "Shanghai Hongqiao", country: "China", coordinate: .init(latitude: 31.1965, longitude: 121.3203))

        let seeds: [(String, TransportEndpoint, TransportEndpoint, String, String, Int, String, TrackStatus)] = [
            ("ICE610", berlin, munich, "db", "ICE", 8, "Deutsche Bahn", .inTransit),
            ("TGV8405", paris, lyon, "sncf", "TGV InOui", 10, "SNCF", .scheduled),
            ("NOZOMI21", tokyo, osaka, "jr", "Shinkansen", 16, "JR Central", .inTransit),
            ("AVE301", madrid, barcelona, "sncf", "High-Speed", 12, "Renfe", .delayed),
            ("G11", beijing, shanghai, "jr", "CRH", 16, "China Railway", .boarding),
        ]

        return seeds.enumerated().map { offset, seed in
            let serviceDate = calendar.date(byAdding: .day, value: offset.isMultiple(of: 2) ? 0 : 1, to: today) ?? today
            let history = makeHistory(
                trackID: seed.0.lowercased(),
                from: seed.1.coordinate,
                to: seed.2.coordinate,
                pointCount: 14,
                startingAt: serviceDate.addingTimeInterval(TimeInterval((offset + 1) * 900)),
                interval: 420,
                baseSpeed: 245,
                altitudeRange: nil,
                arcOffset: Double(offset + 1) * 0.15
            )

            let currentIndex = min(3 + offset * 2, history.count - 3)
            let currentPoint = history[currentIndex]

            return TransportTrack(
                id: seed.0.lowercased(),
                type: .train,
                code: seed.0,
                operatorInfo: operators.first(where: { $0.id == seed.3 }) ?? operators.last!,
                origin: seed.1,
                destination: seed.2,
                status: seed.7,
                position: currentPoint.coordinate,
                heading: currentPoint.heading,
                speed: currentPoint.speed,
                updatedAt: currentPoint.timestamp,
                serviceDate: serviceDate,
                providerSource: "mock-rail",
                flightMetadata: nil,
                trainMetadata: TrainMetadata(
                    trainCategory: seed.4,
                    carriageCount: seed.5,
                    railwayOperator: seed.6
                ),
                history: history
            )
        }
    }

    private static func makeHistory(
        trackID: String,
        from start: GeoCoordinate,
        to end: GeoCoordinate,
        pointCount: Int,
        startingAt startDate: Date,
        interval: TimeInterval,
        baseSpeed: Double,
        altitudeRange: ClosedRange<Double>?,
        arcOffset: Double
    ) -> [TrackPoint] {
        guard pointCount > 1 else { return [] }

        return (0..<pointCount).map { index in
            let progress = Double(index) / Double(pointCount - 1)
            let arc = sin(progress * .pi) * arcOffset
            let latitude = start.latitude + ((end.latitude - start.latitude) * progress) + arc
            let longitude = start.longitude + ((end.longitude - start.longitude) * progress) - (arc * 0.55)
            let coordinate = GeoCoordinate(latitude: latitude, longitude: longitude)

            let nextProgress = min(progress + 0.05, 1.0)
            let nextArc = sin(nextProgress * .pi) * arcOffset
            let nextCoordinate = GeoCoordinate(
                latitude: start.latitude + ((end.latitude - start.latitude) * nextProgress) + nextArc,
                longitude: start.longitude + ((end.longitude - start.longitude) * nextProgress) - (nextArc * 0.55)
            )

            let altitude = altitudeRange.map { range in
                let lift = sin(progress * .pi) * (range.upperBound - range.lowerBound)
                return range.lowerBound + lift
            }

            return TrackPoint(
                trackID: trackID,
                timestamp: startDate.addingTimeInterval(interval * Double(index)),
                coordinate: coordinate,
                heading: heading(from: coordinate, to: nextCoordinate),
                speed: baseSpeed + sin(progress * .pi) * (baseSpeed * 0.18),
                altitude: altitude
            )
        }
    }

    private static func heading(from start: GeoCoordinate, to end: GeoCoordinate) -> Double {
        let deltaLon = (end.longitude - start.longitude).degreesToRadians
        let startLat = start.latitude.degreesToRadians
        let endLat = end.latitude.degreesToRadians
        let y = sin(deltaLon) * cos(endLat)
        let x = cos(startLat) * sin(endLat) - sin(startLat) * cos(endLat) * cos(deltaLon)
        let radians = atan2(y, x)
        let degrees = radians.radiansToDegrees
        return degrees >= 0 ? degrees : degrees + 360
    }
}

private extension Double {
    var degreesToRadians: Double { self * .pi / 180 }
    var radiansToDegrees: Double { self * 180 / .pi }
}
