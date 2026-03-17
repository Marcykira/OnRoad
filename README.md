# OnRoad

OnRoad is a SwiftUI + MapKit iOS MVP for visualizing global flight and rail traffic on a single operational map.

## What is included

- Live mock flights and trains on a dark map
- Marker clustering and track selection
- Search by code, location, and operator
- Type, date, and status filtering
- Detail drawer on iPhone and side panel on iPad
- Track history rendering and playback controls
- Mock realtime streaming through an abstracted websocket-style service layer
- Local persistence for saved tracks, alert subscriptions, and recent searches using SwiftData

## Project structure

```text
OnRoad/
├── App/
├── Features/
│   ├── Detail/
│   ├── Map/
│   ├── Playback/
│   └── Search/
├── Models/
├── Providers/
│   ├── Base/
│   ├── Flight/
│   ├── Mock/
│   └── Rail/
├── Services/
├── Shared/
├── ContentView.swift
└── OnRoadApp.swift
```

## Run

1. Open `OnRoad.xcodeproj` in Xcode 26 or newer.
2. Select the `OnRoad` scheme.
3. Run on an iPhone simulator such as `iPhone 16`.

Command line build:

```bash
xcodebuild -project OnRoad.xcodeproj -scheme OnRoad -destination 'generic/platform=iOS Simulator' build
```

Unit tests:

```bash
xcodebuild test -project OnRoad.xcodeproj -scheme OnRoad -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:OnRoadTests
```

## Configuration

The app currently boots from the mock provider and mock realtime source.

See:

- `OnRoad/Shared/AppConfiguration.swift`
- `OnRoad/Providers/Flight/FlightProvider.swift`
- `OnRoad/Providers/Rail/RailProvider.swift`
- `OnRoad/Services/RealtimeServices.swift`

Switching to real data later should only require replacing provider and realtime implementations rather than rewriting the map UI or the view models.
