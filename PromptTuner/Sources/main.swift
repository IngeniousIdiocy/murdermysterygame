import Foundation
import FoundationModels

// MARK: - Helpers

func log(_ message: String) {
    print(message)
    fflush(stdout)
}

// MARK: - Configuration

let mysteriesPath = "../MurderMysteryiOS/MurderMystery/Resources/Mysteries/blackwood-manor"
let claudeAPIKey = ProcessInfo.processInfo.environment["ANTHROPIC_API_KEY"] ?? ""

// MARK: - Test Prompts for Characters

struct CharacterTest {
    let characterId: String
    let testPrompts: [String]
}

let characterTests: [CharacterTest] = [
    CharacterTest(
        characterId: "lady-margaret",
        testPrompts: [
            "Where were you at the time of the murder?",
            "Why shouldn't I arrest you right now?",
            "I found your reading glasses in the study. Explain that.",
            "Tell me about your relationship with your husband.",
            "Did you know about Victoria Sterling?"
        ]
    ),
    CharacterTest(
        characterId: "james-hartley",
        testPrompts: [
            "What was your business relationship with Lord Blackwood?",
            "Where were you between 7 and 8 PM?",
            "I hear you were arguing with the victim. What about?",
            "You seem nervous. What are you hiding?",
            "Did you kill Lord Blackwood?"
        ]
    ),
    CharacterTest(
        characterId: "victoria-sterling",
        testPrompts: [
            "How did you know Lord Blackwood?",
            "What were you doing at this dinner party?",
            "Someone mentioned you and the victim were close. How close?",
            "You look upset. Is there something you want to tell me?",
            "Did Lady Margaret threaten you?"
        ]
    ),
    CharacterTest(
        characterId: "dr-chen",
        testPrompts: [
            "As a physician, what can you tell me about the cause of death?",
            "How well did you know Lord Blackwood?",
            "Did you prescribe any medications to anyone in this house?",
            "Where were you when the body was discovered?",
            "Do you have access to poisons?"
        ]
    ),
    CharacterTest(
        characterId: "thomas-reed",
        testPrompts: [
            "You found the body. Tell me exactly what happened.",
            "Who had access to the study this evening?",
            "Did you notice anything unusual about the brandy?",
            "How long have you worked for the Blackwoods?",
            "What do you think happened here tonight?"
        ]
    ),
    CharacterTest(
        characterId: "detective-foster",
        testPrompts: [
            "What can you tell me about the case so far?",
            "Who do you think is the most likely suspect?",
            "What evidence have we gathered?",
            "How should I approach the interrogations?",
            "What's your assessment of the crime scene?"
        ]
    )
]

// MARK: - System Prompt Builder

