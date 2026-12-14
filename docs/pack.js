// Read only the flat, stored ZIPs produced by script/build_gallery.sh.
// The web preview and installer use the exact same bytes as the downloads.
const table = Uint32Array.from({ length: 256 }, (_, value) => {
  for (let i = 0; i < 8; i++) value = (value >>> 1) ^ ((value & 1) ? 0xedb88320 : 0)
  return value
})

function crc32(bytes) {
  let crc = 0xffffffff
  for (const byte of bytes) crc = table[(crc ^ byte) & 255] ^ (crc >>> 8)
  return (crc ^ 0xffffffff) >>> 0
}

export function unpack(bytes) {
  const result = new Map()
  const data = new DataView(bytes.buffer, bytes.byteOffset, bytes.length)
  const u16 = pos => data.getUint16(pos, true)
  const u32 = pos => data.getUint32(pos, true)
  let pos = 0
  while (u32(pos) === 0x04034b50) {
    const size = u32(pos + 18)
    const end = pos + 30 + u16(pos + 26)
    const start = end + u16(pos + 28)
    const name = new TextDecoder().decode(bytes.subarray(pos + 30, end))
    const file = bytes.subarray(start, start + size)
    if (u16(pos + 6) || u16(pos + 8) || u32(pos + 22) !== size || file.length !== size ||
        !/^[a-zA-Z]+\.(gif|json|webp)$/.test(name) || result.has(name) || crc32(file) !== u32(pos + 14)) {
      throw new Error("Invalid RemMini file")
    }
    result.set(name, file)
    pos = start + size
  }
  const tail = bytes.length - 22
  if (!result.size || u32(pos) !== 0x02014b50 || u32(tail) !== 0x06054b50 ||
      u16(tail + 10) !== result.size || u32(tail + 16) !== pos) {
    throw new Error("Incomplete RemMini pack")
  }
  return result
}

export function readPet(bytes, id, version) {
  const files = unpack(bytes)
  const names = ["pet.json", "spritesheet.webp"]
  if (version === 3) names.push("activities.webp")
  if (files.size !== names.length || !names.every(key => files.has(key))) {
    throw new Error("Unexpected file list")
  }
  const pet = JSON.parse(new TextDecoder().decode(files.get("pet.json")))
  if (pet.id !== id || pet.spriteVersionNumber !== version || pet.spritesheetPath !== "spritesheet.webp") {
    throw new Error("Incorrect pet manifest")
  }
  return files
}
