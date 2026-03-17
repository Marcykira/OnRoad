import MapKit
import SwiftUI

struct TrackMapView: UIViewRepresentable {
    let tracks: [TransportTrack]
    let selectedTrackID: String?
    let routePoints: [TrackPoint]
    let activeTrail: [TrackPoint]
    let onSelection: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView(frame: .zero)
        mapView.delegate = context.coordinator
        mapView.showsCompass = false
        mapView.showsScale = false
        mapView.pointOfInterestFilter = .excludingAll
        mapView.mapType = .mutedStandard
        mapView.overrideUserInterfaceStyle = .dark
        mapView.isRotateEnabled = false
        mapView.preferredConfiguration = {
            let configuration = MKStandardMapConfiguration(elevationStyle: .flat, emphasisStyle: .muted)
            configuration.pointOfInterestFilter = .excludingAll
            return configuration
        }()

        mapView.register(TrackAnnotationView.self, forAnnotationViewWithReuseIdentifier: TrackAnnotationView.reuseIdentifier)
        mapView.register(MKMarkerAnnotationView.self, forAnnotationViewWithReuseIdentifier: "cluster")

        let globalRegion = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 27.5, longitude: 12.0),
            span: MKCoordinateSpan(latitudeDelta: 120, longitudeDelta: 140)
        )
        mapView.setRegion(globalRegion, animated: false)
        return mapView
    }

    func updateUIView(_ mapView: MKMapView, context: Context) {
        context.coordinator.parent = self
        context.coordinator.syncAnnotations(in: mapView, tracks: tracks)
        context.coordinator.syncOverlays(in: mapView, routePoints: routePoints, activeTrail: activeTrail)
        context.coordinator.syncSelection(in: mapView, selectedTrackID: selectedTrackID, routePoints: routePoints)
    }

    final class Coordinator: NSObject, MKMapViewDelegate {
        var parent: TrackMapView
        private var annotationsByID: [String: TrackAnnotation] = [:]
        private var lastSelectedTrackID: String?
        private var hasFocusedRoute = false

        init(parent: TrackMapView) {
            self.parent = parent
        }

        func syncAnnotations(in mapView: MKMapView, tracks: [TransportTrack]) {
            let nextIDs = Set(tracks.map(\.id))
            let staleIDs = Set(annotationsByID.keys).subtracting(nextIDs)

            for staleID in staleIDs {
                if let annotation = annotationsByID.removeValue(forKey: staleID) {
                    mapView.removeAnnotation(annotation)
                }
            }

            for track in tracks {
                if let annotation = annotationsByID[track.id] {
                    annotation.track = track
                } else {
                    let annotation = TrackAnnotation(track: track)
                    annotationsByID[track.id] = annotation
                    mapView.addAnnotation(annotation)
                }
            }
        }

        func syncOverlays(in mapView: MKMapView, routePoints: [TrackPoint], activeTrail: [TrackPoint]) {
            mapView.removeOverlays(mapView.overlays)

            let routeCoordinates = routePoints.map(\.coordinate.clCoordinate)
            if routeCoordinates.count > 1 {
                let routeLine = StyledPolyline(coordinates: routeCoordinates, count: routeCoordinates.count)
                routeLine.style = .route
                mapView.addOverlay(routeLine)
            }

            let trailCoordinates = activeTrail.map(\.coordinate.clCoordinate)
            if trailCoordinates.count > 1 {
                let trailLine = StyledPolyline(coordinates: trailCoordinates, count: trailCoordinates.count)
                trailLine.style = .trail
                mapView.addOverlay(trailLine)
            }
        }

        func syncSelection(in mapView: MKMapView, selectedTrackID: String?, routePoints: [TrackPoint]) {
            guard selectedTrackID != lastSelectedTrackID else { return }
            defer { lastSelectedTrackID = selectedTrackID }

            if let selectedTrackID, let annotation = annotationsByID[selectedTrackID] {
                mapView.selectAnnotation(annotation, animated: true)

                guard routePoints.count > 1 else { return }
                let polyline = MKPolyline(
                    coordinates: routePoints.map(\.coordinate.clCoordinate),
                    count: routePoints.count
                )
                mapView.setVisibleMapRect(
                    polyline.boundingMapRect.insetBy(dx: -60_000, dy: -60_000),
                    edgePadding: UIEdgeInsets(top: 120, left: 48, bottom: 160, right: 48),
                    animated: true
                )
                hasFocusedRoute = true
            } else if !hasFocusedRoute {
                let globalRegion = MKCoordinateRegion(
                    center: CLLocationCoordinate2D(latitude: 27.5, longitude: 12.0),
                    span: MKCoordinateSpan(latitudeDelta: 120, longitudeDelta: 140)
                )
                mapView.setRegion(globalRegion, animated: true)
            }
        }

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            if let cluster = annotation as? MKClusterAnnotation {
                let view = mapView.dequeueReusableAnnotationView(withIdentifier: "cluster", for: cluster) as! MKMarkerAnnotationView
                view.markerTintColor = UIColor(TrafficTheme.cardMuted)
                view.glyphText = "\(cluster.memberAnnotations.count)"
                return view
            }

            guard let trackAnnotation = annotation as? TrackAnnotation else {
                return nil
            }

            let view = mapView.dequeueReusableAnnotationView(
                withIdentifier: TrackAnnotationView.reuseIdentifier,
                for: trackAnnotation
            ) as! TrackAnnotationView
            view.configure(with: trackAnnotation.track)
            return view
        }

        func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) {
            guard let annotation = view.annotation as? TrackAnnotation else { return }
            parent.onSelection(annotation.track.id)
        }

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            guard let polyline = overlay as? StyledPolyline else {
                return MKOverlayRenderer(overlay: overlay)
            }

            let renderer = MKPolylineRenderer(polyline: polyline)
            switch polyline.style {
            case .route:
                renderer.strokeColor = UIColor(TrafficTheme.accentRoute)
                renderer.lineWidth = 3
                renderer.lineDashPattern = [6, 5]
            case .trail:
                renderer.strokeColor = UIColor(TrafficTheme.accentTrail)
                renderer.lineWidth = 4.5
            }
            return renderer
        }
    }
}

