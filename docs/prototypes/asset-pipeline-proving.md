# Proving the 3D pipeline

The work D90 asks for before the 3D pipeline moves into Content Studio. The pipeline itself is
described in `../asset-pipeline.md`; what the earlier trial found is in
`asset-pipeline-trial.md`. This file is the record of the proving, step by step. It is in
progress.

## What "proven" means [D90]

- Humanoids: at least nine of twelve (a plain, a robed, a bulky and a slight one, three seeds
  each) are rigged and animated with no manual step, and the navigator accepts how they look.
- Props: at least four of five come out usable on the first or second seed.
- Style: the navigator has approved a way to get the look in D14.
- Everything was made by the batch command.

## Step 1: the batch command

Done. `tools/assets/make_mesh.py` runs the chain for one asset and writes its lock entry. It was
run on one prop and one humanoid. Neither asset was touched by hand, and both were made again
from the start after the command was changed in review, with the same result:

| Asset          | Kind     | Seed | Time  | Result                                              |
| -------------- | -------- | ---- | ----- | --------------------------------------------------- |
| `trial/barrel` | Prop     | 41   | 189 s | Usable: closed surface, hoops and staves kept       |
| `trial/guard`  | Humanoid | 51   | 135 s | Rigged, all eight stress poses read; colour is wrong |

Most of the time is the mesh step (154 s and 113 s), of which about 75 s is loading the model.

Findings:

- The second humanoid rigged with no change to the script. The joint finder's proportions,
  tuned on the trial's warrior, held for a figure in a jacket with pockets and laced boots.
- **The mesh step darkens some subjects, and it is not the picture.** The guard's concept image
  is olive and khaki; the generated mesh is close to black (mean colour 0.16, 0.11, 0.07, against
  0.55, 0.40, 0.30 for the barrel). The texture is fully filled, so this is what the model
  produced, not holes in the bake as was guessed for the trial's monster. The clean-up carries
  the dark colour over faithfully. It now also blocks judging humanoids.
- Three causes of the darkening are ruled out. It does not follow the seed: the guard's picture
  was given to the mesh step by hand with seed 52, outside the batch command and not kept, and
  gave the same near-black figure. (The command has since got `--mesh-seed` for such tries.) It is not a plain colour-space mistake:
  the barrel's colours match its picture, and the guard's median colour is darker than its
  picture converted to linear light would be. And the model did not judge the guard to be
  metal (its metallic texture is zero throughout). What is left is the subject: both dark
  results, this guard and the trial's monster, are muted, dark-clothed or dark-skinned figures.
  This was step 6, and it is answered below.
- The port writes the mesh a second time as a 109 MB text file. The command deletes it.
- Godot does not always import a file again when its import settings change a moment after it
  read them. The remade guard came out without its bone map and stood still in the scene,
  though its settings named the map. The command now removes Godot's imported copy before the
  second import and stops if Godot does not write it again.
- A Blender script that raises an error still ends as a success unless Blender is started with
  `--python-exit-code`. The command now passes it, removes each step's files before the step
  runs, and stops when a step has not written them.

## Step 6: the dark texture

Taken before style, since nothing can be judged on a black figure.

**The cause is the mesh model's own colour output.** Each stage on the way was looked at:

- The cut-out is fully opaque inside the figure, so nothing is darkened by transparency.
- The picture as the model receives it, cropped and on black, has the right colours.
- The same texture baker ran for the guard and the barrel.
- The texture stage runs without guidance by default, so no setting over-drives it.
- The values the model's texture decoder gives, read before they are clipped and baked, have a
  median of 0.03 for the guard and 0.59 for the barrel. The picture's clothes are about 0.27.

A lighter picture does not cure it. With the guard's picture lifted from a mean of 89 to 128 (of
255), the decoder's median rose only from 0.03 to 0.12. The detail is kept throughout: the
model paints the right pattern about ten times too dark.

**The answer is a colour step after the mesh step**, `tools/assets/match_colour.py`. Each level
of brightness in the mesh's colour picture is moved to the brightness that the same share of
the concept picture's subject has; a texel's three colours are scaled alike, so it keeps its
hue. It runs for every asset, since the picture is what was approved:

| | Median colour before | After | Picture |
| --- | --- | --- | --- |
| Guard | 10, 8, 5 | olive jacket, khaki trousers, as pictured | 87, 78, 66 |
| Barrel | 148, 104, 75 | no change the eye sees | its own |

What it does not do:

- It trusts the front picture for the whole surface. A subject whose back is much lighter or
  darker than its front would be skewed.
- Hue comes from very dark values in a case like the guard's, so it is coarse: the guard's
  trousers are a little browner than pictured.
- It does not explain the trial monster's dark patches, which are local, not overall. That
  stays open.

The guard and the barrel were remade from the colour step on. To see them:
`godot --path . prototypes/asset_trial/animation_sheet.tscn`.

## Steps 2 to 5, 7 and 8

Not started: style, the twelve humanoids, their animation in Godot, five props, a quadruped,
and what the look needs at game distance.
