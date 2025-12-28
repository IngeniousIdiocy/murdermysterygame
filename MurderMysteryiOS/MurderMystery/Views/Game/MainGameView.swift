import SwiftUI

/// Main game view with scene and bottom tab bar
struct MainGameView: View {
    @EnvironmentObject var viewModel: GameViewModel
    @State private var selectedTab: GameTab = .scene
    @State private var selectedClue: Clue?
    @State private var showingExitConfirmation = false
    @State private var interrogatingCharacter: Character?

    enum GameTab {
        case scene, map, evidence, story, accuse
    }

    @State private var showingStory = false

    var body: some View {
        ZStack {
            // Background
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                // Main content area - either regular content or interrogation
                if let character = interrogatingCharacter {
                    InterrogationInlineView(character: character) {
                        withAnimation {
                            interrogatingCharacter = nil
                        }
                    }
                } else {
                    mainContent
                }

                // Bottom tab bar (hide during interrogation)
                if interrogatingCharacter == nil {
                    bottomTabBar
                }
            }

            // Menu button overlay (hide during interrogation)
            if interrogatingCharacter == nil {
                VStack {
                    HStack {
                        Spacer()
                        menuButton
                    }
                    Spacer()
                }
            }
        }
        .sheet(item: $selectedClue) { clue in
            ClueDetailSheet(clue: clue)
        }
        .sheet(isPresented: $showingStory) {
            NavigationStack {
                StoryView()
                    .navigationTitle("The Story")
                    .inlineNavigationTitle()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showingStory = false }
                        }
                    }
            }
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

    // MARK: - Main Content

    @ViewBuilder
    private var mainContent: some View {
        switch selectedTab {
        case .scene:
            SceneView(selectedCharacter: $interrogatingCharacter, selectedClue: $selectedClue)
        case .map:
            GameMapView {
                selectedTab = .scene
            }
        case .evidence:
            EvidenceView()
        case .story:
            StoryView()
        case .accuse:
            // Handled separately - triggers accusation flow
            Color.clear
                .onAppear {
                    viewModel.beginAccusation()
                }
        }
    }

    // MARK: - Bottom Tab Bar

    private var bottomTabBar: some View {
        HStack(spacing: 0) {
            // Map
            TabBarButton(
                icon: "map.fill",
                label: "MAP",
                isSelected: selectedTab == .map,
                color: .white
            ) {
                selectedTab = .map
            }

            // Evidence
            TabBarButton(
                icon: "doc.text.fill",
                label: "EVIDENCE",
                isSelected: selectedTab == .evidence,
                color: .white,
                badge: viewModel.discoveredClues.count
            ) {
                selectedTab = .evidence
            }

            // Story (returns to scene)
            TabBarButton(
                icon: "book.fill",
                label: "STORY",
                isSelected: selectedTab == .story || selectedTab == .scene,
                color: .white
            ) {
                selectedTab = .scene
            }

            // Accuse
            TabBarButton(
                icon: "scale.3d",
                label: "ACCUSE",
                isSelected: selectedTab == .accuse,
                color: Color(red: 0.79, green: 0.25, blue: 0.25) // Red/danger color
            ) {
                viewModel.beginAccusation()
            }
        }
        .padding(.vertical, 8)
        .padding(.bottom, 4)
        .background(Color(white: 0.1))
    }

    // MARK: - Menu Button

    private var menuButton: some View {
        Menu {
            Button {
                showingStory = true
            } label: {
                Label("Read Story", systemImage: "book")
            }

            Divider()

            Button(role: .destructive) {
                showingExitConfirmation = true
            } label: {
                Label("Exit Game", systemImage: "rectangle.portrait.and.arrow.right")
            }
        } label: {
            Image(systemName: "ellipsis.circle.fill")
                .font(.title2)
                .foregroundColor(.white.opacity(0.7))
                .padding(12)
        }
    }
}

// MARK: - Tab Bar Button

