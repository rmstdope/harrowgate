# Asset pipeline trial

The second of the two experiments in D51: one humanoid, one monster and one prop, from prompt to
an animated asset in Godot with its provenance record. It is closed [D85]: its answers are at the
end of this file, the pipeline it arrived at is in `../asset-pipeline.md`, and what it left open
is in `../open-questions.md`. Its assets in `assets/trial/` are never shipped.

The rigging test it was to include is specified in `../research/blender-agent-rigging.md`. Only
one of that test's five meshes was made.

## The machine

Apple M5 Pro, 48 GB of memory, macOS. Blender 5.3.1 from Homebrew. Git LFS 3.8.1.

## Step 1: concept images

Made with FLUX.2 [klein] 4B through `mflux-generate-flux2`, called directly, since the game has
no Content Studio project file yet. Each took about 7 seconds for 4 steps at 1024 by 1024, with
a peak of 18 GB of memory. The files are in `assets/trial/concept/`.

| File                           | Seed | Result                                                   |
| ------------------------------ | ---- | -------------------------------------------------------- |
| `humanoid_warrior_seed11.png`  | 11   | A clean A-pose from the front, limbs apart, hands open   |
| `monster_beast_seed21.png`     | 21   | A squat four-legged beast, three-quarter view            |
| `prop_chest_seed31.png`        | 31   | A banded chest, three-quarter view                       |

The prompts:

- Humanoid: "Full-body character concept for a stylised low-detail fantasy game, hand-painted
  look. A plain warrior in a simple leather jerkin, trousers and boots, bare hands, no weapon, no
  cape, no loose cloth. Standing in an A-pose, arms straight and held 45 degrees away from the
  body, legs slightly apart, fingers together. Front view, orthographic, whole figure in frame
  with margin, centred. Flat even lighting, no shadows on the ground, plain white background."
- Monster: "Creature concept for a stylised low-detail fantasy game, hand-painted look, no
  outlines. A squat four-legged beast with a thick neck, heavy head, short tail and four clearly
  separated sturdy legs, rough hide, no wings, no fur tufts. Standing still in a neutral pose,
  three-quarter view from the front left, whole creature in frame with margin, centred. Flat even
  lighting, no shadows on the ground, plain white background."
- Prop: "Prop concept for a stylised low-detail fantasy game, hand-painted look, no outlines. A
  closed wooden treasure chest with iron bands and a simple lock, chunky proportions.
  Three-quarter view from the front left and slightly above, whole object in frame with margin,
  centred. Flat even lighting, no shadows on the ground, plain white background."

Findings:

- The first try of each gave a usable pose and a plain background, so no background remover was
  needed for these.
- All three came out as inked cartoon drawings with outlines, although two prompts said "no
  outlines". The style in D14 (hand-painted, low detail) needs prompt work or a style reference.
- The monster's far legs overlap in the three-quarter view. Whether that hurts the mesh is for
  the next step to show.

## Step 2: image to mesh

Made with TRELLIS.2-4B through its Mac port (`trellis-mac`, installed beside the repository), at
the `512` pipeline setting with 1024 by 1024 textures. The meshes are in `assets/trial/mesh/` and
four-view renders of them in `assets/trial/review/`.

| Mesh                    | Seed | Generation | Texture bake | Raw triangles | After the port's simplifying |
| ----------------------- | ---- | ---------- | ------------ | ------------- | ---------------------------- |
| `humanoid_warrior.glb`  | 11   | 31 s       | 6 s          | 672,000       | 198,000                      |
| `monster_beast.glb`     | 21   | 54 s       | 8 s          | 2,588,000     | 192,000                      |
| `prop_chest.glb`        | 31   | 140 s      | 9 s          | 6,570,000     | 198,000                      |

Loading the model takes another 75 seconds for each run of the script, so a mesh takes two to
four minutes in all. A script that keeps the model loaded would make a batch much faster.

Findings:

- All three came out usable on the first seed. The humanoid kept its A-pose with arms, legs and
  fingers apart, which is what rigging needs. The chest's bands, rivets and lock are modelled,
  not only painted.
