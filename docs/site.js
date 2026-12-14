import { readPet, unpack } from "./pack.js"

import { searchCatalog, tag, appLink } from "./catalog.js?v=3.1.0"

const $ = id => document.getElementById(id)
const pets = await fetch("catalog.json", {cache:"no-cache"}).then(async r => {
  if (!r.ok) throw Error("Catalogue HTTP " + r.status)
  return r.json()
}).catch(error => {
  $("catalog-status").textContent = "图鉴加载失败，请刷新重试。 Gallery unavailable. Reload to retry."
  throw error
})
$("catalog-status").textContent = ""
const findPets = searchCatalog(pets)
const groups = [
  ["日常|Daily", "idle", "wave", "jump", "waiting", "nap", "failed"],
  ["工作|Work", "thinking", "reading", "coding", "searching", "review"],
  ["跑动|Run", "up", "upRight", "right", "downRight", "down", "downLeft", "left", "upLeft"],
  ["视线|Gaze", ...Array.from({length: 16}, (_, i) => i)]
]
const labels = {
  idle: "待机|Idle", wave: "挥手|Wave", jump: "跳跃|Jump", waiting: "等待|Wait",
  nap: "打盹|Nap", failed: "失败|Failed", thinking: "思考|Think", reading: "阅读|Read",
  coding: "写代码|Code", searching: "搜索|Search", review: "检查|Review",
  up: "向上|Up", upRight: "右上|Up right", right: "向右|Right", downRight: "右下|Down right",
  down: "向下|Down", downLeft: "左下|Down left", left: "向左|Left", upLeft: "左上|Up left"
}
const icons = {
  search: '<circle cx="10.6" cy="10.6" r="7.2"/><path d="m16 16 5.5 5.5"/>',
  eye: '<path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7-10-7-10-7Z"/><circle cx="12" cy="12" r="3"/>',
  arrow: '<path d="M6 18 18 6M6 6h12v12"/>',
  back: '<path d="M21 12H3m7-7-7 7 7 7"/>',
  sun: '<circle cx="12" cy="12" r="5"/><path d="M12 1v3m0 16v3M1 12h3m16 0h3M4 4l2 2m12 12 2 2M4 20l2-2M18 6l2-2"/>',
  moon: '<path d="M21 14a9 9 0 0 1-11-11 9.5 9.5 0 1 0 11 11Z"/>',
  expand: '<path d="M3 9V4h5m8 0h5v5m0 6v5h-5M8 20H3v-5"/>',
  close: '<path d="m5 5 14 14M19 5 5 19"/>',
  terminal: '<path stroke-width="2.8" d="m3 5 7 7-7 7m10 0h8"/>',
  pointer: '<path d="m5 2 15 12-7 1-4 6Z"/><path d="m13 15 4 6"/>',
  download: '<path stroke-width="2.25" d="M12 3v12m-5-5 5 5 5-5M3 15v5h18v-5"/>',
  copy: '<rect x="8" y="4" width="13" height="15" rx="2"/><path d="M15 19v1a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V9a2 2 0 0 1 2-2h3"/>',
  pause: '<path stroke-width="4.2" d="M8 5v14m8-14v14"/>',
  play: '<path fill="currentColor" d="M6 4v16l14-8Z"/>',
  film: '<rect x="2" y="3" width="20" height="18" rx="3"/><path d="M6 3v18M18 3v18M2 8h4m-4 8h4m12-8h4m-4 8h4M2 12h20"/>',
  link: '<path d="M10 14l4-4m-2 8-2 2a5.66 5.66 0 0 1-8-8l4-4a5.66 5.66 0 0 1 8 0m-4 8a5.66 5.66 0 0 0 8 0l4-4a5.66 5.66 0 0 0-8-8l-2 2"/>'
}
function icon(el, key) {
  el.querySelector("svg")?.remove()
  el.insertAdjacentHTML("afterbegin", '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linejoin="round" stroke-linecap="round" aria-hidden="true">' + icons[key] + '</svg>')
}

