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

**The answer is a colour step after the mesh step** [D91], `tools/assets/match_colour.py`. The
brightness of the mesh's surface is moved, in order, onto the brightness of the concept
picture's subject: the darkest tenth of the surface gets the brightness of the darkest tenth of
the picture, and so on. A point's three colours are scaled alike, so it keeps its hue. Only
the part of the colour picture that the mesh's faces use is read and changed; for the guard
that is 69% of it, and the rest is filler of another brightness that would skew the result.
The step runs for every asset, since the picture is what was approved.

Measured on the surface, as red, green, blue and as brightness, all of 255:

| | Median colour | Brightness at 5%, 25%, 50%, 75%, 95% |
| --- | --- | --- |
| Guard before | 7, 6, 3 | 0, 4, 6, 23, 178 |
| Guard after | 88, 76, 38 | 2, 55, 76, 102, 186 |
| Guard's picture | 87, 78, 66 | 1, 55, 79, 91, 179 |
| Barrel before | 149, 104, 75 | 70, 99, 112, 123, 138 |
| Barrel after | 129, 91, 65 | 39, 69, 98, 122, 142 |
| Barrel's picture | 122, 94, 76 | 39, 69, 98, 122, 142 |

The guard reads as pictured in brightness: a dark jacket, lighter trousers, dark boots, skin.
The barrel was near its picture already; its shadows become darker, as they are in the picture.

What it does not do:

- **It does not restore hue.** The guard's blue stays low (38 against the picture's 66), so the
  trousers are brown where the picture has khaki. Matching red, green and blue each on its own
  was tried: it brings the clothes closer and blotches the face pink and green, so it was not
  used.
- **It cannot separate what the model stored as one value.** The colour picture has 256 levels
  a colour. On the guard 23% of the surface has one single dark brightness before the step, and
  18% still shares one after. Reading the model's values before they are rounded would cure
  this; that means changing the port, and has not been done.
- **The picture's ink outlines count as part of the picture.** About 6% of the guard's picture
  is black line, so the darkest part of the surface is taken to black. Whether outlines should
  be there at all is for the style step.
- **It trusts the front picture for the whole surface.** A subject whose back is much lighter
  or darker than its front would be skewed.
- A colour that scaling would push past full is paled towards grey, so its brightness holds
  and its hue weakens. That happens on about 5% of the guard's surface, mostly skin.
- It does not explain the trial monster's dark patches, which are local, not overall. That
  stays open.

The guard and the barrel were remade from the colour step on. To see them:
`godot --path . prototypes/asset_trial/animation_sheet.tscn`.

### The reference implementation was compared

The mesh step runs a port of the model to the Mac. To learn whether the wrong colours are the
port's or the model's, Microsoft's own code, at the commit the port is built on, was run on a
rented NVIDIA A100 with the styled guard's cut-out (step 2 below), the same settings, and three
seeds. This was a measurement outside the pipeline: nothing made on the machine is used, and
the reference's own background remover, which the licence rules exclude, was replaced as it is
in the port. Medians as red, green, blue; the raw texture output is on a scale of 0 to 1, the
finished surface on 0 to 255, and the picture is given on both for comparison:

| | Raw texture output | Finished surface |
| --- | --- | --- |
| The picture itself | 0.50, 0.51, 0.36 | 128, 129, 93 |
| Reference, seed 52 | 0.45, 0.31, 0.12 | 116, 81, 31 |
| Reference, seed 7 | 0.43, 0.34, 0.15 | not made |
| Reference, seed 123 | 0.42, 0.30, 0.17 | not made |
| Mac port, seed 52 | 0.22, 0.10, 0.03 | 55, 26, 8 |

- **The wrong hue is the model's, for this picture.** On seed 52 the reference turns the olive
  jacket brown (92, 57, 24) and the brown boots orange-red (238, 87, 50). The raw medians of the
  other two seeds are shifted to red in the same way. No repair of the port gives the picture's
  colours. One picture was tried.
- **The port adds a fault of its own.** In red it is about half as bright as the reference, in
  green a third and in blue a quarter, so it also pushes the hue further: on seed 52 red is
  about 1.4 times green on the reference and 2.1 times on the port. The three reference seeds
  differ by at most 0.05, so this is not the seed.
- **So step 6's cause is two causes.** "The mesh model's own colour output" above was written
  before this comparison. The reference was not run on the first, near-black guard, so how
  much of its darkness is the port's and how much the model's is not known. The colour step
  [D91] is needed either way, since the reference's hue is wrong too.
- The port's fault is not the `transformers` library. The reference needs release 4.57.6, where
  the port runs 5.27.1 with a patch; with 4.57.6 the port gave the same numbers to two decimals.
  It is not the sparse convolution either: the port gave the same colours with it turned off.
  The attention code and the number precision are what still differ, and were not tried.

The port's fault is left as it is. A repaired port would give the reference's brown jacket, and
the colour step already lifts the port's brightness to the picture's. What would cure both is
taking the colour from the picture for the sides the picture shows. That has not been built.

The rented machine cost 1.64 dollars for 47 minutes. Nothing made on it is kept in the
repository.

## Step 2: style

In progress. Not yet approved by the navigator, so no decision is recorded.

**Describing the picture as a 3D render removes the ink outlines.** Several wordings were tried
on the guard's picture. The one used for the two assets below is:

> Reference render of a hand-painted 3D game model, matte clay-like surfaces, chunky simplified
> forms, large simple shapes, lineless, soft ambient light, no cast shadow.

Naming each garment's colour in the words gives lighter, clearer clothes in the picture.

| Asset                | Kind     | Seed | Result                                                    |
| -------------------- | -------- | ---- | --------------------------------------------------------- |
| `trial/style-barrel` | Prop     | 41   | Usable; shape and colour follow the picture               |
| `trial/style-guard`  | Humanoid | 52   | Rigged, poses read; jacket brown where the picture is olive |

Findings:

- The simplified shapes survive the mesh step and the clean-up, and the figure rigs.
- The picture came out with the arms straight out, not halfway down as asked. The rig coped.
- **A pale ground shadow passes the cut-out**, though the words ask for none, and the mesh model
  builds a white slab under the feet from it. The cut-out has to remove it.
- The look is quite clay-like. Whether that is the look in D14 is the navigator's to say.
- The guard's colours are the fault in the reference comparison above: its surface median is
  55, 26, 8 before the colour step and 192, 112, 33 after, against 128, 129, 93 in the picture.
  On 27% of the surface a colour would pass full and was paled, against about 5% on the first
  guard, so the rule in D91 that a point keeps its hue fails for a quarter of this surface.

## Steps 3 to 5, 7 and 8

Not started: the twelve humanoids, their animation in Godot and five props. A quadruped and
what the look needs at game distance are not recorded here yet.
