# RemMini

[Live gallery & downloads](https://hjingsuper.github.io/remmini/) · [简体中文](README.md) · [Sprite layout](docs/artwork.md) · [Development](docs/development.md)

**A tiny macOS companion that follows your Codex tasks.** When Codex searches, Sprout pulls out a magnifying glass. When it reads a file, Sprout opens a book. After three quiet minutes, Sprout nods off.

| [Try Rem](https://hjingsuper.github.io/remmini/#rem-xl) | [Try Sprout](https://hjingsuper.github.io/remmini/#sprout-mini) |
| :---: | :---: |
| [![Rem waving](docs/pets/rem-xl/wave.gif)](https://hjingsuper.github.io/remmini/#rem-xl) | [![Sprout waving](docs/pets/sprout-mini/wave.gif)](https://hjingsuper.github.io/remmini/#sprout-mini) |
| [Codex V2](https://hjingsuper.github.io/remmini/pets/rem-xl/rem-xl.codex-pet.zip) · [RemMini V3](https://hjingsuper.github.io/remmini/pets/rem-xl/rem-xl-v3.zip) | [Codex V2](https://hjingsuper.github.io/remmini/pets/sprout-mini/sprout-mini.codex-pet.zip) · [RemMini V3](https://hjingsuper.github.io/remmini/pets/sprout-mini/sprout-mini-v3.zip) |

Both pets have **19 animations including eight running directions**, plus **16 gaze angles**. Select the gaze control and move your mouse or swipe inside the preview. Choose an angle to hold it. The website previews the art. The macOS app handles task tracking.

## Install in Codex

Use the gallery’s **Install in Codex** button, review and send the request in a new chat, or run either command with Node.js 18+ and Git.

```bash
npx -y github:hjingsuper/remmini add rem-xl
npx -y github:hjingsuper/remmini add sprout-mini
```

V2 has nine basic animations and 16 looks. Add `--codex-v3` for eight-way running on clients supporting V3. Actual triggers depend on your client. The installer places only the manifest and base sheet in `$CODEX_HOME/pets/<id>` (default `~/.codex/pets/<id>`). It refuses to replace an existing directory. For manual installation, unzip the two V2 files into that directory. Select your pet in Codex and restart the client if needed.

## Run RemMini on macOS

For reading, coding, searching and napping, use the independent macOS player with the RemMini V3 pack. It includes the activity sheet in addition to the V3 base.

Requires macOS 14+, Swift 5.9+ and Xcode Command Line Tools. Run `xcode-select --install` if you need the tools.

```bash
git clone https://github.com/hjingsuper/remmini.git
cd remmini
./script/build_and_run.sh
```

The script builds, checks and launches the app. Next time, open `dist/RemMini.app` directly. Right-click the floating pet to access the menu or quit.

- **Play demo** runs a 17-second tour with seven actions. No Codex account needed.
- **Follow Codex tasks** enables local task tracking. It is off by default. Try asking Codex to find a function, read it and add a test.
- **Import local artwork** accepts an extracted V3 folder. Unzip Rem's V3 pack somewhere permanent or run `npx -y github:hjingsuper/remmini add rem-xl --v3` and select `~/RemMini/Pets/rem-xl`. Select **Use built-in Sprout** to switch back.

![Sprout searching, reading, typing and napping](docs/sprout.gif)

| Trigger | Behavior |
| --- | --- |
| Move the pointer nearby | 16 gaze directions. The current task resumes about 0.85 seconds after you stop |
| Hover, double-click or drag | Wave, jump or run in eight directions |
| Several conversations in progress | The most recent concrete action takes priority over generic thinking |
| A task ends | Briefly review the result or react to an error |
| No activity | Nap after 1, 3, 5 or 10 minutes, or disable naps. New tasks and nearby pointer movement wake the pet |

## Bring your own sprites

Export an editable pair of transparent PNG sheets to a new folder, then import it from the right-click menu.

```bash
./script/export_example.sh "$HOME/Desktop/Sprout"
```

The base sheet provides expressions, movement and gaze. The optional activity sheet adds reading, typing, searching and napping. PNG and WebP are supported. See the [frame map](docs/artwork.md).

## Privacy and compatibility

- The demo, pointer interactions and imports work offline. The app remembers a local path. If you move an imported file, select it again.
- With tracking enabled, RemMini opens `~/.codex/state_5.sqlite` and `~/.codex/thread_history_1.sqlite` read-only. It checks the latest turns in up to 48 eligible user conversations. It uses task status and tool events and parses command names and some options in memory for unclassified shell actions.
- RemMini never runs those commands or uploads conversations, commands or artwork. Ordinary launches do not log activity. See [diagnostics](docs/development.md) for explicit recording modes.
- This is an independent community project. Changes to the local database schema can interrupt task tracking. Offline interactions remain available. Rapid operations may collapse into a single visible action.

## License

The [MIT license](LICENSE) covers the code and the original Sprout character. The Rem character and fan artwork are excluded. See [artwork terms](ARTWORK.md).
