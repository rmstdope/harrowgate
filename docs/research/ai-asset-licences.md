# AI asset generation: model licences for a commercial game

Researched 2026-12-29. Not legal advice.

Scope: open-weights generative models that can run locally on an Apple Silicon Mac (M5 Pro, no
NVIDIA GPU), and whether their licences allow the OUTPUTS to ship in a game sold on Steam.

How to read the evidence labels used throughout:

- **[P]** primary: I read the licence file, model card or official page itself on 2026-12-29.
  Quotes marked [P] are verbatim from that source.
- **[S]** secondary: taken from a search result, news article, blog or a third party's README.
- **[I]** inference or prior knowledge: my own reasoning, not read anywhere today.

No model was run. All Apple Silicon statements come from READMEs and community ports, none of
which mention the M5 Pro specifically. Memory figures assume the Mac has at least 24 GB of
unified memory; 48 GB or more makes the 3D pipeline far more comfortable.

## Conclusion

| Category           | Primary                                                          | Fallback                                                             |
| ------------------ | ---------------------------------------------------------------- | -------------------------------------------------------------------- |
| 1. 3D meshes       | TRELLIS.2-4B (MIT) through the `trellis-mac` MPS port            | TripoSG (MIT, geometry only) or TRELLIS.2 on a rented CUDA GPU       |
| 2. Rigging         | SkinTokens / UniRig (MIT), but on a rented CUDA GPU, not the Mac | Mixamo auto-rig (humanoids) or manual Blender rigging                |
| 2. Animation       | CC0 libraries (Quaternius, Kenney) retargeted to the rig         | NVIDIA Kimodo text-to-motion (NVIDIA Open Model License)             |
| 3. Images          | FLUX.2 [klein] 4B (Apache 2.0) via MLX (`mflux`)                 | Z-Image / Z-Image-Turbo (Apache 2.0) or Qwen-Image (Apache 2.0)      |
| 4. Music           | ACE-Step 1.5 (MIT, native MLX on macOS)                          | Stable Audio 3 Small/Medium (Stability Community License)            |
| 5. Sound effects   | Stable Audio 3 Small/Medium (Stability Community License)        | Stable Audio Open 1.0 (same licence); CC0 sound libraries            |
| 6. Voice / TTS     | Kokoro-82M (Apache 2.0, MLX port exists)                         | Chatterbox (MIT) or Qwen3-TTS (Apache 2.0)                           |

The five findings that matter most:

1. **The Tencent Hunyuan models are unusable for this game.** The Hunyuan3D 2.0/2.1 and HY-Motion
   1.0 licences exclude the European Union, the United Kingdom and South Korea, and they forbid
   using or distributing the OUTPUT there, not just the model. A game sold worldwide on Steam is
   distributed in those territories. This holds wherever the developer lives; a developer inside
   the EU, UK or South Korea has no licence at all. [P]
2. **"Outputs may be used commercially" does not mean the model may be used for a commercial
   game.** The FLUX non-commercial licences (FLUX.1 [dev], FLUX.2 [dev], FLUX.2 [klein] 9B) let you
   use outputs commercially, but only permit running the model for "Non-Commercial Purposes", and
   state that "revenue-generating activity" is not one. Only the 4B klein models are Apache 2.0.
   [P]
3. **Hidden non-commercial dependencies sit inside permissively licensed pipelines.** TRELLIS.2 is
   MIT, but its default background remover (RMBG-2.0) is CC BY-NC, and the upstream CUDA renderer
   nvdiffrast is under an NVIDIA licence limited to "research or evaluation purposes only".
   TripoSG has the same problem with RMBG-1.4. Replace these parts (for example with BiRefNet,
   MIT) before generating anything that ships. [P]
4. **Audio is where non-commercial weights are most common.** MusicGen, YuE2 (for companies),
   MMAudio, TangoFlux, AudioLDM 2, Sony Woosh and F5-TTS all have non-commercial weights. For
   sound effects there is no permissively licensed (MIT/Apache) model; the usable option is the
   Stability AI Community License, which requires registration and ends at USD 1M annual revenue.
   [P]
5. **Purely AI-generated assets probably have no copyright.** In the US this is settled for
   unmodified outputs; the EU position points the same way. Individual assets can likely be copied
   by others. Protection comes from human authorship layered on top, see the copyright section.

Automatic rigging is the weak point on Apple Silicon: every open rigging model found requires
CUDA. Plan for a rented GPU or for conventional rigging.

## 1. Text-to-3D / image-to-3D

