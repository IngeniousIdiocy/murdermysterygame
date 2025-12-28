import SwiftUI

/// The main scene view showing the current location with character overlays
struct SceneView: View {
    @EnvironmentObject var viewModel: GameViewModel
    @Binding var selectedCharacter: Character?
    @Binding var selectedClue: Clue?
    @State private var justDiscoveredClue: Clue?

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottom) {
                // Layer 1: Location background image
                locationBackground(size: geometry.size)

                // Layer 2: Character overlay at bottom
                characterOverlay

                // Layer 3: Clue images overlaid on the scene (visible on top of character area)
                clueOverlays(size: geometry.size)

                // Layer 4: Invisible clue hotspots for touch detection (on top of everything)
                clueHotspots(size: geometry.size)

                // Layer 5: UI elements
                // "Look around for clues" hint
                if !viewModel.currentLocationClues.isEmpty && !allCluesDiscovered {
                    lookAroundHint
                }

                // Brief discovery feedback
                if let clue = justDiscoveredClue {
                    clueDiscoveredFeedback(clue: clue)
                }
            }
        }
        .overlay(alignment: .top) {
            // Location name header
            locationHeader
        }
    }

    private var allCluesDiscovered: Bool {
        let locationClues = viewModel.currentLocationClues
        let discoveredIds = viewModel.gameState?.discoveredClueIds ?? []
        return locationClues.allSatisfy { discoveredIds.contains($0.id) }
    }

    // MARK: - Look Around Hint

    private var lookAroundHint: some View {
        VStack {
            HStack {
                Spacer()
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.caption)
                    Text("Look around for clues...")
                        .font(.caption)
                }
                .foregroundColor(.white.opacity(0.9))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.black.opacity(0.5))
                .clipShape(Capsule())
                .padding(.trailing, 16)
                .padding(.top, 44)
            }
            Spacer()
        }
    }

    // MARK: - Clue Discovered Feedback

    private func clueDiscoveredFeedback(clue: Clue) -> some View {
        VStack {
            Spacer()
            Text("Found: \(clue.name)")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Color(red: 0.79, green: 0.64, blue: 0.15))
                .clipShape(Capsule())
                .shadow(color: .black.opacity(0.5), radius: 10)
                .padding(.bottom, 180)
        }
        .transition(.scale.combined(with: .opacity))
    }

    // MARK: - Location Header

    private var locationHeader: some View {
        Text(viewModel.currentLocation?.name ?? "")
            .font(.custom("Georgia", size: 24))
            .foregroundColor(Color(red: 0.79, green: 0.64, blue: 0.15)) // Gold color
            .padding(.top, 8)
            .shadow(color: .black.opacity(0.8), radius: 2, x: 0, y: 1)
    }

    // MARK: - Location Background

    @ViewBuilder
    private func locationBackground(size: CGSize) -> some View {
        if let mysteryId = viewModel.currentMystery?.manifest.id,
           let locationId = viewModel.currentLocation?.id,
           let imageURL = MysteryLoader.shared.locationImageURL(mysteryId: mysteryId, locationId: locationId) {
            MysteryImage(url: imageURL, placeholderIcon: "building.2", placeholderText: viewModel.currentLocation?.placeholderDescription)
                .aspectRatio(contentMode: .fill)
                .frame(width: size.width, height: size.height)
                .clipped()
        } else {
            // Fallback placeholder
            ZStack {
                Color.black
                VStack {
                    Image(systemName: "building.2")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    if let desc = viewModel.currentLocation?.placeholderDescription {
                        Text(desc)
                            .font(.caption)
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .padding()
                    }
                }
            }
        }
    }

    // MARK: - Character Overlay

    private var characterOverlay: some View {
        VStack(spacing: 0) {
            // Gradient fade from transparent to dark
            LinearGradient(
                colors: [.clear, .black.opacity(0.85)],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 60)

            // Characters row
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(viewModel.currentLocationCharacters) { character in
                        CharacterOverlayCard(character: character) {
                            selectedCharacter = character
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 8)
            }
            .background(Color.black.opacity(0.85))
        }
    }

    // MARK: - Clue Overlays (visible clue images)

    @ViewBuilder
    private func clueOverlays(size: CGSize) -> some View {
        let locationClues = viewModel.currentLocationClues

        ForEach(locationClues) { clue in
            ClueImageOverlay(
                clue: clue,
                containerSize: size
            )
        }
    }

    // MARK: - Clue Hotspots (invisible touch areas)

    @ViewBuilder
    private func clueHotspots(size: CGSize) -> some View {
        let locationClues = viewModel.currentLocationClues
        let discoveredIds = viewModel.gameState?.discoveredClueIds ?? []

        ForEach(locationClues) { clue in
            let isDiscovered = discoveredIds.contains(clue.id)

            InvisibleClueHotspot(
                clue: clue,
                containerSize: size
            ) {
                if !isDiscovered {
                    // Discover the clue
                    viewModel.discoverClue(clue.id)

                    // Show feedback briefly
                    withAnimation {
                        justDiscoveredClue = clue
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        withAnimation {
                            justDiscoveredClue = nil
                        }
                    }
                }
                // Always show clue detail when tapped
                selectedClue = clue
            }
        }
    }
}

