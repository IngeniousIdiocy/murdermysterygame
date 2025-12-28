import Foundation

// MARK: - Mystery Loader Errors

enum MysteryLoaderError: LocalizedError {
    case mysteryNotFound(String)
    case invalidManifest(String)
    case missingFile(String)
    case spoilersNotAvailable

    var errorDescription: String? {
        switch self {
        case .mysteryNotFound(let id):
            return "Mystery '\(id)' not found in bundle"
        case .invalidManifest(let reason):
            return "Invalid manifest: \(reason)"
        case .missingFile(let file):
            return "Missing required file: \(file)"
        case .spoilersNotAvailable:
            return "Spoilers file not available"
        }
    }
}

// MARK: - Mystery Loader

@MainActor
class MysteryLoader: ObservableObject {
    static let shared = MysteryLoader()

    private var loadedMysteries: [String: LoadedMystery] = [:]

    private init() {}

    // MARK: - Public Methods

    /// Returns list of available mystery packs in the bundle
    func availableMysteries() -> [MysteryManifest] {
        var mysteries: [MysteryManifest] = []

        print("[MysteryLoader] Bundle path: \(Bundle.main.bundlePath)")
        print("[MysteryLoader] Resource URL: \(Bundle.main.resourceURL?.path ?? "nil")")

        guard let mysteriesURL = Bundle.main.resourceURL?.appendingPathComponent("Mysteries") else {
            print("[MysteryLoader] Could not find Mysteries folder in bundle")
            return mysteries
        }

        print("[MysteryLoader] Looking for mysteries at: \(mysteriesURL.path)")
        print("[MysteryLoader] Exists: \(FileManager.default.fileExists(atPath: mysteriesURL.path))")

        guard let contents = try? FileManager.default.contentsOfDirectory(
            at: mysteriesURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: .skipsHiddenFiles
        ) else {
            print("[MysteryLoader] Could not read contents of Mysteries folder")
            return mysteries
        }

        print("[MysteryLoader] Found \(contents.count) items in Mysteries folder")

        for url in contents {
            guard let isDirectory = try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory,
                  isDirectory == true else {
                continue
            }

            let mysteryId = url.lastPathComponent
            if let manifest = try? loadManifest(mysteryId: mysteryId),
               validateMysteryPack(mysteryId: mysteryId, manifest: manifest) {
                mysteries.append(manifest)
            }
        }

        return mysteries.sorted { $0.title < $1.title }
    }

    /// Loads a complete mystery (except spoilers)
    func loadMystery(mysteryId: String) throws -> LoadedMystery {
        if let cached = loadedMysteries[mysteryId] {
            return cached
        }

        let manifest = try loadManifest(mysteryId: mysteryId)
        let intro = try loadIntro(mysteryId: mysteryId)
        let characters = try loadCharacters(mysteryId: mysteryId, manifest: manifest)
        let locations = try loadLocations(mysteryId: mysteryId, manifest: manifest)
        let clues = try loadClues(mysteryId: mysteryId, manifest: manifest)

        let mystery = LoadedMystery(
            manifest: manifest,
            intro: intro,
            characters: characters,
            locations: locations,
            clues: clues
        )

        loadedMysteries[mysteryId] = mystery
        return mystery
    }

    /// Loads spoilers - ONLY call this during accusation evaluation
    func loadSpoilers(mysteryId: String) throws -> String {
        let fileURL = mysteryURL(mysteryId).appendingPathComponent("spoilers.md")
        guard let content = try? String(contentsOf: fileURL, encoding: .utf8) else {
            throw MysteryLoaderError.spoilersNotAvailable
        }
        return content
    }

    /// Clears the mystery cache
    func clearCache() {
        loadedMysteries.removeAll()
    }

    // MARK: - Image Loading

