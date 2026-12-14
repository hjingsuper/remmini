import {execFileSync} from "node:child_process"
import {files,validateID} from "./pet.mjs"
import {pathToFileURL} from "node:url"

export function submission(diff) {
  const parts = diff.split("\0")
  const changes = []
  for(let i=0;i<parts.length-1;i+=2) changes.push({status:parts[i], path:parts[i+1]})
  if (!changes.some(change=>change.path.startsWith("pets/"))) return
  const id = validateID(changes[0].path.split("/")[1])
  const allowed = files.map(name=>"pets/"+id+"/"+name)
  if (changes.length!==allowed.length || changes.some(c=>c.status!=="A" || !allowed.includes(c.path)))
    throw Error("Pet submissions must add exactly one new pets/<id>/ folder with the four required files. Submit code changes separately.")
  return id
}
if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const base = process.argv[2]
  if (!/^[0-9a-f]{40}$/.test(base)) throw Error("Missing PR base")
  const diff = execFileSync("git",["diff","--name-status","-z","--no-renames",base,"HEAD","--"],{encoding:"utf8"})
  const id = submission(diff)
  console.log(id ? "Checking new pet: "+id : "Code or documentation PR")
}
