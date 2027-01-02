# hg-y0g — retrospective

- **Producer:** Wolverine
- **Date:** 2027-01-02
- **PR:** #107

## Every Godot import leaves two untracked `.glb.import` files, and `git add -A` committed them

**What happened.** After `godot --headless --import` (also run by `sh tools/check.sh`), a fresh
worktree held two untracked files, `assets/studio/meshes/placeholder-hero-weapon.glb.import` and
`placeholder-humanoid-weapon.glb.import`. A `git add -A` took them into a rename commit, which had
to be amended.
**Why.** 78b60f9 committed the two `.glb` files without their `.import` files; every other mesh in
that folder has its `.import` tracked.
**Cost.** One amended commit, and the two files must be deleted before `end-pass` wants a clean
tree.
**Prevent by.** Committing the two `.import` files, and a step in `tools/check.sh` that fails when
the import leaves an untracked `*.import` file under `assets/`.
**Seen before.** none found
