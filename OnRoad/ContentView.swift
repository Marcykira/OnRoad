import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel: MapScreenViewModel

    init(container: AppContainer) {
        _viewModel = StateObject(wrappedValue: container.makeMapScreenViewModel())
    }

    var body: some View {
        MapScreenView(viewModel: viewModel)
    }
}

#Preview {
    ContentView(container: .preview)
}
