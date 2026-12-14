import test from "node:test"
import assert from "node:assert/strict"
import { existsSync, readFileSync, mkdtempSync, rmSync, readdirSync, writeFileSync } from "node:fs"
import { join } from "node:path"
import { tmpdir } from "node:os"
import { spawnSync } from "node:child_process"
import { fileURLToPath } from "node:url"
import { readPet, unpack } from "../docs/pack.js"
import { pets, findPets, appLink } from "../docs/catalog.js"

test("search accepts names, IDs, pinyin, tags and combinations across languages", () => {
  assert.deepEqual(findPets(" "), Object.keys(pets))
  for (const query of ["雷姆", "雷姆 女仆", "rem-XL", "Ｒｅｍ", "lei mu", "动漫", "蓝发 code"]) {
    assert.deepEqual(findPets(query), ["rem-xl"], query)
  }
  for (const query of ["小芽", "sprout_mini", "xiaoya", "ORIGINAL", "绿叶", "植物 搜索"]) {
    assert.deepEqual(findPets(query), ["sprout-mini"], query)
  }
  assert.deepEqual(findPets("写代码"), Object.keys(pets))
  assert.deepEqual(findPets("V3", "fan"), ["rem-xl"])
  assert.deepEqual(findPets("雷姆", "original"), [])
  assert.deepEqual(findPets("no-match-[.*]"), [])
})

test("every gallery card downloads the corresponding full V3 application", () => {
  for (const [id, name] of [["rem-xl", "Rem"], ["sprout-mini", "Sprout"]]) {
    assert.equal(appLink(id),
      "https://github.com/hjingsuper/remmini/releases/download/v3.0.0/RemMini-" + name + ".zip")
  }
})

const timeline = JSON.parse(readFileSync(new URL("../docs/motions.json", import.meta.url)))
const cli = fileURLToPath(new URL("../bin/remmini.js", import.meta.url))
const archive = (id, suffix) => readFileSync(new URL("../docs/pets/" + id + "/" + id + suffix, import.meta.url))

for (const id of ["rem-xl", "sprout-mini"]) {
  test(id + " has 19 animations and a 16-way gaze, with matching GIFs", () => {
    const gifs = unpack(archive(id, "-gifs.zip"))
    const rows = new Set()
    assert.equal(gifs.size, 20)
    for (const [name, [row, ...times]] of Object.entries(timeline)) {
      rows.add(row)
      assert.equal(times.length, name === "gaze" ? 16 : 4)
      assert.ok(times.every(ms => Number.isInteger(ms) && ms > 0))
      const gif = gifs.get(name + ".gif")
      assert.equal(gif.toString("ascii", 0, 3), "GIF")
      assert.equal(gif.readUInt16LE(6), 192)
      assert.equal(gif.readUInt16LE(8), 208)
    }
    assert.equal(rows.size, 20)
    assert.equal(timeline.gaze[0], 9)
  })

  test(id + " uses the full player by default and never silently downgrades", t => {
    const home = mkdtempSync(join(tmpdir(), "RemMini-test-"))
    t.after(() => rmSync(home, { recursive: true }))
    const bad = join(home, "wrong.zip")
    writeFileSync(bad, "unverified data")
    for (const flags of [[], ["--v3"]]) {
      const result = spawnSync(process.execPath, [cli, "add", id, ...flags], {
        encoding: "utf8", env: { ...process.env, HOME: home, USERPROFILE: home,
          CODEX_HOME: join(home, "codex"), REMMINI_ARCHIVE: bad }
      })
      assert.equal(result.status, 1)
      assert.match(result.stderr, /SHA-256 mismatch|macOS 14/)
      assert.ok(!existsSync(join(home, "codex")))
      assert.ok(!existsSync(join(home, "RemMini")))
      if (existsSync(join(home, "Applications"))) assert.deepEqual(readdirSync(join(home, "Applications")), [])
    }
  })

  test(id + " installs native artwork only with an explicit Codex flag", t => {
    const home = mkdtempSync(join(tmpdir(), "RemMini-test-"))
    t.after(() => rmSync(home, { recursive: true }))
    const run = (slug, folder, ...args) => spawnSync(process.execPath, [cli, "add", slug, ...args], {
      encoding: "utf8", env: { ...process.env, HOME: home, USERPROFILE: home, CODEX_HOME: join(home, folder) }
    })
    for (const [folder, version] of [["v2", 2], ["v3", 3]]) {
      const files = readPet(archive(id, version === 3 ? "-v3.zip" : ".codex-pet.zip"), id, version)
      const args = ["--codex-" + folder]
      const result = run(id, folder, ...args)
      assert.equal(result.status, 0, result.stderr)
      const dest = join(home, folder, "pets", id)
      files.delete("activities.webp")
      assert.deepEqual(readdirSync(dest).sort(), [...files.keys()].sort())
      for (const [name, bytes] of files) assert.deepEqual(readFileSync(join(dest, name)), bytes)
      const marker = join(dest, "pet.json")
      writeFileSync(marker, "keep")
      assert.equal(run(id, folder, ...args).status, 1)
      assert.equal(readFileSync(marker, "utf8"), "keep")
    }
    assert.equal(run("../unexpected", "invalid").status, 1)
    assert.equal(run(id, "invalid", "--unknown").status, 1)
  })
}

test("reject corrupt, truncated, wrong-pet or wrong-version archives", () => {
  const bytes = archive("rem-xl", ".codex-pet.zip")
  assert.throws(() => readPet(bytes, "sprout-mini", 2))
  assert.throws(() => readPet(bytes, "rem-xl", 3))
  assert.throws(() => unpack(bytes.subarray(0, -1)))
  bytes[64] ^= 1
  assert.throws(() => unpack(bytes))
})
