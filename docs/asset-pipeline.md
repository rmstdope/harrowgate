# Asset pipeline

Reasons are in `decisions.md` (numbers in brackets). Licence evidence is in
`research/ai-asset-licences.md`; the rigging design is in `research/blender-agent-rigging.md`.
The 3D steps are the ones the D51 trial arrived at [D85]. They are proven [D97], and their move
into Content Studio is starting [D58]; until it is done they run from `tools/` here. Fifteen
humanoids have been through all of them; props and one monster have gone as far as clean-up and import. Only a humanoid is
rigged and animated by the batch command. The measurements and findings are in
`prototypes/asset-pipeline-trial.md` for the trial and in
`prototypes/asset-pipeline-proving.md` for what has been made since.

## Rules

- All shipped art and audio are AI-generated, except where AI is weak (animation, fonts,
  shaders), where CC0 or commercially licensed components are used [D6, D15].
- A local model is allowed only if its weights and every pipeline component are MIT, Apache 2.0
  or CC0. Recorded exceptions: Stable Audio for sound effects [D22], cloud voices for
  narration [D57], and DINOv3 as the image encoder of the mesh step [D83].
- Every shipped asset has a provenance record (model and version, licence, prompt, seed, human
  edits); an automatic check blocks assets without one [D24].
- Names and writing are human-written [D25, D36].
- Nothing is generated at runtime, so Steam treats all of it as pre-generated content.

## Two halves

| Half            | Makes                                                     | Tool                         |
| --------------- | --------------------------------------------------------- | ---------------------------- |
| Content Studio  | Narration, music, images, sound effects, scene mixes      | `../content-studio`          |
| 3D pipeline     | Meshes, rigs, animated characters, props, level kit       | Scripts in `tools/` [D58]    |

## Content Studio [D59]

- Parts are adventures. Languages are English (source) and Swedish.
- `content-studio.json` in the repository root names the paths. The studio's own files are in
  `content-studio/`, committed except for its cache.
- A headless Godot script is the refresh command, `sh tools/studio/refresh.sh`. It writes the
  studio's lists from the game's data files into `studio-lists/`, so the game's data stays the one
  source of what content exists. The lists are committed, and a test fails when one is stale.
- So far it writes the mesh list only; the other kinds are added when the game has data for them.
  A mesh's `id` has `-` where the game's has `_`, since the studio takes no `_`. Its `text` is
  the entry's followed by the style words of D93 (under *Style* below). A bad entry stops the
  refresh, and the list stays as it was.
- The project file has a `narration` section and one placeholder part only because the studio's
  format requires them.
- The opening room shows one listed prop, the barrel (`src/game/prop.gd`). It reads
  `assets/studio/meshes/manifest.json` once, at the start: with no entry for the id a grey cube of
  the listed height stands there; with one, that file's model, scaled to the listed height and
  solid as the box around it. A model, manifest or list entry that cannot be used shows a pink
  cube and writes a warning. Only the manifest says a mesh is chosen: a GLB with no entry is not
  shown.
- Chosen meshes go to `assets/studio/meshes/`, and the asset lock check takes the studio's mesh
  lock as their record (see *The asset lock* below).
- To put a prop in the game: list it in `data/meshes/`, start `content-studio` in the repository,
  refresh, make pictures, choose one, make meshes from it and choose one, then start the game with
  `sh tools/play.sh`, which imports the new file first. Commit what the studio wrote. In a git
  worktree the studio does not find the TRELLIS port by itself: set `TRELLIS_MAC`.
  If the chosen mesh was made from another picture than the chosen one, choose that picture too,
  or the lock and the committed picture name the wrong source.
- The room also has one person who takes no part in the fight (`src/game/bystander.gd`), the
  listed `placeholder_person`. They walk a small round, and show as a grey shape while no version
  is chosen and a pink one when the choice cannot be shown or cannot move.
- A humanoid goes through the studio as a prop does, with its skeleton and poses as further
  steps. The studio writes no import settings, so `sh tools/play.sh` first gives each chosen
  humanoid the shared bone map (`tools/studio/humanoid_import.py`), and the shared `Idle` and
  `Walk` move it. Start the game that way after choosing, and commit the `.import` file with the
  GLB.
- The studio writes chosen clips and manifests into the game. A Godot module reads the manifests
  and scene mixes at runtime.
- The studio's lock files (model, seed, take, inputs) are the provenance record for its kinds of
  content.
- Agents can drive the studio through its MCP endpoint.

