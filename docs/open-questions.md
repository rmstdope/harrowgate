# Open questions

Things not yet decided, grouped by what unblocks them. When one is settled it moves to
`decisions.md`.

## Left open by the grey-box combat prototype [D51, D81]

The prototype is closed and its numbers are the slice's starting values [D81]. It did not answer
these:

- Whether the held parry [D82] is too strong, and whether it should stop only hits from the front.
- Whether damage taken while dying does anything [D20, D65].
- Which condition a re-roll from exerting gives [D30].
- Whether the condition penalty [D66] feels right.
- Every timing, once there is real art and animation [D81].

## Answered by the asset pipeline trial [D51]

- Whether TRELLIS.2 gives usable A-pose humanoids with separated limbs.
- The humanoid rigging pass rate, and whether the rented-GPU fallback is needed.
- Which CC0 animation library, and whether Godot 4.7's retargeting behaves as documented for 4.8.
- Generation time and memory on the development machine.
- The lock format for 3D assets and the provenance check.
- Found by the trial: TRELLIS.2 needs DINOv3, whose licence is Meta's own and is not an allowed
  one. Read it in full and record an exception, or replace the encoder, before any mesh ships.

## Drafting work, for Henrik to edit

- The skill list, with our own names [D26].
- Origins and professions [D27].
- The three magic schools and the slice's spells [D29].
- The six condition names [D30].
- The item property pool [D31].
- The setting document: world, peoples, tone, the first adventure [D35, D36].

## Deferred until after the slice

- The size of the full game and the number of adventures at Early Access.
- The character creation screen.
- The level generator [D34].
- Co-op: couch or online first, shared camera, netcode.
- Permadeath mode.
- Controller remapping and accessibility beyond the assist options.
- Price, dates, marketing.
- Public or private repository [D55].

## To verify

- Trademark availability of "Harrowgate" [D39].
- Voice provider plan terms for commercial use [D57].
- Mixamo's terms, the Stability licence text on Stability's own site, and Blender's licence
  pages, none of which could be read from a primary source during research.
- GitHub's current free allowances for Actions and Git LFS.
- Legal review of the no-licence route before release [D1].
