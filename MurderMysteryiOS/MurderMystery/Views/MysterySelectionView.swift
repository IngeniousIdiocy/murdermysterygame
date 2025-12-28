import SwiftUI

struct MysterySelectionView: View {
    @EnvironmentObject var viewModel: GameViewModel
    @State private var selectedMystery: MysteryManifest?
    @State private var selectedMode: GameMode = .freePlay
    @State private var showingModeSheet = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    headerView

                    if !viewModel.llmAvailable {
                        llmWarningView
                    }

                    if viewModel.availableMysteries.isEmpty {
                        noMysteriesView
                    } else {
                        mysteriesListView
                    }
                }
                .padding()
            }
            .navigationTitle("Murder Mystery")
            .sheet(isPresented: $showingModeSheet) {
                gameModeSheet
            }
        }
    }

    // MARK: - Header

    private var headerView: some View {
        VStack(spacing: 8) {
            Image(systemName: "theatermasks.fill")
                .font(.system(size: 60))
                .foregroundStyle(.red.gradient)

            Text("Select a Mystery")
                .font(.title2)
                .fontWeight(.medium)
        }
        .padding(.top)
    }

    // MARK: - LLM Warning

    private var llmWarningView: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.title)
                .foregroundColor(.orange)

            Text("AI Features Unavailable")
                .font(.headline)

            if let reason = viewModel.llmUnavailableReason {
                Text(reason)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }

            Text("Character interrogation requires Apple Intelligence.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.orange.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - No Mysteries

    private var noMysteriesView: some View {
        VStack(spacing: 16) {
            Image(systemName: "questionmark.folder.fill")
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            Text("No Mysteries Found")
                .font(.headline)

            Text("Add mystery packs to the Mysteries folder in the app bundle.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
    }

    // MARK: - Mysteries List

    private var mysteriesListView: some View {
        LazyVStack(spacing: 16) {
            ForEach(viewModel.availableMysteries) { mystery in
                MysteryCard(mystery: mystery) {
                    selectedMystery = mystery
                    showingModeSheet = true
                }
            }
        }
    }

    // MARK: - Game Mode Sheet

    private var gameModeSheet: some View {
        NavigationStack {
            VStack(spacing: 24) {
                if let mystery = selectedMystery {
                    Text(mystery.title)
                        .font(.headline)
                        .padding(.top)

                    Text("Choose your game mode")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                VStack(spacing: 12) {
                    GameModeButton(
                        mode: .freePlay,
                        isSelected: selectedMode == .freePlay,
                        action: { selectedMode = .freePlay }
                    )

                    GameModeButton(
                        mode: .challenge(questionsPerCharacter: 5),
                        isSelected: selectedMode == .challenge(questionsPerCharacter: 5),
                        action: { selectedMode = .challenge(questionsPerCharacter: 5) }
                    )

                    GameModeButton(
                        mode: .challenge(questionsPerCharacter: 3),
                        isSelected: selectedMode == .challenge(questionsPerCharacter: 3),
                        action: { selectedMode = .challenge(questionsPerCharacter: 3) }
                    )
                }
                .padding(.horizontal)

                Spacer()

                Button {
                    if let mystery = selectedMystery {
                        showingModeSheet = false
                        viewModel.startNewGame(mysteryId: mystery.id, mode: selectedMode)
                    }
                } label: {
                    Text("Start Game")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(viewModel.llmAvailable ? Color.accentColor : Color.gray)
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(!viewModel.llmAvailable)
                .padding()
            }
            .navigationTitle("Game Mode")
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        showingModeSheet = false
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - Mystery Card

struct MysteryCard: View {
    let mystery: MysteryManifest
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                // Thumbnail image
                if let thumbnailURL = MysteryLoader.shared.thumbnailImageURL(mysteryId: mystery.id) {
                    MysteryImage(url: thumbnailURL, placeholderIcon: "theatermasks", placeholderText: nil)
                        .aspectRatio(16/9, contentMode: .fill)
                        .frame(height: 140)
                        .clipped()
                } else {
                    ZStack {
                        Color.secondaryBackground
                        Image(systemName: "theatermasks.fill")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary)
                    }
                    .frame(height: 140)
                }

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(mystery.title)
                                .font(.headline)
                                .foregroundColor(.primary)

                            Text(mystery.tagline)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        DifficultyBadge(difficulty: mystery.difficulty)
                    }

                    Divider()

                    HStack {
                        Label(mystery.settings.era, systemImage: "clock")
                        Spacer()
                        Label(mystery.settings.location, systemImage: "mappin")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
                .padding()
            }
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Difficulty Badge

struct DifficultyBadge: View {
    let difficulty: String

    private var color: Color {
        switch difficulty.lowercased() {
        case "easy": return .green
        case "medium": return .orange
        case "hard": return .red
        default: return .gray
        }
    }

    var body: some View {
        Text(difficulty.capitalized)
            .font(.caption)
            .fontWeight(.medium)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.2))
            .foregroundColor(color)
            .clipShape(Capsule())
    }
}

// MARK: - Game Mode Button

struct GameModeButton: View {
    let mode: GameMode
    let isSelected: Bool
    let action: () -> Void

    private var description: String {
        switch mode {
        case .freePlay:
            return "Ask unlimited questions. Perfect for learning the game."
        case .challenge(let limit):
            return "Only \(limit) questions per character. A real test of deduction."
        }
    }

    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(mode.displayName)
                        .font(.headline)
                        .foregroundColor(.primary)

                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundColor(isSelected ? .accentColor : .secondary)
            }
            .padding()
            .background(isSelected ? Color.accentColor.opacity(0.1) : Color.secondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    MysterySelectionView()
        .environmentObject(GameViewModel())
}