| Model | Licence | Commercial use of outputs | Apple Silicon | PBR / topology | Training data |
| ----- | ------- | ------------------------- | ------------- | -------------- | ------------- |
| TRELLIS.2-4B (Microsoft, Dec 2025) | MIT [P] | Yes, no conditions in MIT [P] | Upstream: Linux + NVIDIA 24 GB only [P]. Community MPS port `trellis-mac`: about 5 min per asset on an M4 Pro 24 GB, peak about 18 GB [P, port README] | Base colour, roughness, metallic, opacity; GLB export. Raw mesh is 400K+ vertices and "may occasionally contain small holes" [P] | Training commands reference `ObjaverseXL_sketchfab` [P] |
| Hunyuan3D 2.0 / 2.1 (Tencent) | Tencent Hunyuan 3D Community License [P] | **No for this game**: output may not be used or distributed in EU, UK, South Korea [P] | Community MPS port exists; texturing "tight" on 24 GB [P, port README] | PBR (albedo, metallic-roughness) in 2.1 [P] | Not disclosed in what I read |
| TripoSG (VAST / Tripo) | MIT, code and weights [P] | Yes [P] | Not verified; assume CUDA | Geometry only, no texture stage found in README [P] | Not checked |
| TripoSR (Tripo + Stability, 2024) | MIT [P] | Yes [P] | Not verified today; small model [I] | Vertex colours only, low detail [I] | Objaverse subset [I] |
| Stable Fast 3D (Stability AI) | Stability AI Community License; listed on the licence page [P] | Yes under USD 1M annual revenue, registration required [P] | Not verified today (model card is gated) | UV-unwrapped mesh with material estimates [I] | Not checked |
| Pixal3D (Tencent ARC, 2026) | MIT on the model card [P] | Yes per MIT; note it is not under the Tencent community licence [P] | CUDA build steps only; not verified on Mac | Built on TRELLIS.2 backbone [S] | Not checked |
| Step1X-3D (StepFun, 2025) | Apache 2.0 [P] | Yes [P] | Not verified | Geometry plus SDXL-based texture stage [P] | Not checked |

Key clauses:

- TRELLIS.2, https://github.com/microsoft/TRELLIS.2/blob/main/LICENSE and README [P]:
  "This model and code are released under the **MIT License**." and "Please note that certain
  dependencies operate under separate license terms", naming nvdiffrast and nvdiffrec.
- nvdiffrast, https://github.com/NVlabs/nvdiffrast/blob/main/LICENSE.txt [P]: titled "Nvidia
  Source Code License (1-Way Commercial)"; use is limited to non-commercial use, defined as
  "\"non-commercially\" means for research or evaluation purposes only". This affects the
  upstream CUDA pipeline, including on a rented GPU. The Mac port replaces it with `mtldiffrast`.
- `trellis-mac` README, https://github.com/shivampkumar/trellis-mac [P]: "**DINOv3**: Meta custom
  license (gated, review before commercial use)" and "**RMBG-2.0**: CC BY-NC 4.0 (non-commercial;
  commercial use requires a license from BRIA)".
- DINOv3 licence, https://github.com/facebookresearch/dinov3/blob/main/LICENSE.md [P, read in
  full on 2026-12-30, the version "Last Updated: August 19, 2025"]:
  - The grant (1.a): "a non-exclusive, worldwide, non-transferable and royalty-free limited
    license ... to use, reproduce, distribute, copy, create derivative works of, and make
    modifications to the DINO Materials." There is no non-commercial clause and no revenue cap
    anywhere in the text.
  - It claims nothing over what the model helps produce. The redistribution terms (1.b.i) apply
    to "DINO Materials, and any derivative works thereof", which are the model, code and
    documentation. The game ships none of those.
  - Prohibited uses (1.b.v): "activities subject to the International Traffic in Arms
    Regulations (ITAR) or end uses prohibited by Trade Controls, including those related to
    military or warfare purposes, nuclear industries or applications, espionage, or the
    development or use of guns or illegal weapons." [I] This is about real-world end uses under
    export law, not about what a game depicts.
  - What MIT and Apache 2.0 do not have: Meta "may modify this Agreement from time to time",
    effective immediately (8); Meta may terminate on breach, after which "you shall delete and
    cease use of the DINO Materials" (6); the licensee "will indemnify and hold harmless Meta
    from and against any claim by any third party arising out of or related to your use or
    distribution of the DINO Materials" (5.b); the licence ends if the licensee sues Meta or
    anyone else claiming that the materials, "outputs or results" infringe (5.b); the licence is
    non-transferable; California law and courts (7).
  - [I] It permits commercial use of the model and of what is made with it. It is not one of the
    three licences the pipeline allows, so using it needs a recorded exception.
