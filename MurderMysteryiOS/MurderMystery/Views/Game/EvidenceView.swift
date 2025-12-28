import SwiftUI

/// Evidence tab showing discovered clues and interview history
struct EvidenceView: View {
    @EnvironmentObject var viewModel: GameViewModel
    @State private var selectedSegment = 0

    var body: some View {
        VStack(spacing: 0) {
            // Header
            header

            // Segmented control
            Picker("Category", selection: $selectedSegment) {
                Text("Clues").tag(0)
                Text("Interviews").tag(1)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.vertical, 8)
            .colorScheme(.dark)

            // Content
            ScrollView {
                if selectedSegment == 0 {
                    cluesContent
                } else {
                    interviewsContent
                }
            }
        }
        .background(Color.black)
    }

    // MARK: - Header

    private var header: some View {
        Text("Evidence")
            .font(.custom("Georgia", size: 24))
            .foregroundColor(Color(red: 0.79, green: 0.64, blue: 0.15))
            .padding(.top, 16)
            .shadow(color: .black.opacity(0.8), radius: 2, x: 0, y: 1)
    }

    // MARK: - Clues Content

    private var cluesContent: some View {
        LazyVStack(spacing: 12) {
            if viewModel.discoveredClues.isEmpty {
                emptyCluesView
            } else {
                ForEach(groupedClues.keys.sorted(), id: \.self) { locationId in
                    locationSection(locationId: locationId)
                }
            }
        }
        .padding()
    }

    private var emptyCluesView: some View {
        VStack(spacing: 16) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 48))
                .foregroundColor(.gray)

            Text("No Evidence Yet")
                .font(.headline)
                .foregroundColor(.white)

            Text("Tap on locations to search for clues")
                .font(.subheadline)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }

    private var groupedClues: [String: [Clue]] {
        Dictionary(grouping: viewModel.discoveredClues, by: { $0.locationId })
    }

    private func locationSection(locationId: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            // Location header
            Text(viewModel.currentMystery?.location(withId: locationId)?.name ?? locationId)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(Color(red: 0.79, green: 0.64, blue: 0.15))
                .padding(.horizontal, 8)

            // Clues in this location
            ForEach(groupedClues[locationId] ?? []) { clue in
                EvidenceClueCard(clue: clue)
            }
        }
    }

    // MARK: - Interviews Content

    private var interviewsContent: some View {
        LazyVStack(spacing: 12) {
            if viewModel.discoveredCharacters.isEmpty {
                emptyInterviewsView
            } else {
                ForEach(viewModel.discoveredCharacters) { character in
                    InterviewCard(character: character)
                }
            }
        }
        .padding()
    }

    private var emptyInterviewsView: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.2")
                .font(.system(size: 48))
                .foregroundColor(.gray)

            Text("No Interviews Yet")
                .font(.headline)
                .foregroundColor(.white)

            Text("Visit locations to meet characters")
                .font(.subheadline)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}

// MARK: - Evidence Clue Card

struct EvidenceClueCard: View {
    @EnvironmentObject var viewModel: GameViewModel
    let clue: Clue
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header row
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack {
                    // Clue thumbnail
                    if let imageURL = clueImageURL {
                        MysteryImage(url: imageURL, placeholderIcon: "doc.text.magnifyingglass", placeholderText: nil)
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 50, height: 50)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    } else {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.orange.opacity(0.2))
                            .frame(width: 50, height: 50)
                            .overlay(
                                Image(systemName: "doc.text.magnifyingglass")
                                    .foregroundColor(.orange)
                            )
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(clue.name)
                            .font(.headline)
                            .foregroundColor(.white)

                        Text(clue.type.capitalized)
                            .font(.caption)
                            .foregroundColor(.orange)
                    }

                    Spacer()

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundColor(.gray)
                        .font(.caption)
                }
            }
            .buttonStyle(.plain)

            // Expanded content
            if isExpanded {
                Divider()
                    .background(Color.white.opacity(0.2))
                    .padding(.vertical, 8)

                Text(extractDescription(from: clue.markdown))
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var clueImageURL: URL? {
        guard let mysteryId = viewModel.currentMystery?.manifest.id else { return nil }
        return MysteryLoader.shared.clueImageURL(mysteryId: mysteryId, clueId: clue.id)
    }

    private func extractDescription(from markdown: String) -> String {
        let lines = markdown.components(separatedBy: "\n")
            .filter { !$0.hasPrefix("#") && !$0.isEmpty }
            .prefix(4)
        return lines.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - Interview Card

struct InterviewCard: View {
    @EnvironmentObject var viewModel: GameViewModel
    let character: Character
    @State private var isExpanded = false

    private var conversationHistory: [ChatMessage] {
        viewModel.conversationHistory(for: character.id)
    }

    private var questionsAsked: Int {
        viewModel.gameState?.questionsAsked[character.id] ?? 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header row
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack {
                    // Character portrait
                    CharacterPortrait(
                        url: characterImageURL,
                        name: character.name,
                        size: 50,
                        accentColor: character.isSuspect ? .red : .white
                    )

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(character.name)
                                .font(.headline)
                                .foregroundColor(.white)

                            if character.isSuspect {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                        }

                        HStack {
                            Text(character.role)
                                .font(.caption)
                                .foregroundColor(.gray)

                            if questionsAsked > 0 {
                                Text("\(questionsAsked) questions")
                                    .font(.caption2)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color(red: 0.79, green: 0.64, blue: 0.15).opacity(0.3))
                                    .foregroundColor(Color(red: 0.79, green: 0.64, blue: 0.15))
                                    .clipShape(Capsule())
                            }
                        }
                    }

                    Spacer()

                    if !conversationHistory.isEmpty {
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .foregroundColor(.gray)
                            .font(.caption)
                    }
                }
            }
            .buttonStyle(.plain)

            // Expanded conversation history
            if isExpanded && !conversationHistory.isEmpty {
                Divider()
                    .background(Color.white.opacity(0.2))
                    .padding(.vertical, 8)

                VStack(alignment: .leading, spacing: 8) {
                    ForEach(conversationHistory.suffix(6)) { message in
                        HStack(alignment: .top, spacing: 8) {
                            Text(message.role == .user ? "You:" : "\(character.name.components(separatedBy: " ").first ?? ""):")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(message.role == .user ? Color(red: 0.79, green: 0.64, blue: 0.15) : .white)
                                .frame(width: 50, alignment: .leading)

                            Text(message.content)
                                .font(.caption)
                                .foregroundColor(.gray)
                                .lineLimit(3)
                        }
                    }

                    if conversationHistory.count > 6 {
                        Text("... and \(conversationHistory.count - 6) more messages")
                            .font(.caption2)
                            .foregroundColor(.gray)
                            .italic()
                    }
                }
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var characterImageURL: URL? {
        guard let mysteryId = viewModel.currentMystery?.manifest.id else { return nil }
        return MysteryLoader.shared.characterImageURL(mysteryId: mysteryId, characterId: character.id)
    }
}

#Preview {
    EvidenceView()
        .environmentObject(GameViewModel())
}