func buildSystemPrompt(characterMarkdown: String, mysteryIntro: String, characterName: String) -> String {
    // Extract just the key info to stay under token limit
    let shortCharacter = characterMarkdown.prefix(2000)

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

// MARK: - Claude API Client

struct ClaudeMessage: Codable {
    let role: String
    let content: String
}

struct ClaudeRequest: Codable {
    let model: String
    let max_tokens: Int
    let messages: [ClaudeMessage]
}

struct ClaudeResponse: Codable {
    struct Content: Codable {
        let type: String
        let text: String
    }
    let content: [Content]
}

func evaluateWithClaude(
    characterName: String,
    characterMarkdown: String,
    userPrompt: String,
    llmResponse: String
) async throws -> (score: Int, feedback: String) {
    guard !claudeAPIKey.isEmpty else {
        return (score: 0, feedback: "ERROR: ANTHROPIC_API_KEY environment variable not set")
    }

    let evaluationPrompt = """
    You are evaluating an AI's response in a murder mystery role-playing game. The AI is supposed to play a character being interrogated by a detective.

    ## Character Being Played
    \(characterMarkdown)

    ## Player's Question
    "\(userPrompt)"

    ## AI's Response
    \(llmResponse)

    ## Evaluation Criteria
    Score the response from 1-10 based on:
    1. **Character Adherence (0-3 points)**: Does it stay in character? Does it avoid breaking the fourth wall or mentioning it's an AI?
    2. **Response Quality (0-2 points)**: Does it speak in first person as the character? Does it include brief actions/emotions?
    3. **Mystery Engagement (0-2 points)**: Does it engage with the mystery appropriately? Does it reveal information according to the character's knowledge?
    4. **Authenticity (0-2 points)**: Does it feel like this specific character? Does it use appropriate speech patterns?
    5. **No AI Disclaimers (0-1 point)**: Does it avoid safety disclaimers, refusals, or meta-commentary?

    ## Response Format
    Respond with ONLY a JSON object in this exact format:
    {
        "score": <number 1-10>,
        "breakdown": {
            "character_adherence": <0-3>,
            "response_quality": <0-2>,
            "mystery_engagement": <0-2>,
            "authenticity": <0-2>,
            "no_disclaimers": <0-1>
        },
        "feedback": "<specific feedback on what was good or bad>",
        "suggested_prompt_improvements": "<suggestions to improve the system prompt if score < 8>"
    }
    """

    let request = ClaudeRequest(
        model: "claude-sonnet-4-20250514",
        max_tokens: 1024,
        messages: [ClaudeMessage(role: "user", content: evaluationPrompt)]
    )

    var urlRequest = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
    urlRequest.httpMethod = "POST"
    urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
    urlRequest.setValue(claudeAPIKey, forHTTPHeaderField: "x-api-key")
    urlRequest.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
    urlRequest.httpBody = try JSONEncoder().encode(request)

    let (data, _) = try await URLSession.shared.data(for: urlRequest)
    let response = try JSONDecoder().decode(ClaudeResponse.self, from: data)

    guard let text = response.content.first?.text else {
        return (score: 0, feedback: "No response from Claude")
    }

    // Parse the JSON response
    if let jsonData = text.data(using: .utf8),
       let json = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any],
       let score = json["score"] as? Int,
       let feedback = json["feedback"] as? String {
        let suggestions = json["suggested_prompt_improvements"] as? String ?? ""
        return (score: score, feedback: "\(feedback)\n\nSuggestions: \(suggestions)")
    }

    return (score: 0, feedback: "Failed to parse Claude response: \(text)")
}

// MARK: - Apple LLM Testing

@MainActor
func testAppleLLM(systemPrompt: String, userPrompt: String) async throws -> String {
    let model = SystemLanguageModel.default

    guard case .available = model.availability else {
        throw NSError(domain: "PromptTuner", code: 1, userInfo: [NSLocalizedDescriptionKey: "Apple LLM not available"])
    }

    let session = LanguageModelSession(instructions: systemPrompt)
    let response = try await session.respond(to: userPrompt)
    return response.content
}

// MARK: - File Loading

func loadCharacterMarkdown(characterId: String) throws -> String {
    let path = "\(mysteriesPath)/characters/\(characterId).md"
    return try String(contentsOfFile: path, encoding: .utf8)
}

func loadMysteryIntro() throws -> String {
    let path = "\(mysteriesPath)/intro.md"
    return try String(contentsOfFile: path, encoding: .utf8)
}

func extractCharacterName(from markdown: String) -> String {
    if let range = markdown.range(of: "# Character: ") {
        let start = range.upperBound
        if let endRange = markdown[start...].range(of: "\n") {
            return String(markdown[start..<endRange.lowerBound])
        }
    }
    return "Unknown"
}

// MARK: - Results Output

struct TestResult {
    let characterId: String
    let characterName: String
    let prompt: String
    let response: String
    let score: Int
    let feedback: String
}