const stage = $("stage")
const canvas = $("character")
const ctx = canvas.getContext("2d")
let id, art, motions, group = 0, selected = "idle", version = 3, curl = false, lang = 0
const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)")
let paused = reducedMotion.matches
let following = false, angle = null, timer, frame = 0, noticeTimer
const t = pair => pair.split("|")[lang]
const path = (pet, suffix) => "pets/" + pet + "/" + pet + suffix + "?v=" + pets[pet].revision
const label = (el, value) => { el.title = value; el.setAttribute("aria-label", value) }
const active = (el, enabled) => el.setAttribute("aria-pressed", String(enabled))
function notice(message) {
  $("notice").textContent = t(message)
  clearTimeout(noticeTimer)
  noticeTimer = setTimeout(() => { $("notice").textContent = "" }, 2600)
}
const requests = new Map()
function load(url, decode) {
  if (!requests.has(url)) {
    const pending = fetch(url).then(async response => {
      if (!response.ok) throw new Error("Failed to load " + url)
      return decode(new Uint8Array(await response.arrayBuffer()))
    }).catch(error => { requests.delete(url); throw error })
    requests.set(url, pending)
  }
  return requests.get(url)
}
function files(pet, v) {
  const url = path(pet, v === 2 ? ".codex-pet.zip" : "-v3.zip")
  return load(url, bytes => readPet(bytes, pet, v))
}
const decoded = new Map()
function artwork(slug) {
  if (!decoded.has(slug)) {
    decoded.set(slug, files(slug, 3).then(pack =>
      Promise.all(["spritesheet.webp", "activities.webp"].map(name =>
        createImageBitmap(new Blob([pack.get(name)], { type: "image/webp" }))))
    ).catch(error => { decoded.delete(slug); throw error }))
  }
  return decoded.get(slug)
}

async function showPet() {
  if (!thumbnails.size) buildActions()
  canvas.classList.toggle("sprout", id === "sprout-mini")
  const current = id
  clearTimeout(timer)
  art = null
  ctx.clearRect(0, 0, 192, 208)
  delete canvas.dataset.pose
  $("loading").textContent = t("正在加载动作…|Loading poses…")
  render()
  observeAssets.observe($("export-title").closest("section"))
  try {
    const [sheets, timeline] = await Promise.all([
      artwork(current),
      load("motions.json", data => JSON.parse(new TextDecoder().decode(data)))
    ])
    if (current !== id) return
    motions = timeline
    art = sheets
    $("loading").textContent = ""
    for (const [action, button] of thumbnails) {
      const gaze = typeof action === "number"
      paint(button.querySelector("canvas"), gaze ? "gaze" : action, gaze ? action : 1)
    }
    draw()
  } catch (error) {
    if (current !== id) return
    $("loading").textContent = t("预览加载失败，请刷新重试|Unable to load preview. Reload to retry.")
    console.error(error)
  }
}

function paint(target, action, index) {
  const row = motions[action][0] + Math.floor(index / 8)
  const brush = target.getContext("2d")
  brush.clearRect(0, 0, target.width, target.height)
  brush.drawImage(art[Number(row >= 17)], (index % 8) * 192, (row % 17) * 208, 192, 208,
    0, 0, target.width, target.height)
  target.dataset.pose = row + "," + index % 8
}

