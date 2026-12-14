import test from "node:test"
import assert from "node:assert/strict"
import {copyFileSync, mkdirSync, mkdtempSync, rmSync, readFileSync, symlinkSync, writeFileSync} from "node:fs"
import {join} from "node:path"
import {tmpdir} from "node:os"
import {createRequire} from "node:module"
import {spawnSync} from "node:child_process"
import {submission} from "../tools/submission.mjs"
import {files, root, inspect, timeline, width, height} from "../tools/pet.mjs"

const sharp = createRequire(new URL("../tools/package.json", import.meta.url))("sharp")

test("PR boundaries: no edits, extra pictures, workflows or mixed pets",()=>{
  const diff = files.map(file=>"A\0pets/guest/"+file+"\0").join("")
  assert.equal(submission(diff),"guest")
  assert.equal(submission("M\0README.md\0"),undefined)
  for(const bad of [diff.replace(/^A/,"M"),diff.replace("guest","other"),diff+"A\0work/reference.png\0",
    diff+"A\0.github/workflows/build.yml\0",diff.replace("pet.json","unexpected")]) {
    assert.throws(()=>submission(bad))
  }
})

test("start with a reference, assemble fixture boards and preserve existing files", async t=>{
  const sandbox = mkdtempSync(join(tmpdir(),"remmini-creator-"))
  t.after(()=>rmSync(sandbox,{recursive:true,force:true}))
  for (const dir of ["tools","docs"]) mkdirSync(join(sandbox,dir))
  for(const file of ["tools/create.mjs","tools/pet.mjs","docs/motions.json"]) copyFileSync(join(root,file),join(sandbox,file))
  symlinkSync(join(root,"tools/node_modules"),join(sandbox,"tools/node_modules"),"junction")
  const run = (...args)=>spawnSync(process.execPath,["tools/create.mjs",...args],{cwd:sandbox,encoding:"utf8"})
  const sample = join(root,"pets/sprout-mini")
  const {frames,pet} = await inspect(sample)
  const raw = {width,height,channels:4}
  await sharp(frames.idle[0],{raw}).png().toFile(join(sandbox,"reference.png"))
  const start = run("start","reference.png","fixture")
  assert.equal(start.status,0,start.stderr)
  const work = join(sandbox,"work/fixture")
  const jobs = JSON.parse(readFileSync(join(work,"jobs.json")))
  assert.equal(jobs.tasks.length,6)
  assert.deepEqual(jobs.tasks.flatMap(x=>x.rows).sort(),Object.keys(timeline).sort())
  assert.notEqual(run("assemble","fixture").status,0)
  // Substitute known poses for model output so CI is offline and reproducible.
  for (const job of jobs.tasks) {
    const tiles = job.rows.flatMap(row=>frames[row])
    const board = sharp({create:{width:4*width,height:height*tiles.length/4,channels:4,background:"#00000000"}})
    await board.composite(tiles.map((input,i)=>({input,raw,left:i%4*width,top:Math.floor(i/4)*height})))
      .png().toFile(join(work,job.file))
  }
  writeFileSync(join(work,"pet.json"),JSON.stringify({...pet,id:"fixture"}))
  copyFileSync(join(sample,"LICENSE"),join(work,"LICENSE"))
  const result = run("assemble","fixture")
  assert.equal(result.status,0,result.stderr)
  const folder = join(sandbox,"pets/fixture")
  assert.equal((await inspect(folder)).pet.id,"fixture")
  assert.notEqual(run("assemble","fixture").status,0)
  const extra = join(folder,"activities.webp")
  await sharp({create:{width:768,height:832,channels:4,background:"#00000000"}}).webp().toFile(extra)
  await assert.rejects(inspect(folder),/empty|transparent/)
  rmSync(extra)
  symlinkSync(join(sample,"activities.webp"),extra)
  await assert.rejects(inspect(folder),/Unexpected file/)
})
