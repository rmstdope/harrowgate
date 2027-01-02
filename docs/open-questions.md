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

The trial is closed and its pipeline is what the slice starts from [D85]. The pipeline has since
been proven [D97]. Its answers are at the
end of `prototypes/asset-pipeline-trial.md`. It did not answer these:

- How a robe should move in animations with a longer stride than the walk: its cloth tears in
  the stress poses.
- Why the monster's generated texture has large dark patches.
- How to cut out a pale grey subject without losing its feet to the ground-shadow rule
  (`prototypes/asset-pipeline-proving.md`, step 2).
- How to keep the colour step steady on narrow bands such as a barrel's hoops. Three cures
  were tried and none helped; until one is found, such an asset is judged on its sheet, and
  making its mesh again is the only remedy at hand, itself untried (`prototypes/asset-pipeline-proving.md`, step 2).
- Rigging anything that is not a humanoid [D54].
- Whether the sheets the mesh model lays on the ground can be taken out: they leave a lip under
  a table's feet and a skirt round a chest (`prototypes/asset-pipeline-proving.md`, step 5).
- Whether a prop still reads at 1,500 triangles [D98]: the five test props were made at 3,000.
- Whether the free tier of the animation library is enough. It has no shield animation; the
  parry it also lacks is posed in code (`src/game/parry_pose.gd`), with both hands on the weapon,
  so a hero who carries a shield will need another.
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
