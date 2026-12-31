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

- Whether the navigator accepts how the twelve test humanoids look [D90]. All twelve are rigged
  with no manual step, the robed ones after a change to the script, so the rented-GPU fallback
  [D53] was not needed for them (`prototypes/asset-pipeline-proving.md`, steps 3 and 4).
- How a robe should move in animations with a longer stride than the walk: its cloth tears in
  the stress poses.
- Whether the look the working wording gives is the look in D14 [D93]. The navigator keeps the
  wording for now.
- Why the monster's generated texture has large dark patches.
- How to cut out a pale grey subject without losing its feet to the ground-shadow rule
  (`prototypes/asset-pipeline-proving.md`, step 2).
- How to keep the colour step steady on narrow bands such as a barrel's hoops. Three cures
  were tried and none helped; until one is found, such an asset is judged on its sheet, and
  making its mesh again is the only remedy at hand, itself untried (`prototypes/asset-pipeline-proving.md`, step 2).
- Rigging anything that is not a humanoid [D54].
- What to do about the side of a prop that its picture does not show: both test chests have a
  hollow where the far end should be (`prototypes/asset-pipeline-proving.md`, step 5).
- Whether the five test props count as D90's four of five; the chest is in doubt
  (`prototypes/asset-pipeline-proving.md`, step 5).
- A prop's triangle count, and whether a baked normal map is missed in the game. Step 8 of
  `prototypes/asset-pipeline-proving.md` recommends 1,500 and no normal map; the navigator has
  not chosen [D94].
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
