---
name: remmini-pet
description: Make a complete RemMini V3 desktop pet from one supplied character image, validate 19 animations and 16 gaze directions, preview locally and submit a pet-only pull request when requested. 用一张参考图制作桌宠并投稿。
---

# RemMini V3

Work from the repository root. The user supplies one reference image. Handle the drawing, assembly, testing and requested submission yourself. Never require the contributor to draw an atlas.

## Start

- Inspect the reference visually. Keep the input and intermediate images under ignored `work/` or outside the repo. Never commit the reference. Use the requested name or propose a short bilingual name from the image. Derive a lowercase unused slug, or omit it for a stable ID. Avoid version suffixes such as -v3.
- Check the working tree, remotes, and existing pet IDs. Preserve unrelated work. Use Node 22+ and run `npm ci --prefix tools --ignore-scripts` if dependencies are missing.
- Run `node tools/create.mjs start <image> [id]`. The printed directory contains a private copy, `pet.json`, `LICENSE` and six jobs in `jobs.json`. Reuse an existing workspace only when it is this request's. Never overwrite a published pet.
- Fill the bilingual metadata in the private directory following [the contribution guide](../../../CONTRIBUTING.md). Use bilingual name, description and tags such as `小橘|Ginger`, a plain author and aliases, a license label matching LICENSE, and kind `original` or `fan`. Respect the user's actual author credit, source and distribution terms. If unclear, ask before publication. Don't invent a license. For local-only work use a clearly identified private notice and do not submit it.

## Draw the six boards

Use Codex's built-in image generation with the **original reference attached on every call**. Read each job and save its transparent output to the exact listed file in the private directory. Do not run an external service or put an API key in the project. If the image tool is unavailable, keep the prepared jobs and explain the missing capability. Do not pass off repeated, warped or mirrored stills as new poses.

1. Identify stable landmarks such as asymmetrical markings, face, outline, outfit and proportions. Add these constraints to the job prompts. Use a consistent design anchor across boards.
2. Draw the four everyday, expression and directional boards in order. Nap is on board 2. Draw the fifth board with three rows of four poses for reading, coding and searching. Give reading, coding, searching and napping visually different props or postures. Check rear views for upward movement and the correct three-quarter views for diagonals.
3. Draw the last board as 4 × 4 distinct gazes, starting at screen up and turning clockwise by 22.5 degrees. Inspect at full size. Keep head pitch and pupils readable without rotating the whole body.
4. Inspect each output for cuts, backgrounds, fake transparency, pose count, identity drift, duplicates and reversed directions. Correct the affected board. For one bad action, save a replacement 2 × 2 PNG named exactly like the action, e.g. `reading.png`, reading row-major. A replacement `gaze.png` is 4 × 4. Transparent gutters are required. Do not add text or drawn grids.
5. Run `node tools/create.mjs assemble <id>`, then `npm test`. Inspect `dist/review/<id>.png` and the extracted GIF loops from `dist/site/pets/<id>/<id>-gifs.zip`. Serve `dist/site` on loopback and verify the new card, authorship, all actions, gaze and V3 command. On macOS also run `./script/check_player.sh pets/<id>`. Repair real defects before submission. To reassemble, move only your own unpublished output back into the private work area first.

## Submit only when requested

- Confirm the public scope from the user's request. Do not push, fork, or open a PR for a local-only request. If distribution permission is missing, keep the result local.
- Use a contributor fork and a fresh branch such as `hj/pet-<id>` based on the upstream main branch. Verify the target repository is `hjingsuper/remmini` and the push remote is the contributor's fork. Use an authenticated GitHub connector or `gh repo fork hjingsuper/remmini --clone=false` if needed. Don't change the user's existing remotes.
- Stage exactly `pets/<id>/{pet.json,spritesheet.webp,activities.webp,LICENSE}`. Inspect the staged diff and the entire branch diff for unrelated changes. If the index contains other work, use a path-limited commit. Push only this branch to the fork. Never push to main or auto-merge.
- Check for an existing PR from this head. Open a draft PR unless a ready-for-review PR was requested. Target `hjingsuper/remmini:main`, include attribution, rights and the actual checks. Use `gh pr create --repo hjingsuper/remmini --base main --head <owner>:<branch> --draft --title <title> --body-file <file>` or equivalent. Report the PR URL and validation results. Leave approval and merge to the maintainer. If authentication prevents submission, keep the tested files and identify the remaining step.
