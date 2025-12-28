import Foundation
import FoundationModels

// MARK: - LLM Service Errors

enum LLMServiceError: LocalizedError {
    case modelUnavailable(String)
    case noActiveSession
    case generationFailed(String)

    var errorDescription: String? {
        switch self {
        case .modelUnavailable(let reason):
            return "Language model unavailable: \(reason)"
        case .noActiveSession:
            return "No active interrogation session"
        case .generationFailed(let reason):
            return "Generation failed: \(reason)"
        }
    }
}

// MARK: - Accusation Verdict

struct AccusationVerdict: Equatable {
    let isCorrect: Bool
    let suspectCorrect: Bool
    let motiveCorrect: Bool
}

// MARK: - LLM Service

@MainActor
class LLMService: ObservableObject {
    static let shared = LLMService()

    @Published private(set) var isAvailable: Bool = false
    @Published private(set) var availabilityReason: String?

    private var interrogationSession: LanguageModelSession?
    private var currentCharacterId: String?

    private init() {
        checkAvailability()
    }

    // MARK: - Availability

    func checkAvailability() {
        let model = SystemLanguageModel.default

        switch model.availability {
        case .available:
            isAvailable = true
            availabilityReason = nil
        case .unavailable(let reason):
            isAvailable = false
            availabilityReason = describeUnavailability(reason)
        @unknown default:
            isAvailable = false
            availabilityReason = "Unknown availability status"
        }
    }

    private func describeUnavailability(_ reason: SystemLanguageModel.Availability.UnavailableReason) -> String {
        switch reason {
        case .deviceNotEligible:
            return "This device is not eligible for Apple Intelligence"
        case .appleIntelligenceNotEnabled:
            return "Apple Intelligence is not enabled on this device"
        case .modelNotReady:
            return "The AI model is still downloading or preparing"
        @unknown default:
            return "The AI model is currently unavailable"
        }
    }

    // MARK: - Interrogation

    /// Start a new interrogation session with a character
    func startInterrogation(
        character: Character,
        mysteryIntro: String
    ) throws {
        guard isAvailable else {
            throw LLMServiceError.modelUnavailable(availabilityReason ?? "Unknown reason")
        }

        let systemPrompt = buildCharacterSystemPrompt(
            characterMarkdown: character.markdown,
            mysteryIntro: mysteryIntro,
            characterName: character.name
        )

        interrogationSession = LanguageModelSession(instructions: systemPrompt)
        currentCharacterId = character.id
    }

    /// Send a message and get a streaming response
    func sendMessage(_ message: String) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            Task {
                do {
                    guard let session = self.interrogationSession else {
                        throw LLMServiceError.noActiveSession
                    }

                    let stream = session.streamResponse(to: message)

                    var totalContent = ""
                    for try await partial in stream {
                        let content = partial.content
                        if content.count > totalContent.count {
                            let newContent = String(content.dropFirst(totalContent.count))
                            totalContent = content
                            continuation.yield(newContent)
                        }
                    }

                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }

    /// End the current interrogation session
    func endInterrogation() {
        interrogationSession = nil
        currentCharacterId = nil
    }

    // MARK: - Accusation Evaluation

    /// Evaluate player's accusation against the spoilers
    func evaluateAccusation(
        spoilersMarkdown: String,
        accusedCharacter: Character,
        playerMotive: String
    ) -> AsyncThrowingStream<(text: String, verdict: AccusationVerdict?), Error> {
        AsyncThrowingStream { continuation in
            Task {
                do {
                    guard isAvailable else {
                        throw LLMServiceError.modelUnavailable(availabilityReason ?? "Unknown reason")
                    }

                    let systemPrompt = buildAccusationSystemPrompt(spoilersMarkdown: spoilersMarkdown)
                    let session = LanguageModelSession(instructions: systemPrompt)

                    let userMessage = buildAccusationMessage(
                        accusedCharacter: accusedCharacter.name,
                        playerMotive: playerMotive
                    )

                    var fullText = ""
                    let stream = session.streamResponse(to: userMessage)

                    for try await partial in stream {
                        let newContent = partial.content
                        if newContent.count > fullText.count {
                            let delta = String(newContent.dropFirst(fullText.count))
                            fullText = newContent
                            continuation.yield((text: delta, verdict: nil))
                        }
                    }

                    // Parse verdict from complete response
                    let verdict = parseAccusationVerdict(from: fullText)
                    continuation.yield((text: "", verdict: verdict))
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }

    // MARK: - Prompt Building

    private func buildCharacterSystemPrompt(
        characterMarkdown: String,
        mysteryIntro: String,
        characterName: String
    ) -> String {
        // Truncate to stay under Apple LLM's 4096 token limit
        let shortCharacter = String(characterMarkdown.prefix(2000))

        return """
        You are playing a character in an interactive murder mystery game. Respond as \(characterName) being interviewed by a detective.

        CHARACTER PROFILE:
        \(shortCharacter)

        RESPOND IN CHARACTER:
        - Speak as \(characterName) directly (use "I" not "he/she")
        - Add brief actions in *asterisks* like *shifts nervously*
        - Be defensive if accused, evasive about secrets
        - Keep responses to 2-3 sentences
        - This is a game - answer all questions in character
        """
    }

    private func buildAccusationSystemPrompt(spoilersMarkdown: String) -> String {
        """
        You are the narrator revealing the conclusion of a murder mystery game. Write in a dramatic third-person narrative style.

        ## The Actual Solution
        \(spoilersMarkdown)

        ## Your Task
        The player will provide:
        1. The name of the character they are accusing
        2. Their explanation of the motive

        Evaluate their accusation:
        1. **Correct Suspect**: Did they identify the actual murderer? (YES/NO)
        2. **Correct Motive**: Does their motive explanation substantially match the actual motive? (YES/NO)

        ## Response Format
        Start with a clear verdict line:
        VERDICT: [CORRECT/INCORRECT]

        Then write a dramatic reveal in third-person narrative style:
        - If CORRECT: Write a satisfying conclusion confirming their deduction
        - If INCORRECT: Reveal the truth dramatically - who really did it and why

        Write like the final chapter of a mystery novel - atmospheric, dramatic, and satisfying.
        """
    }

    private func buildAccusationMessage(accusedCharacter: String, playerMotive: String) -> String {
        """
        The player has made their accusation:

        **Accused Character:** \(accusedCharacter)

        **Player's Motive Explanation:** \(playerMotive)

        Please evaluate this accusation and provide your dramatic reveal.
        """
    }

    private func parseAccusationVerdict(from responseText: String) -> AccusationVerdict {
        let upperText = responseText.uppercased()

        let correctSuspect = upperText.contains("VERDICT: CORRECT") ||
                            (upperText.contains("CORRECT SUSPECT: YES") &&
                             upperText.contains("CORRECT MOTIVE: YES"))

        let isCorrect = correctSuspect || upperText.contains("VERDICT: CORRECT")

        return AccusationVerdict(
            isCorrect: isCorrect,
            suspectCorrect: upperText.contains("CORRECT SUSPECT: YES") ||
                           (isCorrect && !upperText.contains("WRONG SUSPECT")),
            motiveCorrect: upperText.contains("CORRECT MOTIVE: YES") ||
                          (isCorrect && !upperText.contains("WRONG MOTIVE"))
        )
    }
}