function draw() {
  clearTimeout(timer)
  const looking = group === 3
  const action = looking ? "gaze" : selected
  const index = looking ? (angle ?? selected) : frame
  const pose = looking ? t("视线|Gaze") + " · " + index * 22.5 + "°" : t(labels[action])
  $("pose").textContent = pose
  canvas.setAttribute("aria-label", t(pets[id].name) + " · " + pose)
  const button = thumbnails.get(looking ? index : action)
  if (pressed !== button) {
    if (pressed) active(pressed, false)
    active(button, true)
    pressed = button
  }
  showGIF(action)
  if (!art) return
  paint(canvas, action, index)
  if (!looking) paint(button.querySelector("canvas"), action, index)
  if (!$("still").hidden) paint($("still"), action, index)
  if (!paused && (!looking || (following && angle === null))) {
    const timing = motions[action].slice(1)
    timer = setTimeout(() => {
      if (looking) selected = (selected + 1) % 16
      else frame = (frame + 1) % timing.length
      draw()
    }, looking ? 340 : timing[frame])
  }
}
function playback() {
  const play = $("play")
  const zoom = stage.classList.contains("zoom")
  icon($("expand"), zoom ? "close" : "expand")
  label($("expand"), t(zoom ? "收起预览|Close preview" : "放大预览|Expand preview"))
  icon(play, paused ? "play" : "pause")
  label(play, t(paused ? "播放|Play" : "暂停|Pause"))
  stage.classList.toggle("tracking", following)
  active($("follow"), following)
  label($("follow"), t(following ? "移动鼠标或滑动手指控制视线|Move or touch to direct the gaze" : "试试 16 向视线|Try 16-way gaze"))
  draw()
}
function choose(next, action, track = false) {
  group = next
  selected = action ?? groups[group][1]
  following = track
  angle = null
  frame = 0
  paused = group === 3 ? !track : false
  playback()
}

const thumbnails = new Map()
let pressed
function buildActions() {
  groups.forEach(([title, ...values], sectionIndex) => {
    const section = document.createElement("section")
    const heading = document.createElement("h2")
    heading.id = "category-" + sectionIndex
    heading.dataset.t = title
    section.setAttribute("aria-labelledby", heading.id)
    const grid = document.createElement("div")
    grid.className = "poses"
    grid.dataset.group = sectionIndex
    for (const [i, action] of values.entries()) {
      const button = document.createElement("button")
      button.dataset.action = action
      active(button, false)
      const thumb = document.createElement("canvas")
      thumb.width = 96
      thumb.height = 104
      thumb.getContext("2d").imageSmoothingQuality = "high"
      thumb.setAttribute("aria-hidden", "true")
      const caption = document.createElement("span")
      if (sectionIndex === 3) caption.textContent = i * 22.5 + "°"
      else caption.dataset.t = labels[action]
      button.append(thumb, caption)
      if (sectionIndex >= 2) {
        const arrow = document.createElement("i")
        arrow.textContent = "↑"
        arrow.setAttribute("aria-hidden", "true")
        arrow.style.transform = "rotate(" + i * 360 / values.length + "deg)"
        button.append(arrow)
      }
      button.onclick = () => {
        choose(sectionIndex, action)
        if (stage.getBoundingClientRect().bottom < stage.offsetHeight / 2) {
          stage.scrollIntoView({block: "start", behavior: reducedMotion.matches ? "instant" : "smooth"})
        }
      }
      thumbnails.set(action, button)
      grid.append(button)
    }
    section.append(heading, grid)
    $("actions").append(section)
  })
}
$("follow").onclick = () => following ? choose(0) : choose(3, null, true)
$("play").onclick = () => {
  paused = !paused
  if (group === 3) {
    selected = angle ?? selected
    following = !paused
    angle = null
  }
  playback()
}
function zoom() {
  const full = stage.classList.toggle("zoom")
  for (const el of document.querySelectorAll("header, aside, footer, .byline, #actions")) el.inert = full
  playback()
  $("expand").focus({preventScroll: true})
}
$("expand").onclick = zoom
document.addEventListener("keydown", event => {
  if (event.key === "Escape" && stage.classList.contains("zoom")) zoom()
})
function heading(event, target) {
  const rect = target.getBoundingClientRect()
  const dx = event.clientX - rect.left - rect.width / 2
  const dy = rect.top + rect.height / 2 - event.clientY
  if (Math.hypot(dx, dy) < 4) return null
  return (Math.round(Math.atan2(dx, dy) * 8 / Math.PI) + 16) % 16
}
function aim(event) {
  if (!following || event.target.closest("button")) return
  const next = heading(event, canvas)
  if (next !== null && next !== angle) { angle = next; draw() }
}
stage.onpointermove = stage.onpointerdown = aim
stage.onpointerleave = () => {
  if (following && angle !== null) { selected = angle; angle = null; draw() }
}
stage.ondblclick = e => { if (!e.target.closest("button")) choose(0, "jump") }

