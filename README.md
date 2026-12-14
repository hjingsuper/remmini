# RemMini

[在线预览与安装](https://hjingsuper.github.io/remmini/) · [English](README.en.md) · [图集格式](docs/artwork.md) · [开发与测试](docs/development.md)

**一只会跟着 Codex 工作的 macOS 桌宠。** 试试把鼠标绕着角色转一圈，或者让它翻书、写代码、打个盹。

| [雷姆 · 试动作](https://hjingsuper.github.io/remmini/#rem-xl) | [小芽 · 试动作](https://hjingsuper.github.io/remmini/#sprout-mini) |
| :---: | :---: |
| [![雷姆挥手](docs/pets/rem-xl/wave.gif)](https://hjingsuper.github.io/remmini/#rem-xl) | [![小芽挥手](docs/pets/sprout-mini/wave.gif)](https://hjingsuper.github.io/remmini/#sprout-mini) |
| [Codex V2](https://hjingsuper.github.io/remmini/pets/rem-xl/rem-xl.codex-pet.zip) · [RemMini V3](https://hjingsuper.github.io/remmini/pets/rem-xl/rem-xl-v3.zip) | [Codex V2](https://hjingsuper.github.io/remmini/pets/sprout-mini/sprout-mini.codex-pet.zip) · [RemMini V3](https://hjingsuper.github.io/remmini/pets/sprout-mini/sprout-mini-v3.zip) |

两只宠物都能在网页试播 **19 组动作、8 向跑动和 16 向视线**。跑动包含在 19 组内。点「16 向视线」后移动鼠标或在预览区滑动，选角度可以定格。网页只播放动画，任务联动由 macOS 播放器完成。

## 安装到 Codex

打开上方角色页，点「在 Codex 中安装」，在新对话中检查并发送安装请求。也可以复制下方命令，任选一只。需要 Node.js 18+ 和 Git。

```bash
npx -y github:hjingsuper/remmini add rem-xl
npx -y github:hjingsuper/remmini add sprout-mini
```

默认使用 **V2 兼容包**，含 9 组基础动作和 16 向视线。支持 V3 主图的客户端可在命令末尾加 `--codex-v3` 使用八向跑动。实际触发哪些动作取决于客户端。安装器只向 `$CODEX_HOME/pets/<id>` 写入清单和主图，未设置时使用 `~/.codex/pets/<id>`。已有同名目录时停止。手动安装可将 V2 ZIP 里的两个文件解压到同一路径。然后在 Codex 选择宠物，必要时重新打开客户端。

## 使用 RemMini 增强版

**希望宠物跟着真实任务阅读、写代码、搜索和打盹，选 RemMini V3。** 它比 V3 主图多一张 `activities.webp` 扩展图。以下步骤安装独立播放器，和 Codex 自带的宠物分开运行。

需要 macOS 14 或更高版本、Swift 5.9 或更高版本和 Xcode 命令行工具。首次安装工具可运行 `xcode-select --install`。

```bash
git clone https://github.com/hjingsuper/remmini.git
cd remmini
./script/build_and_run.sh
```

首次运行会编译、检查动画并打开小芽。之后可以直接双击 `dist/RemMini.app`。应用以桌面浮窗运行，右键点击角色即可操作或退出。

1. **右键 → 播放演示**。约 17 秒看完挥手、搜索、阅读、打字、检查、跳跃和打盹。
2. **右键 → 跟随 Codex 任务**。默认关闭。开启后，试着让 Codex 搜索一个函数、读实现，再补一条测试。
3. **右键 → 导入本地图集**。把上表中的雷姆 V3 包解压到固定目录，选择该文件夹。也可先执行 `npx -y github:hjingsuper/remmini add rem-xl --v3`，再选 `~/RemMini/Pets/rem-xl`。选择「使用内置小芽」可随时切回。

![小芽的工作扩展示例，依次为搜索、阅读、写代码和打盹](docs/sprout.gif)

| 操作 | 反应 |
| --- | --- |
| 在附近移动鼠标 | 目光跟随 16 个方向。停下约 0.85 秒后回到任务 |
| 悬停、双击、拖动 | 挥手、跳跃、沿 8 个方向奔跑 |
| 多个会话同时运行 | 最近的明确操作优先，另一个会话的思考不会把它盖住 |
| 任务结束或遇到错误 | 短暂检查结果或低头，再回到待机 |
| 空闲 | 可选 1、3、5、10 分钟后打盹或关闭。新任务和附近的鼠标移动都能唤醒 |

## 换成自己的角色

运行下面的命令，导出一套可修改的透明 PNG 示例。目标目录需要尚未存在。

```bash
./script/export_example.sh "$HOME/Desktop/Sprout"
```

右键导入桌面的 `Sprout` 文件夹即可验证。主图 `spritesheet.png` 提供移动、表情和视线，`activities.png` 增加阅读、打字、搜索和打盹。也支持 WebP。详细布局见[图集格式](docs/artwork.md)。

## 关于隐私和兼容性

- 小芽的演示、鼠标互动和导入均可离线使用。导入只保存本机路径，移动原文件后需要重新选择。
- 开启任务联动后，RemMini 以只读方式访问 `~/.codex/state_5.sqlite` 和 `~/.codex/thread_history_1.sqlite`，查看最近 48 个符合条件的用户会话。分类依据是任务状态和工具事件。遇到未分类的终端操作时，会在内存中解析命令名和部分选项。
- 播放器不会执行这些命令，不上传聊天、命令或图集。普通启动不写动作日志。开发诊断选项见[开发与测试](docs/development.md)。
- 这是独立的社区项目。Codex 的本地数据库结构可能变化，无法联动时仍可使用互动和演示。短时间内连续执行多个工具时，可能只看到最近的动作。

## 许可

[MIT](LICENSE) 适用于代码和原创小芽。雷姆为非官方同人桌宠，角色及美术单独处理，详见[素材说明](ARTWORK.md)。
