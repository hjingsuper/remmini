# RemMini

[Live gallery & downloads](https://hjingsuper.github.io/remmini/) · [简体中文](README.md) · [Sprite layout](docs/artwork.md) · [Development](docs/development.md)

**A tiny macOS companion that follows your Codex tasks.** When Codex searches, Sprout pulls out a magnifying glass. When it reads a file, Sprout opens a book. After three quiet minutes, Sprout nods off.

| [Try Rem](https://hjingsuper.github.io/remmini/#rem-xl) | [Try Sprout](https://hjingsuper.github.io/remmini/#sprout-mini) |
| :---: | :---: |
| [![Rem waving](docs/pets/rem-xl/wave.gif)](https://hjingsuper.github.io/remmini/#rem-xl) | [![Sprout waving](docs/pets/sprout-mini/wave.gif)](https://hjingsuper.github.io/remmini/#sprout-mini) |
| [Download Rem for Mac](https://github.com/hjingsuper/remmini/releases/download/v3.0.0/RemMini-Rem.zip) | [Download Sprout for Mac](https://github.com/hjingsuper/remmini/releases/download/v3.0.0/RemMini-Sprout.zip) |

Both pets have **19 animations including eight running directions**, plus **16 gaze angles**. Select the gaze control and move your mouse or swipe inside the preview. Choose an angle to hold it. The website previews the art. The macOS app handles task tracking.

## Install V3 Enhanced

**macOS 14 or later, Apple silicon or Intel.** Each download includes the player, the selected V3 character and its activity sheet. Local read-only Codex tracking starts enabled on first launch. Right-click to switch it off. No build or manual import is needed.

- **Gallery**. Choose **Install & start via Codex**, review the request in the new chat and send it. The curl command also works without Node.js.
- **Download**. Use the links above, unzip, move the app to Applications and open it.
- **Terminal**. With Node.js 18+ and Git, run one of the following commands. The installer verifies SHA-256 and the app signature, installs under `~/Applications` and launches the player. It refuses to replace an existing app.

```bash
npx -y github:hjingsuper/remmini#v3.0.0 add rem-xl
npx -y github:hjingsuper/remmini#v3.0.0 add sprout-mini
```

The ad-hoc signed apps have not been notarized by Apple. macOS may block downloaded apps. See the [release notes and checksums](https://github.com/hjingsuper/remmini/releases/tag/v3.0.0) or build from source. RemMini leaves the native Codex pet settings alone. If you see two pets, you can hide the other one in its own client.

## First steps

- **Follow Codex tasks** is enabled on first launch. The app remembers later changes. Ask Codex to find a function, read it and add a test.
- **Play demo** runs a 17-second offline tour with seven actions.
- **Import local artwork** accepts a V3 folder or sheet. Select the bundled pet to switch back.

![Sprout searching, reading, typing and napping](docs/sprout.gif)

| Trigger | Behavior |
| --- | --- |
| Move the pointer nearby | 16 gaze directions. The current task resumes about 0.85 seconds after you stop |
| Hover, double-click or drag | Wave, jump or run in eight directions |
| Several conversations in progress | The most recent concrete action takes priority over generic thinking |
| A task ends | Briefly review the result or react to an error |
| No activity | Nap after 1, 3, 5 or 10 minutes, or disable naps. New tasks and nearby pointer movement wake the pet |

## Other installation options

- **Native Codex artwork only**. Append `--codex-v3` or, for legacy compatibility, `--codex-v2`. This installs only a manifest and a base sheet under `$CODEX_HOME/pets/<id>` (default `~/.codex/pets/<id>`). Existing folders are preserved. Native actions depend on the client. RemMini's task tracking requires the standalone player.
- **Install without starting**. Append `--no-launch`. The old `--v3` flag is an alias for the default full install.
- **Build from source**. Requires Swift 5.9+ and Xcode Command Line Tools. This builds, checks and starts `dist/RemMini.app` with Rem bundled.

```bash
git clone https://github.com/hjingsuper/remmini.git
cd remmini
./script/build_and_run.sh
```

## Bring your own sprites

Export an editable pair of transparent PNG sheets to a new folder, then import it from the right-click menu.

```bash
./script/export_example.sh "$HOME/Desktop/Sprout"
```

The base sheet provides expressions, movement and gaze. The optional activity sheet adds reading, typing, searching and napping. PNG and WebP are supported. See the [frame map](docs/artwork.md).

## Privacy and compatibility

- The demo, pointer interactions and imports work offline. The app remembers a local path. If you move an imported file, select it again.
- With tracking enabled, RemMini opens `state_5.sqlite` and `thread_history_1.sqlite` read-only in the local Codex directory (`~/.codex` or an absolute `CODEX_HOME` passed at launch). It checks the latest turns in up to 48 eligible user conversations. It uses task status and tool events and parses command names and some options in memory for unclassified shell actions.
- RemMini never runs those commands or uploads conversations, commands or artwork. Ordinary launches do not log activity. See [diagnostics](docs/development.md) for explicit recording modes.
- This is an independent community project. Changes to the local database schema can interrupt task tracking. Offline interactions remain available. Rapid operations may collapse into a single visible action.

## License

The [MIT license](LICENSE) covers the code and the original Sprout character. The Rem character and fan artwork are excluded. See [artwork terms](ARTWORK.md).
