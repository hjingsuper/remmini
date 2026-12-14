# 用一张图制作 RemMini 桌宠

[宠物图鉴](https://hjingsuper.github.io/remmini/) · [English instructions](#create-a-pet) · [图集规格](docs/artwork.md) · [只提交图片征集协助](https://github.com/hjingsuper/remmini/issues/new?template=pet.yml)

## 从一张图开始

在图鉴点「制作与投稿 → 用 Codex 制作」，在打开的对话中附上一张 PNG、JPEG 或 WebP。建议使用轮廓清晰、从头到脚完整的角色图。用支持图像生成的 Codex 会话，允许它在本地使用 Git、Node.js 22+ 和 npm。图像生成可能使用多次额度。GitHub 登录只在需要向远端投稿时使用。

也可以在 Codex 打开本仓库后附图，直接发送下面的话。

> 用 $remmini-pet 根据这张图制作 V3 增强版桌宠，帮我取名、生成全部动作、检查并预览。确认我的署名和素材公开范围后，通过我的 Fork 向 hjingsuper/remmini 提交一个 PR。

如果技能列表没刷新，直接让 Codex 读取 [SKILL.md](.agents/skills/remmini-pet/SKILL.md)。先在本地看效果，尤其检查侧脸方向、背面跑动、手上的道具和脚底。可以要求它只重画出错的一组。

参考图、草稿和生成中间文件保留在已忽略的 `work/<id>/` 中，不随宠物入库。使用图像生成时模型需要处理你附上的图片。**GitHub 上的 PR、提交和 Issue 附件会公开。** 如果你只想自己用，不要投稿。没有开发环境时可以通过上面的 Issue 模板请求社区协助，Issue 不会自动生成或发布宠物。

## 投稿内容

每个投稿 PR 只新增一个目录，ID 使用小写字母开头，可包含数字和连字符，最长 48 个字符。用稳定名称，例如 `orange-cat`，无需加版本号。

```text
pets/orange-cat/
  pet.json
  spritesheet.webp    1536 × 3536
  activities.webp      768 × 832
  LICENSE
```

`pet.json` 示例见下方。替换示例信息，按实际授权填写 `license`，在 LICENSE 里写明作者、来源、允许的使用和再分发范围。代码许可不会自动套用到你的角色。需要有权让本项目公开素材、转换格式、提供预览与下载。原创和同人均需写清来源。

```json
{
  "id": "orange-cat",
  "name": "小橘|Ginger",
  "description": "爱翻书的橘猫。|A bookish ginger cat.",
  "kind": "original",
  "tags": ["原创|Original", "猫|Cat"],
  "aliases": "xiaoju ginger orange cat",
  "author": "GitHub username",
  "license": "Custom"
}
```

`name`、`description`、每个标签均用一个半角竖线分隔中英文，每种语言分别最多 32、160、24 个字符。标签 1 至 6 个。`kind` 取 `original` 或 `fan`。`aliases` 是空格分隔的搜索别名，最多 256 个字符。署名和许可简称各最多 50 个字符。请用纯文本。

## 在本地复现

```bash
npm ci --prefix tools --ignore-scripts
npm run pet -- start /path/to/reference.png orange-cat
```

Codex 读取 `work/orange-cat/jobs.json`，用原图作参考生成六张透明动作板，同时填写工作目录中的清单和许可。脚本负责切格、对齐、校验和打包，**脚本本身不会调用模型**。图像工具不可用时可以换到支持图像生成的会话继续。

| 文件 | 从上到下的内容 |
| --- | --- |
| board-1.png | 待机、挥手、跳跃、等待 |
| board-2.png | 失败、思考、检查、打盹 |
| board-3.png | 向右、向左、向上、向下跑 |
| board-4.png | 右上、左上、右下、左下跑 |
| board-5.png | 阅读、打字、搜索 |
| board-6.png | 4 × 4 视线，正上方开始，顺时针每格 22.5° |

前五张每行 4 帧。可用同名动作的 2 × 2 透明 PNG 单独替换一行，例如 `coding.png`，视线覆盖图为 4 × 4 的 `gaze.png`。每格边缘留透明间距。组装成功后不会覆盖同名目录。重做时先把自己尚未提交的输出移回工作目录备份。

```bash
npm run pet -- assemble orange-cat
npm run pet -- check orange-cat
npm test
python3 -m http.server 8000 --bind 127.0.0.1 --directory dist/site
```

查看 [本机图鉴](http://127.0.0.1:8000/#orange-cat) 和 `dist/review/orange-cat.png`。macOS 还可以运行 `./script/check_player.sh pets/orange-cat`，或右键导入该目录实测。未合并前公开安装命令指向正式站，不会自动安装草稿。

## 从投稿到上架

1. 在自己的 [Fork](https://github.com/hjingsuper/remmini/fork) 建分支，基于上游最新 main。只提交上面的四个文件，勿提交参考图、草稿、应用、日志、压缩包或代码。修改已有角色请先联系维护者。
2. 向 `hjingsuper/remmini:main` 发起 PR，说明署名、素材来源、许可和验证结果。完成预览后将草稿标记为可供审核。首次参与者的工作流可能需要维护者允许运行。
3. GitHub Actions 校验文件范围、ID、许可声明、图集及动作，生成 `pet-review` 审阅附件。自动检查无法判断每个角度画得是否自然，也无法确认授权真实性。维护者下载附件看完整画面和 GIF，复核许可，决定是否合并。
4. 合并后主分支重新验证，生成图鉴、预览、GIF、校验值和 V3/V2 包并部署。成功后访问 `https://hjingsuper.github.io/remmini/#orange-cat` 即可安装。无需为新角色发布播放器。

## Create a pet

Open this repository in Codex with image generation available. Attach one reference image and send this request.

> Use $remmini-pet to make a complete V3 pet from my reference. Generate and inspect all poses, show a local preview, and submit a pull request from my fork once I confirm attribution and distribution rights.

Codex handles six generated boards, assembly and preview. Node 22+ and npm are needed for the authoring tools. Use `npm ci --prefix tools --ignore-scripts` and the commands above. Submit only the four files in one new pet folder. Include the source, credit and terms in LICENSE, with permission to convert, display and distribute the artwork. Review the 92 poses and all loops before requesting review. The gallery rebuilds after the maintainer merges. Never include private references in a PR or issue.
