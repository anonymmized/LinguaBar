<p align="center">
  <img src="README.assets/icon.png" width="82" alt="">
</p>

<h1 align="center">LinguaBar</h1>
<p align="center">Translate text and screenshots from the macOS menu bar.<br>
<kbd>⌥</kbd> <kbd>⌘</kbd> <kbd>T</kbd> to open from any app.</p>

<p align="center">
  <img src="README.assets/panel.png" width="344" alt="Russian to English in dark mode">
  <img src="README.assets/light.png" width="344" alt="French to Spanish in light mode">
</p>

## Quick start

Requires macOS 13 or later and a Swift 6 toolchain to build.

```sh
git clone https://github.com/anonymmized/LinguaBar.git
cd LinguaBar
./scripts/install_app.sh
```

The installer builds, signs and replaces `/Applications/LinguaBar.app`, then launches it. Look for the speech bubble in the menu bar. LinguaBar stays out of the Dock.

## Translate without switching windows

| Shortcut | Action |
| --- | --- |
| `⌥⌘T` | Show or hide the translator |
| `⌘⇧V` | Read a screenshot from the clipboard |
| `⌘R` | Swap languages |
| `⌘↩` | Translate or copy the result |
| `⌘K` | Clear both fields |
| `⌘,` | Open settings |

**Screenshots.** Press `⌃⇧⌘4` and select a region. Open LinguaBar and press `⌘⇧V` to recognize the text on your Mac.

**Languages.** Choose English, Russian, Spanish, Italian or French. With Russian in the pair, LinguaBar can switch direction based on the alphabet. Click the speaker to hear the result.

**Appearance.** Pin the panel above other windows or switch to wide mode for longer passages. Choose a light, dark or system appearance, four accent colors and text sizes from 13 to 22 points.

## Privacy

The phrasebook, history, cache and image recognition run locally. Online translations send text to MyMemory, including recognized text when automatic translation is enabled. Disable automatic translation before scanning sensitive content.

[Usage and build guide](docs/README.md) · [MIT license](LICENSE)