| Kind          | Model                                   | Licence                               |
| ------------- | --------------------------------------- | ------------------------------------- |
| Images        | FLUX.2 [klein] 4B (also Z-Image-Turbo, Qwen-Image) | Apache 2.0                 |
| Music         | ACE-Step 1.5                            | MIT                                   |
| Sound effects | Stable Audio 3 Small SFX                | Stability AI Community License [D22]  |
| Narration     | Fish Audio or ElevenLabs (cloud, paid)  | Plan terms; to be recorded here [D57] |

Before any narration is recorded for shipping, write here: the provider, the plan, the date, and
the clause that permits commercial use. ElevenLabs' Free plan does not permit it.

### What is voiced [D56]

The narrator (world-map events, camp scenes, adventure openings and endings) and named
characters. Generic townsfolk and combat chatter are text and non-verbal sounds.

### What images are for [D60]

Concept sheets for the mesh step, item and ability icons, portraits, the world map, event
illustrations, Steam store art.

## 3D pipeline [D53, D58, D85, D97]

One command runs the whole chain for one asset, unattended, and writes its lock entry:

```sh
python3 tools/assets/make_mesh.py --id <asset id> --text "<what to draw>" --seed <n> \
    --kind prop|humanoid|creature --height <metres> --folder assets/<folder>
```

It takes about three minutes. It writes `concept.png`, `cutout.png`, `clean.glb`, the review
sheets and, for a humanoid, `rigged.glb` into the folder. The generated mesh and the solid are
kept in a `work/` folder beside them, which git and Godot both ignore. A creature is made and
cleaned but not rigged by the batch command.

- The files are made in `work/`. They take the place of the asset's earlier files only at the
  import step, when all of them are there, so a run that fails before that leaves the asset and
  its lock entry as they were. A run without `--from` empties `work/` first.
- Godot gives a remade asset new import settings, and with them a new `uid`. Refer to a
  generated asset by its path, not its `uid`.
- A step that fails, or that does not leave its files, stops the run before anything is
  recorded. That includes the colour picture Godot writes beside each mesh. `--from <step>` starts again there, and must be given the same words and numbers
  as the run before; it refuses otherwise, so the record cannot name a prompt or seed the files
  were not made from. What a later step uses, such as the height, may change.
- `--mesh-seed` gives the mesh step a seed of its own; otherwise it uses the picture's.
- The take is counted on from the asset's last entry when the words or a seed change, unless
  `--take` gives it.
- An id that already belongs to an asset in another folder is refused, and so is a folder that
  holds another asset's files. So is a height of zero or less, and any other number below zero.
- The command writes the lock entry with the checksums of this asset's files only. It does not
  run the check; `sh tools/check.sh` does.
- The TRELLIS port is looked for in `$TRELLIS_MAC`, then beside the repository as `trellis-mac`
  (from a git worktree, also beside the repository the worktree belongs to). Godot is `$GODOT`,
  or `godot` on the PATH. Only the programs of the steps to be run are needed: `--from clean`
  needs neither the port nor the image model.

Which meshes the game wants is listed in the game, not the studio [D59, D73]: one text resource
for each in `data/meshes/`, with its `id`, the `text` for its subject, its `kind` and its
`height` in metres. `id`, `kind` and `height` are the command's `--id`, `--kind` and `--height`.
Its `--text` is the entry's `text` followed by the style words of D93 (under *Style* below), which
are not repeated in an entry: whatever passes an entry to the command adds them. Seeds, triangle
counts and the texture size are not in the list. `MeshList.read()` (`src/game/mesh_list.gd`) reads it and leaves out a bad entry,
saying why. The studio is given the list (under *Content Studio* above); nothing passes an entry to
the command yet.

The steps it runs are these. Each can also be run by itself; the table's last column says what
each had been run on when the trial closed.

| Step | What it does | With | Run on |
| ---- | ------------ | ---- | ------ |
| 1. Concept image | One picture per character, creature or prop | FLUX.2 [klein] 4B (Apache 2.0), by `mflux-generate-flux2` | All three |
| 2. Cut-out | Makes the plain white background transparent, and a pale ground shadow with it | `tools/assets/cut_out.py`, no model | All three |
| 3. Mesh | Picture to textured mesh, about 200,000 triangles | TRELLIS.2-4B (MIT) through its Mac port, by `tools/assets/trellis_generate.py`; it reads the picture through DINOv3 (DINOv3 License [D83]). Its colours are then taken from the picture by `tools/assets/colour_from_picture.py` [D96] | All three |
| 4. Solid | Turns the mesh, which is layers of open surfaces, into one closed surface. A hollow that only the ground closes is filled as well | `tools/assets/solidify.py` | All three |
| 5. Clean-up | Reduces the solid to a triangle count, bakes the colour onto a new texture, turns it forward, stands it on the ground, scales it to a height | `tools/blender/normalise.py` | All three |
| 6. Rig | Humanoids only: finds the joints, builds the skeleton, skins with automatic weights, renders stress poses. Under a robe to the ankles each half is taken for a leg | `tools/blender/rig_humanoid.py` | The humanoid |
| 7. Review | A person or an agent looks at the contact sheets | `tools/blender/render_views.py` and the pose sheet from step 6 | All three; poses for the humanoid |
| 8. Import | Godot imports the GLB; a humanoid gets the shared bone map | The `.import` file, written by the batch command | All three imported; bone map and animation on the humanoid |
| 9. Lock | The asset's entry is written with its checksums; the check runs in `tools/check.sh` | The batch command and `tools/assets/lock.py` | All three |

