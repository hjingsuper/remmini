#!/usr/bin/env node
import { mkdir, readFile, writeFile, unlink, rmdir } from "node:fs/promises"
import { homedir } from "node:os"
import { join, resolve } from "node:path"
import { readPet } from "../docs/pack.js"

async function install([command, id, flag, ...rest]) {
  if (command !== "add" || !["rem-xl", "sprout-mini"].includes(id) ||
      ![undefined, "--v3", "--codex-v3"].includes(flag) || rest.length) {
    throw new Error("Usage: remmini add <rem-xl|sprout-mini> [--v3|--codex-v3]")
  }
  const desktop = flag === "--v3"
  const base = desktop ? join(homedir(), "RemMini", "Pets")
    : resolve(process.env.CODEX_HOME || join(homedir(), ".codex"), "pets")
  const dest = join(base, id)
  const archive = id + (flag ? "-v3.zip" : ".codex-pet.zip")
  const url = new URL("../docs/pets/" + id + "/" + archive, import.meta.url)
  const files = readPet(await readFile(url), id, flag ? 3 : 2)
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
    for (const name of ["spritesheet.webp", "activities.webp", "pet.json"]) {
      if (!files.has(name) || (name === "activities.webp" && !desktop)) continue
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
  console.log(desktop ? "In RemMini, right-click → Import local artwork → choose this folder."
    : "Select the pet in Codex. Reopen the app if needed.")
}
install(process.argv.slice(2)).catch(error => {
  console.error(error.message)
  process.exitCode = 1
})
