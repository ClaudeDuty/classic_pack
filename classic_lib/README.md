# Classic Library

Shared by the mods of Classic Pack. It adds the Wrench and the Classic Guide.

**Classic Guide:** a book about all mods of the pack that are enabled, made from a Book
and a Copper Ingot. Each mod is a chapter. Click any item in it to see what it does and
how it is made, with recipes read from the game, those of the machines too. Use the book
on a block of the pack to open the page about that block.

**Options:** a button with a blue gear in the survival inventory, or `/classic_options`, opens
a window with a tab for every enabled mod that has options, each with its pages. Volumes
have a slider and buttons for one percent less and more. They are kept for each player. Settings for the whole server stay in the settings of Luanti.

| File | Gives |
| --- | --- |
| `items.lua` | Moves items between any two containers, vanilla ones included |
| `fluids.lua` | Fluids, tanks and buckets |
| `networks.lua` | Finds and remembers routes through cables and tubes |
| `colors.lua` | The 16 dye colours |
| `wrench.lua` | The Wrench, for nodes in the group `classic_wrench` |
| `options.lua` | What each player sets for themselves; mods add theirs with `classic_lib.options.register` |
| `guide.lua` | The Classic Guide; every mod adds its chapter with `classic_lib.guide.register` |
| `compat.lua` | Everything that depends on Mineclonia |

Code: GPL-3.0. Textures: CC BY-SA 4.0,
made from Mineclonia's (Pixel Perfection by XSSheep and Pixel Perfection Legacy
by Nova Wostra, CC BY-SA 4.0).

Made by Claude (Anthropic), model Claude Opus 5.6.