The commands, with their arguments, are in each script's first lines and in the trial document,
which also has the import settings and the model's command.

Rules for each step:

- **Concept image.** Drawn from the front, whole subject in frame, plain white background. A
  mesh faces the way its picture did. Humanoids stand in an A-pose with arms about 45 degrees
  from the body, legs apart, empty hands, and no cape or long loose cloth; weapons and shields
  are separate assets. It comes from Content Studio once the game has a studio project; the
  trial called the model directly.
- **Cut-out.** Pale, colourless grey low down that runs on from the white background is taken
  as a ground shadow and cut away; a pale grey subject can lose its feet to this. The
  port's default background remover (RMBG-2.0) is licensed for non-commercial use only. `trellis_generate.py` replaces it with one that refuses to run, so a picture must
  already have a transparent background when it reaches the mesh step.
- **Mesh.** The port lives beside the repository (`../trellis-mac`, or where `$TRELLIS_MAC`
  says) and needed four fixes to build, listed in the trial document.
- **Colour [D96, D95].** The mesh step paints some subjects many times too dark, and the model
  gets hues wrong; part of the darkness is the Mac port's. Straight after the mesh step,
  `tools/assets/colour_from_picture.py` lines the mesh up with the picture it was made from and
  carries the picture's colours over to the mesh's texture. A side the picture does not show
  gets its colours from like-coloured places that it does show. The picture's details are not
  painted on. It runs for every asset and is recorded in the lock entry. A mesh whose outline
  shares less than 75% with its picture's is refused, and the run stops at the colour step:
  there is no second way to colour it, which is the simple design. It replaces the brightness
  matching of D91. A narrow band, such as a barrel's hoop, may come out between its own colour
  and its neighbour's; the only remedy at hand is to make the mesh again, which was not tried. The measurements and limits are in
  `prototypes/asset-pipeline-proving.md`.
- **Solid and clean-up.** The generated mesh cannot be reduced or skinned as it is. Only the
  base colour is carried over; the material is plain and matt, and no normal map is baked. The
  generated material's metallic value is taken out before the bake, because it dims the colour
  the bake reads. The
  budget is a 512-pixel texture for every asset and 6,000 triangles for a humanoid or a creature
  [D94], and the batch command follows it; a prop has 1,500 [D98]. The test props of the proving were made at 3,000.
  Thirteen humanoids have been rigged at 6,000. To make one of the test props again as it
  was, pass `--triangles 3000`.
- **Rig.** One skeleton for every humanoid: 22 bones named as Godot's humanoid profile names
  them, no fingers and no face. Joints are found from the mesh's shape; where clothes hide the
  shape (shoulders under sleeves) they are placed by proportion. The weights are Blender's
  automatic ones, computed on the cleaned mesh itself, which must be one closed surface with
  its faces pointing outwards and its texture seams welded.
- **Review.** A mesh that fails is usually generated again, not repaired.
- **Import.** A humanoid's import settings name `assets/animation/generated_humanoid_bone_map.tres` under the
  skeleton's *Retarget* heading, with *Fix Silhouette* on. The animation library is imported
  the same way with its own bone map. Godot then plays the library's animations on the
  character as they are.

The scripts in `tools/blender/` are under the GNU General Public License, version 3 or later,
with the licence text in `tools/blender/LICENSE` [D55, D86]. The scripts in `tools/assets/` do
not use Blender and are under the repository's own notice.

### Animation [D15, D85]

The library and the two bone maps are in `assets/animation/`. They are not trial assets: the
library is CC0 and the maps are the project's own.

