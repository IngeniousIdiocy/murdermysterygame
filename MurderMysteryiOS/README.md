# Murder Mystery iOS

An iOS port of the Murder Mystery Game Engine using Apple's Foundation Models framework for on-device AI.

## Requirements

- **Xcode 26** or later
- **iOS 26** or later
- **Apple Silicon device** (A17 Pro, M1 or newer for optimal performance)
- **Apple Intelligence** must be enabled on the device

## Setup Instructions

### Creating the Xcode Project

1. Open Xcode 26
2. Create a new project: **File > New > Project**
3. Select **iOS > App**
4. Configure:
   - Product Name: `MurderMystery`
   - Organization Identifier: Your identifier (e.g., `com.yourname`)
   - Interface: **SwiftUI**
   - Language: **Swift**
   - Minimum Deployment: **iOS 26.0**

5. Copy the Swift files from this directory into your project:
   - `MurderMystery/*.swift` → Project root
   - `MurderMystery/Models/*.swift` → Models group
   - `MurderMystery/Services/*.swift` → Services group
   - `MurderMystery/Views/*.swift` → Views group
   - `MurderMystery/ViewModels/*.swift` → ViewModels group

6. Add the mystery resources:
   - Drag `MurderMystery/Resources/Mysteries` folder into your project
   - Select "Create folder references" (NOT "Create groups")
   - Ensure "Copy items if needed" is checked

### Adding Framework

The Foundation Models framework is automatically available in iOS 26. No additional setup required.

## Architecture

```
MurderMystery/
├── MurderMysteryApp.swift      # App entry point
├── Models/
│   ├── Mystery.swift           # Mystery data structures
│   └── GameState.swift         # Game state & persistence
├── Services/
│   ├── MysteryLoader.swift     # Load mysteries from bundle
│   └── LLMService.swift        # Foundation Models wrapper
├── ViewModels/
│   └── GameViewModel.swift     # State management
└── Views/
    ├── MysterySelectionView.swift
    ├── GameView.swift
    ├── InterrogationView.swift
    ├── NotebookView.swift
    ├── MapView.swift
    ├── AccusationView.swift
    └── GameOverView.swift
```

## Key Differences from Web Version

| Feature | Web Version | iOS Version |
|---------|-------------|-------------|
| LLM | Claude API (cloud) | Foundation Models (on-device) |
| Server | Node.js/Express | None (all local) |
| UI | React | SwiftUI |
| Streaming | Server-Sent Events | Swift AsyncSequence |
| Storage | localStorage | UserDefaults |
| Offline | No | Yes |
| API Costs | Per-token | Free |

## Foundation Models Integration

The `LLMService.swift` wraps Apple's Foundation Models framework:

```swift
// Check availability
if llmService.isAvailable {
    // Start interrogation session with character's system prompt
    try llmService.startInterrogation(character: character, mysteryIntro: intro)

    // Stream responses
    for try await chunk in llmService.sendMessage(question, conversationHistory: history) {
        // Update UI with streaming text
    }
}
```

## Adding New Mysteries

1. Create a new folder in `Resources/Mysteries/` with your mystery ID
2. Follow the same structure as `blackwood-manor`:
   ```
   your-mystery/
   ├── manifest.json
   ├── intro.md
   ├── spoilers.md
   ├── characters/
   │   └── [character-id].md
   ├── locations/
   │   └── [location-id].md
   └── clues/
       └── [clue-id].md
   ```
3. Rebuild the app

## Privacy

All AI processing happens on-device. No data is sent to external servers. The Foundation Models framework ensures:

- Complete offline functionality
- No API keys required
- User data never leaves the device
- No per-request costs

## Troubleshooting

### "AI Features Unavailable"

1. Ensure Apple Intelligence is enabled: **Settings > Apple Intelligence & Siri**
2. Check device compatibility (A17 Pro or M1+ required)
3. Wait for the model to download (first launch may take a few minutes)

### "No Mysteries Found"

1. Verify mysteries are copied as folder references (blue folder icon)
2. Check that mystery packs validate (all required files present)
3. Rebuild the project

## License

MIT License - See root repository for details.
