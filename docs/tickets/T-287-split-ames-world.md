# T-287 — Split ames_world.gd: 10,509 lines doing a dozen jobs

- **Status:** proposed · **Category:** code-optimization · **Value (1-5):** 4 · **Risk (1-5):** 3
- **Depends on:** T-271, T-272, T-280
- **Refs:** adversarial review 2026-12-23 · `scripts/ames_world.gd`

## Why

One file holds chunk loading, streaming, ground height, water, bread spots, every landmark's
geometry, downtown dressing, tailgates, signs, materials and mesh builders: 252 functions and
482 constants. It is almost a third of all game script. Every world ticket edits it, so
changes collide, and bugs like T-272 hide between distant parts.

## What

Move code without changing behavior, one commit per step:
1. Mesh builders and materials → `scripts/world/mesh_kit.gd`
2. Chunk loading and streaming → `scripts/world/chunk_stream.gd`
3. Each landmark → its own file in `scripts/world/heroes/`
4. Downtown fabric, tailgates and lots → one file each
5. What stays: building the world in order, and the interface gameplay reads

Do it after the bug fixes above, so they aren't rewritten twice.

## Acceptance criteria

- [ ] `ames_world.gd` is under 2,000 lines, and no new file is over 1,500
- [ ] No scenario's expected values change
- [ ] Node, instance and draw counts match before and after, recorded here
- [ ] Before and after screenshots of five places look the same

## Verification

Gates 1, 1b and 2 after every step, not only at the end.
