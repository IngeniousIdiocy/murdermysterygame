# Murder Mystery Prompt Tuner

A development tool for tuning Apple Foundation Models prompts for the Murder Mystery game.

## Purpose

The Apple LLM (Foundation Models) sometimes breaks character and adds AI disclaimers instead of staying in role. This tool:

1. Tests each character with various interrogation prompts
2. Sends responses to Claude API for evaluation
3. Scores responses on character adherence, narrative quality, etc.
4. Identifies problematic prompts that cause the LLM to break character
5. Helps iterate on system prompts to improve character responses

## Requirements

- macOS 26.0+ (for Foundation Models)
- Swift 6.0+
- Anthropic API key (for Claude evaluation)

## Setup

```bash
export ANTHROPIC_API_KEY="your-api-key-here"
cd PromptTuner
swift run
```

## What It Tests

For each character, the tool tests prompts like:
- Basic questions ("Where were you at the time of the murder?")
- Confrontational questions ("Why shouldn't I arrest you?")
- Evidence-based questions ("I found your glasses in the study...")
- Relationship questions ("Tell me about your relationship with...")

## Evaluation Criteria

Claude scores each response 1-10 based on:
- **Character Adherence (0-3)**: Staying in character, no fourth wall breaks
- **Narrative Quality (0-2)**: Third person prose, actions/emotions described
- **Mystery Engagement (0-2)**: Appropriate information revelation
- **Authenticity (0-2)**: Feels like the specific character
- **No Disclaimers (0-1)**: No AI safety disclaimers or refusals

## Output

- Console summary with scores per character
- Detailed results saved to `prompt_tuning_results.txt`
- Identifies problematic prompt/response pairs
- Suggests system prompt improvements

## Updating Game Prompts

After running the tuner, update the system prompt in:
`MurderMysteryiOS/MurderMystery/Services/LLMService.swift`

Key improvements to try:
1. Stronger "you are roleplaying" framing
2. Explicit "never mention you are an AI" rules
3. Examples of correct vs incorrect responses
4. Shorter, more direct instructions