struct TabBarButton: View {
    let icon: String
    let label: String
    let isSelected: Bool
    let color: Color
    var badge: Int = 0
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: icon)
                        .font(.system(size: 20))

                    if badge > 0 {
                        Text("\(badge)")
                            .font(.caption2)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                            .padding(4)
                            .background(Color.red)
                            .clipShape(Circle())
                            .offset(x: 8, y: -4)
                    }
                }

                Text(label)
                    .font(.caption2)
                    .fontWeight(.medium)
            }
            .foregroundColor(isSelected ? color : .gray)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Clue Detail Sheet

struct ClueDetailSheet: View {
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
                            .aspectRatio(contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    // Clue details
                    VStack(alignment: .leading, spacing: 12) {
                        Text(clue.name)
                            .font(.title2)
                            .fontWeight(.bold)

                        Text(clue.type.capitalized)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.orange.opacity(0.2))
                            .foregroundColor(.orange)
                            .clipShape(Capsule())

                        Divider()

                        Text(extractDescription(from: clue.markdown))
                            .font(.body)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding()
            }
            .background(Color.black)
            .navigationTitle("Evidence")
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var clueImageURL: URL? {
        guard let mysteryId = viewModel.currentMystery?.manifest.id else { return nil }
        return MysteryLoader.shared.clueImageURL(mysteryId: mysteryId, clueId: clue.id)
    }

