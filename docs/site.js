import { readPet, unpack } from "./pack.js"

import { pets, findPets, tag, appLink } from "./catalog.js?v=3.0.1"

const $ = id => document.getElementById(id)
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
  gif: '<rect x="2" y="3" width="20" height="18" rx="3"/><text x="4" y="15" stroke="none" fill="currentColor" font-size="8" font-weight="bold">GIF</text>',
  film: '<rect x="2" y="3" width="20" height="18" rx="3"/><path d="M6 3v18M18 3v18M2 8h4m-4 8h4m12-8h4m-4 8h4M2 12h20"/>',
  image: '<rect x="2" y="3" width="20" height="18" rx="3"/><path d="m3 18 6-6 5 5 3-3 5 5"/><circle cx="15" cy="9" r="2"/>',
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
const path = (pet, suffix) => "pets/" + pet + "/" + pet + suffix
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
  canvas.classList.toggle("sprout", id === "sprout-mini")
  const current = id
  clearTimeout(timer)
  art = null
  ctx.clearRect(0, 0, 192, 208)
  delete canvas.dataset.pose
  $("loading").textContent = "…"
  document.querySelectorAll("#pets a").forEach(el => {
    if (el.hash === "#" + id) el.setAttribute("aria-current", "page")
    else el.removeAttribute("aria-current")
  })
  render()
  try {
    const [sheets, timeline] = await Promise.all([
      artwork(current),
      load("motions.json", data => JSON.parse(new TextDecoder().decode(data)))
    ])
    if (current !== id) return
    motions = timeline
    art = sheets
    $("loading").textContent = ""
    draw()
  } catch (error) {
    if (current !== id) return
    $("loading").textContent = t("预览加载失败，请刷新重试|Unable to load preview. Reload to retry.")
    console.error(error)
  }
}

