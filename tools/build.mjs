import { mkdir, readFile, readdir, writeFile, copyFile, mkdtemp, rename, rm } from "node:fs/promises"
import path from "node:path"
import {zipSync} from "fflate"
import sharp from "sharp"
import {root, inspect, hash, timeline, width, height} from "./pet.mjs"
import {readPet, unpack} from "../docs/pack.js"

const source = path.join(root,"pets")
const dist = path.join(root,"dist")
const ids = (await readdir(source)).sort()
if (!ids.length) throw Error("No pets")
await mkdir(dist,{recursive:true})
const out = await mkdtemp(path.join(dist,".gallery-"))
const reviews = path.join(dist,"review")
const zip = entries => Buffer.from(zipSync(entries,{level:0,mtime:new Date(2020,0,1)}))
async function build(id) {
  const {pet, main, extra, frames, cell, license} = await inspect(path.join(source,id))
  const folder = path.join(out,"pets",id)
  await mkdir(folder,{recursive:true})
  const save = (file, data) => writeFile(path.join(folder,file), data)
  const manifest = version => Buffer.from(JSON.stringify({
    id, displayName:pet.name.split("|")[0], description:pet.description.split("|")[0],
    spriteVersionNumber:version, spritesheetPath:"spritesheet.webp",
    ...(version === 3 ? {author:pet.author, license:pet.license,
      licenseUrl:"https://hjingsuper.github.io/remmini/pets/"+id+"/LICENSE.txt"} : {})
  }) + "\n")
  const v3 = zip({"pet.json":manifest(3),"spritesheet.webp":main,"activities.webp":extra})
  readPet(v3,id,3)
  const six = [0,1,2,3,2,1], eight = [0,1,2,3,0,1,2,3], gaze = [0,1,2,3,4,5,6,7]
  const plan = [[...six,6],eight,eight,[0,1,2,3],[0,1,2,3,0],eight,six,six,six,gaze,gaze]
  const neutral = cell(0,6)
  const overlays = plan.flatMap((indices,row)=>indices.map((index,col)=>({
    input: row===0 && index===6 && !neutral.some((v,i)=>i%4===3 && v) ? frames.idle[0] : cell(row,index),
    raw:{width,height,channels:4}, left:col*width, top:row*height
  })))
  const compat = await sharp({create:{width:1536,height:2288,channels:4,background:"#00000000"}})
    .composite(overlays).webp({lossless:true}).toBuffer()
  const v2 = zip({"pet.json":manifest(2),"spritesheet.webp":compat})
  readPet(v2,id,2)
  const gifs = {}
  for (const [name, sequence] of Object.entries(frames)) {
    gifs[name+".gif"] = await sharp(Buffer.concat(sequence), {
      raw:{width,height:height*sequence.length,pageHeight:height,channels:4}
    }).gif({delay:timeline[name].slice(1),loop:0,keepDuplicateFrames:true,effort:3}).toBuffer()
  }
  const all = zip(gifs)
  if (unpack(all).size !== 20) throw Error("Missing GIFs for " + id)
  const preview = await sharp({create:{width:4*width,height:23*height,channels:4,background:"#e7ebef"}})
    .composite(Object.values(frames).flat().map((input,i)=>({
      input, raw:{width,height,channels:4}, left:(i%4)*width,top:Math.floor(i/4)*height
    }))).png().toBuffer()
  await Promise.all([
    save(id+"-v3.zip",v3),save(id+".codex-pet.zip",v2),save(id+"-gifs.zip",all),
    save(id+"-v3.zip.sha256",hash(v3)+"\n"),save(id+".codex-pet.zip.sha256",hash(v2)+"\n"),
    save("wave.gif",gifs["wave.gif"]),save("LICENSE.txt",license),
    writeFile(path.join(reviews,id+".png"),preview)
  ])
  console.log(id + " · 92 frames · 20 GIFs · V3 " + hash(v3))
  return [id,{...pet,revision:hash(v3).slice(0,16)}]
}

try {
  await mkdir(reviews,{recursive:true})
  const records = []
  for (const id of ids) records.push(await build(id))
  for (const file of ["index.html","site.css","site.js","catalog.js","pack.js","leaf.svg","motions.json","install.sh",".nojekyll","sprout.gif"]) {
    await copyFile(path.join(root,"docs",file),path.join(out,file))
  }
  await writeFile(path.join(out,"catalog.json"),JSON.stringify(Object.fromEntries(records),null,2)+"\n")
  const target = path.join(dist,"site")
  await rm(target,{recursive:true,force:true})
  await rename(out,target)
} catch (error) {
  await rm(out,{recursive:true,force:true})
  throw error
}