- Hunyuan3D 2.1, https://github.com/Tencent-Hunyuan/Hunyuan3D-2.1/blob/main/LICENSE [P, read in
  full]:
  - "THIS LICENSE AGREEMENT DOES NOT APPLY IN THE EUROPEAN UNION, UNITED KINGDOM AND SOUTH KOREA
    AND IS EXPRESSLY LIMITED TO THE TERRITORY, AS DEFINED BELOW."
  - Section 5(c): "You must not use, reproduce, modify, distribute, or display the Tencent Hunyuan
    3D 2.1 Works, Output or results of the Tencent Hunyuan 3D 2.1 Works outside the Territory."
  - Section 4: a separate licence is needed above "1 million monthly active users". A community
    README states 100 million; the licence text says 1 million.
  - Section 6(d): "Tencent claims no rights in Outputs You generate."
  - The 2.0 licence opens with the same territorial sentence [P, header only].
- TripoSG README, https://github.com/VAST-AI-Research/TripoSG [P]: RMBG-1.4 is "demo preprocessing
  only — non-commercial license; swap out for commercial use".

Notes:

- Hunyuan3D 3.x is hosted-only; no open weights were found. [S]
- Topology: every model here produces dense, unstructured triangle meshes. Expect to decimate,
  retopologise and re-UV anything that must deform (characters, creatures). Static props are
  closer to usable after decimation. [I, supported by the 400K-vertex figure above]
- Provenance: Objaverse contains non-commercial items. Its dataset card lists "CC-BY-NC 4.0 - 25K
  objects" and "CC-BY-NC-SA 4.0 - 52K objects" alongside 721K CC-BY objects [P,
  https://huggingface.co/datasets/allenai/objaverse]. Objaverse-XL adds scraped Sketchfab and
  GitHub content. Whether training on such data taints outputs is legally unsettled. [I]

## 2. Rigging and animation

| Tool | Licence | Commercial use | Apple Silicon | Training data / notes |
| ---- | ------- | -------------- | ------------- | --------------------- |
| UniRig (Tsinghua + Tripo, 2025) | MIT [P] | Yes [P] | No: needs `spconv` built for CUDA; "CUDA-enabled GPU with at least 8GB VRAM" [P] | Rig-XL (from Objaverse) and VRoid [P]. Full Rig-XL/VRoid checkpoint still listed as pending [P] |
| SkinTokens / TokenRig (Tripo, 2026) | MIT on model card [P] | Yes [P] | No: "An NVIDIA GPU with at least **14 GB** of memory is required" [P] | "ArticulationXL 2.0 (70%), VRoid Hub (20%), and ModelsResource (10%)" [P] |
| Puppeteer (ByteDance Seed, 2025) | Apache 2.0 [P] | Yes for code; weight licence not separately checked | No: CUDA 11.8, flash-attn, pytorch3d [P] | Articulation-XL2.0 [P] |
| HY-Motion 1.0 (Tencent) | Tencent HY-Motion 1.0 Community License [P] | **No for this game**: same territory clause as Hunyuan3D [P] | Card says macOS supported; 24-26 GB VRAM minimum [P] | "over 3,000 hours of diverse motion data", source not named [P] |
| Kimodo (NVIDIA, 2026) | Code Apache 2.0; SOMA checkpoints NVIDIA Open Model License; SMPL-X checkpoint R&D-only [P] | Yes for SOMA checkpoints: "Models are commercially usable." [P] | Not verified; tested on RTX cards. About 17 GB, or under 3 GB VRAM with the text encoder on CPU [P] | "700 hours" of "commercially-friendly optical motion capture" (Bones Rigplay 1) [P]. Human motion only |
| MoMask (2023) | MIT code [P] | Code yes; weights trained on HumanML3D, which derives from research-only mocap [I] | Not verified | Treat as non-commercial until checked [I] |
| RigMo (2026) | CC BY-NC 4.0 [S] | No | - | - |
| Mixamo (Adobe) | Adobe terms + FAQ | Yes in games, see below [S] | Web service | Humanoids only; not local, not open |
| Quaternius | CC0 or "QAL" per pack [P] | Yes [P] | n/a | "none of the assets have any AI usage at all" [P] |
| Kenney | CC0 [P] | Yes [P] | n/a | - |

Key clauses:

- HY-Motion, https://huggingface.co/tencent/HY-Motion-1.0/blob/main/LICENSE.txt [P]: "THIS LICENSE
  AGREEMENT DOES NOT APPLY IN THE EUROPEAN UNION, UNITED KINGDOM AND SOUTH KOREA" and section
  5(c): "You must not use, reproduce, modify, distribute, or display the Tencent HY-MOTION 1.0
  Works, Output or results of the Tencent HY-MOTION 1.0 Works outside the Territory."
