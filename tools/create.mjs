// Codex draws the action boards. This tool never fabricates missing poses.
import {copyFile, mkdir, readFile, writeFile, rename, lstat, rm, readdir, mkdtemp} from "node:fs/promises"
import {join} from "node:path"
import sharp from "sharp"
import {root, validateID, inspect, hash, width, height, timeline} from "./pet.mjs"

const [command, input, requested] = process.argv.slice(2)
const actions = {
  idle:"relaxed stance, blink, inhale, exhale",
  wave:"lift hand, wave left, wave right, lower hand",
  jump:"crouch, launch, airborne, landing",
  waiting:"wait patiently, glance around, shift weight, return",
  nap:"eyes closed, head nods, sleep, gentle breathing",
  failed:"shoulders sag, sigh, shake head, recover",
  thinking:"ponder, hand at chin, tilt head, ponder again",
  review:"check papers, compare, nod, mark a check",
  reading:"read an open book, follow the text, turn page, settle",
  coding:"type on laptop with alternating hands and focused gaze",
  searching:"scan through a magnifying glass left to right",
  right:"run towards screen right", left:"run towards screen left",
  up:"run away, back visible", down:"run toward viewer",
  upRight:"run away to screen right, rear three-quarter",
  upLeft:"run away to screen left, rear three-quarter",
  downRight:"run toward viewer to screen right, front three-quarter",
  downLeft:"run toward viewer to screen left, front three-quarter"
}
const boards = [
  ["idle","wave","jump","waiting"], ["failed","thinking","review","nap"],
  ["right","left","up","down"], ["upRight","upLeft","downRight","downLeft"],
  ["reading","coding","searching"], ["gaze"]
]
const directions = ["up","up slightly right","upper right","right slightly up","right",
  "right slightly down","lower right","down slightly right","down","down slightly left",
  "lower left","left slightly down","left","left slightly up","upper left","up slightly left"]
function brief(rows) {
  const gaze = rows[0] === "gaze"
  const pose = gaze
    ? "Keep torso stable. Turn head, facial plane, eyes and pupils distinctly. Screen coordinates. " +
      "16 gazes in row-major order, clockwise: " + directions.join(", ")
    : rows.map((name,i)=> "Row " + (i+1) + " — " + actions[name]).join("\n")
  return [
    "Use the attached character as the sole identity reference. Keep silhouette, outfit, markings, materials and proportions consistent. Draw the entire character separately in each cell.",
    "Transparent PNG, four equal columns and " + (gaze ? 4 : rows.length) + " equal rows. No text, frames, borders, grids, backgrounds, shadows or particles. Leave 12% clear margins inside each cell. Keep consistent ground line, scale and anchor.",
    gaze ? "" : "Each row is an independent seamless four-pose loop, read left to right. Animate anatomy and props. Running has contact, passing, opposite contact, passing. Do not shift or flip one drawing.",
    pose
  ].filter(Boolean).join("\n")
}
async function exists(file) {
  return lstat(file).then(()=>true, e=>{if(e.code!=="ENOENT") throw e; return false})
}
async function start() {
  if (!input) throw Error("Usage: node tools/create.mjs start <reference.png|jpg|webp> [id]")
  const original = await readFile(input)
  const id = validateID(requested ?? "pet-"+hash(original).slice(0,10))
  const m = await sharp(original,{limitInputPixels:40000000}).metadata()
  if (!["png","jpeg","webp"].includes(m.format) || (m.pages || 1)!==1) throw Error("Use one PNG, JPEG or WebP")
  const dir = join(root,"work",id)
  if (await exists(join(root,"pets",id))) throw Error("Choose an unused ID")
  await mkdir(join(root,"work"),{recursive:true})
  await mkdir(dir)
  const file = "reference." + m.format
  await copyFile(input,join(dir,file))
  const tasks = boards.map((rows,i)=>({file:"board-"+(i+1)+".png",rows,prompt:brief(rows)}))
  await writeFile(join(dir,"jobs.json"),JSON.stringify({reference:file,tasks},null,2)+"\n")
  await writeFile(join(dir,"pet.json"),JSON.stringify({
    id, name:id+"|"+id,description:"桌面伙伴|Desktop companion",kind:"original",
    tags:["桌宠|Companion"],aliases:id,author:"REPLACE_BEFORE_SUBMIT",license:"REPLACE_BEFORE_SUBMIT"
  },null,2)+"\n")
  await writeFile(join(dir,"LICENSE"),"REPLACE_BEFORE_SUBMIT with the contributor's actual distribution terms.\n")
  console.log("Private workspace: work/"+id+" · follow jobs.json with Codex image generation")
}