    private func extractDescription(from markdown: String) -> String {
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

// MARK: - Interrogation Inline View

struct InterrogationInlineView: View {
    @EnvironmentObject var viewModel: GameViewModel
    let character: Character
    let onClose: () -> Void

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
        GeometryReader { geometry in
            ZStack {
                // Character background image with gradient
                characterBackground(size: geometry.size)

                // Content overlay
                VStack(spacing: 0) {
                    // Header with character info and close button
                    headerBar

                    // Scrollable content area
                    ScrollViewReader { proxy in
                        ScrollView {
                            VStack(spacing: 16) {
                                // Push content down to show character image
                                Spacer()
                                    .frame(height: max(0, geometry.size.height * 0.25))

                                // Intro text (shown when no messages yet)
                                if messages.isEmpty && !isGenerating {
                                    introText
                                }

                                // Chat messages
                                ForEach(messages) { message in
                                    ChatBubble(message: message, characterName: character.name)
                                }

                                // Streaming response
                                if isGenerating && !streamingResponse.isEmpty {
                                    StreamingChatBubble(text: streamingResponse, characterName: character.name)
                                        .id("streaming")
                                }

                                // Typing indicator
                                if isGenerating && streamingResponse.isEmpty {
                                    TypingIndicator()
                                        .id("typing")
                                }

                                // Anchor for scrolling
                                Color.clear.frame(height: 1).id("bottom")
                            }
                            .padding(.horizontal, 16)
                        }
                        .onAppear {
                            scrollProxy = proxy
                        }
                        .onChange(of: messages.count) { scrollToBottom() }
                        .onChange(of: streamingResponse) { scrollToBottom() }
                    }

                    // Error message
                    if let error = errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.red)
                            .padding(.horizontal)
                            .padding(.bottom, 4)
                    }

                    // Input area
                    inputBar
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { startSession() }
        .onDisappear { viewModel.endInterrogation() }
    }

    // MARK: - Background

    @ViewBuilder
    private func characterBackground(size: CGSize) -> some View {
        ZStack {
            Color.black

            // Character image - centered vertically in upper portion
            if let imageURL = characterImageURL {
                VStack {
                    Spacer()
                        .frame(height: 60) // Space for header

                    MysteryImage(url: imageURL, placeholderIcon: "person.fill", placeholderText: nil)
                        .aspectRatio(contentMode: .fit)
                        .frame(maxHeight: size.height * 0.45)

                    Spacer()
                }
            }

            // Gradient overlay from bottom
            VStack {
                Spacer()
                LinearGradient(
                    colors: [
                        .clear,
                        .black.opacity(0.6),
                        .black.opacity(0.95),
                        .black
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: size.height * 0.6)
            }
        }
    }

    // MARK: - Header Bar

    private var headerBar: some View {
        HStack(alignment: .center, spacing: 12) {
            // Character portrait thumbnail
            CharacterPortrait(
                url: characterImageURL,
                name: character.name,
                size: 44,
                accentColor: .white
            )

            // Name and role
            VStack(alignment: .leading, spacing: 2) {
                Text(character.name)
                    .font(.headline)
                    .foregroundColor(.white)
                Text(character.role)
                    .font(.caption)
                    .foregroundColor(.gray)
            }

            Spacer()

            // Close button
            Button {
                onClose()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .foregroundColor(.white.opacity(0.7))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.black.opacity(0.6))
    }

    // MARK: - Intro Text

    private var introText: some View {
        VStack(spacing: 8) {
            Text("You approach ")
                .foregroundColor(.white.opacity(0.9)) +
            Text(character.name)
                .fontWeight(.bold)
                .foregroundColor(.white) +
            Text(", \(character.role.lowercased()).")
                .foregroundColor(.white.opacity(0.9))

            Text("What would you like to ask?")
                .foregroundColor(.gray)
        }
        .font(.body)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 32)
        .padding(.vertical, 20)
    }

    // MARK: - Input Bar

    private var inputBar: some View {
        VStack(spacing: 8) {
            // Questions remaining
            if let remaining = viewModel.questionsRemaining(for: character.id) {
                Text(remaining > 0 ? "\(remaining) questions remaining" : "No questions remaining")
                    .font(.caption)
                    .foregroundColor(remaining > 0 ? .gray : .red)
            }

            // Input field and send button
            HStack(spacing: 12) {
                TextField("Ask a question...", text: $messageText, axis: .vertical)
                    .textFieldStyle(.plain)
                    .foregroundColor(.white)
                    .padding(12)
                    .background(Color.white.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .lineLimit(1...3)
                    .disabled(!viewModel.canAskQuestion(for: character.id))

                Button {
                    sendMessage()
                } label: {
                    Text("Ask")
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(canSendMessage ? .black : .gray)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(canSendMessage ? Color(red: 0.79, green: 0.64, blue: 0.15) : Color.gray.opacity(0.3))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .disabled(!canSendMessage)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.black.opacity(0.9))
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
                let stream = viewModel.sendInterrogationMessage(to: character.id, message: text)
                for try await chunk in stream {
                    streamingResponse += chunk
                }
                viewModel.addAssistantMessage(for: character.id, content: streamingResponse)
                streamingResponse = ""
            } catch {
                errorMessage = error.localizedDescription
            }
            isGenerating = false
        }
    }

    private func scrollToBottom() {
        withAnimation(.easeOut(duration: 0.2)) {
            if isGenerating && !streamingResponse.isEmpty {
                scrollProxy?.scrollTo("streaming", anchor: .bottom)
            } else if isGenerating {
                scrollProxy?.scrollTo("typing", anchor: .bottom)
            } else {
                scrollProxy?.scrollTo("bottom", anchor: .bottom)
            }
        }
    }

    private var characterImageURL: URL? {
        guard let mysteryId = viewModel.currentMystery?.manifest.id else { return nil }
        return MysteryLoader.shared.characterImageURL(mysteryId: mysteryId, characterId: character.id)
    }
}

// MARK: - Chat Bubble

struct ChatBubble: View {
    let message: ChatMessage
    let characterName: String

    var body: some View {
        HStack {
            if message.role == .user { Spacer(minLength: 60) }

            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 4) {
                if message.role == .assistant {
                    Text(characterName)
                        .font(.caption)
                        .foregroundColor(.gray)
                }

                Text(message.content)
                    .padding(12)
                    .background(message.role == .user ? Color(red: 0.79, green: 0.64, blue: 0.15) : Color.white.opacity(0.15))
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }

            if message.role == .assistant { Spacer(minLength: 60) }
        }
    }
}

// MARK: - Streaming Chat Bubble

struct StreamingChatBubble: View {
    let text: String
    let characterName: String

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(characterName)
                    .font(.caption)
                    .foregroundColor(.gray)

                Text(text)
                    .padding(12)
                    .background(Color.white.opacity(0.15))
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            Spacer(minLength: 60)
        }
    }
}
