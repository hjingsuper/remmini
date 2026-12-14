# 开发与测试 · Development

[中文](../README.md) · [English](../README.en.md)

RemMini is a Swift Package Manager executable using AppKit, Core Graphics, Image I/O and SQLite. There are no external package dependencies. Development builds target the current Mac. The release apps target arm64 and x86_64, bundle the selected V3 artwork and use independent preference domains.

## 常用命令 · Commands

Run these from the repository root.

| Command | Effect |
| --- | --- |
| `./script/build_and_run.sh` | Build, run offline checks, sign and launch `dist/RemMini.app` |
| `./script/build_and_run.sh --build` | Build and check without launching |
| `./script/build_and_run.sh --package` | Build both universal macOS 14+ apps, check the bundled artwork and signatures, then write ZIPs and SHA256SUMS under `dist/` |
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

The website, the default `add` command and its `--v3` alias install the same app from GitHub Releases. To verify a release candidate offline, set `REMMINI_ARCHIVE` to the exact ZIP path, point `HOME` at an empty temporary directory and run `node bin/remmini.js add rem-xl --no-launch`. The installer checks the pinned SHA-256 before unpacking and preserves existing apps. Only explicit `--codex-v2` or `--codex-v3` requests install native artwork.

For a new release, build once with `--package`. Update the version and hashes in `docs/install.sh`, gallery links, package version and both READMEs. Verify both exact archives, then publish those ZIPs and `SHA256SUMS` on the matching release tag. The current build uses an ad-hoc signature with the hardened runtime and has no Apple notarization.

The static site in `docs/` runs without a JavaScript build step. Run `python3 -m http.server 8000 --bind 127.0.0.1 --directory docs` from the project root and open [the local gallery](http://127.0.0.1:8000/). Run `npm test` with Node.js 18+ to check the stored packages, GIFs, CLI and overwrite protection in temporary directories. No npm dependencies are needed.

Run `./script/build_gallery.sh` on macOS with the WebP command line tools installed to rebuild Sprout, GIFs, motion timings and V2 compatibility packs. The script reads the published Rem V3 sheets from the existing ZIP. It does not search local pet directories. The website reads the same V3 archive that visitors download. Its timing data comes from `Motion.swift`. Keep the ZIP files flat and uncompressed so `docs/pack.js` can read and verify the entries. Review [artwork terms](../ARTWORK.md) before distributing assets.

## 提交之前 · Before contributing

Use a clean checkout to test the default build. Keep personal sprites, paths, task data, signed builds and runtime logs out of commits. Bug reports can use the built-in Sprout and a short sequence of reproducible steps.
