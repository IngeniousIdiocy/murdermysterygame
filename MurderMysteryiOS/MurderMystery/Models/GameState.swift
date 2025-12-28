import Foundation

// MARK: - App State

enum AppState: Equatable {
    case mysterySelection
    case playing
    case accusation
    case gameOver
}

// MARK: - Game State

struct GameState: Codable {
    var mysteryId: String
    var currentLocationId: String
    var discoveredClueIds: Set<String>
    var discoveredCharacterIds: Set<String>
    var examinedLocationIds: Set<String>
    var conversationHistories: [String: [ChatMessage]]
    var questionsAsked: [String: Int]
    var gameMode: GameMode
    var gameResult: GameResult?
    var startedAt: Date
    var completedAt: Date?

    init(mysteryId: String, startingLocation: String, gameMode: GameMode) {
        self.mysteryId = mysteryId
        self.currentLocationId = startingLocation
        self.discoveredClueIds = []
        self.discoveredCharacterIds = []
        self.examinedLocationIds = []
        self.conversationHistories = [:]
        self.questionsAsked = [:]
        self.gameMode = gameMode
        self.gameResult = nil
        self.startedAt = Date()
        self.completedAt = nil
    }

    mutating func discoverClue(_ clueId: String) {
        discoveredClueIds.insert(clueId)
    }

    mutating func discoverCharacter(_ characterId: String) {
        discoveredCharacterIds.insert(characterId)
    }

    mutating func markLocationExamined(_ locationId: String) {
        examinedLocationIds.insert(locationId)
    }

    mutating func addMessage(for characterId: String, message: ChatMessage) {
        if conversationHistories[characterId] == nil {
            conversationHistories[characterId] = []
        }
        conversationHistories[characterId]?.append(message)
    }

    mutating func incrementQuestions(for characterId: String) {
        questionsAsked[characterId, default: 0] += 1
    }

    func questionsRemaining(for characterId: String) -> Int? {
        guard case .challenge(let limit) = gameMode else { return nil }
        let asked = questionsAsked[characterId, default: 0]
        return max(0, limit - asked)
    }

    func canAskQuestion(for characterId: String) -> Bool {
        guard let remaining = questionsRemaining(for: characterId) else { return true }
        return remaining > 0
    }
}

// MARK: - Game Mode

enum GameMode: Codable, Equatable {
    case freePlay
    case challenge(questionsPerCharacter: Int)

    var displayName: String {
        switch self {
        case .freePlay:
            return "Free Play"
        case .challenge(let limit):
            return "Challenge (\(limit) questions each)"
        }
    }
}

// MARK: - Game Result

struct GameResult: Codable, Equatable {
    let isCorrect: Bool
    let suspectCorrect: Bool
    let motiveCorrect: Bool
    let accusedCharacterId: String
    let accusedCharacterName: String
    let playerMotive: String
    let narrativeReveal: String
}

// MARK: - Chat Message

struct ChatMessage: Codable, Identifiable, Equatable {
    let id: UUID
    let role: MessageRole
    let content: String
    let timestamp: Date

    init(role: MessageRole, content: String) {
        self.id = UUID()
        self.role = role
        self.content = content
        self.timestamp = Date()
    }
}

enum MessageRole: String, Codable {
    case user
    case assistant
}

// MARK: - Persistence

extension GameState {
    private static let saveKey = "savedGameState"

    static func load() -> GameState? {
        guard let data = UserDefaults.standard.data(forKey: saveKey) else { return nil }
        return try? JSONDecoder().decode(GameState.self, from: data)
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.saveKey)
        }
    }

    static func clearSave() {
        UserDefaults.standard.removeObject(forKey: saveKey)
    }
}
