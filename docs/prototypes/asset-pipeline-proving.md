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

### The colours are taken from the picture

That has been built since, and it replaces the brightness matching [D96]. The colour step is
now `tools/assets/colour_from_picture.py`:

1. Points are scattered over every face of the mesh.
2. The mesh is lined up with the picture. It is looked at from far away, turned all the way
   round in steps of 15 degrees and tipped up to 30 degrees up and down, then in steps of 3
   degrees around the best. Its outline is laid on the outline of the picture's subject by
   their middles and their areas, and the score is the share of the two outlines that both
   cover. The extremes of the outlines are not used: a stray bit, or a slab under the feet,
   throws them off. Of the best few turns, and the turns that show the other side in the same
   outline, the one is taken where the picture is light where the texture is light.
3. The points the picture shows are found: nearest to the eye, facing it, and well inside the
   subject.
4. A table is made from them, from the texture's old colour to the picture's colour, with 24
   levels each of red, green and blue. Every point of the texture that a face uses gets the
   table's colour for its old colour, a little lighter or darker as it was among others of its
   old colour.

A mesh whose outline shares less than 75% with its picture's is refused, and the batch command
stops at the colour step. The brightness matching is not kept as a second way. The four
assets below share 88% to 97%.

Measured on the surface of the mesh as the colour step leaves it, as the median red, green
and blue of 255. The turn is about the upright, then the tip:

| | Overlap | Turn | Before | Brightness matched [D91] | From the picture | The picture |
| --- | --- | --- | --- | --- | --- | --- |
| Guard | 0.95 | 0, 4 | 7, 6, 3 | 88, 76, 38 | 91, 80, 69 | 87, 78, 66 |
| Barrel | 0.97 | 36, 7 | 149, 104, 75 | 129, 91, 65 | 123, 95, 75 | 122, 94, 76 |
| Styled guard | 0.88 | 9, -4 | 55, 26, 8 | 192, 112, 33 | 125, 118, 80 | 128, 129, 93 |
| Styled barrel | 0.94 | 96, 3 | 129, 81, 57 | 177, 111, 76 | 140, 114, 95 | 144, 119, 100 |

The spread of brightness, at 5%, 25%, 50%, 75% and 95% of the surface:

| | From the picture | The picture |
| --- | --- | --- |
| Guard | 32, 63, 82, 115, 187 | 1, 55, 79, 91, 179 |
| Barrel | 72, 92, 100, 104, 111 | 39, 69, 98, 122, 142 |
| Styled guard | 78, 106, 116, 150, 244 | 64, 100, 127, 172, 255 |
| Styled barrel | 106, 112, 118, 124, 203 | 73, 104, 122, 137, 165 |

The four were remade from the colour step on. On the sheets of the generated mesh the hues are
the picture's: the styled guard has an olive jacket, khaki trousers and brown boots, where the
brightness matching gave a brown jacket, mustard trousers and orange-red boots.

What it does not do:

- **It does not paint the picture's details.** Only colours are carried over. A button or a
  plank line is there only as far as the mesh model painted it. Painting the picture straight
  onto the sides it shows was tried as well: it added nothing that could be seen on these
  four, and it smears when the line-up is a little off, so it was declined.
- **It narrows the spread of brightness.** The darkest and lightest parts of the picture are
  not reached, as the second table shows. On the first barrel's sheet the dark lines between
  the planks and the grain of the wood are fainter than the brightness matching left them, and
  fainter than pictured. The picture's black outlines no longer set the darkest part of the
  surface, which the brightness matching let them do.
- **It depends on the line-up.** The mesh is not the picture's shape exactly, and the picture
  has perspective where the line-up has none. Where the two outlines differ, a point takes the
  colour of what lies beside it in the picture. Taking only the colours near each cell's
  middle brightness keeps most of that out.
- **A side the picture never shows is coloured by likeness.** The table is built from about a
  tenth to a fifth of the texture that the faces use. The rest gets the colour that
  like-coloured places got where they were shown. So two things the mesh model painted alike
  but the picture shows differently cannot be told apart, and a colour found only on the back
  takes the colour of the nearest one that was shown.
- **A very dark texture gives coarse colours.** Where the mesh model painted near black, as on
  the first guard (median 7, 6, 3), one step of the old colour is a tenth or more of the new
  brightness.
- **A picture from the side works, on one try.** The trial's chest, drawn from three quarters,
  lines up at 0.92 turned 51 degrees. A first version chose the chest's back in a mirrored
  outline, because it compared turns by agreement alone; only turns that overlap nearly as
  well as the best are compared now. The chest was not remade.
- **A turned symmetrical object lines up ambiguously.** A barrel has the same outline from
  every side. The styled barrel was found at 96 degrees, and an earlier run of the same method
  found it at 303. For a barrel the colours come out alike either way. An object with a
  different picture on each side of such a shape would not be safe.
- **It reads a mesh of one part with one texture**, which is what the mesh step makes.

### The clean-up was darkening what the model calls metal

One thing seen on the sheets was not the colour step's. The styled guard's jacket was olive on
the sheet of the generated mesh and near black on the sheet of the cleaned mesh: the median of
the cleaned mesh's texture was 108, 72, 55 where the coloured mesh had 125, 118, 80. The sheets
from before the colour change show the same loss, hidden while the jacket was dark brown anyway.

