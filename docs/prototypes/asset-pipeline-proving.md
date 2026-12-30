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
  Lighter pictures, or putting the picture's colours back onto the mesh, are the next tries.
- The port writes the mesh a second time as a 109 MB text file. The command deletes it.
- Godot does not always import a file again when its import settings change a moment after it
  read them. The remade guard came out without its bone map and stood still in the scene,
  though its settings named the map. The command now removes Godot's imported copy before the
  second import and stops if Godot does not write it again.
- A Blender script that raises an error still ends as a success unless Blender is started with
  `--python-exit-code`. The command now passes it, removes each step's files before the step
  runs, and stops when a step has not written them.

## Step 7: a quadruped

Done as an experiment, outside the batch command. The question was whether, and how, a generated
four-legged creature can be rigged and moved. The answer is yes, by the same method as the
humanoid, on the two meshes tried.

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
  makes the sheets hard to read.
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

## Steps 2 to 6 and 8

Not started: style, the twelve humanoids, their animation in Godot, five props, the dark
texture, and what the look needs at game distance.
