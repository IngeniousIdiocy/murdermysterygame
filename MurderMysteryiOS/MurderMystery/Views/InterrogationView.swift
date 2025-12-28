import SwiftUI

struct InterrogationView: View {
    @EnvironmentObject var viewModel: GameViewModel
    let character: Character
    @Binding var navigationPath: NavigationPath

    @State private var messageText = ""
    @State private var isGenerating = false
    @State private var streamingResponse = ""
    @State private var errorMessage: String?
    @State private var scrollProxy: ScrollViewProxy?

    private var messages: [ChatMessage] {
        viewModel.conversationHistory(for: character.id)
    }

    private var canSendMessage: Bool {
        !messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !isGenerating &&
        viewModel.canAskQuestion(for: character.id)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Chat messages
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 16) {
                        characterHeader

                        ForEach(messages) { message in
                            MessageBubble(message: message, characterName: character.name)
                        }

                        if isGenerating && !streamingResponse.isEmpty {
                            StreamingBubble(
                                text: streamingResponse,
                                characterName: character.name
                            )
                            .id("streaming")
                        }

                        if isGenerating && streamingResponse.isEmpty {
                            TypingIndicator()
                                .id("typing")
                        }

                        Color.clear
                            .frame(height: 1)
                            .id("bottom")
                    }
                    .padding()
                }
                .onAppear {
                    scrollProxy = proxy
                    scrollToBottom()
                }
                .onChange(of: messages.count) {
                    scrollToBottom()
                }
                .onChange(of: streamingResponse) {
                    scrollToBottom()
                }
            }

            // Error message
            if let error = errorMessage {
                HStack {
                    Image(systemName: "exclamationmark.triangle")
                    Text(error)
                }
                .font(.caption)
                .foregroundColor(.red)
                .padding(.horizontal)
            }

            // Questions remaining indicator
            if let remaining = viewModel.questionsRemaining(for: character.id) {
                HStack {
                    Image(systemName: remaining > 0 ? "questionmark.circle" : "xmark.circle")
                    Text(remaining > 0 ? "\(remaining) questions remaining" : "No questions remaining")
                }
                .font(.caption)
                .foregroundColor(remaining > 0 ? .secondary : .red)
                .padding(.vertical, 8)
            }

            Divider()

            // Input area
            inputArea
        }
        .navigationTitle(character.name)
        .inlineNavigationTitle()
        .onAppear {
            startSession()
        }
        .onDisappear {
            viewModel.endInterrogation()
        }
    }

    // MARK: - Character Header

    private var characterHeader: some View {
        VStack(spacing: 12) {
            CharacterPortrait(
                url: characterImageURL,
                name: character.name,
                size: 80,
                accentColor: .accentColor
            )

            VStack(spacing: 4) {
                Text(character.name)
                    .font(.headline)

                Text(character.role)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            if messages.isEmpty {
                Text("Ask questions to learn what \(character.name.components(separatedBy: " ").first ?? "they") knows about the murder.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
        }
        .padding(.vertical)
    }

    private var characterImageURL: URL? {
        guard let mysteryId = viewModel.currentMystery?.manifest.id else { return nil }
        return MysteryLoader.shared.characterImageURL(mysteryId: mysteryId, characterId: character.id)
    }

    // MARK: - Input Area

    private var inputArea: some View {
        HStack(alignment: .bottom, spacing: 12) {
            TextField("Ask a question...", text: $messageText, axis: .vertical)
                .textFieldStyle(.plain)
                .padding(12)
                .background(Color.secondaryBackground)
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .lineLimit(1...5)
                .disabled(!viewModel.canAskQuestion(for: character.id))

            Button {
                sendMessage()
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title)
                    .foregroundColor(canSendMessage ? .accentColor : .gray)
            }
            .disabled(!canSendMessage)
        }
        .padding()
    }

    // MARK: - Actions

    private func startSession() {
        do {
            try viewModel.startInterrogation(character: character)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func sendMessage() {
        let text = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        messageText = ""
        errorMessage = nil
        isGenerating = true
        streamingResponse = ""

        Task {
            do {
                let stream = viewModel.sendInterrogationMessage(
                    to: character.id,
                    message: text
                )

                for try await chunk in stream {
                    streamingResponse += chunk
                }

                // Save the complete response
                viewModel.addAssistantMessage(
                    for: character.id,
                    content: streamingResponse
                )

                streamingResponse = ""
            } catch {
                errorMessage = error.localizedDescription
            }

            isGenerating = false
        }
    }

    private func scrollToBottom() {
        withAnimation(.easeOut(duration: 0.2)) {
            if isGenerating {
                scrollProxy?.scrollTo("streaming", anchor: .bottom)
            } else {
                scrollProxy?.scrollTo("bottom", anchor: .bottom)
            }
        }
    }
}

// MARK: - Message Bubble

struct MessageBubble: View {
    let message: ChatMessage
    let characterName: String

    var body: some View {
        HStack {
            if message.role == .user {
                Spacer(minLength: 60)
            }

            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 4) {
                if message.role == .assistant {
                    Text(characterName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Text(message.content)
                    .padding(12)
                    .background(message.role == .user ? Color.accentColor : Color.secondaryBackground)
                    .foregroundColor(message.role == .user ? .white : .primary)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }

            if message.role == .assistant {
                Spacer(minLength: 60)
            }
        }
    }
}

// MARK: - Streaming Bubble

struct StreamingBubble: View {
    let text: String
    let characterName: String

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(characterName)
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text(text)
                    .padding(12)
                    .background(Color.secondaryBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }

            Spacer(minLength: 60)
        }
    }
}

// MARK: - Typing Indicator

struct TypingIndicator: View {
    @State private var animating = false

    var body: some View {
        HStack {
            HStack(spacing: 4) {
                ForEach(0..<3) { index in
                    Circle()
                        .fill(Color.secondary)
                        .frame(width: 8, height: 8)
                        .opacity(animating ? 1 : 0.3)
                        .animation(
                            .easeInOut(duration: 0.5)
                            .repeatForever()
                            .delay(Double(index) * 0.15),
                            value: animating
                        )
                }
            }
            .padding(12)
            .background(Color.secondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16))

            Spacer()
        }
        .onAppear {
            animating = true
        }
    }
}

// MARK: - Preview

#Preview {
    @Previewable @State var path = NavigationPath()
    NavigationStack(path: $path) {
        InterrogationView(
            character: Character(
                id: "test",
                name: "Lady Margaret",
                role: "The Widow",
                locationId: "library",
                isHelper: false,
                isSuspect: true,
                markdown: "Test character",
                placeholderDescription: nil
            ),
            navigationPath: $path
        )
        .environmentObject(GameViewModel())
    }
}