- NVIDIA Open Model License (last modified 2025-10-24),
  https://www.nvidia.com/en-us/agreements/enterprise-software/nvidia-open-model-license/ [P]:
  "Models are commercially usable." and "NVIDIA claims no ownership rights in outputs. You are
  responsible for outputs and their subsequent uses."
- Kimodo README, https://github.com/nv-tlabs/kimodo [P]: "This codebase is licensed under
  Apache-2.0. Note that model checkpoints and data are licensed separately as indicated on the
  HuggingFace download pages."
- Kenney, https://kenney.nl/support [P]: "all game assets on the asset pages are public domain
  licensed (CC0). You're free to use them, even in commercial projects." and "Attribution is not
  required."
- Quaternius, https://quaternius.com/faq.html [P]: "each kit uses either CC0 or the QAL License.
  The only difference is that QAL does not allow direct reselling. You can use any of them without
  the need for attribution in commercial, educational, and personal projects." Check the licence
  text file in each downloaded pack.
- Mixamo: Adobe's FAQ page returned HTTP 403 to automated fetches, so this is **not verified from
  the primary source**. Search snippets of https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html
  report that characters and animations may be used "royalty free for personal, commercial, and
  non-profit projects", including to "Create video games" [S]. An Adobe employee's 2022 forum post
  says raw character and animation files may not be redistributed (for example as an asset pack)
  and that Mixamo content may not be used to train machine-learning models [S]. Read the FAQ and
  the Adobe General Terms of Use in a browser before relying on Mixamo.

Notes:

- Provenance: "ModelsResource" in the SkinTokens training mix is, to my knowledge, a site hosting
  models extracted from commercial games [I]. VRoid Hub models carry per-model usage conditions
  [I]. A rig is functional data (bone positions, weights), so the practical risk to a shipped game
  is lower than for visual assets, but it is not zero.
- No open model was found that both rigs and animates arbitrary creatures on Apple Silicon.
  Non-humanoid monsters will need hand rigging or procedural animation. [I]

## 3. Image generation

| Model | Weights licence | Commercial use of outputs | Apple Silicon | Training data |
| ----- | --------------- | ------------------------- | ------------- | ------------- |
| FLUX.2 [klein] 4B and 4B Base (BFL, 2026) | Apache 2.0 [P] | Yes [P] | MLX builds exist (`mflux`, mlx-community); 4-bit about 4 GB, full about 8-13 GB [P for 13 GB, S for MLX] | Undisclosed |
| FLUX.2 [klein] 9B, 9B Base, 9B KV | FLUX Non-Commercial License [P] | **No** without a paid BFL licence, see below [P] | Runs via MLX, about 29 GB [S] | Undisclosed |
| FLUX.2 [dev] (32B) | FLUX.2-dev Non-Commercial License [P] | **No** without a paid BFL licence [P] | Too large to be practical [I] | Undisclosed |
| FLUX.1 [dev], Kontext [dev], Krea [dev] | FLUX.1 [dev] Non-Commercial License [P for dev] | **No** without a paid BFL licence [P] | Runs via MLX [I] | Undisclosed |
| FLUX.1 [schnell] | Apache 2.0 [S: stated on the HiDream card; own card is gated] | Yes | Runs via MLX [I] | Undisclosed |
| Z-Image, Z-Image-Turbo (Alibaba Tongyi) | Apache 2.0 [P] | Yes [P] | "fits comfortably within 16G VRAM consumer devices" [P]; Mac engines exist [S] | Undisclosed |
| Qwen-Image (Alibaba) | Apache 2.0 [P] | Yes [P] | 20B model; needs heavy quantisation on a Mac [I] | Undisclosed |
| HiDream-I1 | MIT for the transformer [P] | Yes: "You own all content you create with this model." [P] | Heavy (Llama 3.1 8B text encoder) [I] | Undisclosed. Text encoder is under the Llama 3.1 Community License [P] |
| Stable Diffusion 3.5 suite | Stability AI Community License [P: listed on licence page] | Yes under USD 1M annual revenue, registration required [P] | Runs on MPS/MLX [I] | Undisclosed |
| SDXL 1.0 | CreativeML Open RAIL++-M [P] | Yes, with use-based restrictions [P] | Runs well; about 8 GB [I] | LAION-derived web scrape [I] |
| Ideogram 4 open weights | Non-commercial agreement [S] | No without a paid licence [S] | Not checked | - |

