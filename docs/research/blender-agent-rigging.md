# Rigging AI-generated meshes with coding agents and Blender

Researched 2026-12-29. Not legal advice.

The humanoid rig built from this now lives in Content Studio, as `blender/rig_humanoid.py` [D100].

Question: TRELLIS.2 produces GLB meshes with messy topology, often one fused mesh, not always in
a T- or A-pose. The open ML auto-riggers (UniRig, SkinTokens) need CUDA. Can rigging instead be
done locally on an Apple Silicon Mac by coding agents driving Blender?

Evidence labels, same as `ai-asset-licences.md`:

- **[P]** primary: I read the page, README or package listing itself on 2026-12-29.
- **[S]** secondary: taken from a search-result excerpt, news article or third-party page. This
  includes excerpts of blender.org pages, because blender.org, docs.blender.org,
  projects.blender.org, developer.blender.org, superhivemarket.com and helpx.adobe.com all
  refused automated fetches (HTTP 403). Those excerpts quote the primary page but I did not read
  the page in full.
- **[I]** inference or prior knowledge: my own reasoning, not read anywhere today.

Nothing was run. No Blender script, model or add-on was executed for this document. Every
quality and automation estimate below is [I] and must be confirmed by the proof-of-concept.

## Conclusion

Yes, a local Blender pipeline is realistic for humanoids and for a small fixed set of creature
body plans. It will not rig arbitrary creatures unattended. The recommended shape is a set of
versioned Python scripts run by headless Blender, written and debugged by the agent, with the
agent and a human reviewing rendered contact sheets. MCP is a convenience for developing those
scripts, not the pipeline itself.

### (a) Humanoids

One fixed template skeleton for every humanoid, using Godot's `SkeletonProfileHumanoid` bone
names, no finger or face bones. Per character:

1. **Generate in a rig-friendly pose.** Prompt the image model for a front-facing A-pose: arms
   about 45 degrees from the body, legs apart, no weapon or shield in hand, no floor-length
   cloak. This is the single largest lever on success rate [I]. Weapons and shields are
   generated as separate meshes and attached to a hand bone in Godot.
2. **Normalise** (headless Blender): import GLB, apply transforms, feet on the ground plane,
   face a fixed axis, scale to a standard height, merge by distance, delete loose fragments.
3. **Build a watertight proxy** with a voxel remesh of the mesh. The proxy is used only to
   compute weights; the original mesh and its textures are kept.
4. **Place joints** by fitting the template skeleton. Two detectors, cross-checked:
   render front and side orthographic views, run MediaPipe Pose Landmarker on them (runs on
   Apple Silicon), and cast rays through the mesh at each 2D landmark to put the joint at the
   midpoint of the limb; and a geometric pass (horizontal cross-sections to find crotch height,
   armpits, neck and wrist narrowings). If the two disagree beyond a tolerance, flag for review.
5. **Skin** the proxy with Blender's automatic weights (bone heat), which works on a clean
   manifold mesh, then copy the weights to the original mesh with the Data Transfer modifier.
   Limit to four influences per vertex, normalise, smooth.
6. **Validate**: apply five or six stress poses from the animation library, render a contact
   sheet from the game camera angle, compute simple metrics (unweighted vertices, worst edge
   stretch, weights crossing between left and right limbs). The agent reads the sheet; a human
   looks at anything flagged.
7. **Export GLB**, import into Godot with a shared `BoneMap` and animation library.

Honest estimate [I]: once the scripts are tuned, perhaps 60 to 80 percent of well-posed humanoids
pass with no manual work, most of the rest are fixed fastest by regenerating the mesh with a
better pose, and a small remainder need ten to twenty minutes of weight painting. Humans stay
in the loop as reviewers of contact sheets, about a minute per character. Expect visible flaws
close up (armpits, hips, skirts); the distant fixed camera and stylised look hide most of them.
Characters with long robes, capes, tails or wings need extra bones or cloth shortcuts and should
be treated as a separate, later archetype.

### (b) Non-humanoids

Do not aim for a general solution. Define a short list of archetypes and design the bestiary
around them:

| Archetype                        | Approach                                                        |
| -------------------------------- | --------------------------------------------------------------- |
| Quadruped (wolf, boar, horse)    | Template skeleton and CC0 animation set, fitted per creature    |
| Spider / insect                  | Template skeleton and CC0 set, or procedural leg IK in Godot    |
| Serpent / worm                   | Bone chain along the mesh's long axis, procedural or CC0 motion |
| Winged (dragon, bat, bird)       | Template skeleton and CC0 set; highest risk, do last            |
| Blob, ooze, ghost, floating eye  | No skeleton: shader vertex animation and scale tweens           |
| Construct, mimic, rigid things   | Rigid parts parented to two or three bones                      |

Each skeletal archetype costs one-off human work (choose or build the template skeleton, get
its animation set working in Godot), perhaps one to three days each [I]. After that, the same
steps 2 to 7 apply, but joint placement cannot use MediaPipe (it only knows human bodies).
Use geometric fitting where the body plan allows it, otherwise have a human or a vision-capable
agent mark eight to fifteen landmarks on rendered orthographic views. Estimate [I]: about 30 to
50 percent unattended for quadrupeds, less for spiders and winged creatures; plan on five to
fifteen minutes of human attention per creature. Mesh2Motion (MIT code, CC0 rigs and animations
per its README) already ships humanoid, quadruped, bird, dragon, spider, snake and horse rigs
and is the first place to look for templates and animation sets.

### Proof-of-concept

Time-box: two days. Uses only free tools.

1. Generate five meshes with TRELLIS.2: a plain A-pose warrior, a robed mage, a squat
   wide-shouldered ogre, a wolf, a spider.
2. Install Blender 5.2 LTS. Have the agent write `rig_humanoid.py` and run it with
   `blender --background --python`. No MCP at first.
3. Record, per mesh: does bone heat succeed on the raw mesh; does it succeed on the voxel
   proxy; how far are MediaPipe-derived joints from joints a human would place (the developer
   corrects them by hand once, the script reports the distance).
4. Import the three humanoids into Godot with the Quaternius Universal Animation Library and
   one shared `BoneMap`. Play walk, run, attack, hit and death on all three with no
   per-character edits. Look from the game camera.
5. For the wolf and spider, rig once in the Mesh2Motion desktop app and time it. This is the
   baseline any scripted creature pipeline must beat.
6. Optional, one hour only: try the community MLX port of SkinTokens on the same five meshes.

Pass criteria: all three humanoids animate acceptably at game camera distance with at most one
needing manual weight fixes; total human time under ten minutes per humanoid; the wolf rig
plays a walk cycle. If the humanoid route fails, fall back to SkinTokens on a rented CUDA GPU
(already the documented fallback in `ai-asset-licences.md`) or to Mesh2Motion by hand.

### Key uncertainties

- Whether TRELLIS.2 reliably produces A-pose characters with separated limbs. If arms come out
  fused to the torso, no skinning method will fix it.
- MediaPipe accuracy on stylised, non-photographic renders of fantasy characters. Untested.
- Bone-heat quality on a voxel proxy for bulky armour and loose clothing.
- Mesh2Motion asset licences: the README says CC0 for all art assets, a news report says mixed.
- I could not read blender.org or the official Blender MCP repository directly (see top).

## 1. Blender MCP: what exists

### Official: Blender Lab MCP server

- An official server exists. It is published by Blender Lab, part of the Blender project, at
  https://www.blender.org/lab/mcp-server/ with source at
  https://projects.blender.org/lab/blender_mcp [S, search excerpts of both pages].
