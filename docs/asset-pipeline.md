# Asset pipeline

Reasons are in `decisions.md` (numbers in brackets). Licence evidence is in
`research/ai-asset-licences.md`; the rigging design is in `research/blender-agent-rigging.md`.
The 3D steps were each run once in the D51 trial, recorded in
`prototypes/asset-pipeline-trial.md`. The steps below are still as planned before it: where the
trial did something else (it needed no pose estimation and no proxy for the weights), this file
is updated when the trial is concluded.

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
- A headless Godot script is the refresh command. It writes the studio's lists from the game's
  data files, so the game's data stays the one source of what content exists.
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

## 3D pipeline [D53, D58]

1. Concept sheet from Content Studio: one per character, creature or prop, fixed pose and view.
   Humanoids in an A-pose with weapons as separate items.
2. Image to mesh with TRELLIS.2-4B (MIT) through its Mac port, with the default background
   remover replaced by an MIT one. It reads the image through DINOv3 (DINOv3 License [D83]).
3. Clean-up and rigging by headless Blender Python scripts in `tools/blender/` (GPL, own licence
   file [D55]).
   - Humanoids: one template skeleton with Godot's standard humanoid bone names; joints placed by
     pose estimation on rendered views; weights computed on a remeshed proxy and transferred.
   - Other body types: one template skeleton and animation set each, added deliberately [D54].
   - Skeleton-free creatures: shader animation.
4. Review from rendered stress-pose contact sheets. A failed mesh is usually regenerated, not
   repaired.
5. Import to Godot. Humanoids share one CC0 animation library through Godot's retargeting.
6. A lock entry is written for each asset; see *The asset lock* below.

Excluded: Tencent Hunyuan3D and HY-Motion (licence does not apply in the EU), and every FLUX
variant other than klein 4B (non-commercial).

Fallback if the rigging pass rate is poor: an ML rigging model on a rented NVIDIA GPU.

## The asset lock [D24, D58]

`assets/lock.json` is the provenance record of everything under `assets/`. It is an object keyed
by asset id, one entry on a line in id order, as Content Studio writes its locks. One entry
covers every file an asset went through, from concept image to rigged mesh and review sheets.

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

- a file under `assets/` is in no entry (Godot's `.import` and `.uid` files need none), or in two;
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
file, so the check works in CI, which does not download the large files.

Not covered: `audio/` and other content Content Studio writes, which its own locks record. The
entry does not yet record the versions of the tools used (Blender, the TRELLIS port).

## Style [D14]

Stylised, low-detail 3D with hand-painted-looking textures, viewed from a distant fixed camera.

## Open

Style guide and concept-sheet prompts, the template skeleton, the choice of animation library,
import settings for Godot.
