import Foundation
import SwiftUI

@MainActor
class GameViewModel: ObservableObject {
    // MARK: - Published State

    @Published var appState: AppState = .mysterySelection
    @Published var availableMysteries: [MysteryManifest] = []
    @Published var currentMystery: LoadedMystery?
    @Published var gameState: GameState?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    // Services
    private let mysteryLoader = MysteryLoader.shared
    private let llmService = LLMService.shared

    // MARK: - Computed Properties

    var currentLocation: Location? {
        guard let gameState = gameState,
              let mystery = currentMystery else { return nil }
        return mystery.location(withId: gameState.currentLocationId)
    }

    var currentLocationCharacters: [Character] {
        guard let gameState = gameState,
              let mystery = currentMystery else { return [] }
        return mystery.characters(atLocation: gameState.currentLocationId)
    }

    var currentLocationClues: [Clue] {
        guard let gameState = gameState,
              let mystery = currentMystery else { return [] }
        return mystery.clues(atLocation: gameState.currentLocationId)
    }

    var discoveredClues: [Clue] {
        guard let gameState = gameState,
              let mystery = currentMystery else { return [] }
        return mystery.clues.filter { gameState.discoveredClueIds.contains($0.id) }
    }

    var discoveredCharacters: [Character] {
        guard let gameState = gameState,
              let mystery = currentMystery else { return [] }
        return mystery.characters.filter { gameState.discoveredCharacterIds.contains($0.id) }
    }

    var availableSuspects: [Character] {
        discoveredCharacters.filter { $0.isSuspect }
    }

    var connectedLocations: [Location] {
        guard let current = currentLocation,
              let mystery = currentMystery else { return [] }
        return current.connections.compactMap { mystery.location(withId: $0) }
    }

    var llmAvailable: Bool {
        llmService.isAvailable
    }

    var llmUnavailableReason: String? {
        llmService.availabilityReason
    }

    // MARK: - Initialization

    /// Set to true during development to always start fresh
    private static let clearSaveOnLaunch = true

    init() {
        if Self.clearSaveOnLaunch {
            print("[GameViewModel] Debug: Clearing saved game state on launch")
            GameState.clearSave()
        }
        loadAvailableMysteries()
        restoreSavedGame()
    }

    // MARK: - Mystery Selection

    func loadAvailableMysteries() {
        availableMysteries = mysteryLoader.availableMysteries()
    }

