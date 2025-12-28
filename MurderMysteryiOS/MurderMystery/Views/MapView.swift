import SwiftUI

struct MapView: View {
    @EnvironmentObject var viewModel: GameViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                ZStack {
                    // Background
                    Color.secondaryBackground
                        .ignoresSafeArea()

                    // Map content
                    if let mystery = viewModel.currentMystery {
                        mapContent(mystery: mystery, size: geometry.size)
                    }
                }
            }
            .navigationTitle("Map")
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private func mapContent(mystery: LoadedMystery, size: CGSize) -> some View {
        let padding: CGFloat = 20
        let availableWidth = size.width - (padding * 2)
        let availableHeight = size.height - (padding * 2)

        ZStack {
            // Map image background
            if let mapURL = MysteryLoader.shared.mapImageURL(mysteryId: mystery.manifest.id) {
                MysteryImage(url: mapURL, placeholderIcon: "map", placeholderText: "Map")
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: availableWidth, maxHeight: availableHeight)
            } else {
                // Fallback: Connection lines
                ForEach(mystery.locations) { location in
                    ForEach(location.connections, id: \.self) { connectionId in
                        if let target = mystery.location(withId: connectionId) {
                            connectionLine(
                                from: location,
                                to: target,
                                width: availableWidth,
                                height: availableHeight
                            )
                        }
                    }
                }
            }

            // Location markers (overlaid on map)
            ForEach(mystery.locations) { location in
                locationMarker(
                    location: location,
                    width: availableWidth,
                    height: availableHeight
                )
            }
        }
        .padding(padding)
    }

    private func connectionLine(from: Location, to: Location, width: CGFloat, height: CGFloat) -> some View {
        let fromCenter = locationCenter(from.mapPosition, width: width, height: height)
        let toCenter = locationCenter(to.mapPosition, width: width, height: height)

        return Path { path in
            path.move(to: fromCenter)
            path.addLine(to: toCenter)
        }
        .stroke(Color.secondary.opacity(0.3), lineWidth: 2)
    }

    private func locationMarker(location: Location, width: CGFloat, height: CGFloat) -> some View {
        let center = locationCenter(location.mapPosition, width: width, height: height)
        let isCurrentLocation = viewModel.gameState?.currentLocationId == location.id
        let hasBeenVisited = viewModel.gameState?.examinedLocationIds.contains(location.id) ?? false

        return VStack(spacing: 4) {
            ZStack {
                Circle()
                    .fill(isCurrentLocation ? Color.accentColor : (hasBeenVisited ? Color.green.opacity(0.3) : Color.tertiaryBackground))
                    .frame(width: 50, height: 50)

                Circle()
                    .stroke(isCurrentLocation ? Color.accentColor : Color.secondary.opacity(0.5), lineWidth: 2)
                    .frame(width: 50, height: 50)

                Image(systemName: locationIcon(for: location.id))
                    .font(.title3)
                    .foregroundColor(isCurrentLocation ? .white : .primary)
            }

            Text(location.name)
                .font(.caption2)
                .fontWeight(isCurrentLocation ? .bold : .regular)
                .foregroundColor(isCurrentLocation ? .accentColor : .primary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .frame(width: 70)
        }
        .position(center)
        .onTapGesture {
            if canNavigateTo(location) {
                withAnimation {
                    viewModel.navigateTo(locationId: location.id)
                }
            }
        }
    }

    private func locationCenter(_ position: MapPosition, width: CGFloat, height: CGFloat) -> CGPoint {
        CGPoint(
            x: (position.x / 100.0) * width,
            y: (position.y / 100.0) * height
        )
    }

    private func locationIcon(for locationId: String) -> String {
        switch locationId {
        case "foyer": return "door.left.hand.open"
        case "study": return "books.vertical"
        case "library": return "book.closed"
        case "dining-room": return "fork.knife"
        case "kitchen": return "cooktop"
        case "garden": return "leaf"
        default: return "building.2"
        }
    }

    private func canNavigateTo(_ location: Location) -> Bool {
        guard let currentLocationId = viewModel.gameState?.currentLocationId,
              let currentLocation = viewModel.currentMystery?.location(withId: currentLocationId) else {
            return false
        }
        return currentLocation.connections.contains(location.id)
    }
}

#Preview {
    MapView()
        .environmentObject(GameViewModel())
}
