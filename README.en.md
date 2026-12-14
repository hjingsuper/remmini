# RemMini

[简体中文](README.md) · [Sprite layout](docs/artwork.md) · [Development](docs/development.md)

**A tiny macOS companion that follows your Codex tasks.** When Codex searches, Sprout pulls out a magnifying glass. When it reads a file, Sprout opens a book. After three quiet minutes, Sprout nods off.

![Sprout searching, reading, typing and napping](docs/sprout.gif)

RemMini started as a personal desktop pet. This edition ships with Sprout, an original character drawn in Swift. The private Rem artwork is excluded. You can try Sprout offline or import your own sprites.

## Get started

Requires macOS 14+, Swift 5.9+ and Xcode Command Line Tools. Run `xcode-select --install` if you need the tools.

```bash
git clone https://github.com/hjingsuper/remmini.git
cd remmini
./script/build_and_run.sh
```

The script builds, checks and launches the app. Next time, open `dist/RemMini.app` directly. Right-click the floating pet to access the menu or quit.

- **Play demo** runs a 17-second tour with seven actions. No Codex account needed.
- **Follow Codex tasks** enables local task tracking. It is off by default. Try asking Codex to find a function, read it and add a test.
- **Import local artwork** accepts a V3 sprite sheet or a folder. Select **Use built-in Sprout** to switch back.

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

The [MIT license](LICENSE) covers this code and its original example. Artwork you import retains its own licensing terms.
