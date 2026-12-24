# Ender Links

Chests and tanks that share their contents over any distance, the Nether and the End included.

- A **Linked Chest** has three wool buttons on its lid. All chests with the same
  three colours are the same chest, with 27 slots. There are 4,096 channels.
- Use a dye on a button to paint it. Each time takes one dye.
- A **Linked Pouch** opens its channel from anywhere. Use it on a Linked Chest to
  tune it to that chest.
- Breaking a chest never drops what is inside: that belongs to the channel. The
  chest keeps its colours when you pick it up.
- A **Linked Tank** shares 16 buckets of one fluid in the same way, and every tank of
  the channel shows the level. Tanks and chests of the same colours are not linked
  to each other. Click it with a bucket, or use Fluid Tubes.
- The tank has a **valve**, the small tap below the window on its front. Click it to open
  it: the frame of the window lights up, and one bucket a second flows into tanks, machines and Fluid Tubes that touch any side of the tank, without
  an extractor. A redstone signal turns the valve the other way. Sneak to place a
  block against it.
- Channels are public, like any chest: whoever knows the colours can open them.
- Hoppers and the tubes of Classic Logistics can fill and empty a Linked Chest.

## Loaders

Machines, furnaces and crops normally stop when nobody is near. A loader keeps an
area working, also while its owner is not in the game.

- The **Spot Loader** covers 16 × 16 × 16 blocks. The **Chunk Loader** covers 48 × 16 × 48,
  48 × 48 × 48 or 80 × 48 × 80, chosen in its window. Areas start at multiples of 16; the
  window shows the outline for ten seconds.
- They need no energy and work as soon as they are placed. The window turns them on and
  off. Redstone is ignored unless you choose that a signal turns the loader off. Once it
  is off and nobody is near, it cannot notice that the signal ended until someone comes.
- Every player may keep 27 mapblocks (cubes of 16 blocks) active, and all players
  together 200. The server can change this, so the largest area needs a higher limit. What
  two loaders of one player share counts once.
- Only the owner, or an administrator, changes a loader.
- A reactor in the area goes on heating up while nobody is near.

| Setting | Default |
| --- | --- |
| `ender_links_max_blocks_per_player` | 27 |
| `ender_links_max_blocks_total` | 200 |
| `ender_links_load_when_owner_offline` | on |
| `ender_links_enable_chunk_loader`, for both loaders | on |

## Recipes

| Item | Made of |
| --- | --- |
| Linked Chest | Chest, Ender Pearl, 6 Obsidian, 1 Wool |
| Linked Pouch | Ender Pearl, 4 Leather, 2 Blaze Powder, 1 Wool |
| Linked Tank | Cauldron, Ender Pearl, 4 Obsidian, 3 Glass |
| Spot Loader | Ender Pearl, 4 Iron Ingots, 4 Redstone |
| Chunk Loader | Eye of Ender, 4 Gold Ingots, 4 Obsidian |

Needs `classic_lib`. Code: GPL-3.0. Textures: CC BY-SA 4.0.

Made by Claude (Anthropic), model Claude Opus 5.6.
