import SwiftUI

/// Story tab showing the mystery introduction and narrative
struct StoryView: View {
    @EnvironmentObject var viewModel: GameViewModel

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header with thumbnail
                headerSection

                // Intro narrative
                if let mystery = viewModel.currentMystery {
                    narrativeSection(mystery: mystery)
                }

                // Mystery details
                if let mystery = viewModel.currentMystery {
                    detailsSection(mystery: mystery)
                }

                Spacer(minLength: 40)
            }
            .padding()
        }
        .background(Color.black)
    }

    // MARK: - Header Section

    private var headerSection: some View {
        VStack(spacing: 12) {
            // Mystery thumbnail
            if let mysteryId = viewModel.currentMystery?.manifest.id,
               let thumbnailURL = MysteryLoader.shared.thumbnailImageURL(mysteryId: mysteryId) {
                MysteryImage(url: thumbnailURL, placeholderIcon: "book.closed", placeholderText: nil)
                    .aspectRatio(16/9, contentMode: .fill)
                    .frame(height: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color(red: 0.79, green: 0.64, blue: 0.15).opacity(0.5), lineWidth: 1)
                    )
            }

            // Title
            Text(viewModel.currentMystery?.manifest.title ?? "Mystery")
                .font(.custom("Georgia", size: 28))
                .fontWeight(.bold)
                .foregroundColor(Color(red: 0.79, green: 0.64, blue: 0.15))
                .multilineTextAlignment(.center)

            // Tagline
            if let tagline = viewModel.currentMystery?.manifest.tagline {
                Text(tagline)
                    .font(.subheadline)
                    .foregroundColor(.gray)
                    .italic()
                    .multilineTextAlignment(.center)
            }
        }
    }

    // MARK: - Narrative Section

    private func narrativeSection(mystery: LoadedMystery) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            // Section divider
            HStack {
                Rectangle()
                    .fill(Color(red: 0.79, green: 0.64, blue: 0.15).opacity(0.5))
                    .frame(height: 1)

                Text("THE STORY")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(Color(red: 0.79, green: 0.64, blue: 0.15))

                Rectangle()
                    .fill(Color(red: 0.79, green: 0.64, blue: 0.15).opacity(0.5))
                    .frame(height: 1)
            }

            // Intro text (rendered as paragraphs)
            ForEach(introParagraphs(from: mystery.intro), id: \.self) { paragraph in
                Text(paragraph)
                    .font(.body)
                    .foregroundColor(.white.opacity(0.9))
                    .lineSpacing(4)
            }
        }
    }

    private func introParagraphs(from intro: String) -> [String] {
        // Parse markdown into paragraphs, removing headers
        let lines = intro.components(separatedBy: "\n")
        var paragraphs: [String] = []
        var currentParagraph = ""

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            // Skip headers
            if trimmed.hasPrefix("#") {
                continue
            }

            // Empty line means new paragraph
            if trimmed.isEmpty {
                if !currentParagraph.isEmpty {
                    paragraphs.append(currentParagraph.trimmingCharacters(in: .whitespaces))
                    currentParagraph = ""
                }
            } else {
                if !currentParagraph.isEmpty {
                    currentParagraph += " "
                }
                currentParagraph += trimmed
            }
        }

        // Add final paragraph
        if !currentParagraph.isEmpty {
            paragraphs.append(currentParagraph.trimmingCharacters(in: .whitespaces))
        }

        return paragraphs
    }

    // MARK: - Details Section

    private func detailsSection(mystery: LoadedMystery) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            // Section divider
            HStack {
                Rectangle()
                    .fill(Color(red: 0.79, green: 0.64, blue: 0.15).opacity(0.5))
                    .frame(height: 1)

                Text("DETAILS")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(Color(red: 0.79, green: 0.64, blue: 0.15))

                Rectangle()
                    .fill(Color(red: 0.79, green: 0.64, blue: 0.15).opacity(0.5))
                    .frame(height: 1)
            }

            // Settings info
            VStack(alignment: .leading, spacing: 8) {
                DetailRow(icon: "clock", label: "Era", value: mystery.manifest.settings.era)
                DetailRow(icon: "mappin", label: "Setting", value: mystery.manifest.settings.location)
                DetailRow(icon: "sun.horizon", label: "Time", value: mystery.manifest.settings.timeOfDay)
                DetailRow(icon: "gauge.medium", label: "Difficulty", value: mystery.manifest.difficulty.capitalized)
                DetailRow(icon: "person.2", label: "Suspects", value: "\(mystery.suspects.count) characters")
                DetailRow(icon: "magnifyingglass", label: "Clues", value: "\(mystery.clues.count) pieces of evidence")
            }

            // Author
            HStack {
                Spacer()
                Text("by \(mystery.manifest.author)")
                    .font(.caption)
                    .foregroundColor(.gray)
                    .italic()
            }
        }
        .padding()
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Detail Row

private struct DetailRow: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundColor(Color(red: 0.79, green: 0.64, blue: 0.15))
                .frame(width: 20)

            Text(label)
                .font(.caption)
                .foregroundColor(.gray)

            Spacer()

            Text(value)
                .font(.caption)
                .foregroundColor(.white)
        }
    }
}

#Preview {
    StoryView()
        .environmentObject(GameViewModel())
}