function draw() {
  clearTimeout(timer)
  const looking = group === 3
  $("gif").querySelector("span").textContent = t(looking ? "视线 GIF|Gaze GIF" : "当前 GIF|Current GIF")
  const action = looking ? "gaze" : selected
  const index = looking ? (angle ?? selected) : frame
  const pose = looking ? t("视线|Gaze") + " · " + index * 22.5 + "°" : t(labels[action])
  $("pose").textContent = pose
  canvas.setAttribute("aria-label", t(pets[id].name) + " · " + pose)
  if (looking) {
    Array.from($("actions").children).forEach((el, i) => active(el, i === index))
  }
  if (!art) return
  const [baseRow, ...timing] = motions[action]
  const row = baseRow + Math.floor(index / 8)
  ctx.clearRect(0, 0, 192, 208)
  ctx.drawImage(art[Number(row >= 17)], (index % 8) * 192, (row % 17) * 208, 192, 208, 0, 0, 192, 208)
  canvas.dataset.pose = row + "," + index % 8
  if (!paused && (!looking || (following && angle === null))) {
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
  const focused = document.activeElement
  const focusGroup = $("groups").contains(focused)
  const focusAction = $("actions").contains(focused)
  group = next
  selected = action ?? groups[group][1]
  following = track
  angle = null
  frame = 0
  paused = group === 3 ? !track : false
  controls()
  if (focusGroup) $("groups").children[group].focus({preventScroll: true})
  if (focusAction) $("actions").querySelector('[aria-pressed="true"]').focus({preventScroll: true})
}
function controls() {
  const actions = $("actions")
  $("groups").replaceChildren(...groups.map(([name], i) => {
    const el = document.createElement("button")
    el.textContent = t(name)
    active(el, i === group)
    el.onclick = () => choose(i, null, i === 3)
    return el
  }))
  actions.dataset.group = group
  const values = groups[group].slice(1)
  actions.replaceChildren(...values.map((action, i) => {
    const el = document.createElement("button")
    el.textContent = group === 3 ? i * 22.5 + "°" : t(labels[action])
    if (group >= 2) {
      const arrow = document.createElement("i")
      arrow.textContent = "↑"
      arrow.setAttribute("aria-hidden", "true")
      arrow.style.transform = "rotate(" + i * 360 / values.length + "deg)"
      el.prepend(arrow)
    }
    el.onclick = () => choose(group, action)
    active(el, selected === action)
    return el
  }))
  playback()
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
  for (const el of document.querySelectorAll("header, aside, footer, #groups, #actions")) el.inert = full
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

function downloads() {
  const enhanced = version === 3
  const zip = path(id, ".codex-pet.zip")
  $("download").href = enhanced ? appLink(id) : zip
  $("download").querySelector("span").textContent = enhanced
    ? t("下载 macOS 应用|Download Mac app") : t("下载 V2 图集|Download V2 artwork")
  $("release").hidden = !enhanced
  $("artPack").href = path(id, "-v3.zip")
  $("all").href = path(id, "-gifs.zip")
  $("version").textContent = enhanced ? t("V3 增强版|V3 Enhanced") : "V2"
  $("size").textContent = enhanced ? "1536 × 3536" : "1536 × 2288"
  $("rows").textContent = enhanced ? t("17 + 4 扩展|17 + 4 extra") : "11"
  document.querySelectorAll("#formats button").forEach(el => active(el, Number(el.dataset.version) === version))
  document.querySelectorAll("#methods button").forEach((el, i) => active(el, i === Number(curl)))
  const cli = "npx -y github:hjingsuper/remmini#" + tag + " add " + id + (enhanced ? "" : " --codex-v2")
  const shell = enhanced
    ? 'tmp=$(mktemp) && curl -fsSL https://raw.githubusercontent.com/hjingsuper/remmini/' + tag +
      '/docs/install.sh -o "$tmp" && /bin/bash "$tmp" ' + id + ' && unlink "$tmp"'
    : 'base="$' + '{CODEX_HOME:-$HOME/.codex}/pets" && dest="$base/' + id +
      '" && tmp=$(mktemp) && curl -fsSL https://hjingsuper.github.io/remmini/' + zip +
      ' -o "$tmp" && mkdir -p "$base" && mkdir "$dest" && unzip -n "$tmp" -d "$dest" && unlink "$tmp"'
  const command = curl ? shell : cli
  $("command").textContent = command
  if (!curl) {
    const split = cli.indexOf("add ")
    const args = document.createElement("span")
    args.textContent = cli.slice(split)
    $("command").replaceChildren(cli.slice(0, split), args)
  }
  const hint = enhanced
    ? "请在 macOS 14 或更新版本上安装并启动 RemMini V3 增强版。应用内置角色和工作动作，首次运行默认只读跟随本机 Codex 任务。请保留已有文件和设置，确认播放器启动。|Install and start RemMini V3 Enhanced on macOS 14 or newer. It includes the character and work animations and follows local Codex tasks read-only by default. Preserve existing files and settings and check that the player starts."
    : "请安装 Codex V2 兼容图集，保留已有文件。这个版本不含独立播放器。|Install the Codex V2 artwork only. Preserve existing files."
  $("install").href = "codex://new?prompt=" + encodeURIComponent(t(hint) + "\n" + command)
  $("install").querySelector("span").textContent = enhanced
    ? t("用 Codex 安装并启动|Install & start via Codex") : t("在 Codex 中安装 V2|Install V2 in Codex")
  $("instructions").textContent = enhanced
    ? t("macOS 14+ · 内置 19 组动作。首次启动默认只读跟随本机 Codex 任务，可右键关闭。|macOS 14+ · 19 animations. Follows local Codex tasks read-only at first launch. Right-click to turn it off.")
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
  document.querySelectorAll("[data-t]").forEach(el => { el.textContent = t(el.dataset.t) })
  document.querySelectorAll("[data-label]").forEach(el => label(el, t(el.dataset.label)))
  $("query").placeholder = t("搜索宠物名称、ID 或标签|Search by name, ID or tag")
  for (const card of $("results").children) {
    const name = t(pets[card.dataset.pet].name)
    for (const el of card.querySelectorAll(".tile-tools > *")) {
      label(el, el.textContent.trim() + " · " + name)
    }
  }
  if (!id) {
    document.title = t("宠物图鉴|Pet gallery") + " · RemMini"
    $("license").textContent = t("素材说明|Artwork terms")
    filter()
    return
  }
  $("slug").textContent = id
  $("name").textContent = t(pets[id].name)
  $("description").textContent = t(pets[id].description)
  document.title = t(pets[id].name) + " · RemMini"
  $("license").textContent = id === "rem-xl" ? t("雷姆 · 同人素材说明|Rem · Fan art terms") : t("小芽 · MIT 许可|Sprout · MIT")
  downloads()
  controls()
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

function save(bytes, name, type) {
  const a = document.createElement("a")
  a.href = URL.createObjectURL(new Blob([bytes], {type}))
  a.download = name
  a.click()
  setTimeout(() => URL.revokeObjectURL(a.href), 30000)
}
function exporter(el, run) {
  el.onclick = async () => {
    el.disabled = true
    try { await run(id) }
    catch (error) {
      console.error(error)
      notice("下载失败，请重试|Download failed. Please try again.")
    } finally { el.disabled = false }
  }
}
exporter($("gif"), async pet => {
  const name = (group === 3 ? "gaze" : selected) + ".gif"
  const archive = await load(path(pet, "-gifs.zip"), unpack)
  if (!archive.has(name)) throw new Error("Missing GIF " + name)
  save(archive.get(name), pet + "-" + name, "image/gif")
})
$("sheet").onclick = () => $("sheets").showModal()
document.querySelectorAll("[data-sheet]").forEach(el => exporter(el, async pet => {
  const key = el.dataset.sheet
  const v = key === "v2" ? 2 : 3
  const name = key === "extra" ? "activities.webp" : "spritesheet.webp"
  const pack = await files(pet, v)
  save(pack.get(name), pet + "-v" + v + "-" + name, "image/webp")
  $("sheets").close()
}))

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
  find(".get-app").href = appLink(slug)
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

  const tab = document.createElement("a")
  tab.href = "#" + slug
  const pic = find("img")
  const thumbnail = find("canvas")
  const brush = thumbnail.getContext("2d")
  pic.src = "pets/" + slug + "/wave.gif"
  const tabLabel = document.createElement("span")
  tabLabel.dataset.t = pet.name
  tab.append(pic.cloneNode(), tabLabel)
  $("pets").append(tab)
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
  if (stage.classList.contains("zoom")) zoom()
  if ($("sheets").open) $("sheets").close()
  clearTimeout(timer)
  $("notice").textContent = ""
  const slug = location.hash.slice(1)
  const detail = Object.hasOwn(pets, slug)
  $("gallery").hidden = detail
  $("details").hidden = $("pets").hidden = $("share").hidden = !detail
  version = 3
  curl = false
  window.scrollTo(0, 0)
  if (detail) {
    if (!id) {
      group = frame = 0
      selected = "idle"
      following = false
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
document.querySelectorAll("[data-icon]").forEach(el => icon(el, el.dataset.icon))
window.addEventListener("hashchange", route)
window.addEventListener("pageshow", event => { if (event.persisted) route() })
route()