- Anthropic's connector directory lists it as "Blender", made by Blender Lab, verified
  developer, added April 2026, described as a natural-language interface to Blender's Python API
  and documentation. The listing says an add-on is required and points to
  `lab.blender.org/mcp-server/#addon` for setup. Version 1.0.1 is implied by an asset path.
  [P, https://claude.com/connectors/blender]
- Requires Blender 5.1 or newer. Four parts: Blender, the add-on (which lets the server reach a
  running Blender session), the MCP server, and an LLM client. Blender has no built-in LLM
  access. Install routes: a `.mcpb` bundle for clients that support it, or from source via pip or
  `uv` (setup wiki at https://projects.blender.org/lab/blender_mcp/wiki/Setup). A local-LLM
  route through llama.cpp is documented in the repository. [S, search excerpts of blender.org and
  projects.blender.org]
- Third-party comparison articles report releases v1.0.0 on 2026-04-27 through v1.0.3 on
  2026-09-11, and that "Allow Online Access" must be enabled in Blender's preferences for the
  server to start. [S, https://www.strayspark.studio/blog/official-blender-mcp-server-comparison-2026,
  https://mcpplaygroundonline.com/blog/blender-mcp-server]
- The exact tool list was not found. Tools live one module per tool under `mcp/blmcp/tools/`
  in the repository. [S] The stated purpose is scripting and understanding Blender through its
  Python API, so assume a "run Python in the open Blender session" tool plus documentation and
  inspection tools. [I]
- Licence: not confirmed. Blender add-ons that use the Python API must be GPL-compatible when
  published, so GPL is expected. [I]

### Community: ahujasid `blender-mcp`, now "MCP for Blender"

All [P] from https://github.com/ahujasid/blender-mcp (which now shows the renamed project)
unless marked.

- Active and very popular: 42.2k stars, 4.0k forks, 336 commits. Renamed on 2026-09-16 [S].
- Licence: "From version 2.4.0, MCP for Blender is licensed under the GNU General Public License
  v3.0 or later." Versions up to 2.3.4 were MIT.
- Requirements: Blender 3.0+, Python 3.10+. macOS, Linux and Windows. Installed by a one-line
  shell installer or `uvx mcp-for-blender setup`; the MCP client runs `uvx mcp-for-blender`.
- Fourteen tools, including `execute_blender_code`, `look` (viewport capture),
  `get_scene_info`, `rig_model`, `generate_3d`, `search_assets`, `import_asset`. Several tools
  call third-party generators (Tripo, Meshy, Hyper3D Rodin, Hunyuan3D) and asset sites; some
  features are paid. What `rig_model` calls was not checked; given the other tools it is
  probably a cloud service, which would break the "local, licence-audited" rule. [I]
- Warnings on the page: it "allows running arbitrary Python code in Blender"; the socket has
  no authentication or encryption, so "anyone who can reach that port can run Python inside
  Blender".
- Telemetry: a minimal anonymous usage record is collected by default unless disabled, and data
  "may be used to improve MCP for Blender, for research, and to train AI models."
- "This is a third-party integration and not made by Blender."

### Alternatives

- Other PyPI packages exist (`blender-mcp-server`, `dcc-mcp-blender`, `blender-studio-pro-mcp`).
  Not evaluated. [S]
- No MCP at all: Claude Code already runs shell commands, so it can run headless Blender scripts
  and read the PNG renders they produce. See section 2.

### Which is most suitable on macOS

For this project: the official Blender Lab server if an MCP is wanted, because it comes from
the Blender project, has no bundled third-party generators or telemetry that I found, and is in
Anthropic's directory. Its job would be interactive exploration (inspect a troublesome mesh,
try an operator, look at the viewport). The community server's extra tools are mostly cloud
generators that this project's licence rules exclude anyway. Either way, an MCP server that
executes arbitrary Python should be bound to localhost and only run while in use. [I]

## 2. Headless Blender instead of MCP

- `blender --background --python script.py -- args` runs Blender with no UI, executes the
  script, and passes everything after `--` to the script through `sys.argv`. [S, excerpt of the
  Blender manual, https://docs.blender.org/manual/en/latest/advanced/command_line/arguments.html]
- Blender is also published as a Python module. `bpy` 5.3.1 on PyPI (2026-12-08) has a macOS
  arm64 wheel (`macosx_13_0_arm64`, 254 MB), needs Python 3.13 exactly, licence GPL-3.0,
  maintained by the Blender Foundation. LTS builds 5.2.6 and 4.5.18 are also there. [P,
  https://pypi.org/project/bpy/] This allows one Python process to import `bpy`, render views,
  run a pose model and build the rig.
- Everything the pipeline needs works without a UI: glTF import and export, armature creation,
  `parent_set` with automatic weights, modifiers (Remesh, Data Transfer), rendering with EEVEE
  or Workbench for contact sheets. [I, from prior knowledge of the API; Metal-backed rendering in
  background mode on macOS should be confirmed in the proof-of-concept]

| | Headless scripts | MCP session |
| --- | --- | --- |
| Repeatable | Yes: same script, same input, same output; lives in git | No: depends on a conversation |
| Batch of 100 characters | A loop | 100 conversations |
| Asset manifest [D24] | Script writes the entry | Manual |
| Visual feedback | Renders PNGs the agent reads | Viewport screenshots, quicker |
| Debugging a strange mesh | Slower edit-run cycle | Better: state stays loaded |
| Needs a running Blender GUI | No | Yes |
| Token cost per asset | None once the script works | Every asset |

Recommendation [I]: headless scripts are the pipeline. Use MCP, or simply open the saved `.blend`
by hand, when a script fails on a specific mesh.

## 3. Blender-native rigging without ML

Current Blender: 5.3 was released 2026-11-10 and 5.3.1 on 2026-12-08; 5.2 LTS was released
2026-07-14 and is supported until July 2028; 5.4 is in alpha. [S, search excerpts of
https://developer.blender.org/docs/release_notes/ and https://www.blender.org/releases/5-2/]
The 5.2 and 5.3 animation and rigging notes list small workflow changes only; I found no new
automatic skinning or auto-rigging feature. [S] Pin the pipeline to 5.2 LTS. [I]

### Rigify

Rigify ships with Blender. You place a "metarig", it generates a full control rig for
animators. For this project it is the wrong tool [I]: the game needs only a plain deform
skeleton, because all motion comes from a retargeted library, not from hand animation. The
generated Rigify rig has hundreds of control and mechanism bones that must be stripped for
export. A hand-built template armature with Godot humanoid bone names is simpler and fully
scriptable. Rigify remains useful if custom animations are ever authored by hand.

### Automatic weights (bone heat)

- The known failure "Bone Heat Weighting: failed to find solution for one or more bones" is a
  long-standing limitation. Blender developer Brecht Van Lommel attributes it to "'poorly'
  shaped mesh geometry, zero area or very small faces"; other reports tie it to model scale and
  to mesh islands where no vertex is visible to any bone; loose parts can be ignored. [S,
  excerpts of https://projects.blender.org/blender/blender/issues/51250, /issues/45493,
  /issues/103409, /issues/90340]
- TRELLIS.2 output has exactly these properties (400K+ vertices, possible small holes, internal
  fragments), so expect bone heat to fail or give poor weights on the raw mesh. [I]
- Workaround with built-in tools only [I, standard practice]: duplicate the mesh, voxel-remesh
  the duplicate into one closed surface, run automatic weights on that, then use the Data
  Transfer modifier (vertex groups, nearest face interpolated) to copy weights to the original.
  Voxel remeshing also fuses nearby parts, for example an arm resting against the torso, so
  voxel size must be small relative to the gaps, and the pose matters.
- Fallbacks if bone heat still fails: envelope weights (always succeeds, low quality), or a
  script-computed weight by distance along the proxy volume. [I]

### Paid add-ons

- Voxel Heat Diffuse Skinning is sold on Superhive (formerly Blender Market). It computes heat
  weights through a solid voxel grid and is aimed at non-watertight, multi-part meshes. Price,
  licence and Apple Silicon support could not be read (403). It ships compiled code, so
  Apple Silicon support needs checking before purchase. [S,
  https://superhivemarket.com/products/voxel-heat-diffuse-skinning]
- The built-in proxy-and-transfer route above should be tried first; buy this only if the
  proof-of-concept shows weight quality is the bottleneck. [I]

### Weight transfer from a template character

If every humanoid is fitted to the same skeleton, a well-weighted template body (for example
the Quaternius library's mannequin, CC0) can donate weights by Data Transfer once it has been
posed or scaled to overlap the new mesh. This gives cleaner shoulders and hips than bone heat
when proportions are similar, and worse results when they are not. Worth testing as an
alternative to step 5. [I]

### How an agent can place joints

1. **Pose estimation on renders.** MediaPipe Pose Landmarker officially supports macOS on Apple
   Silicon arm64, Python 3.9 to 3.14, installed with `pip install mediapipe`; CPU by default,
   optional Metal GPU. [S, excerpts of
   https://developers.google.com/edge/mediapipe/solutions/setup_python and
   https://pypi.org/project/mediapipe] It outputs 33 body landmarks and is Apache 2.0 licensed
   [I, from prior knowledge; verify the model card]. It is trained on photographs of people, so
   accuracy on stylised renders is unknown, and it fails on non-humans.
2. **Geometric fitting.** With a known pose, joints follow from the shape: slice the mesh
   horizontally and track the number and width of cross-section islands (two islands become
   one at the crotch; arm islands join the torso at the armpits; the neck is the narrowest
   slice above the shoulders). Robust for clean A-poses, brittle for capes and big armour. [I]
3. **Bounding-box proportions.** Scale a template skeleton to the mesh's height and width. Crude
   but never fails; a usable last resort for chunky stylised characters. [I]
4. **The agent as detector.** Render orthographic views with a coordinate grid, have a
   vision-capable agent read off landmark positions, render the skeleton overlay, and iterate.
   Slow and costs tokens per asset, but the only general option for odd creatures. Accuracy is
   untested. [I]

## 4. Auto-riggers that run on Apple Silicon

| Tool | Runs on Apple Silicon | Licence / commercial use | Notes |
| --- | --- | --- | --- |
| UniRig | No. "CUDA-enabled GPU with at least 8GB VRAM"; needs CUDA builds of `spconv`, `torch_scatter` [P] | MIT (see `ai-asset-licences.md`) | README points to SkinTokens as successor [P] |
| SkinTokens (upstream) | No. NVIDIA GPU with 14 GB, CUDA 12.1+, `flash-attn` [P] | MIT [P] | GLB in, skeleton and weights out [P] |
| SkinTokens MLX port | Claimed. `mlx-community/SkinTokens-bf16`, 1.68 GB [P] | MIT model, Apache 2.0 Qwen3 backbone [P] | Needs the Swift `mlx-skintokens-swift` package and MLXEngine; no CLI documented; no parity tests; 64 downloads last month; engine repo has 3 stars and calls itself both "not ready for use" and "usable, evolving" [P] |
| Puppeteer (ByteDance Seed) | No. Python 3.10, PyTorch 2.1.1, "CUDA 11.8", `flash-attn`, `pytorch3d` [P] | No licence stated in README [P] | Do not use without a licence |
| RigNet (2020) | Not checked; setup references CUDA [S] | GPLv3 or paid commercial licence, said to cover the trained model too [S] | Old; Blender wrapper `brignet` describes itself as dead [S] |
| Auto-Rig Pro | Yes in principle: a Blender add-on; a user review mentions an M2 MacBook [S] | Listed as GPL; about USD 50 with the Smart tool, USD 25 core only [S] | Smart is "biped body recognition", humanoids only [S]; Godot glTF export presets [S] |
| AccuRIG 2 (Reallusion) | No. Windows only (manual lists Windows 8/10/11, DirectX 11); only a CrossOver compatibility entry for Mac [S] | Free; staff forum reply says own characters may be used in a game [S] | Excluded by platform |
| Mixamo (Adobe) | Web service, any browser | Royalty-free for commercial projects including games; raw files may not be redistributed; may not be used to train ML models [S] | Bipedal humanoids only [S]; not local, needs an Adobe ID |
| Mesh2Motion | Yes: browser app, runs locally with Node.js or Docker [P]; offline desktop app for Mac since Update 12, August 2026 [S] | Code MIT, art assets (models, rigs, animations) CC0 per README [P]; one news report says some assets are CC-BY or CC-BY-SA [S] | Interactive: a human positions the template skeleton. Humanoid, quadruped, bird, dragon, spider, snake, horse rigs [S] |

Sources: https://raw.githubusercontent.com/VAST-AI-Research/UniRig/main/README.md,
https://github.com/VAST-AI-Research/SkinTokens,
https://huggingface.co/mlx-community/SkinTokens-bf16,
https://github.com/xocialize/mlx-engine-swift,
https://raw.githubusercontent.com/Seed3D/Puppeteer/main/README.md,
https://zhan-xu.github.io/rig-net, https://superhivemarket.com/products/auto-rig-pro,
https://manual.reallusion.com/AccuRig-2/1.0/03-introducing-the-user-interface/system_requirements.htm,
https://discussions.reallusion.com/t/question-about-accurig-2s-eula/15034,
https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html,
https://github.com/Mesh2Motion/mesh2motion-app,
https://cgworld.jp/flashnews/01-202608-Mesh2Motion.html.

Reading of the table [I]:

- The SkinTokens MLX port is the only ML auto-rigger found that claims to run on this Mac under
  a permissive licence. It is one person's unproven conversion with no command-line entry
  point. Worth an hour in the proof-of-concept, not worth planning around.
- Auto-Rig Pro is the strongest paid Blender option for humanoids. Its operators are ordinary
  Blender operators, so an agent can probably script them, but the Smart tool is designed
  around a user confirming markers in the viewport, and it produces a full control rig that is
  then exported as a game skeleton. It solves joint placement, not the bad-topology skinning
  problem. Consider it only if scripted joint placement proves unreliable.
- Mixamo on Adobe's terms: the official FAQ text, as excerpted, allows commercial games and
  needs no credit. The existing concerns in `ai-asset-licences.md` stand: it is not local, it is
  a closed service that could change or end, and its ML-training clause is irrelevant here.
  It also gives a Mixamo-named skeleton, which Godot's humanoid auto-mapping handles [I].
- Mesh2Motion is the practical manual fallback and the best source of CC0 creature rigs.

## 5. Retargeting and shared animation

### Godot's import retargeting

From https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html
[P]. The stable documentation is now for Godot 4.8; the project targets 4.7 and the feature
has existed since 4.0, but option names should be checked against the 4.7 editor.

- Animation tracks address bones by name, and two skeletons with the same names can still have
  different rest rotations. Animations are shareable only when names and rest poses both match.
- In the advanced import dialog, select the `Skeleton3D`, create a `BoneMap` with the
  `SkeletonProfileHumanoid` profile. Setting the profile triggers automatic mapping by pattern
  matching on bone names; common English names work best. Problems show as warnings and do not
  block the import, so sharing can fail silently.
- Reference pose: T-pose, facing +Z, Y up, no transform on the root, +Y from parent to child.
- Rest Fixer options: "Overwrite Axis" rewrites rest poses to the reference and is described as
  the most important option for sharing; "Fix Silhouette" corrects A-pose models toward the
  T-pose and can distort feet; "Normalize Position Tracks" scales root motion by hip height to
  reduce foot sliding; "Remove Tracks: Unimportant Positions" keeps position tracks only for
  Root and Hips so that differing bone lengths do not matter.
- "Rename Bones" and "Unique Node" make track paths independent of scene hierarchy.
- Non-humanoid rigs need a custom `SkeletonProfile`; the page gives little detail.

Answer to the question: yes, with conditions. If every humanoid is rigged to the standard
humanoid bone set and imported with the same `BoneMap` settings, all of them can play one
shared animation library with no per-character animation work. Remaining per-character effects
[I]:

- The import settings must be applied to each new GLB. These live in the `.import` file, so the
  pipeline can write them from a template; no clicking.
- Retargeting copies rotations. It does not solve contacts. Characters with very different
  proportions (a dwarf, an ogre) will show feet sliding slightly, hands not meeting on
  two-handed weapons, and arms passing through wide bodies. At isometric distance this is
  usually tolerable; two-handed grips may need Godot IK.
- If the pipeline builds every skeleton from one template, so names and bone orientations are
  identical and only lengths differ, the rest poses already match and the Rest Fixer has
  nothing to fix. This is the simplest and most robust arrangement and is what the Conclusion
  proposes.

### Animation sources

- Quaternius Universal Animation Library (March 2025): CC0, "Free to use in personal,
  educational and commercial projects"; 120+ animations on a "universal humanoid rig"; FBX, GLB
  and Blend; exports with and without root motion; tested in Godot, Unity and Unreal. The free
  Standard tier contains a portion of the kit; the full set and the `.blend` source are paid
  tiers. [P, https://quaternius.com/packs/universalanimationlibrary.html] Whether its bone
  names auto-map to Godot's humanoid profile was not stated on the page; a second library
  version was not found on that page.
- Kenney: Animated Characters 1 to 3 are CC0 but carry only about three animations each (idle,
  jump, run); Mini Arena is CC0 with a rig update in 2024. [S, https://kenney.nl/assets,
  https://opengameart.org/content/animated-characters-2] Too small to be the main library. [I]
- Mesh2Motion's human animations are reported to come from Quaternius [S].

### Retargeting inside Blender

Not needed if Godot does it on import. If it ever is: Auto-Rig Pro includes a "Remap" tool [S],
and free add-ons exist (not evaluated). [I]

## 6. Non-humanoid creatures

- No tool found rigs and animates arbitrary creatures unattended on Apple Silicon. UniRig,
  SkinTokens and Puppeteer show giraffe, dragon and deer examples but need CUDA. [P]
- The realistic automated unit is the archetype: one template skeleton plus one animation set
  per body plan, reused across every creature of that plan, with the same skin-via-proxy steps
  as humanoids. Because the skeleton is identical within an archetype, animations play directly
  with no retargeting. [I]
- CC0 or permissive sources of creature rigs and animations:
  - Mesh2Motion: quadruped (fox, cat, horse), bird, dragon, spider and snake rigs with
    animations; README states art assets are CC0. [P for licence statement, S for the rig list:
    https://80.lv/articles/mesh2motion-animation-app-introduces-spider-and-snake-rigs/,
    https://cgworld.jp/flashnews/01-202608-Mesh2Motion.html]
  - Quaternius: LowPoly Animated Animals (six animals; idle, walk, run, jump, death; CC0 1.0;
    FBX, OBJ, Blend) and Ultimate Monsters Pack (50 monsters with walk, run, attack, death;
    described as CC0, though the Sketchfab licence field says CC Attribution). [S,
    https://quaternius.itch.io/lowpoly-animated-animals,
    https://sketchfab.com/3d-models/ultimate-monsters-pack-fd72e114d119488da71fe3a16f216c4f]
    These are finished characters; the use here is to borrow their armatures and animation
    clips as templates. Check each download's licence file.
- Creatures that need no skeleton are the cheapest: slimes, ghosts, floating eyes, elementals
  and swarms can be animated with a vertex shader, scale tweens and particles in Godot. Spiders
  and centipedes are good candidates for procedural leg IK, which also removes the need for an
  animation set. [I]
- Dragons and other winged, tailed, long-necked creatures are the hardest case: many joints,
  thin membranes that voxel remeshing destroys, and few animation sets. Schedule them late and
  expect hand work. [I]

## 7. Blender's licence

Excerpts of https://www.blender.org/about/license/ and https://www.blender.org/support/faq/
[S, search excerpts; the pages themselves returned 403]:

- "What you create with Blender is your sole property."
- "The output of Blender, in the form of .blend files, is considered program output, and the
  sole copyright of the user."
- The manual: the GPL "only applies to the Blender application and not the artwork you create
  with it." (https://docs.blender.org/manual/en/4.0/getting_started/about/license.html)
- On scripts: Blender's Python API is "an integral part of the software", so scripts that use
  it, "if published", must be shared "under a GPL compliant license". The FAQ: "if you share or
  publish Python scripts they have to be made available licensed as GNU GPL as well, if they use
  Blender Python API calls". Add-ons may be sold, provided buyers get the source under the GPL.

What this means here [I]:

- Rigged GLB files exported from Blender are the developer's own output and carry no GPL
  obligation. Shipping them in a closed-source commercial game is fine.
- Pipeline scripts that `import bpy` are GPL-covered works if distributed. The GPL places
  conditions on distribution, not on private use, so scripts kept in a private repository and
  never shipped create no obligation. They are build tools; nothing from them is linked into
  the game.
- If the repository is ever made public, or the scripts are shared, they must be offered under
  a GPL-compatible licence. Keep them in their own directory (for example `tools/blender/`)
  with their own licence note, separate from game code, so that this stays a local question.
- The `bpy` PyPI wheel is GPL-3.0 [P]. Importing it in a private tool is use, not distribution.
- GPL-licensed add-ons and MCP servers (Auto-Rig Pro, MCP for Blender) likewise place no
  licence on the assets made with them. [I]
- This sits alongside the open question in `ai-asset-licences.md` about whether purely
  AI-generated assets are copyrightable at all; the Blender licence neither helps nor hurts.

## Not checked

- blender.org, docs.blender.org, projects.blender.org and developer.blender.org pages were not
  read directly (403). The official MCP server's tool list, licence, current version and
  whether it works with a background Blender process are unconfirmed.
- Superhive pages (Auto-Rig Pro, Voxel Heat Diffuse Skinning): prices, licences, Blender 5.x
  and Apple Silicon support are from search excerpts only.
- Adobe's Mixamo FAQ and Adobe General Terms were not read directly (403).
- The AccuRIG 2 EULA text and an AccuRIG 2 (as opposed to 1.0) requirements page.
- What the community server's `rig_model` tool calls.
- MediaPipe's model licence and landmark count; its accuracy on stylised renders.
- Mesh2Motion: the skinning algorithm, input pose requirements, the per-asset licence files in
  its assets repository, and whether its humanoid rig maps to Godot's humanoid profile.
- Whether the Quaternius library's bone names auto-map in Godot, and what the free tier omits.
- KayKit and other CC0 character packs.
- Free Blender retargeting add-ons and any open-source voxel or geodesic skinning add-on.
- CPU-only inference of UniRig or SkinTokens (no source mentions it; the CUDA-only dependencies
  make it unlikely without porting work).
- Godot 4.7-specific behaviour; the retargeting page read was for 4.8.
- Nothing was executed: no script, model, add-on or import was tested.
