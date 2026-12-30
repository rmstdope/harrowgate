# Open questions

Things not yet decided, grouped by what unblocks them. When one is settled it moves to
`decisions.md`.

## Left open by the grey-box combat prototype [D51, D81]

The prototype is closed and its numbers are the slice's starting values [D81]. It did not answer
these:

- Whether the held parry [D82, D88] is too strong.
- Whether a boss's telegraphed attack can be parried; a monster's cannot [D92].
- Whether damage taken while dying does anything [D20, D65].
- Which condition a re-roll from exerting gives [D30].
- Whether the condition penalty [D66] feels right.
- Every timing, once there is real art and animation [D81].

## Left open by the asset pipeline trial [D51, D85]

The trial is closed and its pipeline is what the slice starts from [D85]. Its answers are at the
end of `prototypes/asset-pipeline-trial.md`. It did not answer these:

- The humanoid rigging pass rate: two humanoids were rigged, both without help. A robed, a bulky and a slight
  character are the test, and with them whether the rented-GPU fallback is needed [D53].
- How to get the look in D14 from the image model. All three concept images came out as inked
  cartoons with outlines, whatever the prompt said. Describing the picture as a 3D render has
  since removed them; the look is not yet approved (`prototypes/asset-pipeline-proving.md`).
- Why the monster's generated texture has large dark patches.
- Rigging anything that is not a humanoid [D54].
- Whether a baked normal map is missed in the game, and the triangle budgets. Step 8 of
  `prototypes/asset-pipeline-proving.md` recommends answers; the navigator has not chosen.
- Whether the free tier of the animation library is enough. It has no parry and no shield
  animation, which the held parry needs [D82].
- Which MIT background remover to use when a concept image does not come on plain white.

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