function installPrompt(command, enhanced) {
  const hint = enhanced
    ? "请安装并启动 RemMini 统一播放器和指定的 V3 增强版宠物。需要 macOS 14+。首次启动默认只读跟随本机 Codex 任务。保留已有文件及设置，确认选中的角色。|Install and start the shared RemMini player and the selected V3 pet on macOS 14+. It follows local Codex tasks read-only by default. Preserve existing settings and files and check the selected pet."
    : "请安装 Codex V2 兼容图集，保留已有文件。这个版本不含独立播放器。|Install the Codex V2 artwork only. Preserve existing files."
  return "codex://new?prompt=" + encodeURIComponent(t(hint) + "\n" + command)
}
const addCommand = slug => "npx -y github:hjingsuper/remmini#" + tag + " add " + slug
function downloads() {
  const enhanced = version === 3
  const zip = path(id, ".codex-pet.zip")
  $("download").href = enhanced ? appLink : zip
  $("download").querySelector("span").textContent = enhanced
    ? t("下载播放器|Get player") : t("下载 V2 图集|Download V2 artwork")
  $("open-player").hidden = $("release").hidden = !enhanced
  $("open-player").href = "remmini://install/" + id
  $("artPack").href = path(id, "-v3.zip")
  $("all").href = path(id, "-gifs.zip")
  $("version").textContent = enhanced ? t("V3 增强版|V3 Enhanced") : "V2"
  $("size").textContent = enhanced ? "1536 × 3536" : "1536 × 2288"
  $("rows").textContent = enhanced ? t("17 + 4 扩展|17 + 4 extra") : "11"
  document.querySelectorAll("#formats button").forEach(el => active(el, Number(el.dataset.version) === version))
  document.querySelectorAll("#methods button").forEach((el, i) => active(el, i === Number(curl)))
  const cli = addCommand(id) + (enhanced ? "" : " --codex-v2")
  const shell = enhanced
    ? 'tmp=$(mktemp) && curl -fsSL https://raw.githubusercontent.com/hjingsuper/remmini/' + tag +
      '/docs/install.sh -o "$tmp" && /bin/bash "$tmp" ' + id + ' && unlink "$tmp"'
    : 'base="$' + '{CODEX_HOME:-$HOME/.codex}/pets" && dest="$base/' + id +
      '" && tmp=$(mktemp) && curl -fsSL https://hjingsuper.github.io/remmini/' + zip.split('?')[0] +
      ' -o "$tmp" && mkdir -p "$base" && mkdir "$dest" && unzip -n "$tmp" -d "$dest" && unlink "$tmp"'
  const command = curl ? shell : cli
  $("command").textContent = command
  if (!curl) {
    const split = cli.indexOf("add ")
    const args = document.createElement("span")
    args.textContent = cli.slice(split)
    $("command").replaceChildren(cli.slice(0, split), args)
  }
  $("install").href = installPrompt(command, enhanced)
  $("install").querySelector("span").textContent = enhanced
    ? t("用 Codex 安装并启动|Install & start via Codex") : t("在 Codex 中安装 V2|Install V2 in Codex")
  $("instructions").textContent = enhanced
    ? t("macOS 14+ · 19 组动作。用 Codex 一次装好播放器和宠物。已装播放器可直接打开，首次启动默认只读跟随本机任务，可右键关闭。|macOS 14+ · 19 animations. Codex installs the player and pet together. Open in player if installed. Local task tracking is read-only and on by default. Right-click to turn it off.")
    : t("仅安装 Codex 基础图集，含 9 组动作。阅读、写代码、搜索和打盹需使用 V3 增强版。|Codex artwork only, with 9 animations. Choose V3 Enhanced to read, code, search and nap.")
}
for (const el of $("formats").children) el.onclick = () => {
  version = Number(el.dataset.version)
  downloads()
}
Array.from($("methods").children).forEach((el, i) => {
  el.onclick = () => { curl = Boolean(i); downloads() }
})

