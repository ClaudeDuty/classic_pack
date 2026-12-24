# Classic Storage

Bigger chests, each taking a single block, and disks with a searchable list of
everything you own.

## Chests

| Chest | Slots | Made of |
| --- | --- | --- |
| Bronze | 45 | Chest, 8 Bronze Ingots |
| Iron | 54 | Bronze Chest, 8 Iron Ingots |
| Gold | 81 | Iron Chest, 8 Gold Ingots |
| Diamond | 108 | Gold Chest, 4 Diamonds, 4 Glass |
| Obsidian | 108 | Diamond Chest, 8 Obsidian; survives explosions |

An **Upgrade Kit** costs the same materials around a plank instead of a chest.
Use it on a placed chest of the level before: the contents stay inside. Take a
double chest apart first.

Without Classic Industry there is no bronze, so Copper Ingots take its place.

Hoppers and the tubes of Classic Logistics work with every chest. Comparators do
not: Mineclonia only lets them measure its own containers.

## Disks

| Item | Made of |
| --- | --- |
| 1k Disk, 1,024 items | 4 Nether Quartz, 4 Redstone, 1 Gold Ingot |
| 4k Disk, 4,096 items | 3 1k Disks, 4 Glowstone Dust, 2 Diamonds |
| 16k Disk, 16,384 items | 3 4k Disks, 4 Popped Chorus Fruit, 2 Diamonds |
| 64k Disk, 65,536 items | 3 16k Disks, 4 Diamonds, 2 Shulker Shells |
| Disk Drive, for 8 disks | 4 Iron Ingots, 2 Nether Quartz, 2 Ender Pearls, Block of Redstone |
| Storage Terminal | 4 Iron Ingots, 3 Glass, Nether Quartz, Ender Pearl |
| Crafting Terminal | Storage Terminal, Crafting Table, 2 Popped Chorus Fruit |
| Storage Port | Hopper, 2 Iron Ingots, 2 Nether Quartz |
| Storage Cable (8) | 6 Glass, 2 Redstone, Nether Quartz |
| Portable Terminal | Storage Terminal, 2 Shulker Shells, Eye of Ender |

- Drives and terminals that touch, or are joined by cable, are one system. It needs
  no energy and no controller.
- Disks take anything that stacks, of any number of kinds. Tools, armor and items
  with a name belong in a chest. With many kinds of items a disk beats a chest: a
  1k Disk holds more than a Chest from about 20 kinds on.
- A disk keeps everything on it when you take it out. Its light in the drive is blue
  when empty, green in use and red when full; it is off if another disk with the
  same number is already in use.
- Used disks crafted into a bigger one hand over what they had.
- Disks survive fire, lava and explosions and do not vanish on the ground. One lost
  in the void can be made again with `/storage_disk <number>`, which needs the
  `server` privilege.

**Crafting Terminal:** a Storage Terminal with a crafting grid beside the list. What
you use up is replaced from the disks, so one torch in the grid makes as many as you
like. Its button for the recipe book leads back: pick a recipe there and press
**Craft from storage** to lay it out with what is on the disks and in your
inventory. What is left in the grid returns to the disks when you close the window.

**Storage Port:** the way in and out for hoppers and tubes. It stores everything that
fits on a disk, but only hands out the items shown in its filter. With an empty
filter nothing leaves, so a tube cannot drain the system by accident.

**Portable Terminal:** use it on a terminal to link it, then anywhere else to open
that system. Distance does not matter, but the area of the terminal has to
be loaded, by a player nearby or by a chunk loader. It has no crafting grid.

Needs `classic_lib`. Code: GPL-3.0. Textures: CC BY-SA 4.0.

Made by Claude (Anthropic), model Claude Opus 5.6.
