# Asset pipeline

Reasons are in `decisions.md` (numbers in brackets). Licence evidence is in
`research/ai-asset-licences.md`; the rigging design is in `research/blender-agent-rigging.md`.
The 3D steps are the ones the D51 trial arrived at [D85]. They are proven [D97] and have moved
into Content Studio, the only place a mesh is made [D58, D100]. The proving put fifteen
humanoids through all of them; props and one monster went as far as clean-up and import. Only a
humanoid is rigged. The measurements and findings are in
`prototypes/asset-pipeline-trial.md` for the trial and in
`prototypes/asset-pipeline-proving.md` for what was made after it. The commands in those two name
scripts that ran from `tools/` then.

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

Both are made in Content Studio.

| Half            | Makes                                                     | Tool                         |
| --------------- | --------------------------------------------------------- | ---------------------------- |
| Sound and pictures | Narration, music, images, sound effects, scene mixes   | `../content-studio`          |
| 3D pipeline     | Meshes, rigs, animated characters, props, level kit       | `../content-studio` [D58]    |

## Content Studio [D59]

- Parts are adventures. Languages are English (source) and Swedish.
- `content-studio.json` in the repository root names the paths. The studio's own files are in
  `content-studio/`, committed except for its cache. The mesh folder and manifest are read from it
  by the game, the asset lock check and the humanoid import. CI's LFS download, `.gitattributes`
  and `.gitignore` must name the folder themselves, and a test fails when one does not; the folder
  stays under `assets/`, where the lock check looks for unrecorded files.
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
  lock as their record (see *The asset lock* below). How a mesh is made is under *3D pipeline*.
- The room also has one person who takes no part in the fight (`src/game/bystander.gd`), the
  listed `placeholder_person`. They walk a small round, and show as a grey shape while no version
  is chosen and a pink one when the choice cannot be shown or cannot move.
- The room's fighters are listed people too (`HERO_MESH`, `HUMANOID_MESH` and `MONSTER_MESH` in
  `src/game/location.gd`): the hero is `placeholder_mage`, the enemy that rolls to hit
  `placeholder_scout`, and the monster `placeholder_brute`. Each is its plain round shape until a
  person is chosen, and also when the choice cannot be shown, which writes a warning. A chosen
  person stands and walks with the shared `Idle` and `Walk`. For a blow and for the parry only
  the arms and the body above the hips move, so the legs go on as they were
  (`src/game/person_figure.gd`): the blow is the shared `Sword_Attack`, held at the moment the
  fight's own timing says, drawn back through the warning and down in front when the sweep is
  over. The library has no parry, so the guard is posed on the bones over whatever is playing
  (`src/game/parry_pose.gd`): the weapon across the body in both hands. A stopped hit flashes the
  weapon white and rocks the upper body back and towards the blow (`src/game/recoil.gd`), the
  hips giving a little with the feet where they are. A hit that gets through the parry jolts the
  back as any hit does, and the hands and the weapon stay where the guard has them. The weapon is
  in the right hand, as long as the plain shape's, and its trail is unchanged. A dodge is a duck
  and slide, which the library has no movement for, so it is posed on the bones
  over whatever is playing (`src/game/slide_pose.gd`): down at once, there for as long as the
  hop, and up evenly through the spent moment, with the feet on the floor. The monster's marked
  blow is posed on the bones in the same way, as the library has no slam (`src/game/slam.gd`,
  `src/game/posed_body.gd`), and so are a fumble, thrown off balance, and the thin enemy's arms
  thrown wide when a critical stops its blow (`src/game/reel.gd`). A hit taken jolts the upper
  body away from the blow, over whatever it is doing (`src/game/jolt.gd`), and the beaten go limp
  from the pose they are in and lie flat (`src/game/limp_pose.gd`). The plain shape still leans and
  tips; so does the monster's person when its blow is stopped. What the plain shape tells by its colour, the person tells by a colour laid over it:
  white for a hit taken, pale for the warning, and the fumble's and the spent guard's colours.
  The copies a dodge leaves behind are the person's outline in the pose of that moment, without the
  weapon, glowing pale blue at the edges and almost clear inside (`src/game/afterimage.gd`); the
  plain shape's copies are round and filled.