- A mesh faces the way its picture did. The humanoid, drawn from the front, faces forward; the
  monster and the chest, drawn in three-quarter view, came out turned. Concept images should be
  drawn from the front, or the clean-up step must turn the mesh.
- The monster has its four legs apart although the far ones overlapped in the picture. Its
  texture is much darker and shinier than the picture; the cause is not found yet.
- Every mesh has about 200,000 triangles, far too many for a game seen from a distant camera.
  The clean-up step must reduce them and bake the detail into the texture.
- The background was made transparent by `tools/assets/cut_out.py`, which uses no model: it
  removes the near-white area that touches the picture's edge. It was enough for pictures on a
  plain white background.

Setting the port up took four fixes that its instructions do not mention:

- Xcode's Metal toolchain is a separate download (`xcodebuild -downloadComponent
  MetalToolchain`, 840 MB). Without it the port falls back to slower code.
- The Metal backends are written for C++17, and the PyTorch the setup installs (2.16) needs
  C++20. Changing `-std=c++17` to `-std=c++20` in the five `setup.py` files let them build.
- The voxel package needs the Eigen submodule, which the setup's shallow clone leaves out.
- The port calls `rope_embeddings` on the DINOv3 model, which transformers 5.27 names
  `rotary_emb`. One line in `trellis2/modules/image_feature_extractor.py` was changed.

Two models are gated:

- DINOv3 (Meta) is needed: TRELLIS.2 reads the concept image through it. Access is reviewed by
  hand and was given within a few hours. Its licence is Meta's own, not MIT, Apache 2.0 or
  CC0. It was read in full (`../research/ai-asset-licences.md`) and is allowed as a recorded
  exception [D83]. The lock records the model in every generated entry.
- RMBG-2.0, the port's default background remover, is licensed for non-commercial use only. It
  is not used and was never downloaded: `tools/assets/trellis_generate.py` runs the port's
  generator with the remover replaced by one that refuses to run.

## Step 3: Clean-up

Two scripts turn a generated mesh into one the game can use:

```sh
uv run --with trimesh --with scipy --with scikit-image --with numpy \
    python tools/assets/solidify.py <generated.glb> <solid.ply>
blender --background --python tools/blender/normalise.py -- <generated.glb> <solid.ply> \
    <clean.glb> --height <metres> --triangles <count> [--turn <degrees>]
