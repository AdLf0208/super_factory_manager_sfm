# `assets/` + `data/` — what is carried and what is written

The package root is the mod root (SDK format). The content tree was carried from the ATM10 jar
`ports/_shared/licence-cache/Super Factory Manager (SFM)-MC1.21.1-4.34.0.jar` (MPL-2.0, read from
`META-INF/neoforge.mods.toml`) and upgraded to the 26.3 data/resource formats; the 0.2.4 slice added
the disk and label-gun items, 0.2.19 added the water tank, 0.2.20 its recipe and advancement,
0.2.21 the six-block cable family with its recipes and advancements, 0.2.22 the six cable
facades with their loot tables and block declarations, 0.2.23 the buffer with its
blockstate, six models, six textures, item model and loot table, and 0.2.24 the
network tool item with its model, texture and item declaration, and 0.2.25 the
network tool's recipe and advancement, 0.2.26 the disk's recipe and advancement, and
0.2.27 the printing press, the form and experience items, their recipes and advancements
and the three press copy recipes. 176 files: 95 under
`assets/sfm/`, 81 under `data/`. The 0.2.5 to 0.2.18 slices changed no content file (they are code
and harness work).

## Carried from the jar (re-shaped to 26.3 where the format moved)

| File | Note |
|---|---|
| `assets/sfm/blockstates/{cable,manager,water_tank}.json` | the jar's blockstates (the tank's `in_water` state is a declared own state property) |
| `assets/sfm/blockstates/buffer.json` | the jar's blockstate: one model per `resource` value (a declared own state property) |
| `assets/sfm/blockstates/{fancy_cable,tough_cable,tough_fancy_cable,tunnelled_cable,tunnelled_fancy_cable}.json` | the jar's blockstates; the three fancy ones are multiparts on the six connection booleans |
| `assets/sfm/blockstates/{cable,fancy_cable,tough_cable,tough_fancy_cable,tunnelled_cable,tunnelled_fancy_cable}_facade.json` | the jar's facade blockstates: the cable's own model (the painted block is a client model wrapper, not carried) |
| `assets/sfm/models/block/{cable,manager,water_tank_active,water_tank_inactive}.json` | the jar's block models |
| `assets/sfm/models/block/buffer_{item,fluid,energy,chemical,redstone,unknown}.json` | the jar's six buffer models (one `cube_all` per resource) |
| `assets/sfm/models/block/{fancy_cable_core,fancy_cable_connection,tough_cable,tough_fancy_cable_core,tough_fancy_cable_connection,tunnelled_cable,tunnelled_fancy_cable_core,tunnelled_fancy_cable_connection}.json` | the jar's cable models |
| `assets/sfm/models/item/{cable,manager,disk,labelgun,water_tank}.json` | the jar's item models (`item/generated` for the two items) |
| `assets/sfm/models/item/network_tool.json` | the jar's item model (`item/generated`) |
| `assets/sfm/models/item/buffer.json` | the jar's buffer item model (its `buffer_item` block model) |
| `assets/sfm/models/item/{fancy_cable,tough_cable,tough_fancy_cable,tunnelled_cable,tunnelled_fancy_cable}.json` | the jar's cable item models |
| `assets/sfm/textures/block/{cable,manager_bot,manager_side,manager_top,water_intake_inactive}.png` + `manager_side.png.mcmeta` | the jar's block textures |
| `assets/sfm/textures/block/buffer_{item,fluid,energy,chemical,redstone,unknown}.png` | the jar's six buffer textures |
| `assets/sfm/textures/block/{fancy_cable,tough_cable,tough_fancy_cable,tunnelled_cable,tunnelled_fancy_cable}.png` | the jar's cable textures |
| `assets/sfm/textures/item/{disk,labelgun}.png` | the jar's item textures |
| `assets/sfm/textures/item/network_tool.png` | the jar's item texture |
| `assets/sfm/lang/en_us.json` | the jar's lang keys |
| `data/sfm/loot_table/blocks/{cable,manager,water_tank}.json` | upgraded: 1.21.1 pool `conditions` list → one 26.3 `condition` object, no `bonus_rolls`, `"rolls": 1` |
| `data/sfm/loot_table/blocks/buffer.json` | the same upgrade |
| `data/sfm/loot_table/blocks/{fancy_cable,tough_cable,tough_fancy_cable,tunnelled_cable,tunnelled_fancy_cable}.json` | the same upgrade |
| `data/sfm/loot_table/blocks/{cable,fancy_cable,tough_cable,tough_fancy_cable,tunnelled_cable,tunnelled_fancy_cable}_facade.json` | the same upgrade; each drops its cable |
| `data/sfm/recipe/{cable,manager,water_tank}.json` | upgraded: `{"item": …}`/`{"tag": …}` ingredients → `"minecraft:…"`/`"#c:…"` |
| `data/sfm/recipe/network_tool.json` | the same upgrade: `#minecraft:signs` is a real 26.3 item tag (13 sign items), so it is kept as `#minecraft:signs` |
| `data/sfm/recipe/disk.json` | the same upgrade; `c:dyes/{red,green,blue}` → `minecraft:{red,green,blue}_dye` (26.3 ships no `c:` tags), the rest is vanilla items |
| `data/sfm/recipe/{fancy_cable,fancy_to_cable,tough_cable,tough_to_cable}.json` | the same upgrade |
| `data/sfm/recipe/{tough_cable_horizontal,tough_cable_vertical,tough_fancy_cable_horizontal,tunnelled_cable_horizontal,tunnelled_cable_vertical,tunnelled_fancy_cable_horizontal,tunnelled_fancy_cable_vertical}.json` | the jar's recipes that upstream put in the `minecraft` namespace; the registry refuses a mod's files there, so they are `sfm:` ids here (a recorded deviation); `c:fences` → `#minecraft:fences` |
| `data/sfm/advancement/recipes/misc/water_tank.json` | upgraded: the 1.21.1 `recipe_unlocked` condition key `recipe` → 26.3's `recipes` (a string); the rest (parent, criteria, requirements, rewards) is the jar's |
| `data/sfm/advancement/recipes/misc/network_tool.json` | the same upgrade (`recipe` → `recipes`); its `inventory_changed` criterion names the redstone lamp |
| `data/sfm/advancement/recipes/misc/disk.json` | the same upgrade; its `inventory_changed` criterion names redstone |
| `data/sfm/advancement/recipes/misc/{cable,fancy_cable,fancy_to_cable,tough_cable,tough_to_cable}.json` and `data/sfm/advancement/recipes/misc/{tough_cable_horizontal,tough_cable_vertical,tough_fancy_cable_horizontal,tunnelled_cable_horizontal,tunnelled_cable_vertical,tunnelled_fancy_cable_horizontal,tunnelled_fancy_cable_vertical}.json` | the same upgrade; `#c:chests` → `minecraft:chest`, `#c:fences` → `#minecraft:fences`; the seven upstream filed under `minecraft` are `sfm:` here |

