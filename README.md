# RemMini

[在线预览与安装](https://hjingsuper.github.io/remmini/) · [English](README.en.md) · [图集格式](docs/artwork.md) · [开发与测试](docs/development.md)

**一只会跟着 Codex 工作的 macOS 桌宠。** 试试把鼠标绕着角色转一圈，或者让它翻书、写代码、打个盹。

| [雷姆 · 试动作](https://hjingsuper.github.io/remmini/#rem-xl) | [小芽 · 试动作](https://hjingsuper.github.io/remmini/#sprout-mini) |
| :---: | :---: |
| [![雷姆挥手](docs/pets/rem-xl/wave.gif)](https://hjingsuper.github.io/remmini/#rem-xl) | [![小芽挥手](docs/pets/sprout-mini/wave.gif)](https://hjingsuper.github.io/remmini/#sprout-mini) |
| [下载雷姆 · macOS 应用](https://github.com/hjingsuper/remmini/releases/download/v3.0.0/RemMini-Rem.zip) | [下载小芽 · macOS 应用](https://github.com/hjingsuper/remmini/releases/download/v3.0.0/RemMini-Sprout.zip) |

两只宠物都能在网页试播 **19 组动作、8 向跑动和 16 向视线**。跑动包含在 19 组内。点「16 向视线」后移动鼠标或在预览区滑动，选角度可以定格。网页只播放动画，任务联动由 macOS 播放器完成。

## 安装 V3 增强版

**macOS 14 及以上，支持 Apple 芯片和 Intel。** 两个应用都带有播放器、所选角色的 V3 主图和扩展图。首次启动默认只读跟随本机 Codex 任务，可在右键菜单关闭。无需编译或手动导入。

- **从角色页安装**。点「用 Codex 安装并启动」，检查并发送新对话中的安装请求。也可以用页面的 curl 命令。
- **直接下载**。点上表中的应用链接，解压后将应用移入「应用程序」并打开。
- **终端安装**。有 Node.js 18+ 和 Git 时，任选一条命令。安装器核对 SHA-256 和应用签名，安装到 `~/Applications` 后自动启动。同名应用已存在时停止，原文件和设置保留。

```bash
npx -y github:hjingsuper/remmini#v3.0.0 add rem-xl
npx -y github:hjingsuper/remmini#v3.0.0 add sprout-mini
```

应用经过本地签名，尚未通过 Apple 公证。首次打开下载包可能受到 macOS 限制。可查看[发布说明与校验值](https://github.com/hjingsuper/remmini/releases/tag/v3.0.0)或从源码构建。安装只针对独立播放器，保留 Codex 原生宠物设置。若已有另一只桌宠在显示，可在原客户端里关闭它。

## 开始使用

1. **右键 → 跟随 Codex 任务**。首次运行已勾选，之后保留你的选择。试着让 Codex 搜索一个函数、读实现，再补一条测试。
2. **右键 → 播放演示**。约 17 秒看完挥手、搜索、阅读、打字、检查、跳跃和打盹。离线也能用。
3. **右键 → 导入本地图集**。换成自己的 V3 角色，也可以切回随应用提供的角色。

![小芽的工作扩展示例，依次为搜索、阅读、写代码和打盹](docs/sprout.gif)

| 操作 | 反应 |
| --- | --- |
| 在附近移动鼠标 | 目光跟随 16 个方向。停下约 0.85 秒后回到任务 |
| 悬停、双击、拖动 | 挥手、跳跃、沿 8 个方向奔跑 |
| 多个会话同时运行 | 最近的明确操作优先，另一个会话的思考不会把它盖住 |
| 任务结束或遇到错误 | 短暂检查结果或低头，再回到待机 |
| 空闲 | 可选 1、3、5、10 分钟后打盹或关闭。新任务和附近的鼠标移动都能唤醒 |

## 其他安装方式

- **只安装原生图集**。在上方命令末尾加 `--codex-v3`，旧版兼容可用 `--codex-v2`。只写入 `$CODEX_HOME/pets/<id>`（默认 `~/.codex/pets/<id>`）下的清单和主图，已存在时停止。原生动作由客户端决定，独立任务联动需要 RemMini 播放器。
- **只装应用暂不启动**。使用 `--no-launch`。原来的 `--v3` 参数与现在的默认安装效果相同。
- **从源码构建**。需要 Swift 5.9+ 和 Xcode 命令行工具。下面的脚本会构建、检查并打开内置雷姆的 `dist/RemMini.app`。

```bash
git clone https://github.com/hjingsuper/remmini.git
cd remmini
./script/build_and_run.sh
```

## 换成自己的角色

运行下面的命令，导出一套可修改的透明 PNG 示例。目标目录需要尚未存在。

```bash
./script/export_example.sh "$HOME/Desktop/Sprout"
```

右键导入桌面的 `Sprout` 文件夹即可验证。主图 `spritesheet.png` 提供移动、表情和视线，`activities.png` 增加阅读、打字、搜索和打盹。也支持 WebP。详细布局见[图集格式](docs/artwork.md)。

## 关于隐私和兼容性

- 小芽的演示、鼠标互动和导入均可离线使用。导入只保存本机路径，移动原文件后需要重新选择。
- 开启任务联动后，RemMini 以只读方式访问本机 Codex 数据目录（默认 `~/.codex`，支持启动时传入绝对路径 `CODEX_HOME`）内的 `state_5.sqlite` 和 `thread_history_1.sqlite`，查看最近 48 个符合条件的用户会话。分类依据是任务状态和工具事件。遇到未分类的终端操作时，会在内存中解析命令名和部分选项。
- 播放器不会执行这些命令，不上传聊天、命令或图集。普通启动不写动作日志。开发诊断选项见[开发与测试](docs/development.md)。
- 这是独立的社区项目。Codex 的本地数据库结构可能变化，无法联动时仍可使用互动和演示。短时间内连续执行多个工具时，可能只看到最近的动作。

## 许可

[MIT](LICENSE) 适用于代码和原创小芽。雷姆为非官方同人桌宠，角色及美术单独处理，详见[素材说明](ARTWORK.md)。