```

| Asset    | Generated triangles | Cleaned | Height | Gaps closed | File size        |
| -------- | ------------------- | ------- | ------ | ----------- | ---------------- |
| Humanoid | 197,880             | 12,000  | 1.8 m  | 4 voxels    | 9.3 MB to 1.2 MB |
| Monster  | 192,219             | 12,000  | 1.4 m  | 1 voxel     | 13.5 MB to 1.6 MB |
| Chest    | 197,958             | 3,000   | 0.7 m  | 2 voxels    | 12.1 MB to 1.1 MB |

The cleaned meshes are in `assets/trial/clean/` and their contact sheets in
`assets/trial/review/*_clean.png`. Each step takes a few seconds. The triangle counts were picked
for the trial and are not a decided budget.

Findings:

- **A generated mesh is not a solid.** It is layers of open surfaces: the humanoid has 4,457
  open edges and 6,570 edges shared by three or more faces. Blender's reduction stopped at
  33,000 triangles on it, and Blender's own voxel remesh kept only the tunic and dropped the
  rest of the body. Neither can be used on the raw mesh.
- What works is to make a solid first. `solidify.py` draws the surface into a voxel grid (256
  along the longest side), closes its gaps, fills what is enclosed and takes the outside of that
  as a new mesh. The gaps differ per mesh, so it tries each closing width and takes the smallest
  at which the inside fills. The result is one closed surface every time (no open edges).
- The solid has no colour. `normalise.py` reduces it, gives it a new texture layout and bakes
  the colour from the generated mesh onto a 1024 pixel texture. The colour carries over well;
  fine modelled detail such as the fingers and the chest's rivets is softened.
- Only the base colour is kept. The generated roughness and metallic textures are dropped and
  the material is plain and matt, which suits the painted style [D14]. No normal map is baked;
  at the game's camera distance none was missed, but nobody has looked in the game yet.
- The clean-up also turns the mesh to face forward (the turn is given by hand, see step 2),
  stands it on the ground, and scales it to a height in metres.
- The monster's dark patches are in the generated texture itself: only a third of its texels
  are filled, against nearly all of the humanoid's. Why the generator left them empty is still
  not known. A second seed, or a concept image drawn from the front, is the next thing to try.
- The solid's faces came out pointing inwards. Nothing showed it in the renders; it only
  appeared as broken skinning in step 4. The clean-up now turns them outwards.

## Step 4: Rigging the humanoid

```sh
blender --background --python tools/blender/rig_humanoid.py -- <clean.glb> <rigged.glb> <poses.png>
```

The script finds the joints from the mesh's shape, builds a skeleton of 22 bones named as Godot's
humanoid profile names them (no fingers or face), skins the mesh with Blender's automatic
weights, and renders eight stress poses from the front and the back. The rigged humanoid is
`assets/trial/rigged/humanoid_warrior.glb` and its pose sheet is
`assets/trial/review/humanoid_warrior_poses.png`. It runs in about ten seconds with no manual
step.

Answers to what `docs/research/blender-agent-rigging.md` asked the trial to record:

- **Automatic weights on the raw generated mesh: not possible**, for the reason in step 3.
- **Automatic weights on the cleaned mesh: succeed**, on three conditions the script now meets.
  The texture seams must be welded after import (a GLB stores the surface cut along them, and
  the weights then fail for every vertex). The faces must point outwards (pointing inwards, a
  fifth of the arm and leg weight landed on the wrong side of the body and raising an arm
  dragged the trunk along). And the mesh must be one closed surface.
- Because the cleaned mesh is itself the closed surface, no separate proxy and no copying of
  weights is needed. This is simpler than the research proposed.
- **Joints are found from geometry alone.** The mesh is sliced horizontally: the crotch is where
  two legs become one, the neck is the narrowest slice above the chest, the hands are the points
  furthest out to each side. MediaPipe was not needed for this mesh and was not installed.
- Clothes mislead the geometry. The tunic's sleeves hide the armpits, so the shoulders are
  placed from the neck by proportion instead. The tunic's skirt hides the crotch, and the hip
  joints came out about ten centimetres low. The poses still read correctly.
- The result: no unweighted vertex, and 0.3 per cent of limb weight on the wrong side. In the
  pose sheet the arms raise, lower and reach forward cleanly, the elbows and knees bend, and
  the trunk twists. The visible flaws are the tunic's skirt stretching with the thigh in the
  step and crouch poses, and some pinching at the elbow. Both are expected of one mesh with
  clothes modelled on, and are small at the game's camera distance.

Not tried: a second humanoid. One mesh says the method can work, not how often it does. The
joint finder's proportions were tuned on this mesh alone, and a robed or bulky character is the
real test.

## Step 5: Animation in Godot

The rigged humanoid plays a shared animation library in Godot with no edit made for the
character. `assets/trial/review/humanoid_warrior_animations.png` shows the library's own
mannequin above the generated warrior, both frozen at the same moment of idle, walk, jog, sword
attack, hit, roll, spell and death. The scene has since been given more figures and the props.
To watch them move:

```sh
godot --path . prototypes/asset_trial/animation_sheet.tscn
```

The library is the free tier of the Quaternius Universal Animation Library:

| What      | Record                                                                         |
| --------- | ------------------------------------------------------------------------------ |
| File      | `assets/animation/ual1_standard.glb` (moved from `assets/trial/animation/` after the trial), from `Universal Animation Library[Standard].zip` |
| Source    | https://quaternius.itch.io/universal-animation-library, downloaded 2026-12-30  |
| Licence   | CC0 1.0, stated on the page and in the pack's `License.txt`, kept beside the file |
| Made with | No AI, by the author's statement (see `docs/research/ai-asset-licences.md`)     |
| SHA-256   | `69591853d817488edaa8fd9bf8fc1d821eaeaf789f8627b3cd23b41c4ed67997`             |
| Contents  | 43 animations on a 65-bone mannequin, without root motion                      |

How it is wired:

- Each of the two files has a bone map to Godot's humanoid profile, set in its import settings
  under the skeleton's *Retarget* heading: `assets/animation/ual_bone_map.tres` for the
  library and `generated_humanoid_bone_map.tres` for every character the rigging script makes.
  The second is the same for all of them, because the script names the bones itself.
- The generated character also has *Fix Silhouette* on, because it stands in an A-pose.
- With that, Godot renames both skeletons `GeneralSkeleton`, and the library's animations play
  on the character as they are. The import settings were written into the `.import` files by
  hand, so the whole chain runs without opening the editor.

Findings:

- **Retargeting works.** All eight animations read as the same pose on the warrior as on the
  mannequin, at the game's distance and angle.
- The warrior stands with its feet wider apart than the mannequin in every pose. Its legs are
  apart in the generated A-pose and the hip joints sit low (step 4); the cause is one of the
  two and was not chased further.
- The hands stay flat and open, since the skeleton has no finger bones. A weapon in the hand
  will hide most of it; a fist would need the fingers closed in the concept image.
- Godot drops `_Loop` from an animation's name and marks it as looping: `Walk_Loop` is `Walk`.
- The free tier has one sword attack, two hits, one death, a roll and a spell cast. It has no
  parry and no shield animation. The paid tiers and the second library were not looked at.

## Step 6: Lock entry

`assets/lock.json` records what each of the trial's files was made from, and
`python3 tools/assets/lock.py check` fails when a file under `assets/` has no record. The format
and the check are described under *The asset lock* in `../asset-pipeline.md`. `sh tools/check.sh`
runs the check, so CI does too.

Every entry of the trial is marked `"trial": true`: none of it is to be shipped. The three
generated ones record DINOv3 beside the other two models (see step 2).

The trial has five entries: the humanoid, the monster and the chest (generated, each with its
prompt, seed, models and settings), the animation library (sourced, CC0) and the two bone maps
(written by hand).

Findings:

- One entry per asset, covering all its files, reads better than one per file: the prompt and
  seed are said once, and the 35 files of the trial fit in five lines.
- CI does not download the large files, so the check reads the checksum out of the Git LFS
  pointer instead. Both forms were tested.
- Godot writes each mesh's textures out beside it as separate files. They are locked like the
  rest, so a Godot version that writes them differently would show up as changed bytes.
- The entries were written by a one-off script. A script that writes the entry as part of
  making the asset is the missing piece, and belongs with the batch generation script.

## Conclusion

The chain works on the development machine, with allowed licences and no manual step, for one
humanoid. The questions the trial was given:

| Question                                                   | Answer                                                     |
| ---------------------------------------------------------- | ---------------------------------------------------------- |
| Does TRELLIS.2 give A-pose humanoids with separated limbs? | Yes, on the first seed, from a front-on A-pose picture     |
| The humanoid rigging pass rate; is the rented GPU needed?  | Not known: one of one passed. The fallback stays           |
| Which CC0 animation library; does Godot's retargeting work? | Quaternius Universal Animation Library; yes, in Godot 4.7.2 |
| Generation time and memory                                 | See below                                                  |
| The lock format and the provenance check                   | `assets/lock.json` and `tools/assets/lock.py`              |

Time for one humanoid, each step run once:

| Step                          | Time              |
| ----------------------------- | ----------------- |
| Concept image                 | 7 s, 18 GB peak   |
| Mesh (of which 75 s is loading the model) | 2 to 4 minutes |
| Making it solid, clean-up     | under a minute    |
| Rigging and the pose sheet    | about 10 s        |
| Import to Godot               | seconds           |

What the trial changed in the plan [D85]:

- A generated mesh must be made solid before anything else can be done with it. That step was
  not in the plan, and once it is done the plan's proxy mesh and weight transfer are not needed.
- Joints were found from geometry alone, so pose estimation was dropped.
- One model in the chain, DINOv3, has a licence outside the allowed three. It was read in full
  and recorded as an exception [D83].

What it did not do:

- The five-mesh rigging test: no robed, bulky or slight humanoid, no wolf, no spider.
- Anything about style. The trial's art is outlined cartoon, not the look in D14.
- A batch: every asset was made by hand-run commands, and the lock entries by a one-off script.