## Written here (decisions, not upstream files)

| File | What and why |
|---|---|
| `data/sfm/horizon/block/{cable,manager,water_tank}.json` | the template declarations (block class + state properties + hardness/sounds from `ManagerBlock`/`CableBlock`/`WaterTankBlock`: `destroyTime(2)`/`(1)`/`(2)`, `SoundType.METAL`/`WOOD`) |
| `data/sfm/horizon/block/buffer.json` | the stone template with the jar's properties (`destroyTime(1.5)`, `SoundType.METAL`) and its own `resource` enum state (item/fluid/energy/chemical/redstone/unknown, default unknown at placement) |
| `data/sfm/horizon/block/{fancy_cable,tough_fancy_cable,tunnelled_fancy_cable}.json` | `minecraft:chorus_plant` (the pin's connecting block) with `connects_to: #sfm:cable_connects` and `thickness: 6`; the jar's hardness (1 / 5 / 1), the tough one's tool and blast resistance |
| `data/sfm/horizon/block/{tough_cable,tunnelled_cable}.json` | the stone template with the jar's properties (10 s / 1200 blast resistance and a tool for the tough one) |
| `data/sfm/horizon/block/*_facade.json` | the six facades: their cable's template and properties, a `facade_transparency` own state (opaque/translucent, the fancy ones default translucent), no item, pick-block gives the cable |
| `data/sfm/tags/block/cable_connects.json` | the family, the facades and the manager, for the fancy cables' connections (upstream connects to any capability block; a block tag cannot say that) |
| `data/sfm/horizon/item/{disk,labelgun}.json` | the two items' template declarations (stick template; the gun one stack) |
| `data/sfm/horizon/item/network_tool.json` | the tool's template declaration (stick template; one stack, as upstream's `stacksTo(1)`) |
| `data/sfm/horizon/creative_tab/sfm.json` | upstream's own item group |
| `data/minecraft/tags/block/mineable/pickaxe.json` | every block is pickaxe-mineable |
| `assets/sfm/items/{cable,manager,disk,labelgun,water_tank}.json` | 26.3's item model definitions pointing at `sfm:item/…` |
| `assets/sfm/items/network_tool.json` | the same for the network tool |
| `assets/sfm/items/buffer.json` | the same for the buffer |
| `assets/sfm/items/{fancy_cable,tough_cable,tough_fancy_cable,tunnelled_cable,tunnelled_fancy_cable}.json` | the same for the cable family |
| `assets/sfm/{blockstates,models/block}/printing_press.json`, `assets/sfm/models/item/{printing_press,form_base,xp_goop,xp_shard}.json`, `assets/sfm/textures/block/printing_press_{base,top}.png`, `assets/sfm/textures/item/{form,xp_goop,xp_shard}.png` | the jar's press block and item models and textures; the block model drops its `format_version`/`credit` like every other carried model |
| `assets/sfm/items/{printing_press,form,xp_goop,xp_shard}.json` | 26.3's item model definitions for the new items |
| `data/sfm/loot_table/blocks/printing_press.json` | upgraded like the others (one 26.3 `condition`, no `bonus_rolls`, `"rolls": 1`) |
| `data/sfm/recipe/{printing_press,xp_goop}.json` | upgraded: bare-string ingredients; `c:dyes/black` → `minecraft:black_dye` (26.3 ships no `c:` tags) |
| `data/sfm/recipe/{enchanted_book_copy,map_copy,written_book_copy}.json` | the jar's `sfm:printing_press` recipes; `#c:dyes/black` → `minecraft:black_dye` |
| `data/sfm/recipe/{program_copy,disk_reset}.json` | the jar's disk-copy press recipe and its `disk_reset` special crafting recipe; `disk_reset` moves from the jar's vanilla namespace to sfm's (the pin's package check refuses a mod's files in vanilla's), the serializer id `sfm:disk_reset` unchanged |
| `data/sfm/advancement/recipes/misc/{printing_press,xp_goop}.json` | upgraded like the others (`recipe` → `recipes`) |


## Deliberately not carried

- `pack.mcmeta` and the jar's `META-INF`: not content.
- The GUI textures and the data-driven program/disk screens: the manager/disk menu and the gun GUI
  are not ported (the function is served by `/sfm program` and `/sfm gun`; the harness drives
  commands, not those GUIs).
- The press's JEI textures (`gui/jei/printing_press.png`): a client recipe-viewer surface, not ported.
- The jar's `form.json` item model (`builtin/entity`, drawn by `FormItemRenderer`): the renderer is a
  client surface this pin does not expose, so the port's `form.json` parents `sfm:item/form_base` and
  a form shows its base model (recorded deviation).
- (the disk copy was carried in 0.2.28: `data/sfm/recipe/program_copy.json` is in the table above.)
