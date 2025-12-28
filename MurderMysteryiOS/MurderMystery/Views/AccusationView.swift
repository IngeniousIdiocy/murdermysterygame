import SwiftUI

struct AccusationView: View {
    @EnvironmentObject var viewModel: GameViewModel
    @State private var selectedSuspect: Character?
    @State private var motiveText = ""
    @State private var isSubmitting = false
    @State private var revealText = ""
    @State private var showingReveal = false
    @State private var errorMessage: String?

    private var canSubmit: Bool {
        selectedSuspect != nil &&
        !motiveText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !isSubmitting
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    headerSection
                    suspectSection
                    motiveSection

                    if let error = errorMessage {
                        errorView(error)
                    }

                    submitButton
                }
                .padding()
            }
            .navigationTitle("Make Accusation")
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        viewModel.cancelAccusation()
                    }
                    .disabled(isSubmitting)
                }
            }
            .sheet(isPresented: $showingReveal) {
                RevealView(revealText: revealText)
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "hand.point.right.fill")
                .font(.system(size: 48))
                .foregroundColor(.red)

            Text("Who committed the murder?")
                .font(.title2)
                .fontWeight(.bold)

            Text("Select a suspect and explain their motive. Be thorough - you only get one chance!")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical)
    }

    // MARK: - Suspect Selection

    private var suspectSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("The Accused")
                .font(.headline)

            if viewModel.availableSuspects.isEmpty {
                HStack {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundColor(.orange)
                    Text("You haven't met any suspects yet. Explore more locations first.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding()
                .background(Color.orange.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                ForEach(viewModel.availableSuspects) { suspect in
                    SuspectSelectionRow(
                        suspect: suspect,
                        isSelected: selectedSuspect?.id == suspect.id
                    ) {
                        selectedSuspect = suspect
                    }
                }
            }
        }
        .padding()
        .background(Color.secondaryBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Motive Input

    private var motiveSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("The Motive")
                .font(.headline)

            Text("Explain why you believe this person committed the murder. What evidence supports your theory?")
                .font(.caption)
                .foregroundColor(.secondary)

            TextEditor(text: $motiveText)
                .frame(minHeight: 120)
                .padding(8)
                .background(Color.systemBackground)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                )

            Text("\(motiveText.count) characters")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color.secondaryBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Error View

    private func errorView(_ message: String) -> some View {
        HStack {
            Image(systemName: "exclamationmark.triangle")
            Text(message)
        }
        .font(.subheadline)
        .foregroundColor(.red)
        .padding()
        .background(Color.red.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    // MARK: - Submit Button

    private var submitButton: some View {
        Button {
            submitAccusation()
        } label: {
            HStack {
                if isSubmitting {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: "checkmark.seal")
                }
                Text(isSubmitting ? "Revealing the truth..." : "Submit Accusation")
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding()
            .background(canSubmit ? Color.red : Color.gray)
            .foregroundColor(.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .disabled(!canSubmit)
    }

    // MARK: - Actions

    private func submitAccusation() {
        guard let suspect = selectedSuspect else { return }

        isSubmitting = true
        errorMessage = nil
        revealText = ""

        Task {
            do {
                let stream = viewModel.submitAccusation(
                    suspect: suspect,
                    motive: motiveText
                )

                for try await (text, _) in stream {
                    revealText += text
                    if !showingReveal && !revealText.isEmpty {
                        showingReveal = true
                    }
                }
            } catch {
                errorMessage = error.localizedDescription
                isSubmitting = false
            }
        }
    }
}

// MARK: - Suspect Selection Row

struct SuspectSelectionRow: View {
    @EnvironmentObject var viewModel: GameViewModel
    let suspect: Character
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                CharacterPortrait(
                    url: characterImageURL,
                    name: suspect.name,
                    size: 44,
                    accentColor: .red
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(suspect.name)
                        .font(.headline)
                        .foregroundColor(.primary)

                    Text(suspect.role)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundColor(isSelected ? .red : .secondary)
            }
            .padding()
            .background(isSelected ? Color.red.opacity(0.1) : Color.systemBackground)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? Color.red : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }

    private var characterImageURL: URL? {
        guard let mysteryId = viewModel.currentMystery?.manifest.id else { return nil }
        return MysteryLoader.shared.characterImageURL(mysteryId: mysteryId, characterId: suspect.id)
    }
}

// MARK: - Reveal View

struct RevealView: View {
    @EnvironmentObject var viewModel: GameViewModel
    let revealText: String

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    if let result = viewModel.gameState?.gameResult {
                        resultHeader(result)
                    }

                    Text(revealText)
                        .font(.body)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.secondaryBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .padding()
            }
            .navigationTitle("The Truth Revealed")
            .inlineNavigationTitle()
        }
        .interactiveDismissDisabled()
    }

    @ViewBuilder
    private func resultHeader(_ result: GameResult) -> some View {
        VStack(spacing: 16) {
            Image(systemName: result.isCorrect ? "checkmark.seal.fill" : "xmark.seal.fill")
                .font(.system(size: 64))
                .foregroundColor(result.isCorrect ? .green : .red)

            Text(result.isCorrect ? "Case Solved!" : "Case Unsolved")
                .font(.title)
                .fontWeight(.bold)

            HStack(spacing: 24) {
                VStack {
                    Image(systemName: result.suspectCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundColor(result.suspectCorrect ? .green : .red)
                    Text("Suspect")
                        .font(.caption)
                }

                VStack {
                    Image(systemName: result.motiveCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundColor(result.motiveCorrect ? .green : .red)
                    Text("Motive")
                        .font(.caption)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(result.isCorrect ? Color.green.opacity(0.1) : Color.red.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

#Preview {
    AccusationView()
        .environmentObject(GameViewModel())
}