function render() {
  document.documentElement.lang = lang ? "en" : "zh-CN"
  const repo = "https://github.com/hjingsuper/remmini"
  const create = t("请根据我附上的一张图制作完整 RemMini V3 桌宠。若还没有参考图，请先让我附图。使用已有仓库或在空目录克隆下方项目，读取 .agents/skills/remmini-pet/SKILL.md，按技能生成、检查并本地预览。先保留在本地，等我确认署名、分发许可及投稿后，再通过我的 Fork 提交 PR。|Make a complete RemMini V3 pet from my attached reference. Ask for one image if missing. Use an existing checkout or clone the repo below in a fresh folder. Follow .agents/skills/remmini-pet/SKILL.md to draw, check and preview it locally. Submit a PR from my fork only after I confirm attribution, distribution terms and submission.")
  $("start-pet").href = "codex://new?prompt=" + encodeURIComponent(create + "\n" + repo)
  document.querySelectorAll("[data-t]").forEach(el => { el.textContent = t(el.dataset.t) })
  document.querySelectorAll("[data-label]").forEach(el => label(el, t(el.dataset.label)))
  $("query").placeholder = t("搜索宠物名称、ID 或标签|Search by name, ID or tag")
  for (const card of $("results").children) {
    const name = t(pets[card.dataset.pet].name)
    card.querySelector(".get-app").href = installPrompt(addCommand(card.dataset.pet), true)
    for (const el of card.querySelectorAll(".tile-tools > *")) {
      label(el, el.textContent.trim() + " · " + name)
    }
  }
  if (!id) {
    document.title = t("宠物图鉴|Pet gallery") + " · RemMini"
    $("license").href = "https://github.com/hjingsuper/remmini/blob/main/ARTWORK.md"
    $("license").textContent = t("素材说明|Artwork terms")
    filter()
    return
  }
  $("slug").textContent = id
  $("name").textContent = t(pets[id].name)
  $("description").textContent = t(pets[id].description)
  document.title = t(pets[id].name) + " · RemMini"
  $("artist").textContent = "by " + pets[id].author
  $("license").textContent = pets[id].license + " · " + t("素材说明|Artwork terms")
  $("license").href = "pets/" + id + "/LICENSE.txt?v=" + pets[id].revision
  downloads()
  playback()
}
$("language").onclick = () => { lang = 1 - lang; render() }
$("theme").onclick = () => {
  const dark = document.documentElement.classList.toggle("dark")
  icon($("theme"), dark ? "moon" : "sun")
  active($("theme"), dark)
}

async function copy(value) {
  try {
    await navigator.clipboard.writeText(value)
    notice("已复制|Copied")
  } catch {
    window.prompt(t("请手动复制|Copy manually"), value)
  }
}
$("copy").onclick = () => copy($("command").textContent)
$("share").onclick = () => sharePet(id)

// Keep the original files for download. The preview URLs only live as long
// as this detail page, even if a previous request finishes after navigation.
const atlases = [
  {key: "base", title: "V3 主图|V3 base", size: "1536 × 3536", version: 3, file: "spritesheet.webp"},
  {key: "extra", title: "动作扩展|Activities", size: "768 × 832", version: 3, file: "activities.webp"},
  {key: "v2", title: "V2 主图|V2 base", size: "1536 × 2288", version: 2, file: "spritesheet.webp"}
]
let assets = new Map()
const dialog = $("sheets")
const enlarged = $("sheet-view").querySelector("img")
function buildAtlases() {
  for (const sheet of atlases) {
    const figure = $("atlas").content.firstElementChild.cloneNode(true)
    const button = figure.querySelector("button")
    const link = figure.querySelector("a")
    const [zh, en] = sheet.title.split("|")
    button.dataset.sheet = sheet.key
    button.dataset.label = "放大" + zh + "|Enlarge " + en
    link.dataset.label = "下载" + zh + "|Download " + en
    link.querySelector("span").dataset.t = sheet.title
    figure.querySelector("small").textContent = sheet.size
    button.onclick = () => {
      $("sheet-title").textContent = t(sheet.title) + " · " + sheet.size
      enlarged.src = link.href
      enlarged.alt = t(pets[id].name) + " · " + t(sheet.title)
      $("sheet-download").href = link.href
      $("sheet-download").download = link.download
      dialog.showModal()
    }
    $("atlases").append(figure)
  }
}
$("sheet-zoom").onclick = () => {
  const full = $("sheet-zoom").getAttribute("aria-pressed") !== "true"
  active($("sheet-zoom"), full)
  $("sheet-view").scrollTo(0, 0)
}
dialog.onclose = () => {
  active($("sheet-zoom"), false)
  enlarged.removeAttribute("src")
  $("sheet-download").removeAttribute("href")
}

