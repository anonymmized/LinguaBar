# LinguaBar Documentation

LinguaBar is a native AppKit translator for macOS. It is built as a small menu bar utility: no Dock icon, fast keyboard access, and a compact floating panel.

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

LinguaBar includes four visual themes:

- Nebula
- Aurora
- Ember
- Mono

The selected theme is saved locally and applies to the translator panel immediately.

## Settings

Open settings from the secondary-click menu.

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

- the app sends text to the configured translation endpoint only when a network translation is needed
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
