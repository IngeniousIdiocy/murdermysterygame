import Foundation

// MARK: - Mystery Manifest

struct MysteryManifest: Codable, Identifiable {
    let id: String
    let title: String
    let tagline: String
    let author: String
    let version: String
    let difficulty: String
    let settings: MysterySettings
    let startingLocation: String
    let characters: [CharacterManifest]
    let locations: [LocationManifest]
    let clues: [ClueManifest]
}

struct MysterySettings: Codable {
    let era: String
    let location: String
    let timeOfDay: String
}

// MARK: - Character

struct CharacterManifest: Codable, Identifiable {
    let id: String
    let name: String
    let role: String
    let location: String
    let isHelper: Bool
    let isSuspect: Bool
}

struct Character: Identifiable, Hashable {
    let id: String
    let name: String
    let role: String
    let locationId: String
    let isHelper: Bool
    let isSuspect: Bool
    let markdown: String
    let placeholderDescription: String?

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: Character, rhs: Character) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Location

struct LocationManifest: Codable, Identifiable {
    let id: String
    let name: String
    let connections: [String]
    let mapPosition: MapPosition
}

struct MapPosition: Codable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double
}

struct Location: Identifiable {
    let id: String
    let name: String
    let connections: [String]
    let mapPosition: MapPosition
    let markdown: String
    let placeholderDescription: String?
}

// MARK: - Clue

struct ClueManifest: Codable, Identifiable {
    let id: String
    let name: String
    let location: String
    let type: String
    let hotspot: ClueHotspot
}

struct ClueHotspot: Codable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double
}

struct Clue: Identifiable, Hashable {
    let id: String
    let name: String
    let locationId: String
    let type: String
    let hotspot: ClueHotspot
    let markdown: String
    let placeholderDescription: String?

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: Clue, rhs: Clue) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Loaded Mystery

struct LoadedMystery {
    let manifest: MysteryManifest
    let intro: String
    let characters: [Character]
    let locations: [Location]
    let clues: [Clue]

    func character(withId id: String) -> Character? {
        characters.first { $0.id == id }
    }

    func location(withId id: String) -> Location? {
        locations.first { $0.id == id }
    }

    func clue(withId id: String) -> Clue? {
        clues.first { $0.id == id }
    }

    func clues(atLocation locationId: String) -> [Clue] {
        clues.filter { $0.locationId == locationId }
    }

    func characters(atLocation locationId: String) -> [Character] {
        characters.filter { $0.locationId == locationId }
    }

    var suspects: [Character] {
        characters.filter { $0.isSuspect }
    }
}
