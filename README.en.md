# RemMini

One macOS player for a growing collection of V3 companions. Preview 19 actions, including eight running directions, and 16 gazes.

[Gallery](https://hjingsuper.github.io/remmini/) · [Create and contribute](CONTRIBUTING.md#create-a-pet) · [中文](README.md) · [Artwork](docs/artwork.md) · [Development](docs/development.md)

## Create a pet

Open this repository in Codex with image generation enabled. Attach one reference and ask `$remmini-pet` to create the animations, preview them and submit a PR from your fork after you confirm the artwork terms. Contributors need Node 22+ and Git. Only one new folder with four files is required. The gallery builds after maintainer review and merge. See [the guide](CONTRIBUTING.md).

## Install on macOS 14+ (Apple silicon and Intel)

Choose a pet in the gallery and click **Install & start via Codex**. The shared player is installed once. Use **Open in player** to install another character, confirm in the app and right-click to switch pets.

Alternatively, [download RemMini.zip](https://github.com/hjingsuper/remmini/releases/download/v3.1.0/RemMini.zip), extract it to your user Applications folder, launch the built-in Sprout, then choose your pet online. You can also import an extracted V3 pack offline. The app is ad-hoc signed and not notarized. See [checksums and notes](https://github.com/hjingsuper/remmini/releases/tag/v3.1.0).

With Git and Node.js 18+, replace the ID below with any published pet.

```bash
npx -y github:hjingsuper/remmini#v3.1.0 add rem-xl
```

The installer verifies the player and pack. It uses `~/Applications/RemMini.app` and `~/Library/Application Support/RemMini/Pets/<id>/`. Existing conflicting files and previous standalone apps are preserved. Quit older players to avoid a second window. Add `--no-launch` to install without opening the app or use `--codex-v3` or `--codex-v2` for native artwork only.

## Interaction and privacy

![Sprout at work](docs/sprout.gif)

Hover to wave, double-click to jump or drag to run. Right-click to switch pets, play the demo, import local sheets or change tracking and sleep options. Task tracking is on by default. It reads the two local Codex databases under `~/.codex` or an absolute `CODEX_HOME` read-only, checking up to 48 recent top-level user sessions. It uses task events and may classify command names and options in memory. Database changes may affect recognition. Normal playback does not send conversations, commands or artwork anywhere. Installs use GitHub Releases and the project gallery.

[MIT](LICENSE) covers the code and Sprout. Rem is unofficial fan art. See [artwork terms](ARTWORK.md) for individual licences.