Key clauses:

- FLUX.2 [klein] 4B card, https://huggingface.co/black-forest-labs/FLUX.2-klein-4B [P]: "Open
  weights available for commercial use under the Apache 2.0 license".
- FLUX.2 repository, https://github.com/black-forest-labs/flux2 [P]: "4B models are Apache 2.0. 9B
  models use the FLUX.2-dev Non-Commercial License."
- FLUX Non-Commercial License,
  https://github.com/black-forest-labs/flux2/blob/main/model_licenses/LICENSE-FLUX-NON-COMMERICAL
  [P]:
  - Section 2(b): "You may only access, use, Distribute, or create Derivatives of the FLUX Model or
    Derivatives for Non-Commercial Purposes."
  - Section 1(c): "For clarity, use (a) for revenue-generating activity, (b) in direct
    interactions with or that has impact on end users, or (c) to train, fine tune, or distill
    other models for commercial use, in each case, is not a Non-Commercial Purpose."
  - Section 2(d): "We claim no ownership rights in and to the Outputs. ... You may use Output for
    any purpose (including for commercial purposes), except as expressly prohibited herein."
  - Reading these together: generating assets for a game you intend to sell is a commercial use of
    the model, so the model licence is breached even though the output clause looks permissive.
    This is my reading [I]; BFL sells self-hosted commercial licences at https://bfl.ai/licensing.
  - The FLUX.1 [dev] and FLUX.2 [dev] licences contain the same three clauses [P].
- SDXL, https://huggingface.co/stabilityai/stable-diffusion-xl-base-1.0/blob/main/LICENSE.md [P]:
  "Except as set forth herein, Licensor claims no rights in the Output You generate using the
  Model. You are accountable for the Output you generate and its subsequent uses."
- Stability AI Community License: see section 5 for the clauses.

Notes:

- Provenance: none of the image models discloses a licensed training set. All carry the general,
  unresolved risk around training on scraped images, and none of these licences indemnifies you.
  The practical risk for a game is an output that reproduces a recognisable existing work,
  character or trademark; review outputs for that. [I]
- Style LoRAs from community sites inherit the base model's licence and add their own unknown
  training data. Train your own or avoid them. [I]

## 4. Music generation

| Model | Weights licence | Commercial use of outputs | Apple Silicon | Training data |
| ----- | --------------- | ------------------------- | ------------- | ------------- |
| ACE-Step 1.5 and 1.5 XL (ACE-Step / StepFun, 2026) | MIT [P] | Yes [P] | macOS launch scripts use MLX; 2B model under 4 GB, XL 12-20 GB [P] | Developer claims licensed, royalty-free and synthetic data [P]; not independently verifiable |
| ACE Music v1 Flash (TimeDomain, 2026) | ACE Music v1 Flash Community License [P] | Yes; notify above USD 500K annual revenue, then a paid licence [P] | "Apple silicon ... down to an 8 GB laptop GPU"; macOS installer [P] | Not checked |
| Stable Audio 3 Small / Medium (Stability, May 2026) | Stability AI Community License [P via model card fetch] | Yes under USD 1M annual revenue, registration required [P] | "less than a few seconds on a MacBook Pro M4" [P via model card fetch] | 806,284 AudioSparx (licensed) + 472,618 Freesound (CC0, CC-BY, CC Sampling+); copyrighted music screened out [P via model card fetch] |
| Stable Audio Open 1.0 (2024) | Stability AI Community License [P via model card fetch] | Same as above | Runs on MPS [I] | Freesound + Free Music Archive, CC only. Weak at music: "better at generating sound effects and field recordings than music" [P via fetch] |
| YuE2 (HKUST / M-A-P, Sep 2026) | CC BY-NC 4.0 "with additional creator permission" [P] | Individuals: yes. Companies: no without a licence [P] | No: "Linux ... NVIDIA GPU ... 24 GB VRAM" [P] | Not checked |
| YuE v1 (2025) | Apache 2.0 [P] | Yes; attribution "encouraged" [P] | Not verified; slow | Not disclosed |
| DiffRhythm | Apache 2.0, code and DiT weights [P] | Yes [P] | Not verified | Not disclosed |
| HeartMuLa | Apache 2.0, repo and weights [P] | Yes [P] | Not verified | Not checked |
| MusicGen (Meta) | CC-BY-NC 4.0 weights [P] | **No** | Runs | Licensed data (Shutterstock, Pond5), but the weights are still NC [P] |

Key clauses:

