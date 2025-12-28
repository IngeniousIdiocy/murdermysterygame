import SwiftUI

struct NotebookView: View {
    @EnvironmentObject var viewModel: GameViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTab = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Tab picker
                Picker("Category", selection: $selectedTab) {
                    Text("Clues (\(viewModel.discoveredClues.count))")
                        .tag(0)
                    Text("Suspects (\(viewModel.availableSuspects.count))")
                        .tag(1)
                    Text("All People (\(viewModel.discoveredCharacters.count))")
                        .tag(2)
                }
                .pickerStyle(.segmented)
                .padding()

                TabView(selection: $selectedTab) {
                    cluesTab.tag(0)
                    suspectsTab.tag(1)
                    charactersTab.tag(2)
                }
                .pageStyleTabView()
            }
            .navigationTitle("Notebook")
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    // MARK: - Clues Tab

    private var cluesTab: some View {
        Group {
            if viewModel.discoveredClues.isEmpty {
                emptyStateView(
                    icon: "magnifyingglass",
                    title: "No Clues Yet",
                    message: "Search locations to find evidence."
                )
            } else {
                List {
                    ForEach(groupedClues.keys.sorted(), id: \.self) { locationId in
                        Section {
                            ForEach(groupedClues[locationId] ?? []) { clue in
                                NotebookClueRow(clue: clue)
                            }
                        } header: {
                            Text(locationName(for: locationId))
                        }
                    }
                }
                .insetGroupedListStyle()
            }
        }
    }

    private var groupedClues: [String: [Clue]] {
        Dictionary(grouping: viewModel.discoveredClues, by: { $0.locationId })
    }

    private func locationName(for id: String) -> String {
        viewModel.currentMystery?.location(withId: id)?.name ?? id
    }

    // MARK: - Suspects Tab

    private var suspectsTab: some View {
        Group {
            if viewModel.availableSuspects.isEmpty {
                emptyStateView(
                    icon: "person.crop.circle.badge.questionmark",
                    title: "No Suspects Yet",
                    message: "Visit different locations to meet potential suspects."
                )
            } else {
                List {
                    ForEach(viewModel.availableSuspects) { character in
                        NotebookCharacterRow(
                            character: character,
                            questionsAsked: viewModel.gameState?.questionsAsked[character.id] ?? 0
                        )
                    }
                }
                .insetGroupedListStyle()
            }
        }
    }

    // MARK: - Characters Tab

    private var charactersTab: some View {
        Group {
            if viewModel.discoveredCharacters.isEmpty {
                emptyStateView(
                    icon: "person.2",
                    title: "No One Met Yet",
                    message: "Explore the manor to meet people."
                )
            } else {
                List {
                    ForEach(viewModel.discoveredCharacters) { character in
                        NotebookCharacterRow(
                            character: character,
                            questionsAsked: viewModel.gameState?.questionsAsked[character.id] ?? 0
                        )
                    }
                }
                .insetGroupedListStyle()
            }
        }
    }

    // MARK: - Empty State

    private func emptyStateView(icon: String, title: String, message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            Text(title)
                .font(.headline)

            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Notebook Clue Row

struct NotebookClueRow: View {
    let clue: Clue
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "doc.text.magnifyingglass")
                    .foregroundColor(.orange)

                Text(clue.name)
                    .font(.headline)

                Spacer()

                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .foregroundColor(.secondary)
                    .font(.caption)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation {
                    isExpanded.toggle()
                }
            }

            if isExpanded {
                Text(extractSummary(from: clue.markdown))
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding(.leading, 28)
            }
        }
        .padding(.vertical, 4)
    }

    private func extractSummary(from markdown: String) -> String {
        let lines = markdown.components(separatedBy: "\n")
            .filter { !$0.hasPrefix("#") && !$0.isEmpty }
            .prefix(3)
        return lines.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - Notebook Character Row

struct NotebookCharacterRow: View {
    @EnvironmentObject var viewModel: GameViewModel
    let character: Character
    let questionsAsked: Int

    var body: some View {
        HStack {
            CharacterPortrait(
                url: characterImageURL,
                name: character.name,
                size: 44,
                accentColor: character.isSuspect ? .red : .blue
            )

            VStack(alignment: .leading, spacing: 2) {
                Text(character.name)
                    .font(.headline)

                HStack(spacing: 8) {
                    Text(character.role)
                        .font(.caption)
                        .foregroundColor(.secondary)

                    if questionsAsked > 0 {
                        Text("\(questionsAsked) questions asked")
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.accentColor.opacity(0.1))
                            .clipShape(Capsule())
                    }
                }
            }

            Spacer()

            if character.isSuspect {
                Image(systemName: "exclamationmark.triangle")
                    .foregroundColor(.red)
            }
        }
        .padding(.vertical, 4)
    }

    private var characterImageURL: URL? {
        guard let mysteryId = viewModel.currentMystery?.manifest.id else { return nil }
        return MysteryLoader.shared.characterImageURL(mysteryId: mysteryId, characterId: character.id)
    }
}

#Preview {
    NotebookView()
        .environmentObject(GameViewModel())
}