Humanoids share the Quaternius Universal Animation Library (CC0; made without AI, by its
author's statement), starting with its free tier of 43 animations. Godot drops `_Loop` from an animation's name and marks it as
looping. The free tier has no parry and no shield animation.

### Other body types [D54]

Not built. The plan stands: one template skeleton and animation set for each body type, added
deliberately, and shader animation for creatures without a skeleton.

A quadruped has been rigged as an experiment: `tools/blender/rig_quadruped.py` rigged the
trial's monster and a wolf from their shape and gave each one scripted walk cycle, which Godot
plays. It is not in the batch command, and there is no animation set for it. See step 7 in
`prototypes/asset-pipeline-proving.md`.

### Excluded and fallback

Excluded: Tencent Hunyuan3D and HY-Motion (licence does not apply in the EU), every FLUX variant
other than klein 4B (non-commercial), and RMBG-2.0 (non-commercial).

The fallback for a poor rigging pass rate, an ML rigging model on a rented NVIDIA GPU [D53],
was not needed [D97] and has not been tried; it stays the fallback. Twelve test humanoids were
all rigged without it; six of them show no fault on
their pose sheets (`prototypes/asset-pipeline-proving.md`, steps 3 and 4).

## The asset lock [D24, D58]

`assets/lock.json` is the provenance record of everything under `assets/`, except the meshes
Content Studio writes, which its own `content-studio/meshes/lock.json` records. `assets/lock.json`
is an object keyed by asset id, one entry on a line in id order, as Content Studio writes its locks.
One entry covers every file an asset went through, from concept image to rigged mesh and review
sheets.

| Field     | What it is                                                                        |
| --------- | --------------------------------------------------------------------------------- |
| `origin`  | `generated` by models, `sourced` from someone else, or `written` by hand          |
| `models`  | Generated: each model used, with the `step` it was used for and its `licence`      |
| `seed`    | Generated: the seed given to every step that takes one                            |
| `take`    | Generated: its number among the tries for this asset                              |
| `inputs`  | Generated: what it was made from, in the clear: `text` (the prompt) and each step's settings |
| `source`, `author`, `licence` | Sourced: where it came from, who made it, and under what licence |
| `note`    | Written: what it is                                                               |
| `edits`   | Generated and sourced: what a person changed by hand, or `none`                   |
| `at`      | The date it was made or fetched                                                   |
| `saved`   | Its files: `file`, the path from the repository's root, and `sha`, the SHA-256 of its bytes |

`python3 tools/assets/lock.py check` is the provenance check, and `sh tools/check.sh` runs it. It
fails when:

- a file under `assets/` is in no entry of either lock (Godot's `.import` and `.uid` files and the
  studio's `assets/studio/meshes/manifest.json` need none), or in two;
- a locked file is missing, or its bytes are not the ones locked;
- an entry lacks a field its origin needs;
- a generated entry names no model, or a model without its `step` and `name`;
- a model's or a source's licence is not MIT, Apache-2.0 or CC0-1.0, or a recorded exception
  (DINOv3-License [D83]). Both lists are in the script, and adding to either is a decision.

An entry with `"trial": true` was made to answer a question and is never shipped. It may record a
licence that is not allowed, and all its files must be under `assets/trial/`; the check lists
every such entry each time it runs. A `written` entry has no licence to check: it is for files
the project's own people wrote, such as a bone map.

After a file is changed on purpose, `python3 tools/assets/lock.py seal` records the new bytes;
the rest of an entry is written by whoever made the asset. A Git LFS pointer answers for its
file, so the check works in CI, which does not download most large files.

**The studio's mesh lock** is keyed by mesh id. An entry's `mesh` records the file
`assets/studio/meshes/<id>.glb` and its `sha`; every model of its `picture` and `mesh` is held to
the licences above. The studio writes DINOv3's licence as `DINOv3 License`, which is accepted for
that model. The check only reads this lock, and `seal` leaves it alone. A texture that Godot
extracts beside a studio mesh on import is made again from the GLB each time, so `.gitignore`
leaves it out and it needs no record. CI downloads the studio's meshes from LFS, and no other
large file, so that the tests can open them.

Not covered: `audio/` and other content Content Studio writes outside `assets/`, which its own
locks record. The entry does not yet record the versions of the tools used (Blender, the TRELLIS
port).

## Style [D14, D93, D97]

Stylised, low-detail 3D with hand-painted-looking textures, viewed from a distant fixed camera.

A concept picture is asked for as a render of a 3D model, which keeps the image model from
drawing ink outlines. These words follow the words for the subject. The navigator has
approved them as the way to get the look [D97]:

> Reference render of a hand-painted 3D game model, matte clay-like surfaces, chunky simplified
> forms, large simple shapes, lineless, soft ambient light, no cast shadow.

The batch command does not add them; whoever writes the prompt does, and Content Studio's refresh
adds them to each mesh it lists (`STYLE` in `tools/studio/studio_lists.gd`, changed with these words).

## Open

The list is under "Left open by the asset pipeline trial" in `open-questions.md`. In short: how a
robe should move, the monster's dark patches, narrow bands of colour, and other body types.
A side of a prop that its picture does not show is handled per asset [D99].
