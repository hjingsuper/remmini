#!/usr/bin/env node
import { mkdir, readFile, writeFile, unlink, rmdir } from "node:fs/promises"
import { createHash } from "node:crypto"
import { homedir } from "node:os"
import { join, resolve } from "node:path"
import { execFileSync } from "node:child_process"
import { fileURLToPath } from "node:url"
import { readPet } from "../docs/pack.js"

async function install([command, id, flag, ...rest]) {
  if (command !== "add" || (!id || id.length > 48 || !/^[a-z][a-z0-9]*(-[a-z0-9]+)*$/.test(id)) ||
      ![undefined, "--v3", "--no-launch", "--codex-v3", "--codex-v2"].includes(flag) || rest.length) {
    throw new Error("Usage: remmini add <pet-id> [--no-launch|--codex-v3|--codex-v2]")
  }
  if (flag !== "--codex-v2" && flag !== "--codex-v3") {
    if (process.platform !== "darwin") {
      throw new Error("RemMini V3 needs macOS 14+. For native artwork only, select --codex-v3 or --codex-v2.")
    }
    const script = fileURLToPath(new URL("../docs/install.sh", import.meta.url))
    const args = [script, id]
    if (flag === "--no-launch") args.push(flag)
    execFileSync("/bin/bash", args, { stdio: "inherit" })
    return
  }
  const version = flag === "--codex-v3" ? 3 : 2
  const base = resolve(process.env.CODEX_HOME || join(homedir(), ".codex"), "pets")
  const dest = join(base, id)
  const archive = id + (version === 3 ? "-v3.zip" : ".codex-pet.zip")
  async function resource(suffix) {
    if (process.env.REMMINI_PACK_DIR) return readFile(join(process.env.REMMINI_PACK_DIR, id, archive + suffix))
    const url = "https://hjingsuper.github.io/remmini/pets/" + id + "/" + archive + suffix
    const response = await fetch(url, { redirect:"error", signal:AbortSignal.timeout(60000) })
    if (!response.ok) throw Error("Pack unavailable: " + id + " (HTTP " + response.status + ")")
    return Buffer.from(await response.arrayBuffer())
  }
  const [bytes, digest] = await Promise.all([resource(""), resource(".sha256")])
  if (createHash("sha256").update(bytes).digest("hex") !== digest.toString("utf8").trim()) {
    throw Error("Pet SHA-256 mismatch")
  }
  const files = readPet(bytes, id, version)
  await mkdir(base, { recursive: true })
  try {
    await mkdir(dest)
  } catch (error) {
    if (error.code === "EEXIST") throw new Error("Already exists, nothing overwritten: " + dest)
    throw error
  }
  // Write the manifest last. Never replace a file or remove a pre-existing directory.
  const created = []
  try {
    for (const name of ["spritesheet.webp", "pet.json"]) {
      const path = join(dest, name)
      await writeFile(path, files.get(name), { flag: "wx" })
      created.push(path)
    }
  } catch (error) {
    await Promise.allSettled(created.map(path => unlink(path)))
    await rmdir(dest).catch(() => {})
    throw error
  }
  console.log("Installed " + id + " in " + dest)
  console.log("Select the pet in Codex. Reopen the app if needed.")
}
install(process.argv.slice(2)).catch(error => {
  if (error.status == null) console.error(error.message)
  process.exitCode = 1
})
