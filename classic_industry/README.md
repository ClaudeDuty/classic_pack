# Classic Industry

Classic electric machines for Mineclonia. So far: materials, low to high voltage,
generators, the first five machines and the Nuclear Reactor.

## Getting started

1. Mine tin (stone pickaxe, y -60 to 40) and copper. Uranium, the fuel of
   the Nuclear Reactor, is there too, deep down.
2. Find a Rubber Tree in a forest or swamp. Use a Treetap on a yellow spot to get
   Sticky Resin, and smelt it into Rubber. The spot fills up again.
3. Smelt iron ingots a second time into Refined Iron, for Machine Blocks.
4. Build a Generator, feed it any furnace fuel except lava, and join it to a
   BatBox with cables.

## Energy

- Energy travels in packets of EU. Every cable has a limit, and a stronger packet
  melts it: a Generator already melts Tin Cable.
- Cables lose energy with distance, so keep a Generator close to its BatBox.
- Bare Copper Cable hurts whoever comes too close while it is in use. Put Rubber
  on it, or wear Rubber Boots.
- A BatBox sends energy out of the face with the dot and takes it through the
  others. Turn it with the Wrench.
- The Wrench, used while sneaking, takes a machine with its energy. A pickaxe
  gives back only the Machine Block of a Generator.
- Hoppers put fuel in from above and batteries from the sides, and take finished
  batteries out from below.

## Voltages

A block that gets a stronger packet than it can take blows up, and a cable melts.

| | Packets up to | Cables | Storage |
| --- | --- | --- | --- |
| LV | 32 EU | Copper; Tin only up to 5 EU | BatBox, 40,000 EU |
| MV | 128 EU | Gold | CESU, 300,000 EU; MFE, 600,000 EU |
| HV | 512 EU | Glass Fibre, HV Cable | MFSU, 10,000,000 EU |
| | 2,048 EU | HV Cable | |

- High voltage loses the least over a distance: after 100 blocks of the best
  cable, 84% of an HV packet arrives, 69% of an MV one and 38% of an LV one.
- A **transformer** turns one strong packet into four weaker ones. The front, with the
  big ring, is the strong side. With a redstone signal it works the other way round.
- A **Transformer Upgrade** lets a machine take the next voltage.

## Generators

| Generator | EU per tick | Runs on |
| --- | --- | --- |
| Generator | 10 | Furnace fuel except lava |
| Geothermal Generator | 20 | Lava, from buckets, cells or Fluid Tubes |
| Water Mill | up to 0.26, or 1 | Water blocks around it, or water poured in |
| Wind Mill | up to 5 | Wind: best 100 blocks above the sea, with nothing around it |
| Solar Panel | 1 | Sunlight, under an open sky without rain |
| Nuclear Reactor | 10 to 480 and more | Uranium Cells |

## Machines

| Machine | EU per tick | EU each | Does |
| --- | --- | --- | --- |
| Macerator | 2 | 800 | Ore or raw metal into 2 dusts; ingots and coal into 1 |
| Extractor | 2 | 800 | Sticky Resin into 3 Rubber, Water Cell into Coolant Cell |
| Compressor | 2 | 800 | Mixed Metal Ingot into Advanced Alloy, Carbon Mesh into Carbon Plate |
| Electric Furnace | 3 | 390 | Everything a furnace smelts |
| Recycler | 1 | 45 | Anything into Scrap, one time out of eight |
| Pump | 1 | 80 | A source of water or lava into its tank |

- Items go in from above, batteries from the sides, results come out below. So a
  hopper over a Macerator, one between it and an Electric Furnace, and one below
  turn every ore into two ingots.
- They take up to 32 EU per packet. More blows them up.
- A **Pump** empties the lake that touches any of its faces, up to 16 blocks away and
  from the far end, one bucket in 4 seconds. Water that comes back by itself never runs
  out. It hands everything on to the machines, tanks and Fluid Tubes that touch it.
- All but the Pump have two upgrade slots. An **Overclocker Upgrade** makes it faster for more
  energy: two of them double the speed for about 25% more EU. An **Energy Storage
  Upgrade** adds room for 10,000 EU. Up to four of each fit in one slot, but only two
  Transformer Upgrades.
- Nine Scrap make a Scrap Box, with a surprise inside.
- Use an Empty Cell on water to fill it.
- The recipe book of the game lists what the machines make.

### Sounds

Machines, the Pump, generators and the reactor are heard while they work. Each player hears
at most two of a kind and six in all, the nearest ones, so a large workshop does not roar.
Solar Panels, storage blocks and transformers are silent. Each player
chooses how loud they are, all together and each kind, with the blue gear in the inventory. `classic_industry_machine_volume`
in the settings does so for the whole server; 0 turns them off.

## Teleporter

Takes you to another Teleporter, also in the Nether and the End.

- It only leads to those it is linked to. Use a **Teleport Linker** on one and then on
  another: now they are linked, there and back. One Teleporter can have many links, and
  Unlink in its window undoes one.
- Stand on it, open its window, choose where to go and press Travel, or click twice.
- A journey takes 10,000 EU and 50 for each block, but never more than 50,000 EU. The
  Teleporter you leave pays; the other needs no energy. It holds 100,000 EU and takes
  packets of up to 512 EU. It lights up when it has enough for a short journey.
- Everybody can use every Teleporter. Give each a name with Rename.
- The two blocks above the other one have to be free.

## Nuclear Reactor

The Compressor turns uranium into Refined Uranium; with an Empty Cell it makes a
Uranium Cell. The core of the reactor has 5x4 slots, and what matters is which
pieces lie side by side. Heat stays in its slot and flows to the ones next to it.

