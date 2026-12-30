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
`--floor=dark`, `--layout=detail|generated`, `--crowd=<n>`, `--lod=0` and `--measure`; the
script's first lines say what each does. One thing was changed at a time, and every variant was
compared with the plain picture both by eye, magnified four times, and by the difference between
the two pictures' pixels. The differences were taken by hand over the whole picture, most of
which is floor, so only the largest difference says much; no script for it is kept.

The six pictures have their own lock entry, `trial/game-distance`, written by hand: they show
all five trial assets, so no one asset's prompt and seed describes them.

### How large things are

| Window                   | A 1.8 m humanoid, middle | 7 m nearer to 7 m farther | One metre across | One pixel |
| ------------------------ | ------------------------ | --------------------- | ---------------- | --------- |
| 1920 x 1080              | 76 pixels tall           | 72 to 78              | 64 pixels        | 1.6 cm    |
| 1280 x 800 (Steam Deck)  | 56 pixels tall           | 53 to 58              | 47 pixels        | 2.1 cm    |

The whole pictures are `assets/trial/review/game_distance_1080.png` and
`game_distance_deck.png`. A head is about 14 pixels across at 1080 and 10 on the Deck. The
guard is near black in all of them: that is step 1's fault, not a finding here. The pictures
were taken before the colour step of step 6 existed; the guard has been remade since and the
pictures have not.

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

### Recommendations

For the navigator to decide; none of this is yet a decision or a budget.

- **Texture: 512 for a humanoid or a monster, 256 for a prop.** 256 already gives the same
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

## Steps 2 to 5 and 7

Not started: style, the twelve humanoids, their animation in Godot, five props and a quadruped.
