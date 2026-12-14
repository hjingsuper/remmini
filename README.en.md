# RemMini

**Give Codex one character image and make a desktop pet for macOS.** Your pet picks up a magnifying glass when Codex searches, opens a book when it reads code, types when it writes code, and naps during quiet stretches. All pets share one player.

[Gallery](https://hjingsuper.github.io/remmini/) · [Create a pet](#create-a-pet) · [Install](#install-on-macos-14-apple-silicon-and-intel) · [中文](README.md) · [Artwork](docs/artwork.md) · [Development](docs/development.md)

| [Rem](https://hjingsuper.github.io/remmini/#rem-xl) | [Sprout](https://hjingsuper.github.io/remmini/#sprout-mini) | [Hymn Healer](https://hjingsuper.github.io/remmini/#hymn-healer) |
| :---: | :---: | :---: |
| ![Rem waving](https://hjingsuper.github.io/remmini/pets/rem-xl/wave.gif) | ![Sprout waving](https://hjingsuper.github.io/remmini/pets/sprout-mini/wave.gif) | ![Hymn Healer waving](https://hjingsuper.github.io/remmini/pets/hymn-healer/wave.gif) |

## Create a pet

**Send this prompt and one character image to Codex with image generation enabled.** A clear, full-body reference works best. You can also open the [gallery](https://hjingsuper.github.io/remmini/) and choose **Create a pet → Create in Codex**.

```text
Make a RemMini V3 Enhanced pet from my image. If the image is missing, ask me to attach it.
Clone https://github.com/hjingsuper/remmini or use an existing checkout.
Follow the steps in .agents/skills/remmini-pet/SKILL.md.
Generate 19 actions (including 8 running directions) and 16 gaze directions.
Check the animations, fix any issues and show me a local preview.
On macOS, also test installation and how the pet responds to Codex tasks.
Wait for me to approve the preview, credit, distribution terms and public submission.
Then create or reuse my GitHub fork. Commit only the new pet's four files on a new branch.
Open a PR against hjingsuper/remmini:main and send me the link. Leave merging to the maintainer.
```

- **Create** with Git, Node.js 22+ and npm. Codex draws and assembles the animations. You can stop at the local preview without signing in to GitHub.
- **Contribute** by signing in to GitHub and confirming permission to convert, display and distribute the artwork. The public PR contains only the manifest, two sprite sheets and a licence file. The reference and drafts stay out of Git.
- Once a maintainer reviews and merges your PR, the gallery **publishes your pet automatically** so others can install it.

[Hymn Healer example PR](https://github.com/hjingsuper/remmini/pull/1) · [Contribution guide](CONTRIBUTING.md#create-a-pet) · [Request help with a public image](https://github.com/hjingsuper/remmini/issues/new?template=pet.yml)

## Install on macOS 14+ (Apple silicon and Intel)

Choose a pet in the gallery and click **Install & start via Codex**. The shared player is installed once. Use **Open in player** to install another character, confirm in the app and right-click to switch pets.

Alternatively, [download RemMini.zip](https://github.com/hjingsuper/remmini/releases/download/v3.1.0/RemMini.zip), extract it to your user Applications folder, launch the built-in Sprout, then choose your pet online. You can also import an extracted V3 pack offline. The app is ad-hoc signed and not notarized. See [checksums and notes](https://github.com/hjingsuper/remmini/releases/tag/v3.1.0).

With Git and Node.js 18+, copy one command for the pet you want or replace the last argument with any pet ID from the gallery.

Rem

```bash
npx -y github:hjingsuper/remmini#v3.1.0 add rem-xl
```

Sprout

```bash
npx -y github:hjingsuper/remmini#v3.1.0 add sprout-mini
```

Hymn Healer

```bash
npx -y github:hjingsuper/remmini#v3.1.0 add hymn-healer
```

The installer verifies the player and pack. It uses `~/Applications/RemMini.app` and `~/Library/Application Support/RemMini/Pets/<id>/`. Existing conflicting files and previous standalone apps are preserved. Quit older players to avoid a second window. Add `--no-launch` to install without opening the app or use `--codex-v3` or `--codex-v2` for native artwork only.

## Interaction and privacy

![Sprout at work](docs/sprout.gif)

Hover to wave, double-click to jump or drag to run. Right-click to switch pets, play the demo, import local sheets or change tracking and sleep options. Task tracking is on by default. It reads the two local Codex databases under `~/.codex` or an absolute `CODEX_HOME` read-only, checking up to 48 recent top-level user sessions. It uses task events and may classify command names and options in memory. Database changes may affect recognition. Normal playback does not send conversations, commands or artwork anywhere. Installs use GitHub Releases and the project gallery.

[MIT](LICENSE) covers the code and Sprout. Rem is unofficial fan art. See [artwork terms](ARTWORK.md) for individual licences.