The cause is in the clean-up's bake. The mesh model gives its material a picture of how metallic
each place is, and the colour the bake reads is dimmed where that is high. The model had marked
the padded jacket (a third of the styled guard's texture) and the first barrel's hoops as metal. `tools/blender/normalise.py` now takes the
metallic value out of the generated material before it bakes, so the base colour comes through
as it is. The four assets were remade from the clean-up: the styled guard's jacket is olive on
every sheet, and the first barrel's hoops are dark grey, not black.

This was a third cause of dark assets, beside the model and the port, and it was there through
the trial and step 1. It accounts for none of the first guard's blackness: that mesh's metallic
picture is nought throughout, as step 6 found. The styled barrel's is nought too.
The warrior, the chest, the monster and the wolf were not remade.

## Step 2: style

The navigator keeps this wording for now and may come back to it [D93].

**Describing the picture as a 3D render removes the ink outlines.** Several wordings were tried
on the guard's picture. The one used for the two assets below is:

> Reference render of a hand-painted 3D game model, matte clay-like surfaces, chunky simplified
> forms, large simple shapes, lineless, soft ambient light, no cast shadow.

Naming each garment's colour in the words gives lighter, clearer clothes in the picture.

| Asset                | Kind     | Seed | Result                                                    |
| -------------------- | -------- | ---- | --------------------------------------------------------- |
| `trial/style-barrel` | Prop     | 41   | Usable; shape and colour follow the picture               |
| `trial/style-guard`  | Humanoid | 52   | Rigged, poses read; jacket brown where the picture is olive, until the clean-up's fault was found (below) |

Findings:

- The simplified shapes survive the mesh step and the clean-up, and the figure rigs.
- The picture came out with the arms straight out, not halfway down as asked. The rig coped.
- **A pale ground shadow passes the cut-out**, though the words ask for none, and the mesh model
  builds a white slab under the feet from it. The cut-out has to remove it. It does now: see
  below.
- The look is quite clay-like. The navigator keeps it for now; whether it is the look in D14 is
  still open [D93].
- The guard's colours are the fault in the reference comparison above: its surface median is
  55, 26, 8 before the colour step and 192, 112, 33 after, against 128, 129, 93 in the picture.
  On 27% of the surface a colour would pass full and was paled, against about 5% on the first
  guard, so the rule in D91 that a point keeps its hue fails for a quarter of this surface.

### The cut-out takes the ground shadow, and the budget is followed

`tools/assets/cut_out.py` now counts as background the pale, colourless grey that runs on from
the white round the subject, in the lowest fifth of the subject's height and below. On the
styled guard's picture that is about 3% more of the picture and on the styled barrel's 1%.
The rule was fitted to those two pictures.

- A first version looked for the grey everywhere. It would have cut away the whole of a pale,
  colourless subject that touches the background, such as bone, steel, grey stone or a white
  shirt behind a grey collar. So it is kept to low down, where a ground shadow lies.
- What it still gets wrong: a pale grey subject loses what it has low down next to the
  background, such as its feet. A shadow with a tint, or one darker than pale, stays. A sliver
  of shadow is left by the styled guard's heels, and shows as pale bits under the boots.
- A picture with almost no near-white background is refused. Before, it passed uncut.

The batch command now makes a 512-pixel texture and, for a humanoid or a creature, 6,000
triangles [D94]. The texture size is part of what a rerun compares, so an asset cleaned at
another size is cleaned again. The two styled assets were remade from the cut-out with seeds
52 and 41 as before; the mesh step gave new meshes, because its picture changed.

- **The styled guard has no slab**, and it rigs at 6,000 triangles: every pose on the sheet
  reads as before. The colour step lined it up at 0.88; its surface median is 149, 136, 99
  against the picture's 124, 126, 87, so it is somewhat lighter than the picture.
- **The styled barrel has no slab.** Its cleaned mesh at 3,000 triangles has dents on its
  staves that the first one did not.
- **The colour step is not steady on narrow bands.** The barrel was made twice on the way,
  from cut-outs that differ by a thousand points of fringe. Both meshes lined up at 0.97 or
  better. On one the hoops came out grey, as pictured; on the other they took the brown of the
  wood. A line-up a little off in height mixes a narrow band with what lies beside it. The one
  kept has grey hoops. Props have more such bands than humanoids do.
- The texture's pieces now lie about one and a half texels apart, where they lay three. No
  seams show for it at the game's distance: see "The remade assets in the scene" in step 8.
- The first guard and the first barrel were not remade: they have 12,000 and 3,000 triangles,
  and were cleaned at 1,024 pixels, which their lock entries do not record.

### Narrow bands were looked into, and nothing was changed

The barrel whose hoops had come out brown was made again from the earlier cut-out, with the
same seed, and the colour step was run on it with the picture's place on the mesh moved by
hand. The line-up works on a grid of 256 cells a side, so one cell is 0.4% of the picture. The
numbers are the median colour the step gives the hoops' texels; in the picture the hoops are
111, 102, 102.

| The picture, against where the step lays it   | Hoops, red green blue |
| --------------------------------------------- | --------------------- |
| 4 cells higher (1.6% of the picture)          | 118, 112, 113         |
| As the step lays it                           | 114, 104, 101         |
| 2 cells lower                                 | 116, 101, 94          |
| 6 cells lower                                 | 128, 109, 97          |
| The mesh drawn 4% smaller                     | 117, 101, 93          |
| The mesh drawn 4% larger                      | 114, 108, 109         |
| 3 cells to either side                        | 114, 103, 100 and 113, 103, 101 |

- **The remade mesh did not show the fault.** As the step lays it, its hoops are within 3
  levels of the picture's. The brown of the first time was judged by eye on a sheet and was
  not measured, and the mesh step may not have given the same mesh again: whether it repeats
  for the same picture and seed was not checked. The cures below were therefore tried against
  a line-up moved by hand, not against the fault itself.
- **The colour drifts, it does not jump.** The hoops go from grey to a warm grey-brown over
  about 2% of the picture's height, and sideways moves change nothing. As the step lays this
  mesh, about three in ten of the hoops' well-shown texels already see wood.
- **The cut-outs do not move the line-up themselves.** On the grid the two pictures' middles
  lie 0.06 of a cell apart and their sizes differ by 0.1%. Whatever differed the first time
  is in the mesh; where its hoops sit against the picture was not measured.
- **Three cures were tried and none helped.**
  - Taking each colour's median by colour instead of by brightness: as the step lays the mesh,
    the share of grey texels went from 0.1807 to 0.1799. It was not tried with the line-up
    moved.
  - Taking colours only from places where the old texture is of one colour all round: the
    hoops still drifted the same way.
  - Choosing the line-up by how well light and dark agree, or by how few different new colours
    each old colour gets: both measures preferred the mesh 4% smaller to the step's own
    placement, and that makes the hoops browner. Probably a mesh is not a true copy of its
    picture, so the fit that suits most of it does not suit a narrow band.
- **Not tried:** taking colours only from places where the picture, not the old texture, is of
  one colour all round; a line-up with perspective; a measure of a band's colour against the
  picture, in place of judging by eye.
- So the step is left as it is. A band as narrow as these hoops, about a fifteenth of the
  picture's height, may come out between its own colour and its neighbour's, and that is seen
  on the sheet. The only remedy at hand is to make the mesh again, with `--mesh-seed`; this
  was not tried.

The experiment's scripts are not kept.

## Step 7: a quadruped

Done as an experiment, outside the batch command. The question was whether, and how, a generated
four-legged creature can be rigged and moved. The answer is yes, by the same method as the
humanoid, on the two meshes tried.

The navigator has left D54 as it is (2026-12-30): this stays an experiment until the first
four-legged monster is planned. What it lacks most is an animation set, not the rig.

`tools/blender/rig_quadruped.py` is `rig_humanoid.py` rewritten for a body that lies along the
ground. It finds the joints from the shape, builds a skeleton of 19 bones (17 without a tail),
skins with Blender's automatic weights, renders eight stress poses from the side and from the
front right, keys one scripted walk cycle, and exports all of it in one GLB:

```sh
blender --background --python-exit-code 1 --python tools/blender/rig_quadruped.py -- \
    <clean.glb> <rigged.glb> <poses.png> [<walk.png>]
```

It runs in about two seconds, with no manual step, and gives the same bytes each time.

How the joints are found:

- The mesh is cut into 80 horizontal slices, and each slice into islands that do not touch. The
  four largest islands just above the ground are the paws; fewer than four stops the script.
- Each paw is followed upwards slice by slice until its island joins the body (it grows long,
  crosses the middle, jumps, or triples in size). That height is where the leg ends. The knee
  and the ankle sit at 0.9 and 0.4 of it, and the hip or shoulder joint a little under halfway
  from there to the top of the back.
- The spine runs through the middle of the body's cross-sections from the hind hips to the
  shoulders, in three bones. The neck starts just ahead of the front legs and the head ends at
  the point furthest forward.
- The tail starts where the rump, above the legs, becomes narrower than 0.4 of its width at the
  hips, and ends at the point furthest from there. A tail that lies against the rump or hangs
  between the legs would not be found; the creature then has no tail bones.

Two meshes were rigged, with no change to the script between them:

| Asset                | Made from                          | Size (h x l x w)     | Leg weight on the wrong side | At the wrong end | Unweighted |
| -------------------- | ---------------------------------- | -------------------- | ---------------------------- | ---------------- | ---------- |
| `trial/monster-beast` | The trial's monster, three-quarter view, seed 21 | 1.40 x 1.80 x 0.92 m | 1.1 %                 | 2.9 %            | 0          |
| `trial/wolf`         | New, side view, seed 71, one mesh run (131 s) | 0.90 x 1.21 x 0.31 m | 1.0 %                 | 0.3 %            | 0          |

The percentages are shares of the weight of the twelve leg bones: on the far side of the body's
middle, and on the far side of the waist. No weight of the far half of either tail is held by a
leg bone. The humanoid's figure, 0.3 per cent, is a share of all weight and so not the same
measure; in that measure the two quadrupeds are at about 0.6 per cent.

The files: `assets/trial/rigged/monster_beast.glb` with
`assets/trial/review/monster_beast_poses.png` and `monster_beast_walk.png`, and
`assets/trial/wolf/rigged.glb` with `sheet_poses.png` and `sheet_walk.png` beside it. The wolf
was made by the batch command (kind `creature`, then `--from clean --turn -90`); the rig files
were added to both lock entries by hand.

What works, judged from the pose sheets:

- **The legs move separately.** One front leg lifts and bends by itself; in the trot pose the
  diagonal pairs go opposite ways; with all four gathered under the belly or stretched out the
  body neither tears nor follows a leg. The legs spread sideways cleanly.
- The spine bends, the head turns and the tail swings without pulling on the legs.
- The walk reads as a walk on both, and a thin wolf and a barrel-bodied beast took the same
  script and the same cycle.
- **It imports and plays in Godot.** Both files import, and a headless script found the
  animation `Walk` on each (one second, looping, 16 tracks on 19 bones) and saw it turn a leg
  bone. Nobody has watched it in a scene yet.

What does not:

- The heavy beast's upper leg bones sit inside the body, so its flanks and belly shift when the
  legs swing far (the 2.9 per cent). It reads as a haunch at the sheet's size; at 45 degrees the
  belly flattens.
- Hind legs swung far back pass through a low tail. That is the pose, not the weights.
- The script stops with an error when it finds other than four paws, when a bone comes out
  with no length, or when automatic weights leave part of the surface unbound. Two cases it
  does not catch, neither met on the two creatures: it takes the body's middle to be where the
  mesh's origin is, not where it measures it, and a hind leg that reaches further back than
  the tail could be taken for the tail's tip.
- It has no tests. Its shape-finding could be tested without Blender if it were moved to a
  file of its own; that is left until a quadruped rig is wanted in the batch command.
- **The wolf drawn from the side is thin and lopsided.** The model had to guess the depth: the
  body is 0.31 m wide, the left and right legs are not mirror images (front paws at +0.05 and
  -0.10 m), and the far legs are set behind the near ones as in the drawing. The rig copes,
  because it measures the middle instead of assuming it, but the mesh is the weaker of the two.
  The side view did keep the four legs apart and gave a clean profile; the trial's
  three-quarter view gave a wider, more even body and separate legs as well. Three-quarter
  from the front is the better view for a quadruped, with the turn given at clean-up.
- A side-view mesh comes out facing sideways. The turn (-90 degrees here) was found by looking
  at the sheet; the batch command cannot know it.
- Both meshes are dark or blotched, as the guard was (step 1). It is the same fault and it
  makes the sheets hard to read. The wolf was made before the colour step of step 6 existed
  and has not been remade with it.
- The walk is sines keyed by script: no weight shift, no foot planted on the ground, and the
  same angles for every creature whatever its leg length. It shows the rig carries animation;
  it is not animation to ship as it is.
- Not tried: a second seed, a long-legged or horned creature, a tail between the legs, more
  than the one cycle, and the batch command running the rig itself.

Animation, the real cost. There is no shared library for quadrupeds as there is for humanoids,
and Godot's retargeting comes with a humanoid profile only. The options within the licence rule:

| Option | Licence | What it would take |
| ------ | ------- | ------------------ |
| Cycles keyed by script on this skeleton, as the walk is | The project's own | An idle, walk, run, attack, hit and death are six small functions; every quadruped the script rigs shares them, since the script names the bones. Quality is the open point |
| Quaternius LowPoly Animated Animals, https://quaternius.itch.io/lowpoly-animated-animals | CC0 1.0 by its page; not downloaded, not read in full | Six farm animals, each with death, idle, jump, run and walk on its own skeleton, in FBX and Blend. No attack. Needs a skeleton profile of our own in Godot, or retargeting in Blender |
| Quaternius animated animals with a wolf and a dog, https://opengameart.org/content/animated-animales-low-poly | CC0 by its page; not downloaded, not read in full | As above; which animations it holds is not listed |

Nothing was downloaded. No CC0, MIT or Apache-2.0 quadruped set with attacks was found, and the
paid sets seen were not checked.

Recommendation: rig quadrupeds ourselves, with this script, and animate them with cycles keyed
by script on its one skeleton; keep them few. The rig is no harder than the humanoid's and
passed on two of two; the open risk has moved from rigging to how good scripted cycles look in
play. So the slice should not depend on it: its ordinary enemies stay humanoid [D54], and the
one quadruped is tried as an extra with five or six cycles before the boss is promised as one.
Before that: put the script into the batch command as a kind of its own, draw quadrupeds in
three-quarter view, and run three seeds each of two shapes to get a pass rate.

## Step 8: the look at game distance

Done as an experiment; what the player sees is the navigator's to decide, so this section ends in
options and a recommendation, not a decision. The scene is
`prototypes/asset_trial/game_distance.tscn`: a plain room, the game's camera as
`src/game/follow_camera.gd` and the combat arena have it (pitch -50, yaw 45, 48 m away, a 20
degree field of view), the arena's light, the two humanoids standing and walking, the chest, the
barrel and the monster.

```sh
godot --path . --resolution 1920x1080 prototypes/asset_trial/game_distance.tscn
godot --path . --resolution 1280x800 prototypes/asset_trial/game_distance.tscn -- --shot=/tmp/deck.png
```

After `--` it takes `--shot=<png>`, `--texture=<n>`, `--meshes=half`, `--look=contrast|rim|outline`,
`--floor=dark`, `--layout=detail|generated|remade`, `--crowd=<n>`, `--lod=0` and `--measure`; the
script's first lines say what each does. One thing was changed at a time, and every variant was
compared with the plain picture both by eye, magnified four times, and by the difference between
the two pictures' pixels. The differences were taken by hand over the whole picture, most of
which is floor, so only the largest difference says much; no script for it is kept.

The pictures have their own lock entry, `trial/game-distance`, written by hand: they show
several trial assets together, so no one asset's prompt and seed describes them.

### How large things are

| Window                   | A 1.8 m humanoid, middle | 7 m nearer to 7 m farther | One metre across | One pixel |
| ------------------------ | ------------------------ | --------------------- | ---------------- | --------- |
| 1920 x 1080              | 76 pixels tall           | 72 to 78              | 64 pixels        | 1.6 cm    |
| 1280 x 800 (Steam Deck)  | 56 pixels tall           | 53 to 58              | 47 pixels        | 2.1 cm    |

The whole pictures are `assets/trial/review/game_distance_1080.png` and
`game_distance_deck.png`. A head is about 14 pixels across at 1080 and 10 on the Deck. The
guard is near black in all of them: that is step 1's fault, not a finding here. The pictures
were taken before the colour step of step 6 existed; the guard has been remade since and these
pictures have not. "The remade assets in the scene" below shows it as remade.

### Texture size

`game_distance_texture.png`. Every asset's colour texture was shrunk in the scene from 1024 to
512, 256 and 128, with its smaller copies (mipmaps) made again.

| Size | Largest difference from 1024, of 255 | Mean difference |
| ---- | ------------------------------------ | --------------- |
| 512  | 1                                    | 0.03            |
| 256  | 3                                    | 0.06            |
| 128  | 10                                   | 0.16            |

Nothing in the 1024 texture is seen. At this size Godot already reads one of the texture's
smaller copies, so 512 and 256 give the same picture and 128 only softens it a little.

### Triangle counts

`game_distance_triangles.png`. The copies with half the triangles (6,000 for a humanoid and the
monster, 1,500 for a prop) were made with Blender's decimate modifier on the cleaned and rigged
meshes, in the git-ignored folder `assets/trial/solid/game_distance/`, because the generated
meshes that `tools/blender/normalise.py --triangles` needs are in `work/` folders that are not
in the repository. The humanoids got the rigged meshes' import settings, so they animate.

- No silhouette fault shows at 12,000 and 3,000, and none at half. The outlines are the same to
  the pixel in most places.
- Godot was already drawing half. Its import makes lighter copies of each mesh and uses them
  from a distance: counted over a frame, a 12,000-triangle humanoid is drawn as 6,000 from this
  camera, and with `--lod=0` as 12,000. The 3,000-triangle props are drawn nearly whole.
- **Reducing a mesh after its colour is baked leaves dark specks.** They show on the halved
  copies and, fewer, on the warrior's arm as Godot draws it today. The likely cause is the
  unpainted texture between the texture's pieces coming into view when triangles next to a seam
  are merged; this was not confirmed. `normalise.py` reduces before it bakes, so a mesh made at
  6,000 by the pipeline should not have them, but Godot's lighter copies may, unless the bake
  paints a wider margin round each piece or the lighter copies are turned off in the import.
  Whether Godot reduces a 6,000-triangle mesh further from this camera is not settled: the
  halved copies were drawn at about 6,000 each, so it did not reduce those.

### Reading against the ground

`game_distance_look.png`: the top row is the arena's grey floor, the bottom row a dark floor
(`--floor=dark`). Three treatments were tried, as the task allowed at most three; a toon shader
was not.

| Treatment | What it is | What it showed | Cost |
| --------- | ---------- | -------------- | ---- |
| Plain | The arena's sun, with shadows, and its ambient light | On the grey floor everything reads, by being darker than the floor and by its shadow. On the dark floor the guard and the monster nearly vanish; the warrior reads by his skin and tunic | - |
| Light contrast | The sun at 1.8 and warm, the ambient light at 0.35 and blue | The best of the three on both floors: the lit floor is lighter than the figures, the shadows are darker than the floor, and the figures get a lit and an unlit side | None |
| Rim light | The standard material's rim, on every asset | Light figures get a bright edge and stand out more; skin starts to glow. Dark figures gain almost nothing | A material setting |
| Outline | A dark shell 2.5 cm larger than each mesh, drawn from inside | A strong edge on the grey floor, none on the dark one. It is heavy on a figure 76 pixels tall, hides the little inner detail there is, and leaves dotted lines across the body where the texture's pieces meet | One more draw of every mesh: 112 draw calls became 215 with 30 humanoids |

What makes a figure read at this size is its shadow and its being lighter or darker than the
ground. None of the treatments mends a dark figure on a dark floor except more light.

### The normal map

`game_distance_detail.png`. A baked normal map could at best give back the shape of the mesh as
it was generated, so the cleaned meshes (colour only) stand beside the generated ones (about
200,000 triangles) under the same light. The generated ones show no more form. They look
noisier, with specks where their layered surfaces show through each other. One pixel is 1.6 cm
of the world, and the detail a normal map carries is smaller than that. It is not missed.

### Frame cost

Measured with `--measure`, over 300 frames with the frame rate uncapped, on the development
machine (Apple M5 Pro, Forward+, 1920 x 1080). It is not a Steam Deck figure.

| Scene | Draw calls | Triangles drawn | Frame time |
| ----- | ---------- | --------------- | ---------- |
| The room, 4 humanoids | 34 | 123,000 | 3.2 to 4.7 ms |
| 30 humanoids (`--crowd=26`), all animating | 112 | 591,000 | 3.2 to 5.3 ms |
| The same, lighter copies off (`--lod=0`) | 112 | 1,164,000 | 3.3 ms |
| The same, halved meshes | 112 | 582,000 | 4.7 ms |
| The same, with outlines | 215 | 1,182,000 | 5.0 ms |

A humanoid costs three draw calls (shadow, depth and colour) and 18,000 triangles over those
three. The frame time did not follow the load: runs of the same scene differed by more than the
scenes did, by about 2 ms. So this measurement cannot show a cost smaller than about 2 ms, and
it times the whole loop, not the drawing alone; 30 humanoids cost less than that here. Whether that
holds on a Steam Deck is not known; it has to be measured there.

### The remade assets in the scene

`game_distance_remade.png`, and its middle enlarged twice in `game_distance_remade_close.png`,
taken with `--layout=remade` at 1920 x 1080: the first guard and barrel on the left, the
clay-styled pair on the right, each guard once standing and once walking. This is the first
look in Godot at assets whose colours come from the picture [D96]; until now they were judged
on Blender's sheets. It was also looked at on the dark floor; that picture is not kept.

- **The first guard is no longer near black.** Its jacket, trousers and face can be told
  apart. It is still the darkest of the four assets and has little contrast on either floor.
- **The clay-styled guard reads best.** Cap, jacket, trousers, boots and skin are each one
  clear patch at 76 pixels tall, standing and walking.
- **No seams show at 512 pixels.** The styled pair's textures have their pieces about one and
  a half texels apart and are imported with smaller copies; no line of wrong colour shows on
  either at this distance. Nearer than the game's camera was not looked at.
- **The styled barrel's hoops are a pale grey** and stand out less than the first barrel's
  dark ones. The dents on its staves do not show at this distance.
- The pale bits under the styled guard's boots do not show at this distance.

### Recommendations

The navigator has since chosen a 512-pixel texture for every asset and 6,000 triangles for a
character [D94]. The rest is still for the navigator to decide.

- **Texture: 512 for a humanoid or a monster, 256 for a prop.** (The navigator chose 512 for
  every asset [D94].) 256 already gives the same
  picture; 512 leaves room for a figure shown larger somewhere, at a quarter of the memory of
  1024. If nothing is ever shown closer than this, 256 will do for all.
- **Triangles: 6,000 for a humanoid, 1,500 for a prop,** made by the clean-up, not by reducing
  afterwards. For a humanoid this is what Godot draws from this camera anyway; for a prop, which
  Godot draws nearly whole, it rests on the halved silhouettes alone. The rigging has only been run at
  12,000, so the count should be changed before the twelve humanoids of step 3 are made, not
  after. Either way the specks need the bake's margin widened, or Godot's lighter copies turned
  off.
- **The look: light, not a shader.** Keep shadows on, light the floor more strongly than the
  arena does, and keep figures and floor apart in lightness; this is also another reason to mend
  the dark textures of step 1. A rim light is a cheap extra for characters if they still sink
  into a dark floor. An outline is not recommended: it costs a draw call a mesh, needs meshes
  without seams to be clean, and does nothing on dark ground. A toon shader was not tried.
- **No normal map.**

Not done: nothing was looked at on a Steam Deck or on a real floor texture, the halved meshes
were not made by the pipeline itself, and the cause of the specks is a guess.

## Steps 3 and 4: twelve humanoids, rigged and in the scene

Four kinds of body, each with seeds 61, 62 and 63, by the batch command with the wording of
step 2, a 512-pixel texture and 6,000 triangles [D94]. They are `trial/humanoid-<body>-<seed>`
in the lock and lie in `assets/trial/humanoids/`. The subjects are stand-ins written for this
test, not characters of the game: a warrior in a leather jerkin, a mage in a robe to the
ankles, a broad brute with a big belly, and a thin young scout. One run takes about two and a
half minutes on the Mac, two of them in the mesh step.

| Body   | 61 | 62 | 63 | What was seen on the pose sheets |
| ------ | -- | -- | -- | -------------------------------- |
| Plain  | Rigged | Rigged | Rigged | Every pose reads |
| Robed  | Stopped at the rig, then rigged | The same | The same | The robe tears in the step and the crouch on all three. Arms read on 62; with arms up 61 has small holes in its sleeves and 63 tears at the shoulders and across the back |
| Bulky  | Rigged | Rigged | Rigged | 62 reads. On 61 and 63 the arms hang curved in the picture, not straight; with arms down they run into the flanks, and held forward the forearms sink into the belly |
| Slight | Rigged | Rigged | Rigged | 62 and 63 read. On 61 the raised arms bend at the elbow and the upper arms stay level |

- **Nine of twelve ran through the rig with no manual step, as the script was**, and of those
  nine, six show no fault on their sheets: the three plain ones, bulky 62 and slight 62 and 63.
  D90 asks for nine that are rigged and animated; whether the three with faults count is the
  navigator's to say.
- **All three robed figures stopped at the rig.** The script follows two legs up to where they
  join, and under a robe there are none: it failed with an error, not with a bad rig. The
  script was then changed, and the three were rigged by the batch command again, from its rig
  step (`--from rig`), with no manual step. If most slices between 10% and 20% of the height
  show one limb and not two legs, each half of the robe is taken for a leg and the crotch is
  put at 47% of the height. A skirt to the knees is not handled. The other nine come out the same, byte for byte. The
  first try at the change had altered two of the bulky ones, whose thighs touch; looking at
  the shins is what tells them from a robe.
- **A robe cannot bend like two legs.** The stress poses, a 60-degree step and a deep crouch,
  pull the cloth apart between the legs. The walk asks much less of it.

### In the scene

`assets/trial/review/twelve_walk.png` and `twelve_idle.png`: the middle of a 1920 x 1080
picture from `game_distance.tscn` with `--layout=twelve`, enlarged twice, a body in each column
and a seed in each row, with the shared library's `Walk` and `Idle`.

- All twelve play both animations through the shared skeleton, with nothing set by hand.
- Each kind of body can be told from the others at the game's distance.
- The robed figures walk without the tears of the stress poses; at this distance the robe
  reads as a robe. No animation with a longer stride than the walk was looked at.
- The library's `Idle` stands with the legs apart and the arms away from the body, so several
  figures hold an arm out in that picture. The slight figure of seed 61 holds one arm up and
  back in both: the fault its pose sheet shows. Whether the others' arms are right cannot be
  told from a still.
- Only one moment of each animation was looked at, in a still picture. They were not watched
  moving.
- The robed figures all came out with the hood up, though the wording asks for it down.

So on the numbers: nine ran through without the change and twelve with it, and six show no
fault on their pose sheets. The three robes tear in the stress poses, two bulky figures have
arms that run into the body, and one slight figure has a bad arm. All twelve walk and stand in
the scene. Whether they look right is the navigator's to say.

## Step 5: five props

Five props were made by the batch command, each with the style wording of D93, at 3,000
triangles and a 512-pixel texture: a chest, a barrel, a door in its frame, a table, and a
standing torch as the tall thin thing. The chest and the table were drawn in a three-quarter
view and the others from the front. The subjects are stand-ins written for the test. Each is
in `assets/trial/props/<prop>_<seed>/`, with its sheet in `sheet_clean.png`.

| Prop | Seed 71 | Seed 72 |
| ---- | ------- | ------- |
| Barrel | Whole and rightly coloured; small pale flecks on the staves and hoops | Not made |
| Door | Whole and rightly coloured; the same flecks; its back is a copy of its front, ring and hinges too, as the mesh model guessed it; 2.2 m high and as thick as its frame | Not made |
| Table | Whole; a thin lip under each foot, left from a sheet the mesh model laid on the ground; half of it is darker than the other in one view; its top is thinner and its legs longer than the picture's | Not made |
| Chest | One muddy colour all over, and the end the picture does not show is a deep hollow | Wood and iron are told apart; the unseen end is again a hollow; a thin skirt around its foot, from another sheet on the ground; a crumpled lower band with pale patches at the back |
| Torch | Stopped at the colour step: the mesh and the picture share 71% of their outlines and 75% is asked for | Lost its base as the tools were; whole after the change below. Its basket holds a spiky lump: the picture drew a flame though the wording asks for none |

What was found:

- **A mesh with no underside was not filled, and tore.** The torch's base came from the mesh
  model as a shell with nothing underneath, so the solid step filled nothing inside it. The
  thin shell then came apart from the pole when the solid was turned back into a mesh, and
  the clean-up keeps one part only. The solid step now also fills a hollow that the mesh's
  own walls and the ground shut in. The lowest two voxel layers count as the ground, because
  a rim is seldom level. A space that is open at a side, such as under a table, is left alone
  however low it is. `tools/assets/test_solidify.py` covers a box with no underside, one with
  a ragged rim, and tables from one voxel off the ground upwards.
- A first form of the change put a slab under the mesh before the gaps were closed. The
  review found that it filled any space lower than the closing width, up to 8 voxels or 3% of
  the longest side, and it was replaced by the form above.
- The six props were made solid and cleaned again with the final change, by `--from solid`.
  The solid step samples the surface at random, so its results cannot be compared byte for
  byte; on their sheets the barrel, door, table and chests look as they did before it. Two
  humanoids, `plain_61` and `robed_61`, were put through it as well: both rigged, and their
  pose sheets look as before, the robe's tears included. Their files were put back; the
  twelve humanoids in the repository are as they were made.
- **The mesh model lays sheets on the ground.** The lip under the table's feet and the skirt
  around the second chest come from thin sheets in the generated mesh at ground level. The
  cut-out removes a ground shadow from the picture; these are in the mesh all the same.
  Nothing was done about them.
- **The side the picture does not show is the mesh model's guess.** Both chests have a deep
  arched hollow where the far end should be. It is closed, so it is not a hole, but it is
  wrong. It can be turned away from the camera with `--turn`, or another seed tried; neither
  was done here. The first chest may also be facing backwards: its lock is in the third view
  of its sheet, the second chest's in the first. A chest drawn from the front was tried too:
  it came out a shapeless lump with its bands in the wrong places, and was not kept. A front
  view tells the mesh model nothing about depth.
- **The colour step needs the mesh model's own colours to tell the materials apart.** The
  first chest's generated texture was nearly one dark colour (median 44, 29, 29), so the
  table from old colour to picture colour had one answer for wood and iron alike, and the
  chest came out an even grey-brown. The second chest's texture kept them apart and its
  colours follow the picture.
- **A thin thing can fail the line-up.** The first torch stopped because too little of its
  outline was shared with the picture. With so few cells in a pole a small difference in the
  basket counts for much. The second seed passed. The threshold was not changed.
- The turn that the colour step finds copes with a three-quarter picture: the chest lined up
  at 92% and the table at 92%.
- The pale flecks are on every prop. Whether they are the flecks of the earlier steps was not
  looked into.

On D90's count, which asks for four of five usable on the first or second seed: the barrel
and the door came out on the first seed with small faults only, and the table with a lip
under its feet. The torch came out on the second, after a change to the solid step, with a
lump in its basket. The chest is in doubt on its sheet. None is without a fault, and which
of them are usable is the navigator's to judge.

### In the scene

`assets/trial/review/twelve_walk.png` and `twelve_idle.png`: the middle of a 1920 x 1080
picture from `game_distance.tscn` with `--layout=twelve`, enlarged twice, a body in each column
and a seed in each row, with the shared library's `Walk` and `Idle`.

- All twelve play both animations through the shared skeleton, with nothing set by hand.
- Each kind of body can be told from the others at the game's distance.
- The robed figures walk without the tears of the stress poses; at this distance the robe
  reads as a robe. No animation with a longer stride than the walk was looked at.
- The library's `Idle` stands with the legs apart and the arms away from the body, so several
  figures hold an arm out in that picture. The slight figure of seed 61 holds one arm up and
  back in both: the fault its pose sheet shows. Whether the others' arms are right cannot be
  told from a still.
- Only one moment of each animation was looked at, in a still picture. They were not watched
  moving.
- The robed figures all came out with the hood up, though the wording asks for it down.

So on the numbers: nine ran through without the change and twelve with it, and six show no
fault on their pose sheets. The three robes tear in the stress poses, two bulky figures have
arms that run into the body, and one slight figure has a bad arm. All twelve walk and stand in
the scene. Whether they look right is the navigator's to say.

## Step 5: five props

Five props were made by the batch command, each with the style wording of D93, at 3,000
triangles and a 512-pixel texture: a chest, a barrel, a door in its frame, a table, and a
standing torch as the tall thin thing. The chest and the table were drawn in a three-quarter
view and the others from the front. The subjects are stand-ins written for the test. Each is
in `assets/trial/props/<prop>_<seed>/`, with its sheet in `sheet_clean.png`.

| Prop | Seed 71 | Seed 72 |
| ---- | ------- | ------- |
| Barrel | No fault seen | Not made |
| Door | No fault seen; it is 2.2 m high and as thick as its frame | Not made |
| Table | No fault seen | Not made |
| Chest | One muddy colour all over, and the end the picture does not show is a deep hollow | Wood and iron are told apart; the unseen end is again a hollow |
| Torch | Stopped at the colour step: the mesh and the picture share 71% of their outlines and 75% is asked for | Lost its base as the tools were; whole after the change below |

What was found:

- **A mesh with no underside was not filled, and tore.** The torch's base came from the mesh
  model as a shell with nothing underneath, so the solid step filled nothing inside it. The
  thin shell then came apart from the pole when the solid was turned back into a mesh, and
  the clean-up keeps one part only. The solid step now puts the ground under the mesh as a
  slab while it fills the inside and takes it away again. The space under a table stays open,
  because it is open at the sides. `tools/assets/test_solidify.py` covers a box with no
  underside and a table. The props above were all made solid and cleaned again with the
  change, by `--from solid`, and the table, barrel, door and chests show no difference on
  their sheets. One humanoid was put through it as well and its pose sheet shows none; the
  twelve humanoids in the repository are as they were made and were not made again.
- **The side the picture does not show is the mesh model's guess.** Both chests have a deep
  arched hollow where the far end should be. It is closed, so it is not a hole, but it is
  wrong. It can be turned away from the camera with `--turn`, or another seed tried; neither
  was done here. A chest drawn from the front was tried too: it came out a shapeless lump with
  its bands in the wrong places, and was not kept. A front view tells the mesh model nothing
  about depth.
- **The colour step needs the mesh model's own colours to tell the materials apart.** The
  first chest's generated texture was nearly one dark colour (median 44, 29, 29), so the
  table from old colour to picture colour had one answer for wood and iron alike, and the
  chest came out an even grey-brown. The second chest's texture kept them apart and its
  colours follow the picture.
- **A thin thing can fail the line-up.** The first torch stopped because too little of its
  outline was shared with the picture. With so few cells in a pole a small difference in the
  basket counts for much. The second seed passed. The threshold was not changed.
- The turn that the colour step finds copes with a three-quarter picture: the chest lined up
  at 92% and the table at 92%.

On D90's count, which asks for four of five usable on the first or second seed: the barrel,
door and table were usable on the first seed. The torch was usable on the second, after a
change to the solid step. The chest is in doubt on its sheet. So it is three without
question, four with the change to the tool, and the chest is the navigator's to judge.

### In the scene

`--layout=props` of `game_distance.tscn` stands the six props in two rows at the game's
camera, the far row turned half way round, with one of the test humanoids beside them for
size. `assets/trial/review/props.png` is the middle of a 1920 by 1080 picture, enlarged twice.

- Every prop reads as what it is at the game's distance, the torch's thin pole and basket
  included.
- The hollow end of the chests does not show as a fault in either turn: at this size it reads
  as a panel set back in its frame.
- The first chest's single colour does show. Beside the second chest it has no iron.
- The door, 2.2 m with its frame, and the table, 0.8 m high and about twice as wide, are large
  beside the humanoid. Their heights were picked for the test.
- This is one still picture in one light. Nothing was looked at close, moving or on a dark
  floor.

## Result

The navigator accepted the twelve humanoids, the five props and the look, and the pipeline
counts as proven [D97]. A prop has 1,500 triangles and no normal map [D98], and a side the
picture does not show is handled per asset [D99]. The move into Content Studio starts.
