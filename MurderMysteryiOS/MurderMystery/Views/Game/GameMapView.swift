import SwiftUI

/// Interactive map view as a tab showing the estate map with location hotspots
struct GameMapView: View {
    @EnvironmentObject var viewModel: GameViewModel
    var onClose: (() -> Void)?

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background
                Color.black.ignoresSafeArea()

                // Map content
                if let mystery = viewModel.currentMystery {
                    mapContent(mystery: mystery, size: geometry.size)
                }

                // Close button at bottom
                VStack {
                    Spacer()

                    Button {
                        onClose?()
                    } label: {
                        Text("CLOSE MAP")
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color(red: 0.79, green: 0.64, blue: 0.15))
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func mapContent(mystery: LoadedMystery, size: CGSize) -> some View {
        let buttonHeight: CGFloat = 60
        let availableHeight = size.height - buttonHeight
        // Map fills width, so calculate height based on map's aspect ratio (roughly 0.85 based on the floor plan)
        let mapAspectRatio: CGFloat = 0.82
        let mapWidth = size.width
        let mapHeight = min(mapWidth / mapAspectRatio, availableHeight)
        let actualMapWidth = mapHeight * mapAspectRatio
        let mapOriginX = (size.width - actualMapWidth) / 2
        let mapOriginY = (availableHeight - mapHeight) / 2

        ZStack(alignment: .top) {
            // Map image background
            if let mapURL = MysteryLoader.shared.mapImageURL(mysteryId: mystery.manifest.id) {
                VStack(spacing: 0) {
                    Spacer()
                        .frame(height: mapOriginY)

                    MysteryImage(url: mapURL, placeholderIcon: "map", placeholderText: "Estate Map")
                        .aspectRatio(mapAspectRatio, contentMode: .fit)
                        .frame(width: actualMapWidth, height: mapHeight)

                    Spacer()
                }
            }

            // Location markers (overlaid on map)
            ForEach(mystery.locations) { location in
                locationMarker(
                    location: location,
                    mapRect: CGRect(x: mapOriginX, y: mapOriginY, width: actualMapWidth, height: mapHeight)
                )
            }
        }
    }

    private func locationMarker(location: Location, mapRect: CGRect) -> some View {
        let center = CGPoint(
            x: mapRect.origin.x + (location.mapPosition.x / 100.0) * mapRect.width,
            y: mapRect.origin.y + (location.mapPosition.y / 100.0) * mapRect.height
        )
        let isCurrentLocation = viewModel.gameState?.currentLocationId == location.id
        let canNavigate = canNavigateTo(location)
        let hasBeenVisited = viewModel.gameState?.examinedLocationIds.contains(location.id) ?? false

        return VStack(spacing: 2) {
            ZStack {
                // Outer ring (pulsing for navigable locations)
                Circle()
                    .stroke(
                        isCurrentLocation ? Color(red: 0.79, green: 0.64, blue: 0.15) :
                        (canNavigate ? Color.white.opacity(0.7) : Color.gray.opacity(0.3)),
                        lineWidth: isCurrentLocation ? 3 : 2
                    )
                    .frame(width: 36, height: 36)

                // Inner fill
                Circle()
                    .fill(
                        isCurrentLocation ? Color(red: 0.79, green: 0.64, blue: 0.15).opacity(0.8) :
                        (hasBeenVisited ? Color.green.opacity(0.3) : Color.black.opacity(0.6))
                    )
                    .frame(width: 32, height: 32)

                // Icon
                Image(systemName: locationIcon(for: location.id))
                    .font(.system(size: 14))
                    .foregroundColor(isCurrentLocation ? .black : .white)
            }

            // Location name
            Text(location.name)
                .font(.system(size: 9, weight: isCurrentLocation ? .bold : .medium))
                .foregroundColor(isCurrentLocation ? Color(red: 0.79, green: 0.64, blue: 0.15) : .white)
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .frame(width: 60)
                .shadow(color: .black, radius: 2, x: 0, y: 1)
        }
        .position(center)
        .opacity(canNavigate || isCurrentLocation ? 1.0 : 0.4)
        .onTapGesture {
            if canNavigate {
                withAnimation {
                    viewModel.navigateTo(locationId: location.id)
                }
            }
        }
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
    GameMapView()
        .environmentObject(GameViewModel())
}
