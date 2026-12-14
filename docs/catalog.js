export const pets = {
  "rem-xl": {
    name: "雷姆|Rem",
    description: "蓝发女仆，陪你读代码、查资料，偶尔打个盹。|A blue-haired maid who reads, searches and occasionally naps.",
    kind: "fan", tags: ["同人|Fan art", "女仆|Maid", "蓝发|Blue hair"],
    aliases: "蕾姆 leimu re:zero anime 动漫 从零开始的异世界生活",
    app: "RemMini-Rem.zip"
  },
  "sprout-mini": {
    name: "小芽|Sprout",
    description: "头顶两片嫩叶，陪你读代码、查资料，忙完就打个盹。|Two little leaves, a book and a laptop. Time for a nap after work.",
    kind: "original", tags: ["原创|Original", "植物|Plant", "像素|Pixel"],
    aliases: "xiaoya 小叶子 萌芽 绿叶 绿色 green leaves leaf",
    app: "RemMini-Sprout.zip"
  }
}

export const tag = "v3.0.0"
export const appLink = id => "https://github.com/hjingsuper/remmini/releases/download/" + tag + "/" + pets[id].app

const common = "hjingsuper codex macOS V3 增强版 enhanced V2 兼容版 legacy " +
  "待机 挥手 跳跃 等待 打盹 失败 思考 阅读 写代码 编程 搜索 查找资料 检查 打瞌睡 任务联动 8向跑动 16向视线 " +
  "idle wave jump wait nap failed think read code search review coding run gaze tracking"
const normalize = value => value.normalize("NFKC").toLowerCase().replace(/[-_]/g, "")
const index = Object.entries(pets).map(([id, pet]) => ({
  id, kind: pet.kind,
  text: normalize([id, pet.name, pet.description, ...pet.tags, pet.aliases, common].join(" "))
}))

export function findPets(query, kind = "all") {
  const terms = normalize(query).trim().split(/\s+/)
  return index.filter(pet => (kind === "all" || pet.kind === kind) &&
    terms.every(term => pet.text.includes(term))).map(pet => pet.id)
}