| Piece | Does |
| --- | --- |
| Uranium Cell | 10 EU per tick, and 10 more for each Uranium Cell beside it, but heat grows faster. Lasts 10,000 seconds |
| Block of Copper | Carries heat from slot to slot, best towards the walls |
| Packed Ice | Takes heat away until it has melted |
| Coolant Cell | Takes more, for longer, and leaves an Empty Cell |

What counts is the hottest Uranium Cell:

| Heat | |
| --- | --- |
| 600 to 799 | The green band: 50% more energy |
| 800 | Alarm. The safety lock turns the reactor off; it can be switched off |
| 900 | Radiation hurts everyone within three blocks |
| 1,000 | Meltdown: a big explosion |

- **Around it**, in the 3x3x3 cube: every block of water cools the walls. A block of
  copper that touches the reactor and has water beside it makes Packed Ice last 25%
  longer.
- **Cables** at any face take the energy, up to 512 EU per packet, so check what
  yours can take. Energy without a way out is lost.
- **Tubes and hoppers** at any face replace pieces that ran out, each slot with the
  same piece as before, and take Empty Cells out.
- A **redstone signal** stops it. The Wrench takes it out, but its heat goes along.

Some cores that stay stable, row by row. U is uranium, C copper, I ice, K a Coolant
Cell. The last one needs no water; the others want it all around.

| Core | EU per tick | Heat |
| --- | --- | --- |
| `CCCCC CUUUC CCCCC CCCCC` | 70 | 493 |
| `ICCCI CUUCI CUUCI ICCCI` | 180 | 668 |
| `UUCUU CCUCC CCUCC UUCUU` | 300 | 643 |
| `UUUUU IICII IICII UUUUU` | 390 | 767 |
| `UUKUU UKCKU UKCKU UUKUU` | 480 | 771 |
| `IIUII UIUIU UIUIU IIUII` | 270 | 646 |

### Safety

- The **Hazmat Suit** is a helmet, a suit, leggings and the Rubber Boots. Each piece
  takes a quarter of the radiation, so all four stop it. A piece lasts ten minutes
  close to a hot reactor.
- **Rubber Boots** also keep the current of bare cables away and take half of a fall.
- One layer of **Reinforced Stone** or **Reinforced Glass** holds back a meltdown.
  They need an iron pickaxe.

### Electric tools

They hold energy, never break, and stop when they are empty. Charge them in a
Generator, in a storage block of their voltage, or from a BatPack.

- **Mining Drill** and **Diamond Drill**: pickaxe and shovel in one, as good as iron
  and diamond, and faster.
- **Chainsaw**: wood, leaves and monsters.
- **Electric Treetap** and **Electric Wrench**.
- **BatPack**: worn on the back, it pays for the tool in your hand and fills it up.

What is crafted from charged items keeps their charge.

### Jetpacks

Hold jump to rise, let go to fall. Press jump twice to stay in the air; there, jump
goes up and sneak goes down. Press it twice again, or land, to turn it off. Each
jetpack is made out of the last one. A fall does not hurt while the jetpack is on, so
turning it on just above the ground saves you. Holding sneak as you land does the same
with the jetpack off, as long as it has charge. Otherwise falls hurt as usual.

| Jetpack | Charge | What it adds |
| --- | --- | --- |
| Electric Jetpack | 30,000 EU, LV | Flight |
| Advanced Jetpack | 200,000 EU, MV | Faster, and almost seven times the charge |
| Turbo Jetpack | 1,000,000 EU, HV | A boost when you sprint, armor like iron |
| Gravity Jetpack | 4,000,000 EU, HV | Silent, the fastest, armor like diamond, feeds the tool in your hand |

### NanoSuit and Nano Saber

The **NanoSuit** takes 80% of every blow with all four pieces, and pays 500 EU for
each half heart instead of wearing out. A piece holds 100,000 EU, needs MV, and
protects from nothing once it is empty. By itself it does not help against falls.

Craft the **Nano Chestplate** together with any jetpack to join them: it then flies
like that jetpack, and both share one charge. Later only a better jetpack fits, and
the one inside is lost.

The **Nano Saber** holds 160,000 EU. Use it to turn it on and off; with a shield in
the other hand, sneak and use. On, it has 16 damage and uses 200 EU a second while
you hold it. Off, it has 4.

### Mining Laser, scanners and goggles

The **Mining Laser** holds 200,000 EU and needs MV. Punch to shoot; use changes the
mode, or sneak and use with a shield in the other hand.

| Mode | EU a shot | Reach | What it does |
| --- | --- | --- | --- |
| Short | 500 | 8 blocks | Goes through 5 stones in a row |
| Long | 2,000 | 40 blocks | Goes through 16 stones in a row |
| Explosive | 5,000 | 40 blocks | Blows up what it hits; every block drops |

Harder blocks use up the beam sooner. It stops at obsidian, at blocks that hold
items and in protected areas. It drops what a diamond pickaxe would, and hurts
creatures for 8.

- **OD Scanner** (LV): counts the ores up to 5 blocks away, for 50 EU.
- **OV Scanner** (MV): lists every kind of ore up to 8 blocks away, for 250 EU.
- **Night Vision Goggles** (MV): while you wear them, caves and nights look like day,
  only for you, for 40 EU a second. They need Luanti 5.18.

Settings are listed in `settingtypes.txt`, balance in `logic/balance.lua`.
Needs `classic_lib`. Code: GPL-3.0. Textures: CC BY-SA 4.0,
made from Mineclonia's (Pixel Perfection by XSSheep and Pixel Perfection Legacy
by Nova Wostra, CC BY-SA 4.0).

Made by Claude (Anthropic), model Claude Opus 5.6.