    /// Returns the URL for a character's portrait image
    func characterImageURL(mysteryId: String, characterId: String) -> URL? {
        let url = mysteryURL(mysteryId)
            .appendingPathComponent("assets/characters/r_\(characterId).png")
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    /// Returns the URL for a location's image
    func locationImageURL(mysteryId: String, locationId: String) -> URL? {
        let url = mysteryURL(mysteryId)
            .appendingPathComponent("assets/locations/r_\(locationId).png")
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    /// Returns the URL for a clue's image
    func clueImageURL(mysteryId: String, clueId: String) -> URL? {
        let url = mysteryURL(mysteryId)
            .appendingPathComponent("assets/clues/r_\(clueId).png")
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    /// Returns the URL for the mystery's map image
    func mapImageURL(mysteryId: String) -> URL? {
        let url = mysteryURL(mysteryId)
            .appendingPathComponent("assets/r_map.png")
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    /// Returns the URL for the mystery's thumbnail image
    func thumbnailImageURL(mysteryId: String) -> URL? {
        let url = mysteryURL(mysteryId)
            .appendingPathComponent("assets/r_thumbnail.png")
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    // MARK: - Private Methods

    private func mysteryURL(_ mysteryId: String) -> URL {
        Bundle.main.resourceURL!
            .appendingPathComponent("Mysteries")
            .appendingPathComponent(mysteryId)
    }

    private func loadManifest(mysteryId: String) throws -> MysteryManifest {
        let fileURL = mysteryURL(mysteryId).appendingPathComponent("manifest.json")
        guard let data = try? Data(contentsOf: fileURL) else {
            throw MysteryLoaderError.mysteryNotFound(mysteryId)
        }

        do {
            return try JSONDecoder().decode(MysteryManifest.self, from: data)
        } catch {
            throw MysteryLoaderError.invalidManifest(error.localizedDescription)
        }
    }

    private func loadIntro(mysteryId: String) throws -> String {
        let fileURL = mysteryURL(mysteryId).appendingPathComponent("intro.md")
        guard let content = try? String(contentsOf: fileURL, encoding: .utf8) else {
            throw MysteryLoaderError.missingFile("intro.md")
        }
        return content
    }

    private func loadCharacters(mysteryId: String, manifest: MysteryManifest) throws -> [Character] {
        var characters: [Character] = []
        let baseURL = mysteryURL(mysteryId).appendingPathComponent("characters")

        for charManifest in manifest.characters {
            let fileURL = baseURL.appendingPathComponent("\(charManifest.id).md")
            guard let markdown = try? String(contentsOf: fileURL, encoding: .utf8) else {
                throw MysteryLoaderError.missingFile("characters/\(charManifest.id).md")
            }

            let placeholderDesc = extractPlaceholderDescription(from: markdown)

            let character = Character(
                id: charManifest.id,
                name: charManifest.name,
                role: charManifest.role,
                locationId: charManifest.location,
                isHelper: charManifest.isHelper,
                isSuspect: charManifest.isSuspect,
                markdown: markdown,
                placeholderDescription: placeholderDesc
            )
            characters.append(character)
        }

        return characters
    }

    private func loadLocations(mysteryId: String, manifest: MysteryManifest) throws -> [Location] {
        var locations: [Location] = []
        let baseURL = mysteryURL(mysteryId).appendingPathComponent("locations")

        for locManifest in manifest.locations {
            let fileURL = baseURL.appendingPathComponent("\(locManifest.id).md")
            guard let markdown = try? String(contentsOf: fileURL, encoding: .utf8) else {
                throw MysteryLoaderError.missingFile("locations/\(locManifest.id).md")
            }

            let placeholderDesc = extractPlaceholderDescription(from: markdown)

            let location = Location(
                id: locManifest.id,
                name: locManifest.name,
                connections: locManifest.connections,
                mapPosition: locManifest.mapPosition,
                markdown: markdown,
                placeholderDescription: placeholderDesc
            )
            locations.append(location)
        }

        return locations
    }

    private func loadClues(mysteryId: String, manifest: MysteryManifest) throws -> [Clue] {
        var clues: [Clue] = []
        let baseURL = mysteryURL(mysteryId).appendingPathComponent("clues")

        for clueManifest in manifest.clues {
            let fileURL = baseURL.appendingPathComponent("\(clueManifest.id).md")
            guard let markdown = try? String(contentsOf: fileURL, encoding: .utf8) else {
                throw MysteryLoaderError.missingFile("clues/\(clueManifest.id).md")
            }

            let placeholderDesc = extractPlaceholderDescription(from: markdown)

            let clue = Clue(
                id: clueManifest.id,
                name: clueManifest.name,
                locationId: clueManifest.location,
                type: clueManifest.type,
                hotspot: clueManifest.hotspot,
                markdown: markdown,
                placeholderDescription: placeholderDesc
            )
            clues.append(clue)
        }

        return clues
    }

    private func validateMysteryPack(mysteryId: String, manifest: MysteryManifest) -> Bool {
        let baseURL = mysteryURL(mysteryId)

        // Check intro.md
        if !FileManager.default.fileExists(atPath: baseURL.appendingPathComponent("intro.md").path) {
            return false
        }

        // Check spoilers.md
        if !FileManager.default.fileExists(atPath: baseURL.appendingPathComponent("spoilers.md").path) {
            return false
        }

        // Check all character files
        for char in manifest.characters {
            let path = baseURL.appendingPathComponent("characters/\(char.id).md").path
            if !FileManager.default.fileExists(atPath: path) {
                return false
            }
        }

        // Check all location files
        for loc in manifest.locations {
            let path = baseURL.appendingPathComponent("locations/\(loc.id).md").path
            if !FileManager.default.fileExists(atPath: path) {
                return false
            }
        }

        // Check all clue files
        for clue in manifest.clues {
            let path = baseURL.appendingPathComponent("clues/\(clue.id).md").path
            if !FileManager.default.fileExists(atPath: path) {
                return false
            }
        }

        return true
    }

    private func extractPlaceholderDescription(from markdown: String) -> String? {
        // Look for "## Placeholder Image Description" section
        let pattern = "## Placeholder Image Description\\s*\\n([^#]+)"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let match = regex.firstMatch(in: markdown, range: NSRange(markdown.startIndex..., in: markdown)),
              let range = Range(match.range(at: 1), in: markdown) else {
            return nil
        }
        return String(markdown[range]).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
