# 本地图集 · Local artwork

[中文](../README.md) · [English](../README.en.md)

## 公开下载 · Public packs

打开[雷姆](https://hjingsuper.github.io/remmini/#rem-xl)或[小芽](https://hjingsuper.github.io/remmini/#sprout-mini)的展示页。V2 包包含 `pet.json` 和 1536 × 2288 的主图。RemMini V3 包包含 `pet.json`、1536 × 3536 的主图和 768 × 832 的扩展图。通过 Codex 安装会自动配置统一播放器和所选角色。单独下载的播放器内置小芽，可通过详情页安装更多角色。只需要素材时，可在「素材预览」中下载「V3 纯素材包」，也可以点击图集缩略图放大并单独下载。角色和美术适用[各自的许可](../ARTWORK.md)。

The V2 compatibility pack reuses the V3 cells to fill the nine variable-length loops (6, 8, 8, 4, 5, 8, 6, 6, 6 frames). It keeps the neutral pose in row 1, column 7 and the 16 look directions in rows 10–11. Each GIF archive contains 19 actions plus one clockwise gaze cycle. The Codex install command adds both V3 sheets to the shared player. Under **Artwork**, select **V3 artwork ZIP** for the full pack or click a sheet thumbnail to enlarge and download it separately.

## 做一套自己的桌宠

有一张参考图即可开始[用 Codex 制作并投稿](../CONTRIBUTING.md)。如果希望手工绘制，可用下面的示例模板。

1. 在仓库根目录执行 `./script/export_example.sh "$HOME/Desktop/Sprout"`。脚本只导出内置示例，并要求目标目录不存在。
2. 用自己的角色替换图片里的对应格子。每个格子宽 192 像素、高 208 像素，背景透明。各帧中的脚底基线尽量对齐。
3. 右键点击桌宠，选择「导入本地图集…」。可以选主图、含主图的文件夹，或带有以下资源布局的旧版 RemMini.app。修改磁盘文件后，重新选择即可刷新。

导入不会改写应用包。只保存所选路径并在启动时重新读取。导入失败会保留当前角色。重启时找不到原文件，会切回随应用提供的角色。选择随附角色会清除记住的路径。

## Import a local pack

Export a template with the command above, replace the tiles, then right-click the pet and choose **Import local artwork…**. Choose the main sheet, a folder or an older RemMini app bundle with the layout below. Select it again to reload edits. The app saves a path and reads only the images. A failed import leaves the current character in place. Missing artwork on launch falls back to the bundled pet.

```text
Sprout/
  spritesheet.png
  activities.png             (optional)

Existing.app/Contents/Resources/
  Rem/spritesheet.webp
  activities.webp            (optional)
```

Both images can be static PNG or WebP, up to 20 MiB per image. WebP takes precedence in a folder containing both formats. Use transparent backgrounds and align the feet across frames. Each tile measures **192 × 208 px**. Rows below start at 1 from the top, columns at 1 from the left.

## V3 主图 · Base sheet

**1536 × 3536 px · 8 × 17**. Use columns 1–4 for each animation. Gaze rows use all eight columns. The example stores a neutral reference at row 1, column 7. The player does not draw that reference. Leave unused tiles transparent.

| 行 / Row | 动作 / Action |
| --- | --- |
| 1 | 待机 / Idle |
| 2–3 | 右、左 / Run right, left |
| 4–5 | 挥手、跳跃 / Wave, jump |
| 6–9 | 失败、等待、思考、检查 / Failure, waiting, thinking, review |
| 10–11 | 视线 / Look up first, then clockwise in 22.5° steps |
| 12–13 | 上、下 / Run up, down |
| 14–17 | 右上、左上、右下、左下 / Run NE, NW, SE, SW |

## 扩展图 · Activity sheet

**768 × 832 px · 4 × 4**. Each row has four frames.

| 行 / Row | 动作 / Action | 未提供扩展图时 / Without this sheet |
| --- | --- | --- |
| 1 | 阅读 / Reading | 思考 / Thinking |
| 2 | 打字 / Typing | 思考 / Thinking |
| 3 | 搜索 / Searching | 思考 / Thinking |
| 4 | 打盹 / Napping | 待机 / Idle |

Use `./script/check_player.sh "$HOME/Desktop/Sprout"` to check the dimensions and required tiles without changing your current pet. Keep personal packs outside the repository. No private character art is required.
