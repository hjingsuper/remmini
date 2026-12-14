export const tag = "v3.1.0"
export const appLink = "https://github.com/hjingsuper/remmini/releases/download/" + tag + "/RemMini.zip"

const common = "codex macOS V3 增强版 enhanced V2 兼容版 legacy " +
  "待机 挥手 跳跃 等待 打盹 失败 思考 阅读 写代码 编程 搜索 查找资料 检查 打瞌睡 任务联动 8向跑动 16向视线 " +
  "idle wave jump wait nap failed think read code search review coding run gaze tracking"
const normalize = value => value.normalize("NFKC").toLowerCase().replace(/[-_]/g, "")
export function searchCatalog(pets) {
  const index = Object.entries(pets).map(([id, pet]) => ({
    id, kind: pet.kind,
    text: normalize([id, pet.name, pet.description, pet.author, ...pet.tags, pet.aliases, common].join(" "))
  }))
  return (query, kind = "all") => {
    const terms = normalize(query).trim().split(/\s+/)
    return index.filter(pet => (kind === "all" || pet.kind === kind) &&
      terms.every(term => pet.text.includes(term))).map(pet => pet.id)
  }
}