// MARK: - Character Overlay Card

struct CharacterOverlayCard: View {
    @EnvironmentObject var viewModel: GameViewModel
    let character: Character
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                // Portrait
                CharacterPortrait(
                    url: characterImageURL,
                    name: character.name,
                    size: 60,
                    accentColor: .white
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 30)
                        .stroke(Color.white.opacity(0.3), lineWidth: 1)
                )

                // Name
                Text(character.name.components(separatedBy: " ").prefix(2).joined(separator: " "))
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                    .lineLimit(1)

                // Role
                Text(character.role)
                    .font(.caption2)
                    .foregroundColor(.gray)
                    .lineLimit(1)
            }
            .frame(width: 80)
        }
        .buttonStyle(.plain)
    }

    private var characterImageURL: URL? {
        guard let mysteryId = viewModel.currentMystery?.manifest.id else { return nil }
        return MysteryLoader.shared.characterImageURL(mysteryId: mysteryId, characterId: character.id)
    }
}

// MARK: - Clue Image Overlay (visible clue image on scene)

struct ClueImageOverlay: View {
    @EnvironmentObject var viewModel: GameViewModel
    let clue: Clue
    let containerSize: CGSize

    var body: some View {
        if let imageURL = clueImageURL {
            MysteryImage(url: imageURL, placeholderIcon: "doc.text", placeholderText: nil)
                .aspectRatio(contentMode: .fit)
                .frame(width: hotspotWidth, height: hotspotHeight)
                .shadow(color: .black.opacity(0.5), radius: 4)
                .position(hotspotPosition)
        }
    }

    private var clueImageURL: URL? {
        guard let mysteryId = viewModel.currentMystery?.manifest.id else { return nil }
        return MysteryLoader.shared.clueImageURL(mysteryId: mysteryId, clueId: clue.id)
    }

    private var hotspotPosition: CGPoint {
        CGPoint(
            x: (clue.hotspot.x / 100.0) * containerSize.width,
            y: (clue.hotspot.y / 100.0) * containerSize.height
        )
    }

    private var hotspotWidth: CGFloat {
        clue.hotspot.width > 0 ? clue.hotspot.width : 56
    }

    private var hotspotHeight: CGFloat {
        clue.hotspot.height > 0 ? clue.hotspot.height : 40
    }
}

// MARK: - Invisible Clue Hotspot (touch area only)

struct InvisibleClueHotspot: View {
    let clue: Clue
    let containerSize: CGSize
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            // Completely invisible touch area
            Rectangle()
                .fill(Color.clear)
                .frame(width: hotspotWidth, height: hotspotHeight)
                .contentShape(Rectangle()) // Make the clear area tappable
        }
        .buttonStyle(.plain)
        .position(hotspotPosition)
    }

    private var hotspotPosition: CGPoint {
        CGPoint(
            x: (clue.hotspot.x / 100.0) * containerSize.width,
            y: (clue.hotspot.y / 100.0) * containerSize.height
        )
    }

    private var hotspotWidth: CGFloat {
        clue.hotspot.width > 0 ? clue.hotspot.width : 56
    }

    private var hotspotHeight: CGFloat {
        clue.hotspot.height > 0 ? clue.hotspot.height : 40
    }
}
