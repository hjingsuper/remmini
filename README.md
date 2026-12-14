# RemMini

**一个 macOS 播放器，按需安装不同的 V3 桌宠。** 阅读、写代码、搜索和打盹都有对应动作。新角色共用同一套任务联动和鼠标交互。

[打开图鉴](https://hjingsuper.github.io/remmini/) · [一张图制作与投稿](CONTRIBUTING.md) · [English](README.en.md) · [图集](docs/artwork.md) · [开发与测试](docs/development.md)

| [雷姆](https://hjingsuper.github.io/remmini/#rem-xl) | [小芽](https://hjingsuper.github.io/remmini/#sprout-mini) |
| --- | --- |
| ![雷姆挥手](https://hjingsuper.github.io/remmini/pets/rem-xl/wave.gif) | ![小芽挥手](https://hjingsuper.github.io/remmini/pets/sprout-mini/wave.gif) |

## 用一张图投稿

打开图鉴的「制作与投稿」，点「用 Codex 制作」，附上一张角色参考图。也可以在本仓库的 Codex 对话中输入以下请求。

> 用 $remmini-pet 根据这张图创作完整的 V3 增强版桌宠。请生成动作、检查并本地预览，确认署名和分发许可后，帮我从我的 Fork 提交 PR。

需要支持图像生成的 Codex、Node.js 22+ 和 Git。Codex 负责绘制和修正，工具负责组装检查。每只宠物只新增 `pets/<id>/` 中的清单、两张图集和许可。PR 生成审阅图和 GIF，维护者审核合并后，网站自动更新。详见[投稿指南](CONTRIBUTING.md)。也可以[在 GitHub 公开图片请求协助](https://github.com/hjingsuper/remmini/issues/new?template=pet.yml)。

## 安装 V3 增强版

支持 macOS 14+、Apple 芯片和 Intel。图鉴可直接预览 19 组动作（含 8 向跑动）及 16 向视线。

- **推荐**。打开任意角色的详情页，点「用 Codex 安装并启动」。首次安装播放器与角色，以后复用同一个播放器。
- **已装播放器**。点击详情页的「用播放器安装」，在应用内确认。右键「切换宠物」可选择其他已安装角色。
- **手动安装**。下载 [RemMini.zip](https://github.com/hjingsuper/remmini/releases/download/v3.1.0/RemMini.zip)，解压并将 RemMini.app 移到用户的「应用程序」目录。初次打开显示内置小芽，再通过网页安装喜欢的角色。也可解压下载的 V3 纯素材包，右键「导入本地图集」。
- **命令行**。使用 Node.js 18+ 和 Git，任选一个命令，或把 ID 换成已上架的其他角色。

```bash
npx -y github:hjingsuper/remmini#v3.1.0 add rem-xl
npx -y github:hjingsuper/remmini#v3.1.0 add sprout-mini
```

脚本校验发行包、签名、可执行文件和角色包。播放器安装在 `~/Applications/RemMini.app`，角色在 `~/Library/Application Support/RemMini/Pets/<id>/`。已有相同素材可重复选择，遇到冲突时保留原文件。应用为本地签名，未通过 Apple 公证，macOS 可能限制首次打开。见[发布说明和校验值](https://github.com/hjingsuper/remmini/releases/tag/v3.1.0)。

旧版的独立应用和偏好不会被删除或迁移。若仍有旧版窗口，先退出旧播放器以免出现两个桌宠。新版右键可导入原来的本地素材。

## 互动与隐私

![小芽的工作动作](docs/sprout.gif)

- 移动鼠标控制视线，悬停挥手、双击跳跃，拖动时按方向奔跑。右键可切换角色、播放演示、选择尺寸和打盹时间。
- 首次运行默认只读跟随本机 Codex 任务，可右键关闭。访问 `~/.codex` 或绝对路径 `CODEX_HOME` 下的 `state_5.sqlite` 和 `thread_history_1.sqlite`，查看最近 48 个符合条件的用户会话。根据任务状态和工具事件判断动作，必要时在内存中识别命令名和部分参数。客户端结构变化或不透明的命令可能影响识别。
- 普通播放不上传对话、命令或图集，不写动作日志。安装时访问 GitHub Releases 和本项目的公开素材站。安装后可离线预览，网页本身不读取 Codex 任务。
- 命令末尾可加 `--no-launch` 只安装并记录选择。显式使用 `--codex-v3` 或 `--codex-v2` 只将清单和主图安装到 Codex 原生宠物目录，保留已有文件。完整任务联动由独立播放器提供。

[MIT](LICENSE) 适用于代码和原创小芽。雷姆为非官方同人桌宠。各角色美术分别授权，详见[素材说明](ARTWORK.md)。
