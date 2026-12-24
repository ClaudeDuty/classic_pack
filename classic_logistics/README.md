# Classic Logistics

Moves items and fluids between containers. One rule comes before all others: nothing leaves
its chest unless there is room for it at the other end. No item is ever inside a
tube, so none can drop, clog or get lost.

| Block | Made of | Does |
| --- | --- | --- |
| Item Tube (8) | 6 Glass, 2 Copper Ingots | Connects extractors and sorters to containers |
| Item Extractor | Hopper, Piston, 4 Iron Ingots | Takes 16 items a second from the container at its mouth |
| Sorter | Item Extractor, Comparator, 4 Iron Ingots | Sends each item out of the face it belongs to |

- Place an extractor or a sorter against a chest and its mouth faces the chest.
  A Wrench turns the mouth to the face you click.
- The other five faces give items to tubes and to containers that touch them.
- The nearest container is filled first. Those at the same distance take turns.
- The extractor has nine filter slots, for "only these" or "all but these". Empty,
  it takes everything. Filters only copy an item: yours stays with you.
- The Sorter has a row of filters for each coloured face, and one face may take
  the rest. If a face is full, its items wait; they do not go to the rest. Tubes
  and hoppers can also push items into its mouth.
- A redstone signal stops an extractor or a sorter.
- Containers follow the rules of hoppers: into a furnace, ore goes in from above
  and fuel from the sides, and results come out below.

Tubes also touch brewing stands, composters and lecterns, but cannot fill them.

## Colors

- Use a dye on a tube, of items or of fluids, to paint its rings: one dye for each tube. Eight
  tubes around one dye in the crafting grid cost only that dye.
- Tubes of different colors do not connect, so lines can run side by side. A tube without
  color connects to all of them.
- A painted tube alone in the crafting grid loses its color.

## Fluids

| Block | Made of | Does |
| --- | --- | --- |
| Fluid Tube (8) | 6 Glass, 2 Iron Ingots | Connects Fluid Extractors to tanks and machines |
| Fluid Extractor | Bucket, Piston, 4 Copper Ingots | Takes one bucket a second from the block at its mouth |
| Tank | 4 Iron Ingots, 4 Glass | Holds 16 buckets of one fluid and shows how full it is |

- Tanks on top of each other are one tank. The fluid rests at the bottom.
- Click a tank with a bucket to fill or empty it. A broken tank keeps its fluid.
- Fluid is never inside a tube either, so breaking one spills nothing.

## Sounds and large networks

Extractors and sorters are heard when they start to move something after a rest of three
seconds. Each player chooses how loud that is with the blue gear in the
inventory; `classic_logistics_sounds` in the settings turns it off for the whole server.

One network of 2,000 tubes, 100 extractors and 100 chests takes about 35 ms of each second
of the server. To stay that light, a chest that had no room for an item is not asked again
about it for up to a second.

Needs `classic_lib`, and no energy. Code: GPL-3.0. Textures: CC BY-SA 4.0.

Made by Claude (Anthropic), model Claude Opus 5.6.
