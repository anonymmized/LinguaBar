# LinguaBar Documentation

LinguaBar is a native SwiftUI and AppKit translator for macOS. It is built as a small menu bar utility: no Dock icon, fast keyboard access, and a compact floating panel.

## Installation

Run the installer script from the repository root:

<p>
  <img src="../README.assets/install-card.svg" alt="Install command">
</p>

The app is copied to:

```text
/Applications/LinguaBar.app
```

If Spotlight does not find the app immediately:

<p>
  <img src="../README.assets/spotlight-card.svg" alt="Spotlight indexing command">
</p>

## Controls

- `Command + Option + T`: show or hide LinguaBar
- `Esc`: close the translator panel
- `Command + W`: close the translator panel
- `Command + L`: focus input
- `Command + Return`: translate or copy the completed translation
- `Command + Shift + V`: recognize a clipboard image locally using Vision
- `Command + R`: swap languages
- `Command + ,`: toggle settings
- `Command + K`: clear input and output

## Menu Bar Actions

Secondary click the menu bar icon to open the app menu.

Available actions:

- open or hide the translator
- paste clipboard text and translate
- open settings
- show app information
- clear translation history
- quit LinguaBar

## Translator Panel

The panel opens below the menu bar icon at 344 × 224 points. The wide preset is 436 × 314. Pin it to keep it visible while working in another app. Click the speaker to play or stop the result.

For Russian pairs, the predominant alphabet selects the direction when typing or pasting. Disable this in settings for mixed-language text. For screenshots, copy an image, open LinguaBar and press `⌘⇧V`. With automatic translation enabled, recognized text may be sent to MyMemory. Turn off automatic translation before scanning sensitive images.

The panel includes:

- source and target language selectors
- swap languages
- translation history picker
- input field
- output field
- clear, paste, copy, and translate actions

Supported languages:

- Russian
- English
- French
- Italian
- Spanish

## Themes

LinguaBar includes four accent palettes:

- Nebula
- Aurora
- Ember
- Mono

The selected theme is saved locally and applies to the translator panel immediately.

## Settings

Use the gear or the secondary-click menu. Choose system, light or dark appearance, an accent, panel width and a text size from 13 to 22 points.

Available settings:

- show translator on launch
- hide when another app becomes active
- translate automatically while typing
- paste clipboard text when opening the panel
- copy translation after completion
- save translation history
- select visual theme

## Privacy

LinguaBar does not include analytics, tracking, accounts, or telemetry.

Local data:

- selected languages
- selected theme
- user settings
- recent translation history
- local repeated-translation cache

Network behavior:

- the app sends text to the MyMemory only when a network translation is needed
- repeated translations may be served from the local cache
- common phrases may be served from the local phrasebook

## Build

Build only:

<p>
  <img src="../README.assets/build-card.svg" alt="Build command">
</p>

Output:

<p>
  <img src="../README.assets/output-card.svg" alt="Build output">
</p>

## Project Structure

<p>
  <img src="../README.assets/structure.svg" alt="Project structure">
</p>

## Distribution

The local build is ad-hoc signed. For public distribution, use an Apple Developer ID certificate and notarize the app.