- ACE-Step 1.5 card, https://huggingface.co/ACE-Step/Ace-Step1.5 [P]: "You can strictly use the
  generated music for **commercial purposes**." and "The model is trained on a massive, legally
  compliant dataset consisting of: **Licensed Data** ... **Royalty-Free / No-Copyright Data** ...".
  The repository licence is MIT (https://github.com/ace-step/ACE-Step-1.5/blob/main/LICENSE) [P].
  The README also asks users to "verify the originality of generated works".
- ACE Music v1 Flash, https://huggingface.co/ACE-Music/ACE-Music-V1-Flash/blob/main/LICENSE [P]:
  - Section 4.1: "Commercial use is permitted under this Agreement, subject to this Section 4."
  - Section 4.2: "When Annual Revenue first exceeds USD 500,000 ... you must tell us in writing
    ... within 30 days. Uses already running may continue for 90 days from that date; after that
    you need a separate written license from us."
  - Section 4.3 exempts "music your own product generates as part of a product whose main purpose
    is something else, such as a game".
  - Section 3: the "ACE Music" attribution link applies to products that use the model; "You do
    not have to add the link to individual Outputs such as audio files." A game shipping only
    pre-generated audio does not run the model, so I read the link as not required [I].
  - Section 6.2: "We claim no rights in Outputs."
- YuE2, https://github.com/multimodal-art-projection/YuE/blob/main/MODEL_LICENSE [P]: "personal
  users, content creators and musicians acting in an individual capacity" may "publish,
  distribute, sell, license or otherwise monetize those outputs", but "The individual creator
  permission does not authorize commercial use of the model weights by companies." A game sold
  through a company falls on the wrong side of this line, or at best in a grey zone.
- MusicGen, https://huggingface.co/facebook/musicgen-large [P]: "Code is released under MIT, model
  weights are released under CC-BY-NC 4.0."

Notes:

- ACE-Step's training-data statement is the developer's own and names no sources. Stable Audio
  has the best documented provenance of the group, at the price of a revenue cap and registration.
- Avoid prompting with artist names or lyrics you did not write. [I]

## 5. Sound effects

| Model | Weights licence | Commercial use of outputs | Apple Silicon | Training data |
| ----- | --------------- | ------------------------- | ------------- | ------------- |
| Stable Audio 3 Small / Medium | Stability AI Community License | Yes under USD 1M, registration [P] | Yes per model card [P via fetch] | AudioSparx + Freesound CC, see section 4 |
| Stable Audio Open 1.0 | Stability AI Community License | Same | Runs on MPS [I] | 486,492 recordings: "266324 CC0, 194840 CC-BY, and 11454 CC Sampling+" [P via fetch]; up to 47 s stereo 44.1 kHz |
| TangoFlux | "non-commercial, research-only" + Stability licence + WavCaps academic-only [P] | **No** | - | WavCaps and others |
| MMAudio (video/text to audio) | Code MIT, checkpoints CC-BY-NC 4.0 [P] | **No** | - | AudioSet, Freesound, VGGSound, AudioCaps, WavCaps [P] |
| AudioLDM 2 | CC BY-NC-SA 4.0 [P] | **No** | - | - |
| Sony Woosh (2026) | Code MIT, weights CC-BY-NC [P] | **No** | - | - |

Key clauses, Stability AI Community License. The official page did not render for automated
fetching; these quotes are from the copy of the licence distributed in the TangoFlux repository
(https://github.com/declare-lab/TangoFlux/blob/main/STABILITY_AI_COMMUNITY_LICENSE.md) [P for
that copy; check against https://stability.ai/community-license-agreement]:

- "If You are using or distributing the Stability AI Materials for a Commercial Purpose, You must
  register with Stability AI at (https://stability.ai/community-license)."
- "If at any time You or Your Affiliate(s), either individually or in aggregate, generate more
  than USD $1,000,000 in annual revenue ..., regardless of whether that revenue is generated
  directly or indirectly from the Stability AI Materials or Derivative Works, any licenses granted
  to You under this Agreement shall terminate as of such date."
- "Ownership of Outputs. As between You and Stability AI, You own any outputs generated from the
  Models or Derivative Works to the extent permitted by applicable law."
- "You will not use the Stability AI Materials or Derivative Works, or any output or results ...
  to create or improve any foundational generative AI model".
- Attribution ("Powered by Stability AI" and a Notice file) is required when you distribute the
  model, a derivative work, "or a product or service that uses any portion of them". Derivative
  Works "do not include the output of any Model", so a game containing only generated audio
  should not trigger it. That last step is my reading [I].

Stability's licence page, https://stability.ai/license [P], lists "Stable Audio 3.0", "Stable
Diffusion 3.5 Suite" and "Stable Fast 3D" under the Community licence and says: "Any business
making under USD $1M annually of revenue, regardless of the source of that revenue, doesn't need
to pay to use or distribute the Core Models."

Notes:

- The cap counts ALL revenue of you and your affiliates, not just the game's. A successful launch
  can cross it. The licence then terminates for further use of the model; the text does not say
  that outputs already generated and owned by you must be withdrawn, but it does not say the
  opposite either. Ask Stability or a lawyer before depending on this. [I]
- Much of the training data is CC-BY, which requires attribution of the original sounds. Whether
  that obligation reaches model outputs is untested. [I]
- Non-AI fallback: CC0 sound packs (Kenney audio is CC0 per the quote in section 2).

## 6. Voice / TTS (brief)

| Model | Licence | Commercial use | Apple Silicon | Notes |
| ----- | ------- | -------------- | ------------- | ----- |
| Kokoro-82M | Apache 2.0 [P] | Yes: "deployed in numerous projects and commercial APIs" [P] | Tiny; MLX port `kokoro-mlx` [S] | Card lists training audio as permissive/CC BY/synthetic, "A few hundred hours" [P]. Fixed voices, no cloning |
| Chatterbox / Chatterbox-Turbo (Resemble AI) | MIT [P] | Yes | `device = "cuda"  # or "cpu" / "mps"` [P] | Outputs carry an inaudible PerTh watermark [P]. README now says the repo is kept "as an archive under the MIT license, with no support, updates" [P] |
| Qwen3-TTS (Alibaba) | Apache 2.0 [P, card header] | Yes | Not verified | - |
| F5-TTS | Code MIT; weights CC-BY-NC [P] | **No** | MLX port exists [P] | "due to the training data Emilia, which is an in-the-wild dataset" [P] |

If voice cloning is used, clone only voices you have written consent for. Several open TTS models
ranked highly in 2026 are non-commercial [S]; check each card.

## 7. Steam rules on AI-generated content

Source: Steamworks documentation, Content Survey,
https://partner.steamgames.com/doc/gettingstarted/contentsurvey [P], section "3) Generative
Artificial Intelligence Content". Verbatim:

> We are aware that many modern game development environments have AI powered tools built into
> them. Efficiency gains through the use of these tools is not the focus of this section. Instead,
> it is concerned with the use of AI in creating content that ships with your game, and is
> consumed by players. This includes content such as artwork, sound, narrative, localization, etc.

> Pre-Generated: Any kind of content that ships with your game and is consumed by players that is
> created with the help of AI tools during development. Under the Steam Distribution Agreement,
> you promise Valve that your game will not include illegal or infringing content, and that your
> game will be consistent with your marketing materials. In our prerelease review, we will
> evaluate the output of AI generated content in your game the same way we evaluate all non-AI
> content - including a check that your game meets those promises.

> Live-Generated: Any kind of content created with the help of AI tools while the game is running.
> In addition to following the same rules as Pre-Generated AI content, this comes with an
> additional requirement - in the Content Survey, you'll need to tell us what kind of guardrails
> you're putting on your AI to ensure it's not generating illegal content.

What this means for this project:

- Everything planned here is Pre-Generated. It must be declared in the Content Survey and
  described "in detail". AI coding assistants fall under "efficiency gains" and are not the focus.
- The disclosure is shown to customers on the store page [S].
- The real obligation is the Steam Distribution Agreement promise of no "illegal or infringing
  content". Valve does not ask for proof of training data, but the warranty is yours. This is why
  licence compliance and output review matter.
- Live-Generated content adds a guardrail description and an in-overlay player report button [S];
  "we don't want to ship Live-Generated AI Adult Only Sexual Content at this time" [P]. Avoiding
  runtime generation keeps the game in the simpler category.
- The wording about efficiency tools was added in January 2026 [S].

## 8. Copyright status of purely AI-generated assets

United States:

- US Copyright Office, "Copyright and Artificial Intelligence, Part 2: Copyrightability", 29
  January 2025 (https://www.copyright.gov/ai/). The Office's announcement
  (https://www.copyright.gov/newsnet/2025/1060.html) says outputs can be protected "only where a
  human author has determined sufficient expressive elements", which can include a human-authored
  work perceptible in the output or creative arrangement or modification of it, "but not the mere
  provision of prompts"; and that "the case has not been made for changes to existing law". [P for
  the announcement, short quotes extracted by the fetch tool; the report PDF itself could not be
  parsed here]
- Thaler v. Perlmutter: the D.C. Circuit held on 18 March 2025 that a work must have a human
  author; the Supreme Court docket for No. 25-449 shows "Petition DENIED." on 2 March 2026 [P for
  the docket; S for the holding].
- Allen v. Perlmutter (D. Colo., No. 1:24-cv-02665), on whether hundreds of Midjourney prompts
  plus edits amount to authorship, appeared still undecided on summary judgment as of the latest
  reports found [S].
- Registration applicants must disclose and disclaim AI-generated material that is more than de
  minimis (2023 registration guidance) [I, not re-read today].

European Union:

- There is no EU statute on the point. Protection requires a work that is the "author's own
  intellectual creation" reflecting free and creative human choices (CJEU case law beginning with
  Infopaq) [I]. A December 2025 European Parliament Research Service briefing says the EU "lacks
  specific rules" and that CJEU and national case law "demonstrate a strong need for human
  creativity" [S].
- The European Parliament's resolution of 10 March 2026 on copyright and generative AI
  (non-binding) says wholly AI-generated content should be ineligible for copyright [S].
- The first CJEU generative-AI case, Like Company v Google, concerns training and press
  publishers' rights, not output authorship; its outcome was not checked [S].
- Some Member State law may protect sound recordings or simple photographs by neighbouring rights
  without an originality test; whether these reach AI output is unsettled [I].

What it means for protecting the game:

- Treat any single unmodified generated asset (a texture, an icon, a music track, a mesh) as
  something a competitor could lift and reuse with little legal recourse.
- What is protectable: source code; human-written text, lore, dialogue and names; game design
  documents; human-made edits to generated assets, to the extent of the edits; the creative
  selection and arrangement of assets into levels, UI and the game as a whole; and the title and
  logo as trademarks. Steam DRM and the EULA add contractual and practical barriers.
- Keep records: prompts, source sketches, iteration history and before/after files for edited
  assets. They are the evidence of human authorship if it is ever needed. Feeding the models your
  own drawings or sketches as input strengthens the claim, per the Part 2 report's reasoning.
- The lack of copyright in outputs does not reduce your exposure if an output infringes someone
  else's work. The two questions are independent.

## Not checked

Could not be verified from a primary source during this research:

- Mixamo FAQ and Adobe General Terms (HTTP 403). All Mixamo statements are secondary.
- The Stability AI Community License on stability.ai itself; quotes come from a copy in a
  third-party repository. Its current version and date are unverified.
- Gated Hugging Face cards not read: FLUX.1 [schnell], FLUX.1 Krea [dev], FLUX.2 [dev], FLUX.2
  [klein] 9B, Stable Diffusion 3.5, Stable Fast 3D, Stable Audio Open Small, Stable Audio 3 Small
  (and any "Small SFX" variant), RMBG-2.0. Stable Audio Open 1.0 and Stable Audio 3 Medium cards
  were read only through a summarising fetch.
- Whether the Stable Audio 3 cards also bind users to the Gemma Terms of Use for a bundled
  component, as the Medium card mentions.
- Licences of the Metal replacements in the TRELLIS.2 Mac port (`mtldiffrast`, `mtlbvh`,
  `mtlmesh`, `mtlgemm`) and of nvdiffrec.
- Actual behaviour on an M5 Pro. Apple Silicon support for TripoSG, Pixal3D, Step1X-3D, Kimodo,
  Qwen3-TTS, DiffRhythm, HeartMuLa, YuE v1 and exact memory use of Z-Image and Qwen-Image on MLX.
- Training data of Hunyuan3D, TripoSG, Pixal3D, the image models, ACE Music v1 Flash, DiffRhythm,
  HeartMuLa. ACE-Step's licensed-data claim is unaudited.
- MoMask weights and HumanML3D/AMASS terms; the Kimodo checkpoint cards on Hugging Face; the
  NVIDIA Open Model License beyond the clauses quoted; the Bones Rigplay dataset terms.
- Models named only in secondary sources: Hi3D v1.0, Direct3D-V3, Ideogram 4 open weights, Krea
  open weights, SAM 3D Objects, RigAnything, Voxtral TTS, Step Audio EditX, MOSS-TTS.
- The full text of the Copyright Office Part 2 report, the 2023 registration guidance, the D.C.
  Circuit opinion in Thaler, the EPRS briefing, the European Parliament resolution, and the
  status of Like Company v Google and Allen v. Perlmutter.
- EU AI Act Article 50 transparency duties for AI-generated content and whether they apply to
  pre-generated game assets.
- Valve's original January 2024 announcement and the Steam Distribution Agreement text.
- BFL self-hosted commercial licence pricing and terms.
