# RemMini

**给 Codex 一张角色图，做一只会跟着你工作的 macOS 桌宠。** Codex 查资料时，桌宠举起放大镜，读代码时翻书，写代码时敲键盘，空闲久了还会打盹。所有角色共用一个播放器。

[打开图鉴](https://hjingsuper.github.io/remmini/) · [用一张图投稿](#用一张图投稿) · [安装 V3 增强版](#安装-v3-增强版) · [English](README.en.md) · [图集](docs/artwork.md) · [开发与测试](docs/development.md)

| [雷姆](https://hjingsuper.github.io/remmini/#rem-xl) | [小芽](https://hjingsuper.github.io/remmini/#sprout-mini) | [圣歌医师](https://hjingsuper.github.io/remmini/#hymn-healer) |
| :---: | :---: | :---: |
| ![雷姆挥手](https://hjingsuper.github.io/remmini/pets/rem-xl/wave.gif) | ![小芽挥手](https://hjingsuper.github.io/remmini/pets/sprout-mini/wave.gif) | ![圣歌医师挥手](https://hjingsuper.github.io/remmini/pets/hymn-healer/wave.gif) |

## 用一张图投稿

**把下面这段话和一张角色图一起发给支持图像生成的 Codex。** 建议选轮廓清晰的全身图。你也可以打开[图鉴](https://hjingsuper.github.io/remmini/)，选择「制作与投稿 → 用 Codex 制作」。

```text
请用我附的图制作 RemMini V3 增强版桌宠。如果没收到图片，先让我上传。
克隆 https://github.com/hjingsuper/remmini 或复用已有仓库，
按 .agents/skills/remmini-pet/SKILL.md 的步骤制作。
生成 19 组动作（含 8 向跑动）和 16 向视线，检查并修复问题，给我看本地预览。
如果使用 macOS，请同时验证安装和 Codex 任务联动。
等我确认效果、署名和公开分发许可，并同意投稿后，再创建或复用我的 GitHub Fork。
在新分支只提交新宠物的四个文件，向 hjingsuper/remmini:main 发起 PR。
把 PR 链接发给我，交由维护者审核合并。
```

- **制作**需要 Git、Node.js 22+ 和 npm。Codex 负责绘制和组装动画，你无需手写代码。只想自己用，预览后就可以停下，无需登录 GitHub。
- **投稿**时登录 GitHub，确认素材允许转换格式、公开展示和下载。PR 只包含清单、两张图集和许可文件，参考图和草稿不提交到仓库。
- 维护者审核并合并 PR 后，桌宠会**自动上架**，其他人就能从图鉴安装。

[查看圣歌医师的投稿示例](https://github.com/hjingsuper/remmini/pull/1) · [完整投稿指南](CONTRIBUTING.md) · [在 GitHub 公开图片请求协助](https://github.com/hjingsuper/remmini/issues/new?template=pet.yml)

## 安装 V3 增强版

支持 macOS 14+、Apple 芯片和 Intel。图鉴可直接预览 19 组动作（含 8 向跑动）及 16 向视线。

- **推荐**。打开任意角色的详情页，点「用 Codex 安装并启动」。首次安装播放器与角色，以后复用同一个播放器。
- **已装播放器**。点击详情页的「用播放器安装」，在应用内确认。右键「切换宠物」可选择其他已安装角色。
- **手动安装**。下载 [RemMini.zip](https://github.com/hjingsuper/remmini/releases/download/v3.1.0/RemMini.zip)，解压并将 RemMini.app 移到用户的「应用程序」目录。初次打开显示内置小芽，再通过网页安装喜欢的角色。也可解压下载的 V3 纯素材包，右键「导入本地图集」。
- **命令行**。需要 Node.js 18+ 和 Git。按角色复制一条命令，或将最后的 ID 换成图鉴中的其他角色 ID。

雷姆

```bash
npx -y github:hjingsuper/remmini#v3.1.0 add rem-xl
```

小芽

```bash
npx -y github:hjingsuper/remmini#v3.1.0 add sprout-mini
```

圣歌医师

```bash
npx -y github:hjingsuper/remmini#v3.1.0 add hymn-healer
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
