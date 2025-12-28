import SwiftUI

struct GameOverView: View {
    @EnvironmentObject var viewModel: GameViewModel

    private var result: GameResult? {
        viewModel.gameState?.gameResult
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    resultHeader
                    statisticsSection
                    narrativeSection
                    actionButtons
                }
                .padding()
            }
            .navigationTitle("Game Complete")
            .inlineNavigationTitle()
        }
    }

    // MARK: - Result Header

    private var resultHeader: some View {
        VStack(spacing: 16) {
            if let result = result {
                Image(systemName: result.isCorrect ? "trophy.fill" : "theatermasks.fill")
                    .font(.system(size: 80))
                    .foregroundColor(result.isCorrect ? .yellow : .purple)

                Text(result.isCorrect ? "Congratulations, Detective!" : "The Mystery Remains...")
                    .font(.title)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)

                Text(result.isCorrect
                    ? "You successfully solved the case!"
                    : "The true culprit has escaped justice.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.vertical)
    }

    // MARK: - Statistics

    private var statisticsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Investigation Summary")
                .font(.headline)

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 16) {
                StatCard(
                    icon: "magnifyingglass",
                    title: "Clues Found",
                    value: "\(viewModel.discoveredClues.count)",
                    color: .orange
                )

                StatCard(
                    icon: "person.2",
                    title: "People Met",
                    value: "\(viewModel.discoveredCharacters.count)",
                    color: .blue
                )

                StatCard(
                    icon: "questionmark.bubble",
                    title: "Questions Asked",
                    value: "\(totalQuestionsAsked)",
                    color: .purple
                )

                StatCard(
                    icon: "clock",
                    title: "Time Spent",
                    value: formattedDuration,
                    color: .green
                )
            }

            if let result = result {
                HStack(spacing: 16) {
                    ResultBadge(
                        title: "Suspect",
                        isCorrect: result.suspectCorrect
                    )

                    ResultBadge(
                        title: "Motive",
                        isCorrect: result.motiveCorrect
                    )
                }
            }
        }
        .padding()
        .background(Color.secondaryBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var totalQuestionsAsked: Int {
        viewModel.gameState?.questionsAsked.values.reduce(0, +) ?? 0
    }

    private var formattedDuration: String {
        guard let startDate = viewModel.gameState?.startedAt,
              let endDate = viewModel.gameState?.completedAt else {
            return "--"
        }

        let duration = endDate.timeIntervalSince(startDate)
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60

        if minutes > 0 {
            return "\(minutes)m \(seconds)s"
        } else {
            return "\(seconds)s"
        }
    }

    // MARK: - Narrative Section

    @ViewBuilder
    private var narrativeSection: some View {
        if let result = result, !result.narrativeReveal.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("The Truth")
                    .font(.headline)

                Text(result.narrativeReveal)
                    .font(.body)
            }
            .padding()
            .background(Color.secondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                viewModel.playAgain()
            } label: {
                Label("Play Again", systemImage: "arrow.counterclockwise")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            Button {
                viewModel.returnToMenu()
            } label: {
                Label("Return to Menu", systemImage: "house")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.secondaryBackground)
                    .foregroundColor(.primary)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }
}

// MARK: - Stat Card

struct StatCard: View {
    let icon: String
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)

            Text(value)
                .font(.title2)
                .fontWeight(.bold)

            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

// MARK: - Result Badge

struct ResultBadge: View {
    let title: String
    let isCorrect: Bool

    var body: some View {
        HStack {
            Image(systemName: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(isCorrect ? .green : .red)

            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)

            Text(isCorrect ? "Correct" : "Incorrect")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(isCorrect ? Color.green.opacity(0.1) : Color.red.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

#Preview {
    GameOverView()
        .environmentObject(GameViewModel())
}