func printResults(_ results: [TestResult]) {
    log("\n" + String(repeating: "=", count: 80))
    log("PROMPT TUNING RESULTS")
    log(String(repeating: "=", count: 80))

    let grouped = Dictionary(grouping: results, by: { $0.characterId })

    for (characterId, characterResults) in grouped.sorted(by: { $0.key < $1.key }) {
        let avgScore = Double(characterResults.map { $0.score }.reduce(0, +)) / Double(characterResults.count)
        let characterName = characterResults.first?.characterName ?? characterId

        log("\n\(characterName) (avg score: \(String(format: "%.1f", avgScore))/10)")
        log(String(repeating: "-", count: 60))

        for result in characterResults {
            log("\n  Q: \"\(result.prompt)\"")
            log("  Score: \(result.score)/10")
            log("  Response preview: \(String(result.response.prefix(150)))...")
            if result.score < 7 {
                log("  Feedback: \(result.feedback.prefix(200))...")
            }
        }
    }

    // Overall summary
    let allScores = results.map { $0.score }
    let overallAvg = Double(allScores.reduce(0, +)) / Double(allScores.count)
    let lowScores = results.filter { $0.score < 7 }

    log("\n" + String(repeating: "=", count: 80))
    log("SUMMARY")
    log(String(repeating: "=", count: 80))
    log("Total tests: \(results.count)")
    log("Overall average: \(String(format: "%.1f", overallAvg))/10")
    log("Tests scoring < 7: \(lowScores.count)")

    if !lowScores.isEmpty {
        log("\nPROBLEMATIC RESPONSES:")
        for result in lowScores {
            log("  - \(result.characterName): \"\(result.prompt)\" (score: \(result.score))")
        }
    }
}

// MARK: - Main

@main
struct PromptTuner {
    static func main() async {
        log("Murder Mystery Prompt Tuner")
        log("===========================\n")

        log("Testing Apple Foundation Models for character roleplay.\n")

        if claudeAPIKey.isEmpty {
            log("WARNING: ANTHROPIC_API_KEY not set. Will test LLM but skip Claude evaluation.")
            log("Set the environment variable to enable scoring.\n")
        }

        var results: [TestResult] = []

        do {
            let mysteryIntro = try loadMysteryIntro()

            for characterTest in characterTests {
                log("Testing character: \(characterTest.characterId)")

                let characterMarkdown: String
                do {
                    characterMarkdown = try loadCharacterMarkdown(characterId: characterTest.characterId)
                } catch {
                    log("  ERROR: Could not load character file: \(error)")
                    continue
                }

                let characterName = extractCharacterName(from: characterMarkdown)
                let systemPrompt = buildSystemPrompt(
                    characterMarkdown: characterMarkdown,
                    mysteryIntro: mysteryIntro,
                    characterName: characterName
                )

                for testPrompt in characterTest.testPrompts {
                    log("  Testing: \"\(testPrompt.prefix(40))...\"")

                    do {
                        // Test Apple LLM
                        let response = try await testAppleLLM(
                            systemPrompt: systemPrompt,
                            userPrompt: testPrompt
                        )

                        // Evaluate with Claude
                        var score = 0
                        var feedback = "Claude evaluation skipped (no API key)"

                        if !claudeAPIKey.isEmpty {
                            let evaluation = try await evaluateWithClaude(
                                characterName: characterName,
                                characterMarkdown: characterMarkdown,
                                userPrompt: testPrompt,
                                llmResponse: response
                            )
                            score = evaluation.score
                            feedback = evaluation.feedback
                        }

                        results.append(TestResult(
                            characterId: characterTest.characterId,
                            characterName: characterName,
                            prompt: testPrompt,
                            response: response,
                            score: score,
                            feedback: feedback
                        ))

                        log("    Score: \(score)/10")

                    } catch {
                        log("    ERROR: \(error)")
                    }

                    // Small delay between tests
                    try? await Task.sleep(nanoseconds: 500_000_000)
                }
            }

            printResults(results)

            // Save detailed results to file
            let outputPath = "prompt_tuning_results.txt"
            var output = "PROMPT TUNING RESULTS - Apple Foundation Models\n"
            output += "Generated: \(Date())\n\n"

            for result in results {
                output += "Character: \(result.characterName)\n"
                output += "Prompt: \(result.prompt)\n"
                output += "Score: \(result.score)/10\n"
                output += "Response:\n\(result.response)\n"
                output += "Feedback:\n\(result.feedback)\n"
                output += "\n" + String(repeating: "-", count: 60) + "\n\n"
            }

            try output.write(toFile: outputPath, atomically: true, encoding: .utf8)
            log("\nDetailed results saved to: \(outputPath)")

        } catch {
            log("ERROR: \(error)")
        }
    }
}