// Tight alpha bounds avoid baking a generator's unequal padding into the animation.
async function split(file, cols, rows, skip = new Set()) {
  const image = sharp(file,{limitInputPixels:40000000})
  const m = await image.metadata()
  if (!m.hasAlpha || m.format!=="png" || (m.pages||1)!==1) throw Error(file+" needs a transparent PNG")
  const {data,info} = await image.toColourspace("srgb").ensureAlpha().raw().toBuffer({resolveWithObject:true})
  const frames = []
  for (let r=0;r<rows;r++) for (let c=0;c<cols;c++) {
    if (skip.has(r)) { frames.push(null); continue }
    const x0=Math.round(c*info.width/cols), x1=Math.round((c+1)*info.width/cols)
    const y0=Math.round(r*info.height/rows), y1=Math.round((r+1)*info.height/rows)
    let left=x1, top=y1, right=x0, bottom=y0
    for(let y=y0;y<y1;y++)for(let x=x0;x<x1;x++){
      if(data[4*(y*info.width+x)+3]<32)continue
      left=Math.min(left,x); top=Math.min(top,y); right=Math.max(right,x); bottom=Math.max(bottom,y)
    }
    if (right-left<15 || bottom-top<15 || left<=x0 || right>=x1-1 || top<=y0 || bottom>=y1-1)
      throw Error(file+" cell "+(r+1)+","+(c+1)+" is empty or touches an edge. Regenerate with clear gutters.")
    frames.push({data,info,box:{left,top,width:right-left+1,height:bottom-top+1}})
  }
  return frames
}

async function assemble(id) {
  const dir = join(root,"work",validateID(id))
  const dest = join(root,"pets",id)
  if (await exists(dest)) throw Error("Existing pet preserved. Pick an unused ID.")
  const layers = [[],[]]
  for (const [i,rows] of boards.entries()) {
    const common = join(dir,"board-"+(i+1)+".png")
    const skip = new Set()
    for (const [index,action] of rows.entries()) {
      if (await exists(join(dir,action+".png"))) skip.add(index)
    }
    let board
    for (const [j,name] of rows.entries()) {
      const override = join(dir,name+".png")
      const gaze = name==="gaze"
      let frames
      if (skip.has(j)) frames = await split(override,gaze?4:2,gaze?4:2)
      else {
        board ??= await split(common,4,gaze?4:rows.length,skip)
        frames = gaze ? board : board.slice(j*4,j*4+4)
      }
      const row = timeline[name][0]
      const scale = Math.min(...frames.map(f=>Math.min(174/f.box.width,(name==="jump"?162:186)/f.box.height)))
      for (const [n,f] of frames.entries()) {
        const w=Math.max(1,Math.round(f.box.width*scale)), h=Math.max(1,Math.round(f.box.height*scale))
        const tile = await sharp(f.data,{raw:{width:f.info.width,height:f.info.height,channels:4}})
          .extract(f.box).resize(w,h,{fit:"fill"}).png().toBuffer()
        const lift = name==="jump" ? [0,14,30,4][n] : 0
        const top = (row%17+Math.floor(n/8))*height+height-10-h-lift
        const left = (n%8)*width+Math.floor((width-w)/2)
        layers[Number(row>=17)].push({input:tile,left,top})
        if(name==="idle" && n===0) layers[0].push({input:tile,left:left+6*width,top})
      }
    }
  }
  const temp = await mkdtemp(join(dir,".assemble-"))
  const stage = join(temp,id)
  try {
    await mkdir(stage)
    for (const [idx,file] of ["spritesheet.webp","activities.webp"].entries()) {
      await sharp({create:{width:idx?768:1536,height:idx?832:3536,channels:4,background:"#00000000"}})
        .composite(layers[idx]).webp({lossless:true}).toFile(join(stage,file))
    }
    for (const file of ["pet.json","LICENSE"]) await copyFile(join(dir,file),join(stage,file))
    await inspect(stage)
    await mkdir(join(root,"pets"),{recursive:true})
    await rename(stage,dest)
  } finally { await rm(temp,{recursive:true,force:true}) }
  console.log("Prepared pets/"+id+". Run npm test, inspect dist/review/"+id+".png and preview the site.")
}

if (command==="start") await start()
else if (command==="assemble") await assemble(input)
else if (command==="check") {
  const ids = input ? [validateID(input)] : await readdir(join(root,"pets"))
  for (const id of ids) {
    await inspect(join(root,"pets",id))
    console.log(id+" · valid V3 · 19 actions and 16 gaze directions")
  }
} else throw Error("Use start <image> [id], assemble <id> or check [id]")
