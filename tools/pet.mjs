import { createHash } from "node:crypto"
import { lstat, readFile, readdir } from "node:fs/promises"
import path from "node:path"
import { fileURLToPath } from "node:url"
import sharp from "sharp"

export const root = fileURLToPath(new URL("../", import.meta.url))
export const timeline = JSON.parse(await readFile(path.join(root, "docs/motions.json")))
export const width = 192, height = 208
export const files = ["LICENSE", "activities.webp", "pet.json", "spritesheet.webp"]
export const hash = bytes => createHash("sha256").update(bytes).digest("hex")
export function validateID(id) {
  if (typeof id !== "string" || !/^[a-z][a-z0-9]*(?:-[a-z0-9]+)*$/.test(id) || id.length > 48)
    throw Error("Use a lowercase pet ID starting with a letter, up to 48 letters, digits or single hyphens")
  return id
}

export function metadata(data, id) {
  const fields = ["id","kind","name","description","author","license","aliases","tags"]
  if (!data || Object.keys(data).sort().join() !== fields.sort().join() || data.id !== validateID(id))
    throw Error("Check pet.json keys and directory name for " + id)
  if (!["fan","original"].includes(data.kind)) throw Error("kind must be original or fan")
  function text(s, max, pair = false) {
    if (typeof s !== "string" || s.includes("REPLACE_BEFORE_SUBMIT") || /[\x00-\x1f\x7f\u202a-\u202e\u2066-\u2069<>]/u.test(s) ||
        s.split("|").length !== (pair ? 2 : 1) ||
        s.split("|").some(x => !x.trim() || x.length > max || x !== x.trim()))
      throw Error("Expected plain " + (pair ? "Chinese|English " : "") + "text, max " + max + " characters per field")
  }
  text(data.name, 32, true)
  text(data.description, 160, true)
  text(data.author, 50)
  text(data.license, 50)
  text(data.aliases, 256)
  if (!Array.isArray(data.tags) || !data.tags.length || data.tags.length > 6) throw Error("Supply 1–6 tags")
  for (const tag of data.tags) text(tag, 24, true)
  return data
}

export async function sheet(bytes, cols, rows) {
  const image = sharp(bytes, {limitInputPixels: width * height * cols * rows, failOn: "warning"})
  const m = await image.metadata()
  if (m.format !== "webp" || m.width !== cols * width || m.height !== rows * height ||
      !m.hasAlpha || (m.pages || 1) !== 1 || (m.orientation || 1) !== 1)
    throw Error("Expected a transparent static WebP, " + cols * width + " × " + rows * height)
  const data = await image.toColourspace("srgb").ensureAlpha().raw().toBuffer()
  return (row, col) => {
    const cell = Buffer.alloc(width * height * 4)
    for (let y = 0; y < height; y++) {
      const start = ((row * height + y) * cols + col) * width * 4
      data.copy(cell, y * width * 4, start, start + width * 4)
    }
    return cell
  }
}

export async function inspect(folder) {
  const id = validateID(path.basename(folder))
  if (!(await lstat(folder)).isDirectory() || (await readdir(folder)).sort().join() !== files.join())
    throw Error(id + " must be a real directory containing only " + files.join(", "))
  async function input(name, limit) {
    const file = path.join(folder, name)
    const info = await lstat(file)
    if (!info.isFile() || !info.size || info.size > limit || (info.mode & 0o111))
      throw Error("Unexpected file, size or executable bit on " + file)
    return readFile(file)
  }
  const [manifest, license, main, extra] = await Promise.all([
    input("pet.json", 8192), input("LICENSE", 65536),
    input("spritesheet.webp", 20 * 1024 ** 2), input("activities.webp", 20 * 1024 ** 2)
  ])
  const pet = metadata(JSON.parse(manifest), id)
  const terms = new TextDecoder("utf-8", {fatal:true}).decode(license)
  if (terms.trim().length < 20 || terms.includes("\0") || terms.includes("REPLACE_BEFORE_SUBMIT"))
    throw Error("Provide artwork terms in LICENSE before submitting")
  const [base, activities] = await Promise.all([sheet(main,8,17), sheet(extra,4,4)])
  const cell = (row,col) => row >= 17 ? activities(row-17,col) : base(row,col)
  const frames = {}
  let count = 0
  for (const [name,[row, ...times]] of Object.entries(timeline)) {
    frames[name] = times.map((_,i) => {
      const b = cell(row + Math.floor(i / 8),i % 8)
      let pixels = 0, blank = 0
      for (let a = 3; a < b.length; a+=4) {
        if (b[a] >= 32) pixels++
        if (b[a] === 0) blank++
      }
      if (pixels < 100 || blank < 100) throw Error(id + " empty or opaque frame: " + name + " " + (i+1))
      count++
      return b
    })
    const unique = new Set(frames[name].map(hash)).size
    if (unique !== times.length) throw Error(id + " repeated frames in " + name + " (" + unique + " distinct)")
  }
  if (count !== 92 || new Set(Object.values(frames).map(seq=>hash(Buffer.concat(seq)))).size !== 20)
    throw Error(id + " needs 19 different action sequences and a gaze cycle")
  return {pet, license, main, extra, frames, cell}
}