final class TrackAnnotation: NSObject, MKAnnotation {
    fileprivate(set) var track: TransportTrack {
        didSet {
            coordinate = track.position.clCoordinate
            title = track.code
            subtitle = track.subtitle
        }
    }

    dynamic var coordinate: CLLocationCoordinate2D
    var title: String?
    var subtitle: String?

    init(track: TransportTrack) {
        self.track = track
        self.coordinate = track.position.clCoordinate
        self.title = track.code
        self.subtitle = track.subtitle
    }
}

final class TrackAnnotationView: MKAnnotationView {
    static let reuseIdentifier = "track-annotation-view"

    override init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        canShowCallout = false
        collisionMode = .circle
        displayPriority = .required
        clusteringIdentifier = "transport-track"
        centerOffset = CGPoint(x: 0, y: -2)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with track: TransportTrack) {
        let symbolConfiguration = UIImage.SymbolConfiguration(pointSize: 16, weight: .bold)
        image = UIImage(
            systemName: track.type.symbolName,
            withConfiguration: symbolConfiguration
        )?
            .withTintColor(TrafficTheme.tintUIColor(for: track.type), renderingMode: .alwaysOriginal)
        tintColor = TrafficTheme.tintUIColor(for: track.type)
        transform = CGAffineTransform(rotationAngle: CGFloat(track.heading.degreesToRadians))
    }
}

final class StyledPolyline: MKPolyline {
    enum Style {
        case route
        case trail
    }

    var style: Style = .route
}

private extension Double {
    var degreesToRadians: Double { self * .pi / 180 }
}
