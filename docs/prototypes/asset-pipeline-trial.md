# Asset pipeline trial

The second of the two experiments in D51: one humanoid, one monster and one prop, from prompt to
an animated asset in Godot with its provenance record. Its output is answers to the questions
under "Answered by the asset pipeline trial" in `../open-questions.md`. It is in progress.

The steps it tries are in `../asset-pipeline.md`; the rigging test is specified in
`../research/blender-agent-rigging.md`.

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

- DINOv3 (Meta) is needed. Access is reviewed by hand and was given within a few hours.
- RMBG-2.0, the port's default background remover, is licensed for non-commercial use only. It
  is not used and was never downloaded: `tools/assets/trellis_generate.py` runs the port's
  generator with the remover replaced by one that refuses to run.

## Steps 3 to 6

Not started: clean-up and rigging in Blender, the stress-pose review, the import to Godot with
retargeted animation, and the lock entry.