    func startNewGame(mysteryId: String, mode: GameMode) {
        isLoading = true
        errorMessage = nil

        do {
            let mystery = try mysteryLoader.loadMystery(mysteryId: mysteryId)
            currentMystery = mystery

            gameState = GameState(
                mysteryId: mysteryId,
                startingLocation: mystery.manifest.startingLocation,
                gameMode: mode
            )

            // Discover characters at starting location
            for character in mystery.characters(atLocation: mystery.manifest.startingLocation) {
                gameState?.discoverCharacter(character.id)
            }

            gameState?.save()
            appState = .playing
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func restoreSavedGame() {
        guard let savedState = GameState.load() else { return }

        do {
            let mystery = try mysteryLoader.loadMystery(mysteryId: savedState.mysteryId)
            currentMystery = mystery
            gameState = savedState

            if savedState.gameResult != nil {
                appState = .gameOver
            } else {
                appState = .playing
            }
        } catch {
            // Saved game references a mystery that no longer exists
            GameState.clearSave()
        }
    }

    // MARK: - Navigation

    func navigateTo(locationId: String) {
        guard var state = gameState,
              let mystery = currentMystery,
              let location = mystery.location(withId: locationId) else { return }

        // Verify connection exists
        guard let current = mystery.location(withId: state.currentLocationId),
              current.connections.contains(locationId) else { return }

        state.currentLocationId = locationId

        // Discover characters at new location
        for character in mystery.characters(atLocation: locationId) {
            state.discoverCharacter(character.id)
        }

        gameState = state
        gameState?.save()
    }

    // MARK: - Clue Discovery

    func discoverClue(_ clueId: String) {
        guard var state = gameState else { return }
        state.discoverClue(clueId)
        gameState = state
        gameState?.save()
    }

    func examineLocation() {
        guard var state = gameState else { return }

        let cluesHere = currentLocationClues
        for clue in cluesHere {
            state.discoverClue(clue.id)
        }

        state.markLocationExamined(state.currentLocationId)
        gameState = state
        gameState?.save()
    }

    func hasExaminedCurrentLocation() -> Bool {
        guard let state = gameState else { return false }
        return state.examinedLocationIds.contains(state.currentLocationId)
    }

    func undiscoveredCluesAtCurrentLocation() -> Int {
        guard let state = gameState else { return 0 }
        return currentLocationClues.filter { !state.discoveredClueIds.contains($0.id) }.count
    }

    // MARK: - Interrogation

    func conversationHistory(for characterId: String) -> [ChatMessage] {
        gameState?.conversationHistories[characterId] ?? []
    }

    func startInterrogation(character: Character) throws {
        guard let mystery = currentMystery else { return }

        try llmService.startInterrogation(
            character: character,
            mysteryIntro: mystery.intro
        )
    }

    func sendInterrogationMessage(
        to characterId: String,
        message: String
    ) -> AsyncThrowingStream<String, Error> {
        guard var state = gameState else {
            return AsyncThrowingStream { $0.finish(throwing: LLMServiceError.noActiveSession) }
        }

        // Add user message to history
        let userMessage = ChatMessage(role: .user, content: message)
        state.addMessage(for: characterId, message: userMessage)
        state.incrementQuestions(for: characterId)
        gameState = state
        gameState?.save()

        // Session maintains its own context, no need to pass history
        return llmService.sendMessage(message)
    }

    func addAssistantMessage(for characterId: String, content: String) {
        guard var state = gameState else { return }

        let message = ChatMessage(role: .assistant, content: content)
        state.addMessage(for: characterId, message: message)
        gameState = state
        gameState?.save()
    }

    func endInterrogation() {
        llmService.endInterrogation()
    }

    func canAskQuestion(for characterId: String) -> Bool {
        gameState?.canAskQuestion(for: characterId) ?? false
    }

    func questionsRemaining(for characterId: String) -> Int? {
        gameState?.questionsRemaining(for: characterId)
    }

    // MARK: - Accusation

    func beginAccusation() {
        appState = .accusation
    }

    func cancelAccusation() {
        appState = .playing
    }

    func submitAccusation(
        suspect: Character,
        motive: String
    ) -> AsyncThrowingStream<(text: String, verdict: AccusationVerdict?), Error> {
        AsyncThrowingStream { continuation in
            Task {
                do {
                    guard let state = self.gameState else {
                        throw LLMServiceError.noActiveSession
                    }

                    let spoilers = try self.mysteryLoader.loadSpoilers(mysteryId: state.mysteryId)

                    let stream = self.llmService.evaluateAccusation(
                        spoilersMarkdown: spoilers,
                        accusedCharacter: suspect,
                        playerMotive: motive
                    )

                    var fullNarrative = ""
                    var finalVerdict: AccusationVerdict?

                    for try await (text, verdict) in stream {
                        fullNarrative += text
                        continuation.yield((text: text, verdict: verdict))

                        if let v = verdict {
                            finalVerdict = v
                        }
                    }

                    // Save game result
                    if let verdict = finalVerdict {
                        self.completeGame(
                            suspect: suspect,
                            motive: motive,
                            verdict: verdict,
                            narrative: fullNarrative
                        )
                    }

                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }

    private func completeGame(
        suspect: Character,
        motive: String,
        verdict: AccusationVerdict,
        narrative: String
    ) {
        guard var state = gameState else { return }

        state.gameResult = GameResult(
            isCorrect: verdict.isCorrect,
            suspectCorrect: verdict.suspectCorrect,
            motiveCorrect: verdict.motiveCorrect,
            accusedCharacterId: suspect.id,
            accusedCharacterName: suspect.name,
            playerMotive: motive,
            narrativeReveal: narrative
        )
        state.completedAt = Date()

        gameState = state
        gameState?.save()
        appState = .gameOver
    }

    // MARK: - Game Management

    func returnToMenu() {
        GameState.clearSave()
        gameState = nil
        currentMystery = nil
        mysteryLoader.clearCache()
        appState = .mysterySelection
    }

    func playAgain() {
        guard let mystery = currentMystery,
              let mode = gameState?.gameMode else {
            returnToMenu()
            return
        }

        GameState.clearSave()
        startNewGame(mysteryId: mystery.manifest.id, mode: mode)
    }
}