function resetAssets() {
  observeAssets.disconnect()
  if (dialog.open) dialog.close()
  for (const url of assets.values()) URL.revokeObjectURL(url)
  assets = new Map()
  $("asset-error").hidden = true
  $("gif-preview").removeAttribute("src")
  $("gif").removeAttribute("href")
  for (const figure of $("atlases").children) {
    figure.querySelector("img").removeAttribute("src")
    figure.querySelector("button").disabled = true
    figure.querySelector("a").removeAttribute("href")
  }
  for (const target of document.querySelectorAll("#actions canvas, #still")) {
    target.getContext("2d").clearRect(0, 0, target.width, target.height)
    delete target.dataset.pose
  }
}

function showGIF(action) {
  const name = action + ".gif"
  const url = assets.get(name)
  $("gif-title").textContent = t(action === "gaze" ? "16 向环视|Gaze cycle" : labels[action])
  if (url && $("gif-preview").src !== url) {
    $("gif-preview").src = $("gif").href = url
    $("gif").download = id + "-" + name
  }
  $("gif-preview").hidden = paused || !url
  $("still").hidden = !$("gif-preview").hidden
}

function loadAssets() {
  const current = assets
  $("asset-error").hidden = true
  function failed() {
    if (assets === current) $("asset-error").hidden = false
  }
  load(path(id, "-gifs.zip"), unpack).then(archive => {
    if (assets !== current) return
    for (const [name, bytes] of archive) {
      if (!assets.has(name)) assets.set(name, URL.createObjectURL(new Blob([bytes], {type: "image/gif"})))
    }
    showGIF(group === 3 ? "gaze" : selected)
  }).catch(failed)
  for (const sheet of atlases) {
    if (assets.has(sheet.key)) continue
    files(id, sheet.version).then(pack => {
      if (assets !== current || assets.has(sheet.key)) return
      const button = document.querySelector('[data-sheet="' + sheet.key + '"]')
      const link = button.closest("figure").querySelector("a")
      const url = URL.createObjectURL(new Blob([pack.get(sheet.file)], {type: "image/webp"}))
      assets.set(sheet.key, url)
      link.href = button.querySelector("img").src = url
      link.download = id + "-v" + sheet.version + "-" + sheet.file
      button.disabled = false
    }).catch(failed)
  }
}

// Phone screens may never scroll past the actions. Leave the GIF and V2
// archives alone until their previews are close to the viewport.
const observeAssets = new IntersectionObserver(entries => {
  if (id && entries.some(entry => entry.isIntersecting)) {
    observeAssets.disconnect()
    loadAssets()
  }
}, {rootMargin: "240px"})
$("retry").onclick = loadAssets

const query = $("query")
let kind = "all"
const sharePet = slug => copy(location.origin + location.pathname + "#" + slug)