- The weapons in their hands are listed too, as props (`HERO_WEAPON_MESH` and
  `HUMANOID_WEAPON_MESH`): `placeholder_hero_weapon`, a sword, and `placeholder_humanoid_weapon`,
  a club. A weapon is made standing on the end that is held, and its listed height is its length.
  In the hand it lies the way the plain blade did, held at about an eighth of its length from
  its foot (`HeldWeapon.model_of`). It is shown only on a fighter shown as a person; until one is
  chosen the plain blade is in the hand. A made weapon takes no colour from what its fighter
  does: only the white of a hit the hero's parry stops, and the fading of a beaten enemy. How far a blow reaches is still the trail's to show: a
  weapon's length changes no rule.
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

## 3D pipeline [D53, D58, D85, D97, D100]

A mesh is made in Content Studio, on a Mac with Apple silicon. The programs that make it are
there (`worker/mesh/` and `blender/` in its repository), not here; how they work and what the
studio shows are in its `docs/architecture.md`, under *Meshes*.

Which meshes the game wants is listed in the game, not the studio [D59, D73]: one text resource
for each in `data/meshes/`, with its `id`, the `text` for its subject, its `kind` (`prop`,
`humanoid` or `creature`) and its `height` in metres. Seeds, triangle counts and the texture size
are not in the list. `MeshList.read()` (`src/game/mesh_list.gd`) reads it and leaves out a bad
entry, saying why, and the refresh writes it as the studio's list (under *Content Studio* above).

To put a mesh in the game:

1. List it in `data/meshes/`, and start `content-studio` in the repository. Its Setup page says
   what the mesh steps are missing (uv, Blender 5.3 or newer, the TRELLIS.2 Mac port, the models).
   The port is looked for in `$TRELLIS_MAC`, then beside the repository as `trellis-mac`. In a git
   worktree the studio does not find it by itself: set `TRELLIS_MAC`.
2. Refresh, then open the mesh on the Meshes page.
3. **Picture.** Make takes and choose one.
4. **Mesh.** Make takes from that picture and choose one. A prop or a creature goes into the game
   here. For a prop, set the detail to `low` first: that is the 1,500 triangles of D98, and
   `normal` gives 3,000.
5. **Poses**, humanoids only. Look at the skeleton's poses and choose; the rigged file goes into
   the game.
6. Start the game with `sh tools/play.sh`, which imports the new file first, and commit what the
   studio wrote, with the `.import` file for a humanoid.

If the chosen mesh was made from another picture than the chosen one, choose that picture too, or
the lock and the committed picture name the wrong source. Takes that were not chosen stay in
`content-studio/cache/`, which is not committed.

The steps, all but the last run by the studio:

| Step | What it does | With | Run on, by the trial |
| ---- | ------------ | ---- | -------------------- |
| 1. Concept picture | One picture per character, creature or prop | FLUX.2 [klein] 4B (Apache 2.0) | All three |
| 2. Cut-out | Makes the plain white background transparent, and a pale ground shadow with it | No model | All three |
| 3. Mesh | Picture to textured mesh, about 200,000 triangles | TRELLIS.2-4B (MIT) through its Mac port; it reads the picture through DINOv3 (DINOv3 License [D83]) | All three |
| 4. Colour | Carries the picture's colours over to the mesh [D96] | No model | All three |
| 5. Solid | Turns the mesh, which is layers of open surfaces, into one closed surface. A hollow that only the ground closes is filled as well | No model | All three |
| 6. Clean-up | Reduces the solid to a triangle count, bakes the colour onto a new texture, turns it forward, stands it on the ground, scales it to a height | Blender | All three |
| 7. Views and review | A person or an agent looks at the mesh from four sides | Blender | All three |
| 8. Rig | Humanoids only: finds the joints, builds the skeleton, skins with automatic weights, renders poses, which a person or an agent looks at. Under a robe to the ankles each half is taken for a leg | Blender | The humanoid |
| 9. Import | Godot imports the GLB; a humanoid gets the shared bone map | The game's own tools; the studio runs no game engine | All three imported; bone map and animation on the humanoid |

