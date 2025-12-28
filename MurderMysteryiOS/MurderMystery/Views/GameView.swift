import SwiftUI

struct GameView: View {
    @EnvironmentObject var viewModel: GameViewModel
    @State private var showingNotebook = false
    @State private var showingMap = false
    @State private var selectedClue: Clue?
    @State private var showingExitConfirmation = false
    @State private var navigationPath = NavigationPath()

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ScrollView {
                VStack(spacing: 20) {
                    locationHeader
                    locationImage
                    charactersSection
                    cluesSection
                    navigationSection
                }
                .padding()
            }
            .navigationTitle(viewModel.currentMystery?.manifest.title ?? "Mystery")
            .inlineNavigationTitle()
            .navigationDestination(for: Character.self) { character in
                InterrogationView(character: character, navigationPath: $navigationPath)
                    .environmentObject(viewModel)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        showingExitConfirmation = true
                    } label: {
                        Image(systemName: "xmark.circle")
                    }
                }

                ToolbarItemGroup(placement: .primaryAction) {
                    Button {
                        showingMap = true
                    } label: {
                        Image(systemName: "map")
                    }

                    Button {
                        showingNotebook = true
                    } label: {
                        Image(systemName: "book.closed")
                    }
                    .badge(viewModel.discoveredClues.count)
                }
            }
            .sheet(isPresented: $showingNotebook) {
                NotebookView()
            }
            .sheet(isPresented: $showingMap) {
                MapView()
            }
            .sheet(item: $selectedClue) { clue in
                ClueDetailView(clue: clue)
            }
            .confirmationDialog(
                "Leave Game?",
                isPresented: $showingExitConfirmation,
                titleVisibility: .visible
            ) {
                Button("Return to Menu", role: .destructive) {
                    viewModel.returnToMenu()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Your progress will be saved.")
            }
        }
    }

    // MARK: - Location Header

    private var locationHeader: some View {
        VStack(spacing: 8) {
            if let location = viewModel.currentLocation {
                Text(location.name)
                    .font(.title)
                    .fontWeight(.bold)

                if let description = location.placeholderDescription {
                    Text(description)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
        }
    }

    // MARK: - Location Image

    private var locationImage: some View {
        Group {
            if let location = viewModel.currentLocation,
               let mysteryId = viewModel.currentMystery?.manifest.id,
               let imageURL = MysteryLoader.shared.locationImageURL(mysteryId: mysteryId, locationId: location.id) {
                MysteryImage(url: imageURL, placeholderIcon: "building.2", placeholderText: location.placeholderDescription)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.secondaryBackground)
                        .aspectRatio(16/9, contentMode: .fit)

                    if let location = viewModel.currentLocation {
                        VStack {
                            Image(systemName: "building.2")
                                .font(.system(size: 48))
                                .foregroundColor(.secondary)

                            Text(location.placeholderDescription ?? location.name)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Characters Section

    @ViewBuilder
    private var charactersSection: some View {
        let characters = viewModel.currentLocationCharacters

        if !characters.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Label("People Here", systemImage: "person.2")
                    .font(.headline)

                ForEach(characters) { character in
                    CharacterRow(character: character)
                }
            }
            .padding()
            .background(Color.secondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    // MARK: - Clues Section

    @ViewBuilder
    private var cluesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Evidence", systemImage: "magnifyingglass")
                    .font(.headline)

                Spacer()

                if !viewModel.hasExaminedCurrentLocation() {
                    Button("Search") {
                        withAnimation {
                            viewModel.examineLocation()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
            }

            let locationClues = viewModel.currentLocationClues
            let discovered = locationClues.filter { viewModel.gameState?.discoveredClueIds.contains($0.id) ?? false }

            if !viewModel.hasExaminedCurrentLocation() {
                HStack {
                    Image(systemName: "questionmark.circle")
                        .foregroundColor(.secondary)
                    Text("Search this location to find evidence")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding()
            } else if discovered.isEmpty {
                HStack {
                    Image(systemName: "checkmark.circle")
                        .foregroundColor(.green)
                    Text("No evidence found here")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding()
            } else {
                ForEach(discovered) { clue in
                    ClueRow(clue: clue) {
                        selectedClue = clue
                    }
                }
            }
        }
        .padding()
        .background(Color.secondaryBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Navigation Section

    private var navigationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Go To", systemImage: "arrow.triangle.branch")
                .font(.headline)

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 12) {
                ForEach(viewModel.connectedLocations) { location in
                    NavigationButton(location: location) {
                        withAnimation {
                            viewModel.navigateTo(locationId: location.id)
                        }
                    }
                }
            }

            if viewModel.availableSuspects.count > 0 {
                Divider()
                    .padding(.vertical, 8)

                Button {
                    viewModel.beginAccusation()
                } label: {
                    Label("Make Accusation", systemImage: "hand.point.right")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(.red.opacity(0.1))
                        .foregroundColor(.red)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .padding()
        .background(Color.secondaryBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Character Row

struct CharacterRow: View {
    @EnvironmentObject var viewModel: GameViewModel
    let character: Character

    var body: some View {
        NavigationLink(value: character) {
            HStack {
                CharacterPortrait(
                    url: characterImageURL,
                    name: character.name,
                    size: 44,
                    accentColor: .accentColor
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(character.name)
                        .font(.headline)
                        .foregroundColor(.primary)

                    Text(character.role)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }

    private var characterImageURL: URL? {
        guard let mysteryId = viewModel.currentMystery?.manifest.id else { return nil }
        return MysteryLoader.shared.characterImageURL(mysteryId: mysteryId, characterId: character.id)
    }
}

// MARK: - Clue Row

struct ClueRow: View {
    let clue: Clue
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.title2)
                    .foregroundColor(.orange)
                    .frame(width: 44)

                VStack(alignment: .leading, spacing: 2) {
                    Text(clue.name)
                        .font(.headline)
                        .foregroundColor(.primary)

                    Text(clue.type.capitalized)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Navigation Button

struct NavigationButton: View {
    let location: Location
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: "arrow.right.circle")
                    .font(.title2)

                Text(location.name)
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Clue Detail View

struct ClueDetailView: View {
    @EnvironmentObject var viewModel: GameViewModel
    @Environment(\.dismiss) private var dismiss
    let clue: Clue

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Clue image
                    if let imageURL = clueImageURL {
                        MysteryImage(url: imageURL, placeholderIcon: "doc.text.magnifyingglass", placeholderText: clue.placeholderDescription)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .padding(.horizontal)
                    } else {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.secondaryBackground)
                                .aspectRatio(1, contentMode: .fit)

                            VStack {
                                Image(systemName: "photo")
                                    .font(.system(size: 48))
                                    .foregroundColor(.secondary)

                                if let desc = clue.placeholderDescription {
                                    Text(desc)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                        .multilineTextAlignment(.center)
                                        .padding()
                                }
                            }
                        }
                        .padding(.horizontal)
                    }

                    // Description from markdown
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Evidence Details")
                            .font(.headline)

                        Text(extractDescription(from: clue.markdown))
                            .font(.body)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color.secondaryBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal)
                }
            }
            .navigationTitle(clue.name)
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var clueImageURL: URL? {
        guard let mysteryId = viewModel.currentMystery?.manifest.id else { return nil }
        return MysteryLoader.shared.clueImageURL(mysteryId: mysteryId, clueId: clue.id)
    }

    private func extractDescription(from markdown: String) -> String {
        // Simple extraction - get content after first header
        let lines = markdown.components(separatedBy: "\n")
        var description: [String] = []
        var foundHeader = false

        for line in lines {
            if line.hasPrefix("#") {
                if foundHeader { break }
                foundHeader = true
                continue
            }
            if foundHeader && !line.isEmpty && !line.hasPrefix("##") {
                description.append(line)
            }
        }

        return description.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

#Preview {
    GameView()
        .environmentObject(GameViewModel())
}
