# 开发与测试 · Development

[中文](../README.md) · [English](../README.en.md)

RemMini is a Swift Package Manager executable using AppKit, Core Graphics, Image I/O and SQLite. There are no external package dependencies. Development builds target the current Mac. One universal release app targets arm64 and x86_64. It includes the procedural Sprout fallback and loads installed pets at runtime.

## 常用命令 · Commands

Run these from the repository root.

| Command | Effect |
| --- | --- |
| `./script/build_and_run.sh` | Build, run offline checks, sign and launch `dist/RemMini.app` |
| `./script/build_and_run.sh --build` | Build and check without launching |
| `./script/build_and_run.sh --package` | Build and sign the universal macOS 14+ player and write RemMini.zip and SHA256SUMS under `dist/` |
| `./script/check_player.sh` | Test the built-in example and playback using a temporary database |
| `./script/check_player.sh /path/to/pack` | Also validate a local image or folder |
| `./script/check_player.sh --live` | Also read the current user's Codex databases |
| `./script/export_example.sh /path/to/new-folder --preview` | Export two example PNGs and the README animation |
| `xcrun swift-format lint --strict Package.swift Sources/RemMini/*.swift Checks/Verify.swift script/Example.swift` | Check formatting with the Swift toolchain |

`--build` is safe to use while another install is open. Quit the app if it was launched from this checkout's `dist` folder before replacing it. A regular launch only restarts the app built in this checkout.

## 运行逻辑 · Runtime

- [Motion.swift](../Sources/RemMini/Motion.swift) maps actions to timing and frames. Dragging and explicit previews take priority. A pointer that keeps moving cannot indefinitely replace a work animation. Reduce Motion uses still poses.
- [Sprout.swift](../Sources/RemMini/Sprout.swift) draws the example at runtime. [Artwork.swift](../Sources/RemMini/Artwork.swift) validates user-supplied images before switching characters. See [sprite layout](artwork.md).
- [TaskReader.swift](../Sources/RemMini/TaskReader.swift) reads up to 48 recent, unarchived top-level user sessions. It opens the local SQLite files read-only when tracking is enabled. In-progress turns with no updates for four hours are ignored. A concrete action outranks a generic thinking state. Completed tools are eligible for about 2.6 seconds. An unclassified command ending within 350 ms of a recognized sibling can inherit its action.
- [CommandActivity.swift](../Sources/RemMini/CommandActivity.swift) recognizes a limited set of command names and options locally. It never executes the commands. An opaque script can appear as thinking.
- [Checks/Verify.swift](../Checks/Verify.swift) exercises all 92 displayed tiles, 19 animated actions, 16 gaze directions, nap and wake behavior, concurrent turns and simulated time. The default checks require no Codex data.

## 诊断 · Diagnostics

普通启动不写动作日志。应用首次运行默认只读跟随本机 Codex 任务，右键关闭后会保留选择。只有显式选择诊断参数才会记录下列计数。验证默认开关请使用 `--verify`，下表中的两种任务监控模式会在采样期间临时启用读取。

| Launch flag | Sampling behavior |
| --- | --- |
| `--verify` | Record window and drawing counters for 90 seconds, respecting the task tracking preference |
| `--monitor` | Track tasks for 10 minutes. When launched from a Codex turn, exclude that supervising turn |
| `--wake-check` | Requires an active Codex turn. Temporarily follow that turn's real tools and count gaps as idle. End early with the command below or wait up to 12 minutes |

The current diagnostic directory is recorded in `dist/.rem-session`. During a wake check, use `touch "$(cat dist/.rem-session)/finish"` to stop sampling and restore normal tracking preferences. Diagnostic logs stay in the system temporary directory.

In `health.jsonl`, `requested` is the task action, `target` includes local interactions and `row` and `column` identify the last painted tile, indexed from zero. `ordered` tracks the window's presence and `visible` also checks occlusion. A lock screen can cover a window that is still drawing. Logs contain timestamps, process IDs, counts, action indices, settings and flags. They omit chat text, commands and file contents.

## 展示与安装 · Gallery and installer

Pet data lives in `pets/<id>/`. See [the submission guide](../CONTRIBUTING.md). The artwork tools run under Node 22+ and do not ship in the player. The gallery is generated under `dist/site` from the source in `docs` and validated pet folders. The public catalog contains no executable contributor code.

```bash
npm ci --prefix tools --ignore-scripts
npm test
python3 -m http.server 8000 --bind 127.0.0.1 --directory dist/site
```

The build checks metadata, file types, atlas geometry, nonempty cells and duplicate poses. It generates uncompressed flat ZIPs, the compatibility atlas, GIFs and a SHA-256 for each installable pack. Check the proof in `dist/review/` and the [local gallery](http://127.0.0.1:8000/). Update the timings in `docs/motions.json` together with Swift playback. CI checks the same build. Review attachments never go live on PRs. The publish job runs after successful validation on the upstream main branch only. GitHub Pages uses the GitHub Actions publishing source. To republish, run [Pet gallery](https://github.com/hjingsuper/remmini/actions/workflows/gallery.yml) on main.

The player uses a local library with an active ID. The installer verifies the shared app and invokes `--install-pack` with a data-only archive and checksum. The `remmini://install/<id>` handler requests confirmation and fetches only the corresponding published pack. The app validates and selects the pack before display. It preserves different local files. To test with no network or live Codex data, run the following commands after packaging and generating the site.

```bash
./script/check_player.sh --archive rem-xl dist/site/pets/rem-xl/rem-xl-v3.zip
HOME="$(mktemp -d)" REMMINI_ARCHIVE="$PWD/dist/RemMini.zip" REMMINI_PACK_DIR="$PWD/dist/site/pets" node bin/remmini.js add rem-xl --no-launch
```

For a player release, use a new version in `package.json`, `docs/catalog.js`, `docs/index.html`, the installer and the build script. Build once with `./script/build_and_run.sh --package`. Pin both the ZIP and executable hashes printed by the script in `docs/install.sh`. Test the exact build. Publish the ZIP and SHA256SUMS to the matching release tag. The binary is ad-hoc signed with the hardened runtime and has no Apple notarization. Pet-only merges require no player release.

## 提交之前 · Before contributing

Keep reference images, task data, builds, runtime logs and personal packs out of commits. Pet PRs may only add the four documented files under one previously unused ID. Submit tooling changes separately.