Rules for the steps:

- **Concept picture.** Drawn from the front, whole subject in frame, plain white background; the
  studio adds those words for the kind. A mesh faces the way its picture did, and the studio can
  turn it. Humanoids stand in an A-pose with arms about 45 degrees from the body, legs apart,
  empty hands, and no cape or long loose cloth; weapons and shields are separate assets.
- **Cut-out.** Pale, colourless grey low down that runs on from the white background is taken
  as a ground shadow and cut away; a pale grey subject can lose its feet to this. The
  port's default background remover (RMBG-2.0) is licensed for non-commercial use only and is
  never loaded, which is why the picture is cut out first.
- **Colour [D96, D95].** The mesh step paints some subjects many times too dark, and the model
  gets hues wrong; part of the darkness is the Mac port's. The colour step lines the mesh up with
  the picture it was made from and carries the picture's colours over to the mesh's texture. A
  side the picture does not show gets its colours from like-coloured places that it does show.
  The picture's details are not painted on. A mesh whose outline shares less than 75% with its
  picture's is refused and cannot be chosen. It replaces the brightness matching of D91. A narrow
  band, such as a barrel's hoop, may come out between its own colour and its neighbour's; the only
  remedy at hand is to make the mesh again, which was not tried. The studio can also clean a mesh
  with the model's own colours; the game uses the picture's [D96]. The measurements and limits
  are in `prototypes/asset-pipeline-proving.md`.
- **Solid and clean-up.** The generated mesh cannot be reduced or skinned as it is. Only the
  base colour is carried over; the material is plain and matt, and no normal map is baked. The
  generated material's metallic value is taken out before the bake, because it dims the colour
  the bake reads. The budget is a 512-pixel texture for every asset and 6,000 triangles for a
  humanoid or a creature [D94], which is the studio's `normal` detail; a prop has 1,500 [D98],
  its `low`. The test props of the proving were made at 3,000, and so was the barrel in the
  opening room.
- **Rig.** One skeleton for every humanoid: 22 bones named as Godot's humanoid profile names
  them, no fingers and no face. Joints are found from the mesh's shape; where clothes hide the
  shape (shoulders under sleeves) they are placed by proportion. The weights are Blender's
  automatic ones, computed on the cleaned mesh itself, which must be one closed surface with
  its faces pointing outwards and its texture seams welded.
- **Review.** A mesh that fails is usually generated again, not repaired.
- **Import.** The studio writes no import settings, so `sh tools/play.sh` first gives each chosen
  humanoid the shared bone map (`tools/studio/humanoid_import.py`):
  `assets/animation/generated_humanoid_bone_map.tres` under the skeleton's *Retarget* heading,
  with *Fix Silhouette* on. The shared `Idle` and `Walk` then move it. The animation library is
  imported the same way with its own bone map.

The studio's Blender scripts are under the GNU General Public License there. What is left in
`tools/blender/` here is the quadruped experiment (under *Other body types*), which did not move;
it stays under the GPL, version 3 or later, with the licence text in `tools/blender/LICENSE`
[D55, D86].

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
plays. It is not in Content Studio, and there is no animation set for it. See step 7 in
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

Content Studio's refresh adds them to each mesh it lists (`STYLE` in `tools/studio/studio_lists.gd`, changed with these words).

## Open

The list is under "Left open by the asset pipeline trial" in `open-questions.md`. In short: how a
robe should move, the monster's dark patches, narrow bands of colour, and other body types.
A side of a prop that its picture does not show is handled per asset [D99].