// Use the small waving GIF until someone interacts with a card. Only then load
// that pet's V3 sheet, sharing the decoded images with its detail page.
function makeCard(slug, pet) {
  const card = $("tile").content.firstElementChild.cloneNode(true)
  const find = selector => card.querySelector(selector)
  card.dataset.pet = slug
  find(".tile-main").href = find(".preview-link").href = "#" + slug
  find("h2").dataset.t = pet.name
  find("p").dataset.t = pet.description
  find(".pet-id").textContent = slug
  find(".share-link").onclick = () => sharePet(slug)
  for (const tagName of pet.tags) {
    const chip = document.createElement("button")
    chip.dataset.t = tagName
    chip.onclick = () => {
      query.value = t(tagName)
      kind = "all"
      filter(true)
      query.focus({preventScroll: true})
    }
    find(".tags").append(chip)
  }

  const pic = find("img")
  const thumbnail = find("canvas")
  const brush = thumbnail.getContext("2d")
  pic.src = "pets/" + slug + "/wave.gif?v=" + pet.revision
  $("results").append(card)

  let focus = null
  function reset() {
    focus = null
    thumbnail.hidden = !reducedMotion.matches
    pic.hidden = reducedMotion.matches
    if (reducedMotion.matches && pic.naturalWidth) {
      brush.clearRect(0, 0, 192, 208)
      brush.drawImage(pic, 0, 0)
    }
  }
  reducedMotion.addEventListener("change", reset)
  pic.onload = reset
  reset()
  const poster = find(".poster")
  poster.onpointermove = async event => {
    if (reducedMotion.matches || event.pointerType === "touch") return
    const index = heading(event, poster)
    if (index === null || index === focus) return
    focus = index
    try {
      const [base] = await artwork(slug)
      if (focus !== index || id) return
      brush.clearRect(0, 0, 192, 208)
      brush.drawImage(base, index % 8 * 192, (9 + Math.floor(index / 8)) * 208, 192, 208, 0, 0, 192, 208)
      thumbnail.hidden = false
      pic.hidden = true
    } catch { reset() }
  }
  poster.onpointerleave = reset
}
function filter(updateURL = false) {
  const matches = findPets(query.value, kind)
  for (const el of $("results").children) el.hidden = !matches.includes(el.dataset.pet)
  for (const el of $("filters").children) active(el, el.dataset.kind === kind)
  const total = matches.length
  $("count").textContent = lang ? total + (total === 1 ? " pet" : " pets") : "共 " + total + " 只宠物"
  $("empty").hidden = total > 0
  const params = new URLSearchParams()
  if (query.value) params.set("q", query.value)
  if (kind !== "all") params.set("kind", kind)
  const hash = params.toString() ? "#/?" + params : "#/"
  $("back").href = hash
  if (updateURL && location.hash !== hash) history.replaceState(null, "", hash)
}
query.oninput = () => filter(true)
$("search").onsubmit = event => {
  event.preventDefault()
  filter(true)
  const first = document.querySelector(".tile:not([hidden]) .tile-main")
  const target = first || $("reset")
  target.focus()
}
for (const el of $("filters").children) el.onclick = () => {
  kind = el.dataset.kind
  filter(true)
}
$("reset").onclick = () => {
  kind = "all"
  query.value = ""
  filter(true)
  query.focus()
}
document.addEventListener("keydown", event => {
  if (!id && event.key === "/" && event.target !== query && !event.ctrlKey && !event.metaKey && !event.altKey) {
    event.preventDefault()
    query.focus()
  }
})

function route() {
  if ($("contribute").open) $("contribute").close()
  if (stage.classList.contains("zoom")) zoom()
  if (id) resetAssets()
  clearTimeout(timer)
  $("notice").textContent = ""
  const slug = location.hash.slice(1)
  const detail = Object.hasOwn(pets, slug)
  $("gallery").hidden = detail
  $("details").hidden = $("share").hidden = !detail
  version = 3
  curl = false
  window.scrollTo(0, 0)
  if (detail) {
    if (!id) {
      group = frame = 0
      selected = "idle"
      following = false
      angle = null
      paused = reducedMotion.matches
    }
    id = slug
    showPet()
  } else {
    id = art = null
    const params = new URLSearchParams(slug.startsWith("/?") ? slug.slice(2) : "")
    query.value = (params.get("q") || "").slice(0, query.maxLength)
    const key = params.get("kind")
    kind = ["fan", "original"].includes(key) ? key : "all"
    render()
  }
}
for (const [slug, pet] of Object.entries(pets)) makeCard(slug, pet)
buildAtlases()
$("create").onclick = () => $("contribute").showModal()
document.querySelectorAll("[data-icon]").forEach(el => icon(el, el.dataset.icon))
window.addEventListener("hashchange", route)
window.addEventListener("pageshow", event => { if (event.persisted) route() })
route()
