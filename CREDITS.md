# Credits

## Made by Claude

This pack was made by [Claude](https://claude.com), the AI of Anthropic, with the model
**Claude Opus 5.6** in Claude Code: the code, the textures, the models, the sounds, the texts
in the game and this documentation. Pictures and sounds were not made by an image or sound
generator: Claude wrote programs that change Mineclonia's files or draw new ones.

A person directed the work, played it and chose what stayed, and drew two sprites: the
Electronic Circuit and the Advanced Circuit.

## Made for Mineclonia

The pack needs [Mineclonia](https://codeberg.org/mineclonia/mineclonia) and builds on it: it
uses the functions of its mods, and most textures and sounds and some models start from its
files, as listed below. Thanks to everyone who made that game. Mineclonia's authors have no
part in this pack; please do not report its bugs to them.

The ideas come from the classic technology, transport and storage mods of other block games.
No code, art or sound of those was used.

## Licences

| What | Licence |
| --- | --- |
| Code: every `.lua` and `.conf` file | GPL-3.0-only |
| Model of the Linked Chest: `ender_links_chest.b3d`, `ender_links_chest.obj`, and its pictures, `ender_links_chest_item*.png` | GPL-3.0-only |
| All other textures, models, sounds and tree shapes (`.mts`) | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) |

`LICENSE` says the same and has the text of the GPL.

## Textures

`TEXTURES.md` lists all textures, one by one: the files of Mineclonia that each starts from, and the author of
each of those files.

Two are exact copies:

| File | Same as, in Mineclonia | Author | Licence |
| --- | --- | --- | --- |
| `classic_industry_gold_cable.png` | `default_gold_block.png` of `mcl_core` | XSSheep, [Pixel Perfection](https://www.planetminecraft.com/texture_pack/131pixel-perfection/), in Mineclonia since commit [e65029394f](https://codeberg.org/mineclonia/mineclonia/commit/e65029394f) | CC BY-SA 4.0 |
| `classic_industry_copper_cable.png` | `mcl_copper_block.png` of `mcl_copper` | NO11, who made that mod and added the picture in commit [8c7a8a61d2](https://codeberg.org/mineclonia/mineclonia/commit/8c7a8a61d2). It names no source of its own, so Mineclonia's `LEGAL.md` applies: based on Pixel Perfection by XSSheep and [Pixel Perfection Legacy](https://www.curseforge.com/minecraft/texture-packs/pixel-perfection-legacy) by Nova Wostra | CC BY-SA 4.0 |

Most others are changed versions of Mineclonia's: recoloured, cut, combined and drawn over. Those go back to the
same two texture packs, both CC BY-SA 4.0, with changes and additions by the people named in `TEXTURES.md`.

The README of `mcl_core` still names "Faithful 1.11" as the source of its textures. That is out of date: Mineclonia
replaced them with Pixel Perfection in July 2017 (commits
[e65029394f](https://codeberg.org/mineclonia/mineclonia/commit/e65029394f),
[7b43f4a33b](https://codeberg.org/mineclonia/mineclonia/commit/7b43f4a33b) and
[ba0d15608e](https://codeberg.org/mineclonia/mineclonia/commit/ba0d15608e)). We followed the history of every file
that we use: each was replaced then or added later.

## Models

| File | Starts from | Author | Licence |
| --- | --- | --- | --- |
| `ender_links_chest.obj` | `mcl_chests_chest.obj` of `mcl_chests` in Mineclonia, with three buttons added | 22i. Mineclonia's file says that it was exported from `chest.small.facedir.blend`, which is in 22i's [minecraft-voxel-blender-models](https://github.com/22i/minecraft-voxel-blender-models) (GPL-3.0) | GPL-3.0-only |
| `ender_links_chest.b3d` | `mcl_chests_chest.b3d` of `mcl_chests` in Mineclonia, with three buttons added | 22i for the shape, which is that of the `.obj`. Lizzy Fleckenstein added both files to the game, this one with the lid that opens, in commit [ea938237d5](https://codeberg.org/mineclonia/mineclonia/commit/ea938237d5) ("Animated Chests"); epCode changed it in [6c6e21b63e](https://codeberg.org/mineclonia/mineclonia/commit/6c6e21b63e) | GPL-3.0-only |
| `ender_links_tank.obj`, `classic_lib_tank_0.obj` to `classic_lib_tank_16.obj` | nothing: made for this pack | Classic Pack | CC BY-SA 4.0 |

The buttons were added by Classic Pack in December 2026.

## Sounds

The eleven sounds of the machines are made out of recordings that come with Mineclonia: cut, slowed down, filtered,
looped and mixed with tones of our own. All eleven are licensed CC BY-SA 4.0. The letters point to the table below.

| Finished sound, in `classic_industry/sounds/` | Made from these files of Mineclonia | Licence of the result |
| --- | --- | --- |
| `classic_industry_compressor.ogg` | `default_place_node_metal.1`, `.2` (H); `default_dug_metal.1` (I); `weather_rain` (B) | CC BY-SA 4.0 |
| `classic_industry_electric_furnace.ogg` | `fire_fire.1` (A) | CC BY-SA 4.0 |
| `classic_industry_extractor.ogg` | `default_water_footstep.1` to `.3` (C); `weather_rain` (B) | CC BY-SA 4.0 |
| `classic_industry_generator.ogg` | `fire_fire.2` (A); `weather_rain` (B) | CC BY-SA 4.0 |
| `classic_industry_geothermal_generator.ogg` | `drippingwater_lavadrip.1` to `.3` (F); `fire_fire.3` (A) | CC BY-SA 4.0 |
| `classic_industry_macerator.ogg` | `default_gravel_dug.1` to `.3`, `default_gravel_dig.1`, `.2` (G) | CC BY-SA 4.0 |
| `classic_industry_pump.ogg` | `default_dug_metal.2` (I); `default_wood_footstep.1`, `.2` (E); `drippingwater_drip.1` to `.3` (F); `default_water_footstep.1` to `.3` (C) | CC BY-SA 4.0 |
| `classic_industry_reactor.ogg` | `default_dig_snappy` (K); `weather_rain` (B) | CC BY-SA 4.0 |
| `classic_industry_recycler.ogg` | `default_metal_footstep.1`, `.3` (J); `default_place_node_metal.2` (H); `default_gravel_dug.1` to `.3`, `default_gravel_dig.1`, `.2` (G); `default_dig_metal` (D) | CC BY-SA 4.0 |
| `classic_industry_water_mill.ogg` | `default_water_footstep.1` to `.3` (C); `default_wood_footstep.1`, `.2` (E); `weather_rain` (B) | CC BY-SA 4.0 |
| `classic_industry_wind_mill.ogg` | `weather_rain` (B) | CC BY-SA 4.0 |

| | Files of Mineclonia | Recording and author | Licence of the recording |
| --- | --- | --- | --- |
| A | `fire_fire` | ["Fire_Forest_Inferno.aif"](https://freesound.org/people/Dynamicell/sounds/17548/) by Dynamicell | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| B | `weather_rain` | ["Rain.wav"](https://freesound.org/people/inchadney/sounds/58835/) by inchadney | CC BY 4.0; the cut in Mineclonia: [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) |
| C | `default_water_footstep` | Pack ["water splash"](https://freesound.org/people/AGFX/packs/1253/) by AGFX | CC BY 4.0 |
| D | `default_dig_metal` | ["Metal Rumble.wav"](https://freesound.org/people/yadronoff/sounds/320397/) by yadronoff | CC BY 4.0 |
| E | `default_wood_footstep` | Mito551, made for Minetest | CC BY-SA 3.0 |
| F | `drippingwater_drip`, `drippingwater_lavadrip` | The "dripping water" mod by kddekadenz | [CC0](https://creativecommons.org/publicdomain/zero/1.0/) |
| G | `default_gravel_dig`, `default_gravel_dug` | ["Gravel Impacts and Falls.wav"](https://freesound.org/people/lolamadeus/sounds/179341/) by lolamadeus | CC0 |
| H | `default_place_node_metal` | ["Wood and Metal Sound Effects: Volume 2"](https://opengameart.org/content/wood-and-metal-sound-effects-volume-2) by Ogrebane | CC0 |
| I | `default_dug_metal` | Iwan Gabovitch ([qubodup](https://opengameart.org/users/qubodup)) | CC0 |
| J | `default_metal_footstep` | ["Metal Footsteps"](https://freesound.org/people/mypantsfelldown/sounds/398937/) by mypantsfelldown, now SoftDistortionFX | CC0 |
| K | `default_dig_snappy` | ["mowing with a scythe"](https://freesound.org/people/blukotek/sounds/251660/) by blukotek | CC0 |

For A, B, C, D, G, H, J and K the licence is the one on the page of the recording, read on 28 December 2026.
Mineclonia's own notes give version 3.0 for A, C and D. For E, F and I the licence is the one in Mineclonia's
notes, `mods/CORE/mcl_sounds/README.txt` and `mods/ENTITIES/mcl_dripping/README.md`.

All other sounds in the game are Mineclonia's own, played as they are. They are not part of this pack.
