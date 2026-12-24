# sfm — Super Factory Manager 4.34.0 (Horizon port, slice 1) — 0.2.0 SDK package

**Format:** 0.2.0 is the flat SDK package (`horizon-mod.toml`, `src/lib.rs`, `src/support.rs`,
`src/runtime.rs`, `assets/`, `data/`); 0.1.0 was the retired `.hnmod`. See
[`## Migration to the SDK format`](#migration-to-the-sdk-format-020-2026-11-18) for the file map,
the hook table and the traps, and `../_shared/evidence/sfm/retired-hnmod-0.1.0/` for the retired tree.

**Class / tier:** campaign row says `content` / **`deep`** (`ports/ledger.csv`,
`ports/_shared/source-map/atm10-sources.csv`); this brief says `content` /
**`machines`**. The slice is machines-shaped — a block entity, item containers,
a tick and a language — and neither the engine nor the ledger row was re-tiered
here; the discrepancy is recorded for the orchestrator (§9).
**Licence:** **MPL-2.0**, read from the jar's
`META-INF/neoforge.mods.toml` (`license="Mozilla Public License Version 2.0"`);
the jar ships no LICENSE/NOTICE, so the upstream repository's `LICENSE.txt`
(MPL-2.0) is kept at `LICENSE` with `LICENSE-NOTICE.md` naming its source.
**Rank 0** in the campaign table (permissive family; still local-only until the
maintainer approves publishing). Jar evidence:
`ports/_shared/licence-cache/Super Factory Manager (SFM)-MC1.21.1-4.34.0.jar`.

## 1. The slice boundary

**In:** the Factory Manager and the plain inventory cable, the program text and
the label table (upstream keeps both on the program disk), a compiled SFML subset,
and the item movement one program tick makes over the manager's cable network.

- `NAME "…"`, `EVERY <n> TICKS|SECONDS DO … END` (`SECONDS` = 20 ticks, offset 0,
  `LOCAL` alignment), `INPUT`/`OUTPUT` with an optional quantity, `EACH`,
  `RETAIN n [EACH]`, a resource list (`stone`, `minecraft:redstone`, `*ingot*`),
  `EXCEPT …`, a label list (bare or quoted) and a `SIDE` list, and `FORGET`.
- Defaults as upstream: `INPUT` = take all / leave none, `OUTPUT` = accept all /
  no restraint.
- Movement: one whole stack quantum at a time, through
  `native_move_items` (never loses an item), with input retention per slot and
  output retention measured against what the target already holds.
- Reach: a label may sit anywhere, but the block must be a cable of the
  manager's network or touch one, as upstream's `isAdjacentToCable` insists.

**Out (gaps, §6):** the manager text editor and
screen, the printing press, fancy/tough/tunnelled cables and facades, buffers,
the water tank, the XP items, fluids/energy/chemicals/redstone as resources,
`IF`/`REDSTONE TRIGGER`, `EMPTY SLOTS IN`, slot ranges, `ROUND ROBIN`, quoted
regex patterns, `LEFT/RIGHT/FRONT/BACK` side resolution.

## 2. Upstream files read (behaviour, not code)

Repository `https://github.com/TeamDman/SuperFactoryManager`, tag
`4.34.0-1.21.1`, commit `f5366c79c823ff52712130e69dd9c8166c70bd14` (shallow
clone under `ports/_shared/upstream/sfm/`, deleted after `FINDINGS.md`):

- `ca/teamdman/sfm/common/blockentity/ManagerBlockEntity.java` — `serverTick`
  (`tick++` before the program tick, `random.nextInt()` on load, one disk slot),
  `State` (`NO_DISK`/`NO_PROGRAM`/`INVALID_PROGRAM`/`RUNNING`).
- `ca/teamdman/sfml/ast/{Program,TimerTrigger,Interval,InputStatement,
  OutputStatement,ResourceLimit,Limit,ResourceLimits,LabelAccess,Side}.java`.
- `ca/teamdman/sfml/ast/ASTBuilder.java` — the `SECONDS × 20`, default offset 0,
  `LOCAL` alignment, and the two default limits (`TAKE_ALL_LEAVE_NONE`,
  `ACCEPT_ALL_WITHOUT_RESTRAINT`).
- `ca/teamdman/sfm/common/program/{ProgramContext,SharedQuantitySharedRetention*,
  SharedQuantityExpandedRetention*,ExpandedQuantity*,LimitedInputSlot,
  LimitedOutputSlot}.java` — gather/retention/transfer accounting.
- `ca/teamdman/sfm/common/block_network/{CableNetwork,CableNetworkManager,
  ICableBlock}.java` and `ca/teamdman/sfm/common/capability/
  SFMBlockCapabilityDiscovery.java` — the network and the adjacent-cable rule.
- `ca/teamdman/sfm/common/item/{DiskItem,LabelGunItem}.java`,
  `ca/teamdman/sfm/common/label/LabelPositionHolder.java` — what the disk holds.
- `ca/teamdman/sfm/common/block/{ManagerBlock,CableBlock}.java`,
  `ca/teamdman/sfm/common/registry/registration/SFMBlocks.java` — block
  properties (manager `destroyTime(2)`, cable `destroyTime(1)`, both
  `SoundType.METAL`).
- `platform/minecraft/src/main/antlr/sfml/SFML.g4` — the grammar's line shape.
- The jar's `assets/sfm/template_programs/*.sfml` (18 programs: the language's
  own documentation) and `assets/sfm/blockstates|models|lang`, `data/sfm/*`.

Every number in `runtime.rs` names its source in a comment: `TICKS_PER_SECOND`
= 20 (`ASTBuilder` `ticks *= 20`), the timer predicate
`manager_tick % interval == 0` (`Interval.shouldTick`, `LOCAL`, offset 0), the
two default limits (`ASTBuilder:575–588`), block hardness/sounds (above).

## 3. How it runs

`runtime.rs` — pure: the parser, the timer predicate, the plan one trigger makes
(`plan(trigger, world) -> Vec<Move>`) and the trackers (shared/`EACH` quantity,
per-slot input retention, destination retention). No game types, 27 unit tests.

`support.rs` — glue: the manager's block entity (`Program` and `Labels` in its
saved compound), the tick at `level_tick_post` (the entity's own tick reverts
writes at this pin), the cable network walk, `native_container_slots` for every
labelled reachable container through each side, and `/sfm …`.

The tick: for each manager, `tick += 1`, compile (cached by a hash of the text),
for every trigger where `due(trigger, tick)`, build the snapshot, plan and run
the moves with `native_move_items(dimension, from, from_side, to, to_side,
Some(item), max)`.

`mixins/sfm/horizon-mixin.toml` — one module for the runtime, one for the glue,
and five `[[injection]]`s: `block_entity` (v1), `level_tick_post` (v1),
`register_commands` (v1), `perform_command` (v1), `content_root` (the AE2
embedded-content pattern).

## 4. Deviations (all deliberate)

1. **The program and the labels live on the manager, not on a disk.** Upstream
   keeps them in `sfm:disk`'s data components inside the manager's single slot;
   this slice has no disk item and no text editor, so the manager's own saved
   compound holds `Program` (string) and `Labels` (label → `"x, y, z"` list).
   The disk, label gun and screen are the deferred client half.
2. **`/sfm program <manager x y z> <program…>` replaces the editor GUI**, and
   `;` stands for a line break because a chat line cannot hold one (256 chars).
   `/sfm label <manager x y z> <block x y z> <name>` is the label gun's click;
   `/sfm unlabel`, `/sfm labels`, `/sfm show`, and `/sfm tick <manager> <n>`
   (harness control for the timer) complete it. Precedent:
   `/charginggadgets item`, `/ftbultimine shape`.
3. **The tick runs at `level_tick_post`, not in the block entity's own tick** —
   the pin reverts an entity's own writes there (`ARCHITECTURE.md` §3), and the
   manager must write nothing but its own program state. Same pattern as
   `moderndynamics`.
4. **The tick counter starts at 0 and is not saved**; upstream seeds it with
   `random.nextInt()` on load and saves nothing either, so the only difference
   is the phase of `EVERY n TICKS` after a chunk loads.
5. **Movement is per (container, face, item), not per slot.**
   `native_move_items` is the lossless helper (an item the target refuses stays),
   so `RETAIN` is honoured per container face for the item rather than per slot;
   for one stack per item per chest (the normal case) the two agree.
6. **Unqualified access uses each distinct set of slots once.** A chest reports
   the same 27 slots through every face (one move), a furnace reports input,
   fuel and output through different faces (three moves); upstream gathers every
   direction and relies on the empty-slot checks.
7. **A label set twice on one statement** gathers the slots twice, as upstream's
   `getLabelledPositions` does.
8. `EXCEPT` runs after the quantity/retention accounting has selected the slot,
   as upstream's trackers do (the exclusion list is a statement-level filter).
9. ~~`EACH` after `FROM`/`TO` (a tracker per block) is parsed and inert~~ —
   implemented in 0.2.3 (one tracker per block); the `EACH` on a
   quantity/retention was already implemented.
10. **Each due trigger is planned on its own.** Upstream ticks every due trigger
    of one program inside one `ProgramContext`, so an `INPUT` in one trigger can
    feed an `OUTPUT` in another; here each trigger gathers and moves its own
    items. A program whose triggers rely on each other (rare; every jar template
    keeps input and output in one trigger) behaves differently — recorded gap.
11. **The disk's payload is materialised, not stored on a stack.** Upstream keeps
    the program and the labels in `sfm:disk`'s data components in the manager's
    single slot; here the manager's saved compound keeps `Program`/`Labels` and a
    `Disk` marker, and the payload is written onto the disk item when it leaves
    (an empty-hand click or a break). The observable behaviour is the same: a
    disk takes the program along, and a fresh disk is the program's only home.
12. **The label gun's active label comes from `/sfm gun <name>`** (its GUI and
    keybinds are not ported), and a gun click on the manager pushes the gun's
    labels into the manager's table rather than onto the disk stack (same
    materialisation as 11). The gun's pull, contiguous, pick and clear modifiers
    are not ported.

## 5. Verification (evidence)

| Step | Command (all in a `build-slot.sh` lease) | Result |
|---|---|---|
| runtime red | `cargo test --offline` on the stubs | 0 passed, 27 failed, `not yet implemented: parse SFML` / `plan a program tick` — `_shared/evidence/sfm/runtime-tdd-red.txt` |
| runtime | `cargo test --offline` | **27 passed, 0 failed** |
| fmt / lint / lock | `cargo fmt --check`, `cargo clippy --all-targets --locked --offline -- -D warnings`, `cargo test --locked --offline` | clean, **27 passed** — `_shared/evidence/sfm/runtime-final.log` (`Cargo.lock` committed, 13 packages) |
| stage+check | `tools/ladder.sh check` | `cargo_exit 0`, 0 warnings — `_shared/evidence/sfm/ladder-check-final.log` |
| embedded test | `tools/ladder.sh test` | **27 passed**, 1240 filtered out, `cargo_exit 0` — `embedded-test-final.log` |
| build | `tools/ladder.sh build`, and the e2e's own rebuild of the final sources | `cargo_exit 0`, **0 warnings** (`horizon-build.log`, `e2e-embedded-final.log`) |
| content | `tools/package.sh` | `sfm 0.1.0 (mod, API 0.2, both)`, `no code: content only` |
| reproducible | `tools/package.sh` a second time | the same two SHA-256s — `_shared/evidence/sfm/package-repro.log` |
| bundle check | `cargo horizon-mod check sfm.hnmod --kind native-mod` | `sfm 0.1.0 (native-mod, native-1/1d63e0a5…/5a64af93…)` |
| e2e (embedded, shipping path) | `tools/e2e.sh` (no `--dev-mod`, control leg) | **PASS + EXIT:0** — `_shared/evidence/sfm/e2e-embedded-final.log` |
| e2e (dev-mod) | `tools/e2e.sh dev` | **PASS + EXIT:0** — `e2e-dev-mod.log` |
| e2e selftest | `tools/e2e.sh selftest` | **FAIL + EXIT:1** at the D assertion — `e2e-selftest.log` |

What the e2e proves in game (The End, headless, creative):

- **A** a `setblock`-placed manager has a block entity: `/sfm show` reads
  `state=no_program triggers=0`; **B** three labels land on the three chests
  (`labels=3`, one block each); **C** the program compiles (`state=running
  triggers=1`);
- **D** five diamonds move a → b on the 20-tick timer (`a: 5 -> 0, b: 0 -> 5`);
  **D2** one firing moves exactly three more and the state line says
  `moved=3 moves=1`;
- **E** control: `OUTPUT TO c`, a label on a chest with no cable beside it,
  moves nothing (`a: 5, c: 0` — upstream's missing-adjacent-cable rule);
- **F** `EVERY 40 TICKS` moves nothing at 25 ticks and everything by 50 (the
  interval is the trigger's, not one per tick);
- **G** `INPUT 3 FROM a` moves exactly 3 of 5 and leaves 2;
- **H** control: `FORGET` between the input and the output moves nothing;
- **I** `OUTPUT TO EMPTY SLOTS IN b` is stored but reported
  `state=invalid` with `program error: line 2: EMPTY SLOTS IN is not in this
  slice (EMPTY follows TO)` — an unreadable program is inert, never a crash;
- **J** after a quit and relaunch the manager, its program and its labels come
  back (`state=running triggers=1 labels=3`) and it moves again;
- the **control leg** runs the same binary with `.horizon-cache` made a plain
  file: `sfm:manager` is unknown, so the ids really come from the embedded
  content, and the embedded file on disk is byte-identical to
  `content/sfm.hmod`.

Delivered (in the port, never `target/`):

- `content/sfm.hmod` — **7,569 B**, SHA-256
  `872e5fe6eb6656903e5d4941d54d0e2139381f2c7d626231273d7ba77b20d5c4`, 23 entries;
- `sfm.hnmod` — **24,573 B**, SHA-256
  `a90c4c5e95a0abffbe1c96d13b0e710fdf1dac40862a15141bb14639b3d0fbc9`,
  10 entries, carrying `mixins/sfm/data/sfm-content.hmod` (identical bytes);
- rebuilt twice from the same sources with the same SHA-256.

## 6. Gaps

Language: `IF`/`THEN`/`ELSE`, `REDSTONE TRIGGER`, `EMPTY SLOTS IN`, slot ranges,
`ROUND ROBIN`, per-block `EACH`, quoted regex patterns, `MAX`/`EACH` on retention
per id combination, `WITH` clauses, fluid/energy/chemical/redstone resources,
`SIDE` forms `LEFT/RIGHT/FRONT/BACK` (they parse and name no face here).
Content: network tool, form/form_base, printing press, buffers,
XP goop and shard, the tunnelled manager, `c:` tag compatibility, the manager GUI,
the printing press and its data recipes. The disk and the label gun shipped in 0.2.4 as
items with the manager's disk slot and label toggling, and the gun's
pull/contiguous/pick/clear modes shipped in 0.2.5 (`/sfm gun mode`/`contiguous`);
their GUIs and the disk menu are still unported. The six cable facades shipped in
0.2.22 as blocks whose block entity stores the painted appearance, applied by
`/sfm facade` (the network tool's stand-in) and read back by `/sfm facade show`;
the painted appearance is not rendered (the client model wrapper is a client
surface the pin does not expose), and the network tool, the confirmation screens
and the facade's own `light`/occlusion properties are still unported.
Engine: the manager cannot be configured (upstream's config screen), programs
are limited to a chat line (256 characters) until a disk/editor exists, the
`RUNNING` state is not mirrored onto the block state, no sound/particles/animation,
and a chunk unloaded at a due tick simply misses that tick (upstream too).

## 7. Environment note (cost a run)

The first three vanilla builds failed with `could not parse/generate dep info
(os error 2)`: several jobs were sharing one build slot at the time (the
registry showed multiple `unrecorded` jobs), which is the shared-lease defect
`AGENTS.md` now documents. A plain retry in a clean lease built in 17m40s;
nothing in the port was wrong.

## 8. Build slots and the ladder

Every step ran through `../../ports/tools/build-slot.sh` from the port
directory, with `CARGO_INCREMENTAL=0`, never `--target-dir` and never a bare
`cargo` for a build/test. `tools/ladder.sh <stage|check|test|build>` exists
because the runner deletes `stage/modded` before each step, so `stage` has to
run in the same lease as the step that reads it.

## 9. For the orchestrator

- Ledger row: `sfm, Super Factory Manager (SFM), content, deep, MPL-2.0,
  ported-partial, P0, 4 hooks, ports/sfm`. Status `ported-partial` because the
  language and the client half (disk/label gun/GUI) are not ported. The supplied
  hooks are `block_entity`, `level_tick_post`, `register_commands`,
  `perform_command` and the content-root target (not a catalogue hook).
- Tier discrepancy: the ledger and the source map say `deep`, the brief says
  `machines`; the slice is machines-shaped and the row is unchanged.
- `upstream_ready.py sfm --copyleft` exits 1 **only** on the status gate while
  the row says `pending`; everything else it checks (artifact, `Skills:` line,
  e2e PASS + EXIT:0, the pin) is green. The flag is needed because the tool's
  reviewable list calls MPL-2.0 copyleft for submission policy, while this
  campaign's table ranks it **0 (permissive family)** — `precheck-mod.py sfm`
  prints `licence=MPL-2.0 rank=0 (permissive)`. Both are recorded rather than
  reconciled here; publishing still needs the maintainer (§ARCHITECTURE 8).

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Review repairs (PR #640, 2026-11-11)

Review: `ports/_shared/horizon-mods/reviews/pr-640-sfm.md` (CHANGES_REQUESTED, 2 items).

| Reviewer's item | This job |
|---|---|
| 1. artifact not in the registry release/staging path | **orchestrator** (no write access) |
| 2. `[sfm](unknown)`, only the porter credited, truncated description (`OUTPUT = accept all /`, broken `In:**`) | link and authors were already `https://github.com/TeamDman/SuperFactoryManager` / TeamDman; the **description is rewritten** with the compiled SFML subset, upstream's INPUT/OUTPUT defaults, and the language/content gap list |

The reviewer could not read MPL source under their rules; the port carries the MPL-2.0
text and the original copyright notice in the archive (`mixins/sfm/LICENSE`,
`LICENSE-NOTICE.md`) and its complete corresponding source is in the repository, so a
permitted reviewer has everything needed.

Artifact: `sfm.hnmod` **37,934 B** `e57f9ccd77498c88276f10f1010b2c708ff6b15f7b74d79e5551035fad80b7d8`
(content `sfm.hmod` **17,164 B** `1716d15d18b881c545d55fd2c4b0b6cf40e3f6b262eed6c2fd394477bffd20e7`).

## Migration to the SDK format (0.2.0, 2026-11-18)

Horizon's mod-API merge (#16941, launcher ≥ 0.2.70, PR #17992) retired `.hnmod`: the registry closed
every `.hnmod` submission on 2026-11-18, and an `.hnmod` no longer loads. This port's former
submission, **PR #807** (`sfm` 0.1.0), was closed by that purge. **0.2.0** is the same behaviour
republished as one flat SDK `.hmod`; the changelog text is at the end of this section.

Pins: SDK nightly **`0b14f8acfd97fa2c750e42795249dcc981178ca4`** (2026-11-18, `package_format` 6,
`content_api` "0.2", toolchain rust 1.99.1) and mixins **`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**
(the mixins commit moved: the 0.1.0 campaign pin was `5a64af93`). The SDK is cached in-tree at
`../_shared/sdk/0b14f8a/` and was copied into `.horizon/sdk/` (gitignored) for offline builds.

**Done in this order:** the retired layout was moved into
`../_shared/evidence/sfm/retired-hnmod-0.1.0/` **before** the first `cargo horizon-mod build` (the
tool refuses a root holding retired package paths); `src/runtime.rs` was copied with `cp` and proved
with `cmp` + `sha256sum`; `cargo test` ran on the new crate **before any glue existed** (**27
passed**); then the glue was written test-first (6 `support::` tests red on `todo!()`, then green —
**33 passed**).

### The licence (read, not assumed)

`python3 ports/tools/precheck-mod.py sfm` prints **`licence=MPL-2.0 rank=0 (permissive)`**, read from
`../_shared/licence-cache/Super Factory Manager (SFM)-MC1.21.1-4.34.0.jar`
(`META-INF/neoforge.mods.toml`, `license="Mozilla Public License Version 2.0"`). The brief said "none
recorded"; the artefact and the tool agree it is recorded, so the licence is **MPL-2.0, rank 0** and
the port stays **local-only until the maintainer approves publishing** (ARCHITECTURE §8). The port's
`LICENSE` (MPL-2.0 text) and `LICENSE-NOTICE.md` are packed at the package root.

### What moved, and where the retired tree is

| 0.1.0 path | Now | Evidence |
|---|---|---|
| `mixins/sfm/runtime.rs` (1,170 lines, 27 tests) | `src/runtime.rs`, **copied with `cp`, `cmp`-checked** | `retired-hnmod-0.1.0/mixins/sfm/runtime.rs` |
| `mixins/sfm/support.rs` (615 lines) + 5 hook helpers (`block_entity.rs`, `level_tick.rs`, `register.rs`, `command.rs`, `embedded_content.rs`) | `src/support.rs` (game glue) + `src/lib.rs` (the one `Hooks`, the Part) | `retired-hnmod-0.1.0/mixins/sfm/` |
| `mixins/sfm/horizon-mixin.toml` (2 `[[module]]`, 5 `[[injection]]`) | no plan: one `Registrar` declaration, typed `Hooks`/Part methods | `retired-hnmod-0.1.0/mixins/sfm/` |
| `mixins/sfm/data/sfm-content.hmod` + `embedded_content.rs` (AE2 write-out) | **gone**: code and content are one package, so there is nothing to embed | `retired-hnmod-0.1.0/mixins/sfm/` |
| `content/` (`horizon-mod.toml`, `assets/`, `data/`, the built `sfm.hmod`, `target/`) | the package root: `assets/`, `data/` (all 22 files byte-identical), the root `horizon-mod.toml` | `retired-hnmod-0.1.0/content/` |
| `sfm.hnmod` (37,934 B) | `sfm.hmod` (45,937 B, native + content) | `retired-hnmod-0.1.0/sfm.hnmod` |
| `compatibility.json`, `rust-toolchain.toml`, `Cargo.lock` | `[native]` in `horizon-mod.toml`; the pinned commit decides the toolchain; no lock is packed | `retired-hnmod-0.1.0/` |
| `tools/horizon.py`, `tools/package.py`, `tools/package.sh`, `tools/test_stage.py`, `tools/test_template.py`, `tools/audit/` | deleted: staging, `.hnmod` packaging and the plugin-injection audit belong to the retired format | `retired-hnmod-0.1.0/tools/` |
| **also** `tools/ladder.sh`, `tools/notice.py` | deleted: `ladder.sh` drives the deleted `tools/horizon.py`, and `notice.py` injects the licence into a content-only `.hmod` (the root `LICENSE` is packed now). The brief did not list them; the artefact did — a tool that calls a deleted tool is retired tooling | `retired-hnmod-0.1.0/tools/` |

**Kept:** `tools/e2e.sh` (scenario and assertions format-independent; the launch line and the
embedded-content legs changed — see trap 15), `notes.md`, `README.md`, `FINDINGS.md`, `VALIDATION.md`,
`LICENSE`, `LICENSE-NOTICE.md`.

### File map (0.2.0)

| Path | What it is |
|---|---|
| `horizon-mod.toml` | the only manifest and identity: `id = "sfm"`, `version = "0.2.0"`, `api = "0.2"`, `side = "both"`, `capabilities = ["registries"]`, `[native] game = "26.3"`, `horizon = 0b14f8a…`, `mixins = e59da90…` |
| `Cargo.toml` | one crate, `edition = "2024"`; its only dependency is `horizon-mod-api` from `.horizon/sdk/`; `[lib] path = "src/lib.rs"` |
| `src/lib.rs` (2,386 B) | the one `#[mod_api::horizon_mod] impl Hooks`: `register`, `register_commands`, `run_mod_command`, `level_tick_post` |
| `src/support.rs` (32,789 B) | the glue: the manager's block entity Part, the tick queue, the network walk, the container reads, the moves, `/sfm`, and the saved-compound codec. 6 unit tests |
| `src/runtime.rs` (40,414 B) | the pure truth (parser, timer, plan, retention) — **byte-identical**, 27 tests |
| `assets/sfm/`, `data/` | the carried content, moved from `content/` (11 asset files, 11 data files) |
| `LICENSE`, `LICENSE-NOTICE.md`, `README.md`, `icon.png` | packed at the root, so a downloaded copy carries them |
| `tools/e2e.sh` | the in-game scenario, updated for a launcher-built game |
| `sfm.hmod` | the deliverable: 45,937 B, sha256 `12d4f61c67a9d01420f5f29f1180de949308c4116623e6a56e2c745ac8f33348`, 32 entries |

### Helper → hook table

| 0.1.0 injection / helper | 0.2.0 place | Mapping notes |
|---|---|---|
| `embedded-content` (`content_root` HEAD, cancellable) | **none** | a flat `.hmod` carries `assets/`+`data/`; the write-out helper and `native_data!` are gone |
| `block-entity` (`block_entity` v1, returned `Some((MANAGER, Compound::new()))`) | `Registrar::block_entity_type("factory_manager").blocks(&["sfm:manager"]).build()` + `Registrar::block_entity_part`, in `Hooks::register` | the declaration owns the type id and creates the entity; a fresh one starts with an **empty** compound — exactly the 0.1.0 initial state, so no `block_entity` Part method is needed |
| `level-tick-post` (`level_tick_post` v1) + the enumeration of `game.world.block_entities` | `BlockEntityPart::block_entity_tick` **queues** `(level, pos)`; `Hooks::level_tick_post` drains the queue and runs the programs | the SDK cannot enumerate a level's block entities, and a block entity is out of the world during its own tick (trap 3) |
| `register-commands` (`register_commands` v1) | `Hooks::register_commands` → `support::declare_commands` | the same six usages and levels; `NativeCommand::new`/`::op` are `Command::new`/`Command::op` |
| `perform-command` (`perform_command` v1, raw words) | `Hooks::run_mod_command` → `support::run_command` | typed `CommandInvocation`: `pos`/`target` are `BlockPos([i32;3])`, `program`/`name` are `String`, `value` is `Integer`. **The readout text is byte-identical** so the 0.1.0 e2e assertions still match (`SFM pos=… tick=… state=… triggers=… labels=… fired=… moved=… moves=…`, `program error: line 2: …`, `label "a": 1 block(s)`) |
| `[[module]] runtime` | `pub mod runtime;` | the file itself is byte-identical |
| `[[module]] state` (`sfm_state`) | `src/support.rs`, a normal module | no injected module, no `crate::game` path |

Game access, old → new:

| 0.1.0 | 0.2.0 |
|---|---|
| `game.world.block_entities` (enumeration and `&mut ModBlockEntity`) | `host.block_entity(level, pos)` → `BlockEntityRef::data` / `replace_data`; the tick queue replaces the enumeration |
| `game.native_block(pos)` (`String`) | `level.block(host, pos)` → `BlockKey`, compared with the registered `BlockKey` |
| `game.native_container_slots(dimension, pos, side)` | `level.capability(host, &ITEMS, pos, Some(direction))` → `ResourceHandler::{size, resource, amount}` |
| `game.native_move_items(…, Some(item), max)` | `extract` + `insert_any` inside `host.transaction`, the refused part put back into the source slot |
| `game.world.modified.insert(chunk)` | `BlockEntityRef::replace_data` (loads, `setChanged`, client update) |
| `game.native_feedback(Text::literal(…))` | `host.commands().feedback(Text::literal(…))` |
| `player.dimension` | `invocation.dimension.id(host)` → `host.level(&id)` |
| `horizon_world::nbt::{Compound, JavaString, Tag}` | `mod_api::{Compound, Tag}`; keys built with `"key".into()`, read through a UTF-16 comparison |

### The ladder (measured)

Every command ran in one `ports/tools/build-slot.sh` lease with `BUILD_LOCAL=1` (the runner forwards
to the remote box, where the cwd is the synced port — trap 11), `CARGO_INCREMENTAL=0`, no
`--target-dir`:

| Step | Command | Result |
|---|---|---|
| runtime only, before any glue | `cargo test --offline` | **27 passed**, 0 failed (`sdk-test-runtime-before-glue.log`) |
| glue, red | `cargo test --offline` | 27 passed, **6 failed on `todo!()`** (`sdk-test-red.log`) |
| tests | `cargo test --offline` | **33 passed** (27 `runtime::`, 6 `support::`), 0 failed (`sdk-test.log`) |
| lints | `cargo clippy --all-targets --offline -- -D warnings` | exit 0, 0 warnings (`sdk-clippy.log`) |
| format | `cargo fmt --check` | empty diff (`sdk-fmt.log`) |
| package | `rm -f Cargo.lock && cargo horizon-mod build` | `SDK 0b14f8a … in ./.horizon/sdk`, `Built ./target/horizon-mod/sfm.hmod` (`sdk-build.log`) |
| again | the same command | **45,937 B**, sha256 `12d4f61c…f33348` both times (`sdk-build-second.log`, `sdk-reproducible.txt`) |
| registry check | `cargo horizon-mod check sfm.hmod` | `sfm 0.2.0 (native-mod, format native-1/0b14f8acfd97fa2c750e42795249dcc981178ca4/e59da9094f0c2fdda6c627fe9eff22dec6a906f0, for 26.3)` / `45937 bytes, SHA-256 12d4f61c…, unsigned`, **exit 0** (`sdk-check.log`) |
| fits | `cargo horizon-mod fits sfm.hmod --build nightly` | `Super Factory Manager:` / `0b14f8a  made for`, **exit 0** (`sdk-fits.log`) |
| runtime untouched | `unzip -p sfm.hmod src/runtime.rs \| sha256sum` | `a4e8776c…a2cd8` = the retired file = `src/runtime.rs` (`sdk-runtime-sha256.txt`) |
| content carry | `sha256sum` of every carried file, before and after the move | 22/22 identical (`sdk-content-carry-before.txt` vs `-after.txt`) |

The archive's 32 entries: `horizon-mod.toml`, `Cargo.toml`, `LICENSE`, `LICENSE-NOTICE.md`,
`README.md`, `icon.png`, `src/lib.rs`, `src/runtime.rs`, `src/support.rs`, `uses.json`, 11
`assets/sfm/…`, 11 `data/…`. **No `Cargo.lock`.**

`uses.json` is the migration's summary (`sdk-uses-from-package.json`, `sdk-uses-summary.txt`): **275
surface entries** — 6 hooks (`block_entity`, `block_entity_ticks`, `block_entity_tick`,
`level_tick_post`, `register_commands`, `run_mod_command`) plus their field entries, `Hooks::register`
with `BlockEntityTypeBuilder`, 4 Part kinds, the `ResourceHandler` verbs (`size`, `resource`,
`amount`, `extract`, `insert`, `insert_any`), `HostTransaction::transaction`, `Commands::feedback` /
`run_command`, `BlockEntitiesHost::block_entity`, `Levels::list_levels`, both macros, and the
`horizon:items` and `registries` capabilities.

### Traps this migration hit (the next port must know)

1. **`LevelTickPostEvent` has no lifetime parameter.** `&mut LevelTickPostEvent<'_>` is
   `E0107: struct takes 0 lifetime arguments`; the other hook events (`BlockEntityTickEvent<'_>`,
   `RunModCommandEvent<'_>`) do take one. Read the generated struct, not the pattern of the last port.
2. **`level_tick_post` receives `HostSide`, not `&mut dyn ServerHost`.** A `side = "both"` hook gets
   `HostSide::Server(..)`/`Client(..)`; match it and let the client's level go.
3. **The SDK cannot enumerate a level's block entities.** 0.1.0 walked `game.world.block_entities` at
   `level_tick_post`; there is no replacement. A block entity ticks itself, so the manager **queues
   `(level, pos)` in `block_entity_tick`** and the pass drains that queue at `level_tick_post` — which
   is also where the network walk must happen, because a block entity is out of the world during its
   own tick.
4. **`merge_data` is a recursive merge and cannot delete a key.** Writing the label table with
   `merge_data` would leave a removed label in place (`/data merge block` never removes). The manager's
   payload is wholly its own, so label writes read it, edit it and `replace_data` the whole compound.
5. **`Compound`'s key type (`JavaString`) is not exported.** The label table is read into owned
   `(String, Vec<String>)` pairs and rebuilt whole with `"label".into()`; no key type is ever named
   (0.1.0's `JavaString::from(label)` does not compile here).
6. **`native_move_items` is gone.** A move is `ResourceHandler::extract` then `insert_any`; what the
   target refuses is put back into the source slot *inside the same `host.transaction`*, so a move
   still never loses an item. One transaction per program tick, as `laserio` does per network.
7. **`native_container_slots` is gone.** The side-filtered `ITEMS` capability lists exactly the slots a
   side reaches, so `runtime::Slot::can_take` is always `true` from the glue; the engine's `extract`
   is the last word. The runtime's own `a_slot_the_side_cannot_take_is_left_alone` test still covers
   the false case.
8. **The state key cannot be a dimension string.** Key on `(LevelRef, Pos)`: `LevelRef` is
   `Copy + Eq + Hash` but **not `Ord`**, so the map is a `HashMap` (nothing iterates it for output, so
   output order is unaffected).
9. **A declared block entity starts with an empty compound** — which is exactly what 0.1.0's
   `block_entity` helper returned, so the initial-state hook is dropped, not lost. Unlike
   `naturesaura`, no sentinel is needed here: an absent `Program` reads as "no program".
10. **`cargo fmt --check` formats the crate's module tree.** `rustfmt src/lib.rs` follows `mod
    runtime;` and would rewrite `src/runtime.rs`. Only `src/lib.rs` (with
    `--config skip_children=true`) and `src/support.rs` were formatted; `runtime.rs` stayed
    byte-identical (`cmp` + the packaged sha256).
11. **`build-slot.sh run` forwards to the remote runner, where the cwd is the synced port**, so the
    brief's `cd ports/sfm` fails with `No such file or directory`. Every step ran with
    `BUILD_LOCAL=1` (the local box had free slots), which keeps the brief's command shape.
12. **The root is packed.** `README.md`, `LICENSE`, `LICENSE-NOTICE.md` and `icon.png` travel inside
    the archive; the README was rewritten before the first build (the 0.1.0 text told the reader to
    run the deleted ladder and to expect an `.hnmod`).
13. **Two more retired tools than the brief listed.** `tools/ladder.sh` (calls `tools/horizon.py`) and
    `tools/notice.py` (injects notices into a content-only `.hmod`), plus `content/target/`, were also
    moved to the evidence folder: they belong to the retired format and would mislead the next reader.
14. **`/sfm tick` keys on the command's dimension, not the player's.** `invocation.dimension` is the
    documented route and equals the player's dimension for a chat command (the 0.1.0 value); `execute
    in` now moves the counter with it, which is the faithful reading of upstream's per-level manager.
15. **The 0.1.0 e2e cannot run the new package.** The script drove a `tools/horizon.py build` game with
    an embedded `.hmod`; a 0.2.0 `.hmod` is compiled in by
    `horizon-launcher native-build ports/sfm --instance <i> --trust-native-code`, which is not
    installed here. `tools/e2e.sh` now takes `GAME=` (a launcher-built game) and an optional
    `CONTROL_GAME=` (a game built **without** the package, where the ids must be unknown), keeps
    `SELFTEST=1`, and fails with `missing binary` rather than running an unmodded game.

### Behaviour that changed with the format (deliberate, and why)

- **The tick's transport, not its timing.** The pass still runs after the level's tick; it is now
  driven by each manager's own block-entity tick queueing itself instead of a global enumeration. A
  manager whose chunk is unloaded still misses that tick, and its counter is still dropped once it is
  gone (upstream too).
- **No log line** for anything: the SDK exports no logger and the package adds no crate. 0.1.0's one
  `log::warn!` (embedded content could not be written) no longer exists, because there is no
  embedded content to write.
- **The label table is rewritten whole** (`replace_data`) instead of a top-level key insert; the saved
  shape is unchanged (`Labels: { "a": ["4, 100, 0"] }`, `Program: "…"`), so a world saved by 0.1.0
  loads here and vice versa.
- **A move's "moved" count** is what the destination accepted, the same number
  `native_move_items` returned; the refused part returns to the source slot in the same transaction.

### Gaps after the migration

Everything in §6 (the language, the content, the engine limits) still stands. Added by this format:

1. **No in-game re-run in this environment** (trap 15). The 0.1.0 runs in
   `../_shared/evidence/sfm/` remain the behaviour's evidence; `src/runtime.rs` is byte-identical and
   the glue moved the same calls to the documented host API, which is what an in-game run would
   confirm.
2. **`Slot::can_take` is always `true` in the glue** (trap 7): a side's capability lists the slots it
   reaches, and the engine refuses an extract it does not allow. Observable only as a planned move
   that moves 0.
3. **A labelled block whose block entity is another mod's** is read through its `ITEMS` capability,
   which is the same route every automation mod uses; 0.1.0's raw container scan is gone. A block that
   answers no item capability is invisible, as it was.
4. **The manager's block entity type is now declared by the mod** (`sfm:factory_manager`), so the
   content's block JSON carries no block-entity declaration and a world created by 0.1.0 keeps its
   manager's saved data (the keys are unchanged).

## Upstream defects fixed

None found in this migration. The SFML subset, the timer predicate, the two default limits and the
adjacent-cable rule are the same behaviour 0.1.0 ported and tested; no artefact contradiction
(code against data, an unusable recipe, an off-by-one) was observed while re-reading the helpers. The
0.1.0 slice's own deviations (§4) stand as deviations, not defects.

### Changelog (0.2.0) — supersedes #807

> **0.2.0 — republished as an SDK `.hmod`.** Horizon's mod-API merge (launcher ≥ 0.2.70) retired
> `.hnmod` and closed **#807** (`sfm` 0.1.0); this version supersedes it. One flat `sfm.hmod` now
> carries the code *and* the content (the Factory Manager, the inventory cable, their models,
> textures, recipes, loot tables, lang and creative tab): `src/lib.rs` is the one
> `impl mod_api::Hooks`, `src/support.rs` the game glue, and `src/runtime.rs` is byte-identical to
> 0.1.0, so the parser, the timer, the plan and the retention rules behave exactly as before. Built
> against SDK `0b14f8a` / mixins `e59da90` for 26.3. What changed for `api = "0.2"`: the manager's
> block entity is a declared type with a Part instead of a `block_entity` injection, its tick queues
> the manager and the program's moves run at `level_tick_post` (the SDK cannot enumerate a level's
> block entities), item moves go through the `ITEMS` capability with the refused part returned in the
> same transaction instead of `native_move_items`, the label table is written with `replace_data`
> (a recursive merge cannot delete a label), `/sfm` is a typed `run_mod_command`, and the embedded
> content write-out (the AE2 pattern, the `.hnmod`'s only way to ship its blocks) is gone because the
> package carries them. Same feature set and the same gaps (the rest of SFML, the disk, label gun and
> GUI, the fancy cables and facades, fluids/energy/chemicals/redstone).

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Review fixes (2026-11-18 review, rebuilt 2026-11-19 at 0.2.1)

Skills: superpowers/using-superpowers, systematic-debugging, test-driven-development, verification-before-completion; BeautifulRust/rust-best-practices, rust-port

**Findings and fixes** (`src/support.rs`):

1. **241 — quadratic, unbounded network walk.** `runtime::walk_members(start, budget, is_member)` is a
   `BTreeSet` walk that stops at `MAX_NETWORK_VISITS = 4_096`; `network()` uses it and unions the
   neighbours in a set, and `snapshot` uses a set for reachability and the seen-labels check.
2. **348 — an extract-only source could lose items.** `runtime::settle(taken, inserted, returned)`
   answers `Ok(moved)` only when the target took everything or the source took the refused remainder
   back, and `Err(RemainderLost)` otherwise; `run_move` returns it and `execute` aborts the whole
   program tick's transaction, so a move never commits a loss.
3. **391 — remote diagnostics.** `runtime::diagnostics_permitted` gates `/sfm show` and `/sfm labels`
   (operator level 2, or the console, anywhere; everyone else within `DIAGNOSTIC_REACH` = 6 blocks).

**Tests.** `runtime::tests::{the_cable_walk_is_a_set_walk_with_a_budget,
a_move_settles_to_what_the_target_took_and_rolls_back_a_lost_remainder,
a_manager_diagnostic_needs_reach_or_permission}` (each red against the old behaviour).

**A migration defect the in-game leg found (fixed here).** `snapshot` recorded only *non-empty*
slots, so `sides_with_slots` was empty for an empty destination chest and `OUTPUT TO b` planned
nothing: a program could not fill a fresh container at all (phase D failed at `moved=0 moves=0` with
`slots=6`). Every reachable slot is now recorded, empty ones with an empty item id and `can_take:
false`, so the output side exists and `gather` still skips empty slots. The `/sfm show` line gained
`reachable=<n> slots=<n>` for the harness (the diagnosis above was made with it).

**Ladder (0.2.1).** `cargo test` 36 passed · clippy `-D warnings` exit 0 · `fmt --check` exit 0 · two
builds byte-identical · `check` exit 0 (`sfm 0.2.1 …`) · `fits --build 0b14f8a` exit 0.

**In game.** `launcher-game.sh run sfm` → `PASS` + `E2E EXIT:0` (A–J, including its own internal
control phases); control → `FAIL: the manager did not place` + `EXIT:1`. Evidence:
`ports/_shared/evidence/sfm-e2e/`.

**Package.** `sfm.hmod` **49,010 B**, sha256
`9ba622c09210596837d425f0f2b77076196ab917e6252022ed12e28176edb03b`.

## 26.3 dialect sweep (2026-11-21) — carried recipes and loot tables, proven in game (0.2.2)

The shared checker `ports/tools/check_261_dialect.py` (generalised from `ports/modularrouters/tools/data_shape.py`
and `ports/createaddition/tools/data_shape.py`) found the 1.21.1 forms still in the package that had shipped
at **0.2.1**; `cargo horizon-mod check`, `fits` and every unit test had passed on them, and the content
was dead in game (a recipe returns nothing; a block drops empty).

| Family | Files | 1.21.1 form that shipped | 26.3 form |
|---|---|---|---|
| recipe ingredients | 2 (`cable`, `manager`): `{"item": …}` in `key` | `{"item": "…"}` / `{"tag": "…"}` | `"minecraft:…"` / `"#c:…"` |
| loot pools | 2 (`cable`, `manager`): `"conditions"` array, `bonus_rolls`, `"rolls": 1.0` | `"conditions": [ … ]`, `bonus_rolls`, `"rolls": 1.0` | one `"condition": {"type": "minecraft:…"}`, no `bonus_rolls`, `"rolls": 1` |



**Red, kept:** `ports/_shared/evidence/sfm/dialect-check-red.log` — the checker exits 1 on the pre-fix
package itself (`dialect-prefix-0.2.1.hmod`, 0.2.1, kept in the same folder), naming every file.
A reconstructed fixture carrying all three loot shapes plus a `requires_tool` block with no mineable tag is
red too (`../../morered/dialect-check-fixture-red.log`). The checker's `--selftest` fails when any shape is
accepted.

  `recipe cable.json: crafting_shaped -> {"count": 16, "item": "sfm:cable", "slot": 200}`; `the result reached the inventory (16 sfm:cable), the grid emptied, and minecraft:black_dye was consumed`

  `the vanilla control dropped one, sfm:cable dropped 1 sfm:cable, and the cell is air`

The in-game leg is `tools/e2e-dialect.sh` (`ports/_shared/evidence/sfm/e2e-dialect.log`): `PASS` + `EXIT:0`,
and `SELFTEST=1` inverts the expectation and ends `FAIL` + `EXIT:1` (`e2e-dialect-selftest.log`).
`check-e2e-logs.py sfm --strict` exits 0.

**Ladder** (all in `build-slot.sh` leases, `CARGO_INCREMENTAL=0`, `BUILD_LOCAL=1`):

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` | **36 passed**, 0 failed (`dialect-test.log`) |
| package | `rm -f Cargo.lock && cargo horizon-mod build` (twice) | built against **0a875da** (re-pinned from 0b14f8a), second build `cmp`-identical (`dialect-build-1.log`, `dialect-build-2.log`) |
| registry check | `cargo horizon-mod check sfm.hmod` | `sfm 0.2.2 (native-mod, format native-1/0a875da…/e59da90…, for 26.3)`, **48,954 B**, sha256 `a7ba227a4a9f…` (`dialect-check.log`) |
| fits the pin | `cargo horizon-mod fits sfm.hmod --build 0a875da` | `0a875da  made for`, exit 0 (`dialect-fits-0a875da.log`) |
| fits the previous build | `… --build 0b14f8a` | `fits`, exit 0 (`dialect-fits-0b14f8a.log`) |
| the gate | `python3 ports/tools/verify-sdk-package.py sfm` | **1/1** (`dialect-gate.log`) |

Package 0.2.2: **48,954 B**, SHA-256 `a7ba227a4a9fe66f7f077168a87511ec8bfb363bebe9dd104437bdab21679f33`.

Skills: superpowers/using-superpowers,systematic-debugging,test-driven-development,verification-before-completion; BeautifulRust/none (no Rust change)

## Recut to 7ec3f5b + per-block `EACH` (0.2.3, 2026-12-16)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/gate-0.2.3.log`.

**Gate (first, quoted).**
- The scope source is this file's tail `## Next slice`: it has none, so the row is taken from `## 6. Gaps` (verbatim): "Language: … `ROUND ROBIN`, per-block `EACH`, quoted regex patterns …" and "Content: disk, label gun, …".
- `python3 var/autopilot/licence-gate.py sfm` → `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0).
- `python3 var/autopilot/dispatch-gate.py sfm` → `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0).
- Merge state: no open sfm pull request; main's `mods/sfm.toml` carries `0.2.1` and `0.2.2`, so **`0.2.3` is unused**.
- Author repo `AdLf0208/super_factory_manager_sfm` (registry `source`), `main` only, no hosted runs before this slice; test branch `test/github-actions-sfm`.
- Manifest re-measured: `version = "0.2.2"`, `[native] horizon = "0a875da…"` (**retired pin**) → **recut needed**; delivered `sfm.hmod` 48,954 B, sha256 `a7ba227a…`.

**Recut** (`ports/tools/repin-port.sh sfm --bump patch --apply`): `horizon-mod.toml` `version` 0.2.2 → **0.2.3** and `[native] horizon` `0a875da` → **`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`** (mixins unchanged); `.horizon/sdk` restaged from `../_shared/sdk/7ec3f5b/`; the two retired SDK caches removed. `Cargo.toml`'s package version follows to 0.2.3.

**The family: `EACH` after `FROM`/`TO` (per-block tracker).** §4.9 recorded `each_block` as parsed and inert. `gather` and `output` now spend from a `Ledger` — one shared (quantity, retention) pair, or one pair per block when the statement says `FROM EACH`/`TO EACH` (upstream's expanded trackers). TDD red first: `each_after_from_gives_every_block_its_own_quantity` and `each_after_to_gives_every_target_block_its_own_quantity` failed on the old shared path (36 passed, 2 failed), then 38/38 passed. Red log: `../_shared/evidence/sfm/each-tdd-red.log`.

**Ladder, hosted** (run [49795404377](https://github.com/AdLf0208/super_factory_manager_sfm/actions/runs/49795404377), branch `test/github-actions-sfm` @ `4da2c01`): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **38 passed** `EXIT:0` · native-build with released launcher 0.2.110 `native-7ec3f5b-2910ab3045c2 built and selected` `EXIT:0`. On the same bytes locally: `cargo horizon-mod check` exit 0, `fits --build 7ec3f5b` → `7ec3f5b  made for` exit 0, `verify-sdk-package.py sfm` **1/1**, two builds byte-identical. Logs: `../_shared/evidence/sfm/repin-7ec3f5b/`.

**In game, hosted** (the same run): default leg `PASS` + `EXIT:0` (A–J as before, plus **K**); inverted `SELFTEST=1` → `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive` + `EXIT:1`. K's parsed values: input shared moved 1, then `FROM EACH` moved 2 more; output `S2 4 -> 4 (shared) -> 5 (EACH)`. The harness runs `--headless` and captures no frames, so there is no visual claim and no `e2e-shots` artifact.

**Coverage, this slice's family:**

| family | verdict |
|---|---|
| `EACH` after `FROM`/`TO` (per-block quantity and retention, input and output) | tested: unit `each_after_*` + e2e phase K |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Package:** `sfm.hmod` **49,526 B**, SHA-256 `50261fe2f603d4ae7506bb72c3da9747b830c70e254f8e092e3eeb808376deaa`, two builds byte-identical at 7ec3f5b; the manifest inside says `version = "0.2.3"` and the new pin.

### Changelog (0.2.3)

> **0.2.3 — recut to Horizon 7ec3f5b, and `EACH` after `FROM`/`TO`.** The package now names `7ec3f5b` (the retired `0a875da` assets are gone) and the delivered archive is rebuilt against it. `FROM EACH`/`TO EACH` now give every labelled block its own quantity and retention trackers instead of sharing one, so `INPUT 1 FROM EACH a` takes one from each source block and `OUTPUT 1 TO EACH b` fills each target block. Everything else is unchanged: same language subset, same content, same gaps.

## The disk and the label gun (0.2.4, 2026-12-16)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/gate-0.2.4.log`.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (quoted verbatim in the gate log and the report).
- `licence-gate.py sfm` → `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` → `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0).
- Merge state: PR #2554 (`Update sfm 0.2.3`) merged 2026-12-16T13:36:46Z; main's `mods/sfm.toml` carries 0.2.1/0.2.2/0.2.3, so **0.2.4 is unused**.
- Author repo `AdLf0208/super_factory_manager_sfm` (default `main`); resume check: prior hosted runs were green only on older bytes (0.2.3's 49795404377), so none was adoptable after the change; its workflow was reused.
- Manifest re-measured at gate: 0.2.3, `horizon = 7ec3f5b…` (current pin), delivered `sfm.hmod` 49,526 B sha `50261fe2…` → **no recut**.

**Pin surface per part.** All present at 7ec3f5b: content item declaration (`data/<id>/horizon/item/*.json` + `assets/<id>/items/*.json`); `Hooks::use_item_on_block` (`UseItemOnBlockEvent`, `UsePhase::Block`); `BlockPart::use_without_item`; `PlayerRef::{selected_slot, inventory_slots, set_inventory_slot}`; `ItemStack::{components, set_components}`; `Hooks::block_drops` with `LevelHost::{block_entity_data, state_block}` and `ItemDrop::new`; `ItemsRegistrar::item_key`. No part blocked.

**What was done.** The two upstream items (`SFMItems.java`: `disk`, `labelgun`) are carried with their jar models and textures; a disk clicks into the manager's `Disk` slot (an empty-hand click takes it out) and its payload (`Program`, `Labels`) replaces the manager's, as upstream's disk is the program's only home; a broken manager gives the disk back through `block_drops`; the gun toggles its active label (`/sfm gun`) on a clicked block and pushes its table to the manager. `/sfm show` gained `disk=none|sfm:disk`; `/sfm gun <name>` stands in for the gun's GUI.

**TDD.** Red first: run 49816298779, `38 passed; 7 failed` - the four `runtime::tests` LabelTable tests and the three `support::tests` payload/table tests panicked with `not yet implemented` (kept at `../_shared/evidence/github-actions-probes/sfm/run-49816298779/unit.log`). Then green.

**Ladder, hosted** (run 49834554305, branch `test/github-actions-sfm`, the final 0.2.4 bytes): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **45 passed, 0 failed** `EXIT:0` · native-build `native-7ec3f5b-f88c0ce564a9 built and selected` `EXIT:0`. Package on the same bytes: `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` → `7ec3f5b  made for`, exit 0; `verify-sdk-package.py sfm` **1/1**; two builds byte-identical.

**In game, hosted** (the same run): default leg `PASS` + `EXIT:0`; inverted `SELFTEST=1` → `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive` + `EXIT:1`. The new phases' parsed values: L `disk=sfm:disk` then `state=no_program` (the fresh disk took the program), `disk=none` after the empty-hand click, `state=running triggers=1 disk=sfm:disk` after reinsertion and again after a break + reinsertion; M `label "g": 1 block(s)` and `label gun: active label "g"` (the negative click with no active label added nothing); N after a relaunch `disk=sfm:disk state=running` and the label still listed. The harness runs `--headless` and captures no frames, so there is no visual claim and no `e2e-shots` artifact.

**Coverage, this slice's families:**

| family | verdict |
|---|---|
| `sfm:disk` item + the manager's disk slot (`disk=` readout, insert, extract, reinsert) | tested: e2e L |
| the disk carrying the program across a manager break (`block_drops`) and a disk-less manager dropping none (differential) | tested: e2e L |
| `sfm:labelgun` item: active-label toggle on a block, push to the manager (`/sfm labels`) | tested: e2e M |
| disk + labels across a relaunch | tested: e2e N |
| the manager/disk menu, the gun GUI, pull/contiguous/pick/clear modes | not ported (no GUI at this pin; §6) |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Upstream read** (behaviour, not code): `https://github.com/TeamDman/SuperFactoryManager`, tag `4.34.0-1.21.1`, commit `f5366c79c823ff52712130e69dd9c8166c70bd14` (shallow clone, deleted after the findings). Files: `common/item/{DiskItem,LabelGunItem}.java`, `common/label/{LabelGunPlanner,LabelGunToggleLabelAction,LabelGunManagerPushOrPullAction,LabelPositionHolder}.java`, `common/block/ManagerBlock.java`, `common/blockentity/ManagerBlockEntity.java`, `common/registry/registration/SFMItems.java`. Behaviour taken: the disk is the manager's only program home (`getProgramString` reads it; `State.NO_DISK`/`NO_PROGRAM`/`INVALID_PROGRAM`/`RUNNING`); the gun stores label → positions plus an `active_label` and toggles it on a clicked block; a gun click on a manager pushes to the disk (pull with a modifier); the gun's id is `labelgun`, the disk's `disk`. The port's deviations are §4.9–12.

**Package:** `sfm.hmod` **60,427 B**, SHA-256 `2c45877cc872f9d9d1bf220f2deb31db9a75c6656b3a88703d1d080121fea6cb`, two builds byte-identical at 7ec3f5b; the manifest inside says `version = "0.2.4"` and the pin.

### Changelog (0.2.4)

> **0.2.4 — the program disk and the label gun.** The manager now has a disk slot: right-click it with a `sfm:disk` to insert the disk (an empty-hand click takes it out), and the disk carries the program and the labels, so a manager broken with a disk inside gives it back and a new manager runs the same program from it. `sfm:labelgun` toggles its active label (`/sfm gun <name>`) on a clicked block and pushes its labels to the manager, so `/sfm labels` lists them. Both items ship with their carried models and textures; `/sfm show` now reports the disk. Everything else is unchanged: same language subset, same content, same gaps.

## Next slice (proposed at 0.2.4, done in 0.2.5)

The gun's other click modes and the disk menu, from §6's own line ("their GUIs, the gun's pull/contiguous/pick/clear modes and the disk menu are still unported"): the pull modifier (a gun click on the manager copies its labels back onto the gun), the clear modifier (a click removes the active label from a block) and the pick modifier (a click adopts a block's label as active). Upstream's `LabelGunPlanner` dispatches exactly these four actions from one packet, so the family is one click path with modifiers and fits the machines tier as the label gun's remaining server behaviour. The pin surface to gate first: a sneak/off-hand or command-selectable modifier input (the pin has no mod keybinds, so a `/sfm gun mode <toggle|pull|clear|pick>` command is the precedent-shaped stand-in), and the same `PlayerRef`/`ItemStack` writes this slice used. The in-game assertion: with a labelled chest and a disk in the manager, `/sfm gun mode pull` + a click on the manager makes `/sfm gun list` print the manager's labels; `/sfm gun mode clear` + a click removes `label "g"` from the chest (the next `/sfm labels` push shows one block fewer); `/sfm gun mode pick` + a click on the chest sets the active label to what that chest carries, printed by the next `/sfm gun` with no argument.

## The label gun's click modes and the contiguous modifier (0.2.5, 2026-12-16)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (tools/e2e.sh launches the game --headless only and captures no frames; every assertion is a parsed inventory value), no frames, no visual claim
CI: backend=github (ROUTE_DECISION backend=github kind=full override=--backend); first tried circle -> failed: E2E_HOME: unbound variable (pipeline 7b1c8987); fallback github

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/gate-0.2.5.log`.

**Gate (first, quoted).**
- Scope source: the 0.2.4 tail `## Next slice` above (the gun's pull/clear/pick modifiers and the disk/gun GUIs; the brief added the contiguous modifier, which that line already names).
- `python3 var/autopilot/licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0).
- Merge state: PR **#2616** `Update sfm 0.2.4` is OPEN (`submit/sfm-0.2.4`); main's `mods/sfm.toml` carries 0.2.1/0.2.2/0.2.3, so **0.2.5 is unused**.
- Manifest re-measured: `version = "0.2.4"`, `[native] horizon = 7ec3f5b…` (current pin) -> **no recut**; delivered `sfm.hmod` 60,427 B sha `2c45877c…`.
- Author repo `AdLf0208/super_factory_manager_sfm` (default `main`; `test/github-actions-sfm` at b7d3353f3c). Resume check: the only green hosted run was 49834554305 on the 0.2.4 bytes, so none was adoptable after the change.

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| gun click modes | `Hooks::use_item_on_block` (`UseItemOnBlockEvent{click,phase,cancellation_result}`), `BlockClick.stack`, `ItemStack::{components,set_components}`, `PlayerRef::{inventory_slots,set_inventory_slot}` | present |
| pull from the manager | `BlockEntityRef::{data,replace_data}` | present |
| contiguous targets | arbitrary `LevelRef::block` reads + `walk_members` (the port's cable walk) | present |
| disk menu / gun GUI | `MenuPart`, `ServerHost::open_menu` and `ScreensClientHost` exist at the pin, but the harness is headless and `ctl click-slot` needs a renderer (the `akashictome` finding); the function is served by `/sfm program` and `/sfm gun` | not ported |

**What was done.**
- `src/runtime.rs` (pure): `GunMode` (`Toggle`/`Pull`/`Clear`/`Pick`, `parse`/`name`), `LabelTable::{toggle_targets, clear_targets, pick_next}` (upstream's `LabelGunToggleLabelAction`, `LabelGunUnsetBlockLabelsAction`, `LabelGunPickLabelAction`) and `contiguous_targets` (26-neighbour flood, same block, cable-adjacent, budgeted - upstream's `LabelGunPlanTargets`).
- `src/support.rs`: the gun payload keeps `Mode` and `Contiguous` beside its `Labels`/`ActiveLabel`; a manager click in pull mode copies the manager's table onto the gun (upstream's disk-to-gun copy), any other mode pushes; a block click dispatches clear/pick/toggle over the target set, contiguous when the modifier is on; `/sfm gun info|mode <mode>|contiguous <on|off|toggle>|list` is the command stand-in for the gun's GUI and keybinds.

**TDD.** Red first, hosted (run 399303c5 on Circle): **45 passed; 6 failed** - `a_gun_mode_round_trips_through_its_name`, `a_contiguous_run_is_one_block_touching_the_cables`, `a_toggle_over_a_run_puts_the_label_on_all_or_takes_it_off_all`, `a_clear_takes_the_active_label_off_every_target`, `a_pick_adopts_the_label_after_the_active_one_wrapping`, `a_gun_round_trips_its_table_its_active_label_and_its_mode`, all `not yet implemented`. Green: **51 passed, 0 failed**.

**Ladder, hosted** (run 49879896668, branch `test/github-actions-sfm` @ `72e808d`, the final 0.2.5 bytes): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **51 passed, 0 failed** `EXIT:0` · native-build `native-7ec3f5b-ff646de86a25 built and selected` `EXIT:0` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive` + `EXIT:1`.

**In game** (the same run), the new phases: O - pull copied `Labels:{g:["6, 100, 0"]}`; clear emptied the table; a toggle put g on the chest and a clear took it off; the second pull copied g at two blocks and h at one; a pick on the chest set `ActiveLabel:"h"` and the next pick wrapped to `ActiveLabel:"g"`; the two toggles took g off and put it back. P - one contiguous click touched 3 chests (the fourth, the same block but beside no cable, was never touched), contiguous off touched 1 (2 left), contiguous on restored 3.

**Coverage, this slice's families:**

| family | verdict |
|---|---|
| gun pull (manager -> gun) | tested: unit `a_gun_round_trips_its_table_its_active_label_and_its_mode` + e2e O |
| gun clear | tested: unit `a_clear_takes_the_active_label_off_every_target` + e2e O |
| gun pick (next, wrap) | tested: unit `a_pick_adopts_the_label_after_the_active_one_wrapping` + e2e O |
| gun toggle over a target set | tested: unit `a_toggle_over_a_run_puts_the_label_on_all_or_takes_it_off_all` + e2e O |
| contiguous modifier | tested: unit `a_contiguous_run_is_one_block_touching_the_cables` + e2e P |
| mode parsing | tested: unit `a_gun_mode_round_trips_through_its_name` |
| disk menu + gun GUI | not ported (headless harness cannot click a menu; the function is served by `/sfm program` and `/sfm gun`) |
| the rest of §6 | not ported / blocked, as listed there |

**Deviations recorded.** Clear removes the active label only: upstream's bare clear removes every label at the target, protected by a confirmation screen this pin cannot show, so a silent remove-all would be worse than the subset. Referenced-but-unpositioned script labels are not materialised on pull (upstream's `addReferencedLabel`): the table holds positioned labels and `/sfm gun <name>` addresses any label by name. Labels literally named `mode`, `contiguous`, `list` or `info` cannot be set through the name route (Brigadier literals win).

**Package:** `sfm.hmod` **64,715 B**, SHA-256 `8bd226634d3fc22979dfe25751f59f44e48f01f4c75d1d8fc8c0631f6a5aa6f0`, two builds byte-identical at 7ec3f5b; version inside `0.2.5`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` -> `7ec3f5b  made for` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.5)

> **0.2.5 - the label gun's click modes.** `/sfm gun mode <toggle|pull|clear|pick>` picks what a gun click does, and `/sfm gun contiguous <on|off|toggle>` makes it apply to the whole run of one block touching the cable network: pull copies a manager's labels onto the gun, pick adopts the next label from the clicked block, clear removes the active label, and toggle puts it on or takes it off (all-or-nothing over the run). `/sfm gun info` and `/sfm gun list` read the gun's state. The disk menu and the gun GUI are still not ported.

## Next slice

The next language family from §6's own line ("Language: `IF`/`THEN`/`ELSE`, `REDSTONE TRIGGER`, `EMPTY SLOTS IN`, slot ranges, `ROUND ROBIN`, …"): **`EMPTY SLOTS IN`** - already parsed and reported `state=invalid` in e2e phase I, so it is a known gap line, not new scope. It fits the machines tier as a slot-selection rule over the slots the network snapshot already reads: a statement naming `EMPTY SLOTS IN <label>` keeps only the empty slots of that block. The in-game assertion: chest b holding 3 diamonds in one slot, then `OUTPUT TO EMPTY SLOTS IN b` from a chest holding stone - the stone lands in a different slot while the diamonds stay 3, and the differential `OUTPUT TO b` stacks onto the occupied slot first. The pin surface to gate first: nothing new - `Slot{index,count,item}` already carries emptiness; the rule lives in `runtime.rs`'s gather/output.

## `EMPTY SLOTS IN` (0.2.6, 2026-12-17)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (tools/e2e.sh launches the game --headless only and captures no frames; every assertion is a parsed inventory value), no frames, no visual claim
CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/gate-0.2.6.log`.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the `EMPTY SLOTS IN` family), quoted verbatim in the gate log - a known gap line, not new scope.
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> `DO NOT DISPATCH … already ported … continue it` (exit 3, the expected continuation verdict).
- Merge state: PR **#2665** `Update sfm 0.2.5` is OPEN (`submit/sfm-0.2.5`, `mergedAt` null); main's `mods/sfm.toml` carries 0.2.1/0.2.2/0.2.3/0.2.4, so **0.2.6 is unused**.
- Manifest at gate: 0.2.5 at `7ec3f5b…` (current pin, no recut); delivered `sfm.hmod` 64,715 B sha `8bd22663…`.
- Author repo `AdLf0208/super_factory_manager_sfm`; test branch at `72e808d` (0.2.5's bytes, run 49879896668) - no earlier green run was adoptable after the change.

**Pin surface per part.** `Slot { pos, side, index, item, count, can_take }` already carries emptiness and the slot index; `ResourceHandler::{size, resource, amount, extract, insert, insert_any}` is present at the pin (the source `insert` already returns the refused remainder), so a target insert at the selected index is the same API. The upstream grammar (`SFML.g4`) makes `EMPTY SLOTS IN` an OUTPUT-only modifier: `outputStatement : OUTPUT … TO emptyslots? EACH? labelAccess`, `emptyslots : EMPTY (SLOTS | SLOT) IN`. Nothing blocked.

**The family: `EMPTY SLOTS IN` on OUTPUT.** `Io` gained `empty_slots` and `Move` gained `to_slot: Option<usize>`. A statement keeps only the target sides that have an empty slot and selects the first empty slot's index; the glue inserts at that index (`ResourceHandler::insert`) instead of letting the handler choose (`insert_any`). The output retention is measured against empty slots only. A half-written modifier (`EMPTY` without `SLOTS IN`) is still an error, and the modifier is refused on `INPUT` (upstream's grammar allows it on OUTPUT only).

**TDD.** Red first, hosted (run **49911860804**, branch `d006c53`): fmt `EXIT:0`, then `cargo test` **51 passed; 4 failed** - the four new tests panicked at `the program parses` with `ParseError … EMPTY SLOTS IN is not in this slice`, `EXIT:101`; the e2e job separately passed on the old harness. (A first red run 49895748511 stopped at `fmt --check` because the red commit was not rustfmt-clean; it was re-run fmt-clean, and the local red log is `../_shared/evidence/sfm/empty-slots/tdd-red-local.log`.) Green: **55 passed, 0 failed**.

**Ladder, hosted** (run **49922690406**, branch `test/github-actions-sfm` @ `29e0af9`, the final 0.2.6 bytes): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **55 passed, 0 failed** `EXIT:0` · native-build `native-7ec3f5b-8012876495c9 built and selected for its instance.` `EXIT:0`.

**In game, hosted** (the same run): default leg `PASS` + `EXIT:0` (phases A-P as before, phase I now uses `IF` as the unreadable program). The new phase Q parsed: `t1 slots after EMPTY SLOTS IN: [3,5]` - the 5 landed in a different slot beside the occupied 3 - and `t2 slots after plain OUTPUT: [8]` - the differential stacked onto the occupied slot first. Inverted `SELFTEST=1` -> `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive` + `EXIT:1`.

**Coverage, this slice's families:**

| family | verdict |
|---|---|
| `EMPTY SLOTS IN` on OUTPUT: parse, empty-slot selection, exact-slot insert | tested: unit `empty_slots_in_is_read_before_the_labels`, `an_output_to_empty_slots_selects_the_empty_slot_not_the_occupied_one` + e2e Q |
| retention accounting against empty slots only | tested: unit `empty_slots_retention_counts_only_what_empty_slots_hold` |
| a target with no empty slot is skipped | tested: unit `an_output_to_empty_slots_plans_nothing_when_every_slot_is_occupied` |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Deviations recorded.** One empty slot is selected per target side per program tick; a second pending entry for the same target reuses it (the insert then stacks or refuses), where upstream walks on to the next empty slot. The plain `OUTPUT` path is unchanged (`insert_any` chooses).

**Package:** `sfm.hmod` **66,182 B**, SHA-256 `e3d0b4df215fef7cecfc6e0c7551b2d6f8f36f5a7bae972596c06bdef9626e07`, two builds byte-identical at 7ec3f5b; version inside `0.2.6`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` -> `7ec3f5b  made for` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.6)

> **0.2.6 - `EMPTY SLOTS IN`.** `OUTPUT TO EMPTY SLOTS IN <label>` now inserts only into the empty slots of the named block, skipping occupied ones and leaving existing stacks untouched, where a plain `OUTPUT TO` lets the game stack onto an occupied slot first. Everything else is unchanged: same language subset, same content, same gaps.

## Next slice

The next language family from §6's own line ("Language: `IF`/`THEN`/`ELSE`, `REDSTONE TRIGGER`, `EMPTY SLOTS IN`, slot ranges, `ROUND ROBIN`, …"): **slot ranges** (`SLOTS <n>`, `SLOTS <n>-<m>` after a label access; the grammar's `slotqualifier : (SLOTS | SLOT) rangeset`). It is the same machine as this slice - a slot-selection rule over `Slot { index, count, item }` - so it fits the machines tier as the next increment: a statement keeps only the slots whose index is in the named range. The in-game assertion: chest a holding diamonds in slot 0 and stone in slot 1, `INPUT FROM a SLOTS 1` moves only the stone while the differential `INPUT FROM a` moves both; and `OUTPUT TO b SLOTS 1` lands the item in slot 1 of a fresh chest. The pin surface to gate first: nothing new - `Slot.index` is already carried and the glue's insert-at-an-index shipped in 0.2.6.

## Slot ranges (0.2.7, 2026-12-17)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (tools/e2e.sh launches the game --headless only and captures no frames; every assertion is a parsed inventory value), no frames, no visual claim
CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/slot-ranges/gate-0.2.7.log`.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the slot-ranges family above), quoted verbatim in the gate log - a known §6 gap line, not new scope. The supplied brief `var/migration/brief-slice-sfm-topup.md` still described the previous `EMPTY SLOTS IN` slice; the artefact (this file's tail + the task) wins and the brief's stale scope was not re-done.
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> `DO NOT DISPATCH … already ported … continue it` (exit 3, the expected continuation verdict).
- Merge state: PR **#2665** `Update sfm 0.2.6` is OPEN (`submit/sfm-0.2.5`, `mergedAt` null, head `6b5be9b`); main's `mods/sfm.toml` carries 0.2.1/0.2.2/0.2.3/0.2.4, so 0.2.5 and 0.2.6 ride the open PR and **0.2.7 is unused**.
- Manifest at gate: 0.2.6 at `7ec3f5b…` (current pin, no recut); delivered `sfm.hmod` 66,182 B sha `e3d0b4df…` -> bumped to 0.2.7 here.
- Author repo `AdLf0208/super_factory_manager_sfm`; test branch at `e4bec12` (0.2.6's docs commit) - no earlier green run was adoptable after the change.

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| range selection on INPUT | `Slot { pos, side, index, item, count, can_take }` in the snapshot, built from `ResourceHandler::{size, resource, amount}` | present |
| exact-slot extract | `ResourceHandler::extract(host, tx, index, &resource, amount)` | present (already used by the plain path) |
| exact-slot insert | `ResourceHandler::insert(host, tx, index, &resource, amount)` | present (shipped for `EMPTY SLOTS IN` in 0.2.6) |
| the syntax | none - parser-only (`slotqualifier : (SLOTS | SLOT) rangeset`) | n/a |

**The family: slot ranges after a label access.** `SlotRanges` (inclusive ranges) is parsed after the side qualifier (the jar's `slots_and_sides.sfml`: `from a top, west side slots 0,1,3-4,7-9,21`) and `SLOT` is accepted for one number. `gather` keeps only slots whose `index` is in the set and carries the exact source index in `Pending.slot` -> `Move.from_slot`, so the glue extracts from that slot instead of the first slot holding the item. `output` expands one target per named slot and inserts at it (`to_slot`), and its retention pre-pass counts only the named slots. A reversed range and a non-number are parse errors.

**TDD.** Red first, hosted (run **49927988971**, branch `8aefa74`): `cargo test` **56 passed; 6 failed, 0 ignored** - the six behaviour tests failed on the unparsed modifier (`SLOTS 1` was read as labels). The seventh, `slots_needs_a_number`, passed for the wrong reason (the old parser already refused a bare `SLOTS` in the label list), so it was strengthened in green with `SLOTS nope` (which the old parser silently accepted as labels). Red log: `../_shared/evidence/sfm/slot-ranges/unit-hosted-red-49927988971.log`. Green: **63 passed, 0 failed** (`a_slot_range_input_extracts_from_that_slot` is the green-only test of `from_slot`).

**Ladder, hosted** (run **49969881059**, branch `test/github-actions-sfm` @ `596702f`, the final bytes): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **63 passed, 0 failed** `EXIT:0` · native-build `native-7ec3f5b-1e6bc14496a9 built and selected for its instance.` `EXIT:0`.

**In game, hosted** (the same run): default leg `PASS` + `EXIT:0`; inverted `SELFTEST=1` -> `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1`. The new phase R's parsed values:
`ranged: rs [5, 0] rt stone 5 diamond 0` (`INPUT FROM rs SLOTS 1` took only the stone of slot 1; the plain differential then moved both stacks), `exact slot: rs [5, 5, 0]` (`SLOTS 2` extracted slot 2's diamonds, never slot 0's), `output: s2 0 t2 [0, 5]` with the state line `fired=1 moved=5 moves=1` (`OUTPUT TO t2r SLOTS 1` landed in slot 1), and `plain output: t3 [5, 0]` (the differential takes slot 0 first).

**Runs before the green one, kept honestly (all harness/marker defects, no port defect):**
- 49934452383 and 49938711744: R3 moved nothing. The target label `t2` was reused from phase Q, and a label name addresses every block it was ever put on, so the output targeted Q's old chest first. The chests were also adjacent (vanilla merges them into double chests) - spaced two apart in the fix as hygiene, but the label collision proved to be the cause (49952743894 still failed spaced, 49961901616 passed with unique names).
- 49943930379: a scripted harness edit had replaced phase Q's body with R's (matching Q's own comment), which deleted Q's cables and left the R row off the network; Q was restored verbatim from the branch.
- 49961901616: default e2e `PASS` + `EXIT:0` and the inverted leg `EXIT:1`, but the hardened workflow requires the `(selftest, must fail)` marker in the inverted log; the message was extended with it and the final run re-ran the exact final bytes.

**Coverage, this slice's families:**

| family | verdict |
|---|---|
| `SLOTS <n>`, `SLOT <n>`, `SLOTS <n>-<m>`, a set `SLOTS 0,2-4` on INPUT | tested: unit `an_input_from_a_slot_range_gathers_only_the_named_slots`, `a_slot_range_set_keeps_every_named_slot` + e2e R |
| the qualifier after `SIDE` | tested: unit `a_slot_qualifier_follows_the_side_qualifier` |
| the exact source slot reaches the glue | tested: unit `a_slot_range_input_extracts_from_that_slot` + e2e R (same item in slots 0 and 2) |
| `SLOTS` on OUTPUT: every named slot is a target, inserted at it | tested: unit `an_output_to_a_slot_range_selects_that_slot` + e2e R |
| output retention counts only the named slots | tested: unit `slot_range_retention_counts_only_the_named_slots` |
| a reversed range / a non-number is refused | tested: unit `a_slot_range_that_ends_before_it_starts_is_an_error`, `slots_needs_a_number` |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Deviations recorded.** A label literally named `slots` or `slot` cannot be addressed on a statement that also uses the qualifier (the first keyword splits; upstream's grammar reserves the word too). The range applies to the indices of each resolved side's handler, so on a block whose items are per side (a furnace) `SLOTS 1` means index 1 of each side the statement reads. On OUTPUT every named slot is a separate target and the pending quantity is spent in range order, as upstream walks its target slots.

**Package:** `sfm.hmod` **68,069 B**, SHA-256 `f4110c2002654f6e63f4747e93ff4e91cc98bfda225e293044eb59e70122047f`, two builds byte-identical at 7ec3f5b; version inside `0.2.7`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` -> `7ec3f5b  made for` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.7)

> **0.2.7 - slot ranges.** `SLOTS <n>`, `SLOT <n>`, `SLOTS <n>-<m>` and comma-separated sets such as `SLOTS 0,2-4` after a label access keep only the named slots: an input reads just those slots, and extracts from exactly the named slot even when an earlier slot holds the same item; an output targets every named slot and inserts into it, with retention counted against those slots only. The qualifier follows the side qualifier, as upstream's `slots_and_sides` template shows. Everything else is unchanged: same language subset, same content, same gaps.

## Next slice

The next language family from §6's own line ("Language: `IF`/`THEN`/`ELSE`, `REDSTONE TRIGGER`, `EMPTY SLOTS IN`, slot ranges, `ROUND ROBIN`, …"): **`ROUND ROBIN`** - already a known gap line. It fits the machines tier as a distribution rule over the target list this slice just learned to expand: `OUTPUT ROUND ROBIN TO <labels>` rotates which target block receives instead of always filling the first. The in-game assertion: two target chests and one source with 2 items, `OUTPUT 1 ROUND ROBIN TO r1, r2` fired twice - the first tick puts 1 in r1, the second 1 in r2 (the differential `OUTPUT 1 TO r1, r2` puts both in r1). The pin surface to gate first: nothing new - the target list and `ResourceHandler::insert` are already there; the rotation index lives in the manager's unsaved tick state.

## `ROUND ROBIN` (0.2.8, 2026-12-17)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (tools/e2e.sh launches the game --headless only and captures no frames; every assertion is a parsed inventory value), no frames, no visual claim
CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/round-robin/gate-0.2.8.log`.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the `ROUND ROBIN` family), quoted verbatim in the gate log - a known §6 gap line, not new scope. The supplied brief `var/migration/brief-slice-sfm-topup.md` still described the `EMPTY SLOTS IN` slice (as it did for 0.2.7); the artefact (this file's tail + the task) wins and the stale scope was not re-done. The brief itself passes `check-skills.py --brief` (`SKILLS GATE: PASS`).
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> `DO NOT DISPATCH … already ported … continue it` (exit 3, the expected continuation verdict).
- Merge state: PR **#2665** `Update sfm 0.2.7` is OPEN (`submit/sfm-0.2.5`, `mergedAt` null, head `7ef411d`); main's `mods/sfm.toml` carries 0.2.1/0.2.2/0.2.3/0.2.4 (read via GraphQL after the REST API answered a secondary-limit 403), so 0.2.5/0.2.6/0.2.7 ride the open PR and **0.2.8 is unused**.
- Manifest at gate: 0.2.7 at `7ec3f5b…` (current pin, no recut); delivered `sfm.hmod` 68,069 B sha `f4110c20…` -> bumped to 0.2.8 here.
- Author repo `AdLf0208/super_factory_manager_sfm` (default `main`); test branch at `7bf9afa` (0.2.7's docs commit) - no earlier green run was adoptable after the change.

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| the labelled target list | `World::labelled` / `Labelled` over `Slot { pos, side, index, item, count, can_take }` - already in the snapshot | present |
| the insert at the selected target | `ResourceHandler::{size, resource, amount, extract, insert, insert_any}` (the `insert` path shipped in 0.2.6, `insert_any` is the plain path) | present |
| the cursor | none - it is the port's own unsaved state in the compiled `Program` (upstream's `RoundRobin.nextIndex`) | n/a |
| the syntax | none - parser-only (`roundrobin : ROUND ROBIN BY (LABEL | BLOCK)`, part of `labelAccess`) | n/a |

**The family: `ROUND ROBIN BY BLOCK|BY LABEL` after a label access.** `RoundRobin` (a `RoundRobinBehaviour` of `Unmodified`/`ByBlock`/`ByLabel` plus upstream's `nextIndex`) is parsed after the label list and before the side/slot qualifiers, as the grammar has it. On each execution `positions` returns what the access reaches: every block plainly; for `BY LABEL` one label from the written list and all its blocks; for `BY BLOCK` one block from the deduplicated expanded list. The cursor lives in the parsed statement, so the compiled program - the manager's unsaved tick state - carries it across ticks and a program change (a recompile) resets it. Both `INPUT` and `OUTPUT` accept it. The glue plans under the state lock so the cursor survives the tick.

**TDD.** Red first, hosted (run **49982821232**, branch `370046f`): fmt `EXIT:0`, `cargo test` **64 passed; 4 failed** - `round_robin_is_read_after_the_labels`, `a_round_robin_output_alternates_between_its_targets`, `a_round_robin_input_alternates_between_its_sources`, `round_robin_by_label_rotates_the_labels_not_the_blocks` - `EXIT:101`; the e2e job separately passed on the old harness (`PASS` + `EXIT:0`), and the fifth new test (`a_plain_output_fills_the_first_target_every_tick`) is the differential and stayed green by design. Red log: `../_shared/evidence/github-actions-probes/sfm/run-49982821232/unit.log`. Green: **68 passed, 0 failed**.

**Ladder, hosted** (run **49993956616**, branch `test/github-actions-sfm` @ `7b72215`, the final 0.2.8 bytes): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **68 passed, 0 failed** `EXIT:0` · native-build `native-7ec3f5b-3961a8ff47a5 built and selected for its instance.` `EXIT:0`.

**In game, hosted** (the same run): default leg `PASS` + `EXIT:0` (phases A-R as before, plus **S**); inverted `SELFTEST=1` -> `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1`. Phase S's parsed values: `first tick: rr1 1 rr2 0`, `second tick: rr1 1 rr2 1` (the cursor rotated to the second target), and the plain differential `plain: rp1 2 rp2 0` (both ticks filled the first target).

**Coverage, this slice's families:**

| family | verdict |
|---|---|
| `ROUND ROBIN BY BLOCK` on OUTPUT: one target per execution, rotating | tested: unit `a_round_robin_output_alternates_between_its_targets` + e2e S |
| `ROUND ROBIN BY BLOCK` on INPUT: one source block per execution | tested: unit `a_round_robin_input_alternates_between_its_sources` |
| `ROUND ROBIN BY LABEL`: rotates the label list, not the blocks | tested: unit `round_robin_by_label_rotates_the_labels_not_the_blocks` |
| the parse (`BY` required, `BLOCK`/`LABEL`) | tested: unit `round_robin_is_read_after_the_labels` |
| the plain differential: no modifier fills the first target every tick | tested: unit `a_plain_output_fills_the_first_target_every_tick` + e2e S |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Upstream read** (behaviour, not code): `https://github.com/TeamDman/SuperFactoryManager`, tag `4.34.0-1.21.1`, commit `f5366c79c823ff52712130e69dd9c8166c70bd14` (shallow clone under `/tmp/opencode/sfm-upstream`, deleted after the findings). Files: `platform/minecraft/src/main/antlr/sfml/SFML.g4` (`labelAccess : label (COMMA label)* roundrobin? sidequalifier? slotqualifier?`; `roundrobin : ROUND ROBIN BY (LABEL | BLOCK)`), `ca/teamdman/sfml/ast/RoundRobin.java` (`nextIndex++ % length`; `BY_LABEL` picks one label then every position of it, `BY_BLOCK` dedupes positions across labels and picks one), and the jar's `assets/sfm/template_programs/round_robin.sfml` (`OUTPUT 128 dirt TO dest ROUND ROBIN BY BLOCK`, `INPUT FROM "storage a", "storage b" ROUND ROBIN BY LABEL`). The port keeps the same pick; the cursor rides in the compiled program instead of a Java object.

**Deviations recorded.** The cursor is per statement and rides in the compiled program (upstream's is per AST node); it is never saved, so a world reload restarts the rotation, and a program edit recompiles and resets it (upstream re-parses on a program change too). `ROUND ROBIN` without `BY` is refused: upstream's grammar requires `BY (LABEL | BLOCK)`, and the modifier trails the label list (`OUTPUT TO r1, r2 ROUND ROBIN BY BLOCK`), not `OUTPUT ROUND ROBIN TO …`. A label literally named `round`, `robin`, `by`, `block` or `label` cannot be addressed on a statement that uses the modifier (the keyword splits first; upstream's grammar reserves them too). `BY BLOCK` counts a position named by two labels once (upstream's `BlockPosSet`).

**Package:** `sfm.hmod` **70,274 B**, SHA-256 `7f89486357ec22a140071b89f48ca7f87c4199d4c5e5a18d6bef9f692ef7be48`, two builds byte-identical at 7ec3f5b; version inside `0.2.8`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` -> `7ec3f5b  made for` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.8)

> **0.2.8 - ROUND ROBIN.** `ROUND ROBIN BY BLOCK` / `ROUND ROBIN BY LABEL` after a label access rotates the pick between executions instead of using every target each time: by block, one labelled block per execution; by label, one label and all its blocks. The cursor lives in the compiled program (unsaved), so a reloaded manager starts from the first target again. Works on `INPUT` and `OUTPUT`. Everything else is unchanged: same language subset, same content, same gaps.

## Next slice

The next language family from §6's own line ("Language: `IF`/`THEN`/`ELSE`, `REDSTONE TRIGGER`, …"): **`IF`/`THEN`/`ELSE`** - a known gap line, and the biggest remaining statement family. It fits the machines tier as a condition over the same world snapshot the plan already builds: `IF <condition> THEN … ELSE … END` runs one block or the other. The in-game assertion: a program whose `IF` tests a labelled chest's item count runs the `THEN` output while the count holds and the `ELSE` output after the items are removed (the differential is the same program with the condition flipped). The pin surface to gate first: the grammar's condition forms (`has`, comparisons, `EACH`) against the snapshot's `Slot { index, count, item }`, and `ProgramContext`'s label resolution for conditions - no new game hook is needed.

## `IF`/`THEN`/`ELSE` (0.2.9, 2026-12-17)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (tools/e2e.sh launches the game --headless only and captures no frames; every assertion is a parsed inventory value), no frames, no visual claim
CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/if-then-else/gate-0.2.9.log`.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the `IF`/`THEN`/`ELSE` family), quoted verbatim in the gate log - a known §6 gap line, not new scope. The supplied brief `var/migration/brief-slice-sfm-topup.md` still described the `EMPTY SLOTS IN` slice (as it did for 0.2.7 and 0.2.8); the artefact (this file's tail + the task) wins and the stale scope was not re-done. The brief passes `check-skills.py --brief` (`SKILLS GATE: PASS`).
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> `DO NOT DISPATCH … already ported … continue it` (exit 3, the expected continuation verdict).
- Merge state: PR **#2665** `Update sfm 0.2.8` is OPEN (`submit/sfm-0.2.5`, `mergedAt` null); main's `mods/sfm.toml` carries 0.2.1/0.2.2/0.2.3/0.2.4, so 0.2.5/0.2.6/0.2.7/0.2.8 ride the open PR and **0.2.9 is unused**.
- Manifest at gate: 0.2.8 at `7ec3f5b…` (current pin, no recut); delivered `sfm.hmod` 70,274 B sha `7f894863…` -> bumped to 0.2.9 here.
- Author repo `AdLf0208/super_factory_manager_sfm` (default `main`); test branch at `7a8562da` (0.2.8's docs commit) - no earlier green run was adoptable after the change.

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| the condition's world reads | `World { reachable, labels, slots }`, `World::{slots_at, sides_with_slots}`, `Slot { pos, side, index, item, count, can_take }`, `Side`, `SlotRanges::contains`, `Filter::matches`, `Pattern` - all already in the snapshot | present |
| running one branch or the other | the port's own `plan` over parsed statements (no game hook) | n/a |
| `REDSTONE` condition | no redstone level is read into the snapshot, and the SDK has no redstone symbol | refused (recorded gap) |
| `WITH`/`WITHOUT` clause | not ported (§6) | refused |

No new SDK symbol: the condition is a read of the snapshot `support::snapshot` already builds.

**The family: `IF`/`THEN`/`ELSE`.** The parser is now a scope stack (trigger / `IF`), so `IF <boolexpr> THEN … [ELSE …] END` nests inside a trigger and inside another `IF`, and an `ELSE IF` chain folds into nested `IF`s in the else block (upstream's `ASTBuilder` builds them the same way). The condition subset is upstream's `boolexpr` minus what this slice cannot serve: `TRUE`, `FALSE`, `NOT`, `AND`, `OR` and parentheses, plus `[setOp] <labelAccess> HAS <comparison> <number> [resource] [EXCEPT …]` with every `setOp` (`OVERALL` the default, `SOME`, `EVERY`, `EACH` as its alias, `ONE`, `LONE`) and every comparison (`GT`/`>` `LT`/`<` `EQ`/`=` `LE`/`<=` `GE`/`>=`). The evaluation is upstream's `BoolHas.test`: one count per labelled position (a `SIDE`/`SLOTS` qualifier narrows it, the item filter narrows it), the comparison on each and once on the total, and the set operator over the per-position results. `plan` runs the chosen block in the same pending list, so an `INPUT` inside a branch is still pending after it.

**TDD.** Red first, hosted (run **50006661762**, branch `63133f7`): fmt `EXIT:0`, `cargo test` **68 passed; 11 failed** - every new test panicked with `IF is not a statement this slice runs`, `EXIT:101`; the e2e job separately passed on the old harness. (A first red run, 49999384856, stopped at `fmt --check` because the red tests were not rustfmt-clean; it was re-run fmt-clean.) Green: **79 passed, 0 failed**.

**Ladder, hosted** (run **50024209451**, branch `test/github-actions-sfm` @ `ceb49e0`, the final 0.2.9 bytes): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **79 passed, 0 failed** `EXIT:0` · native-build `native-7ec3f5b-d0f6e12f0123 built and selected for its instance.` `EXIT:0`.

**Runs before the final one, kept honestly (all recorded, no green claimed from them):**
- 49999384856: the first red attempt, stopped at `fmt --check` (the red tests were not rustfmt-clean); not a TDD red.
- 50012416458: the first green attempt, failed on a real parser defect - a condition that completes on its own line (`IF … THEN` in one line) was only finished on the next line, so every one-line `IF` errored with `THEN ends the condition; a statement starts on its own line`. Fixed by one `feed_condition` helper used by `IF`, `ELSE IF` and continuation lines; the pure runtime was then pre-checked in a scratch crate under `/tmp/opencode` (69 passed, clippy clean - a development aid, not evidence) before re-running.
- 50017666839: green on the same code, but before the manifest bump to 0.2.9, so it was not the final bytes; re-run after the bump.

**In game, hosted** (the same final run): default leg `PASS` + `EXIT:0` (phases A-T). Phase I now uses a `REDSTONE` condition as the unreadable program: `program error: line 2: REDSTONE conditions are not in this slice` with `state=invalid`. The new phase T's parsed values: `count holds: tthen 5 telse 0` (the condition chest held 3 diamonds, so `>= 3` ran the THEN block), `count emptied: tthen 5 telse 5` (another program emptied the chest, the same `IF` took ELSE), `> 3 with 3: tthen 5 telse 10` (3 is not `> 3`, so the operator is read, not just the branch). Inverted `SELFTEST=1` -> `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1`.

**Coverage, this slice's families:**

| family | verdict |
|---|---|
| `IF … THEN … ELSE … END` runs one block or the other from the snapshot | tested: unit `a_true_condition_runs_the_then_block`, `a_false_condition_runs_the_else_block` + e2e T |
| the default set operator is `OVERALL`, and `EVERY` counts positions | tested: unit `the_default_set_operator_is_overall` |
| `SOME`, `ONE`, `LONE` over the satisfied positions | tested: unit `some_one_and_lone_count_the_satisfied_positions` |
| the resource filter and `SLOTS` qualifier in a condition | tested: unit `a_condition_reads_resources_and_slot_ranges` |
| `NOT`/`AND`/`OR`/parentheses | tested: unit `not_and_or_and_parentheses_read_as_boolean_logic` |
| `ELSE IF` chains take the first true branch | tested: unit `an_else_if_chain_takes_the_first_true_branch` |
| nested `IF` runs inside its parent block | tested: unit `a_nested_if_runs_inside_its_parent_block` |
| what a block gathers is pending after it | tested: unit `what_a_block_gathers_is_still_pending_after_it` |
| `REDSTONE` condition | not ported: refused with a parse error (no redstone read in the slice) |
| `WITH`/`WITHOUT` clause, resource disjunction in a condition, `ROUND ROBIN` in a condition | not ported (recorded deviations below) |
| the rest of §6 | not ported / blocked, as listed there |

**Deviations recorded.** The condition subset is the one above: `REDSTONE`, `WITH`/`WITHOUT`, an `OR` resource disjunction and `ROUND ROBIN` inside a condition are refused (upstream's grammar allows them; `OR` reads as the boolean operator here). A statement after `THEN` on the same line is refused (one statement per line). Parentheses are split off condition words, so a label containing `(` or `)` cannot be addressed in a condition. A condition reads every labelled position (reachable or not, as upstream iterates them) but counts slots only where the snapshot has the container; an unreachable labelled block therefore counts as holding nothing. `SIDE`/`SLOTS` on a condition use the same per-distinct-slot-set rule as an IO statement.

**Upstream read** (behaviour, not code): `https://github.com/TeamDman/SuperFactoryManager`, tag `4.34.0-1.21.1`, commit `f5366c79c823ff52712130e69dd9c8166c70bd14` (shallow clone under `ports/_shared/upstream/sfm`, deleted after the findings). Files: `platform/minecraft/src/main/antlr/sfml/SFML.g4` (`ifStatement`, `boolexpr`, `setOp`, `comparisonOp`), `ca/teamdman/sfml/ast/{IfStatement,BoolHas,BoolExpr,BoolConjunction,BoolDisjunction,BoolNegation,BoolParen,BoolTrue,BoolFalse,BoolRedstone,SetOperator,ComparisonOperator,LabelAccess}.java`, `ASTBuilder.java` (`visitIfStatement`, `visitBooleanHas`, `visitSetOp`), and the jar's `assets/sfm/template_programs/if_statements.sfml` (the set-operator examples: `every a has = 5 stone`, `each …`, `some …`, `one …`, `lone …`, `overall …`, and "default behaviour is 'overall'"). The port keeps the same semantics; the block structure is the port's own scope stack, and the cursor-free conditions leave the compiled program unchanged.

**Package:** `sfm.hmod` **76,472 B**, SHA-256 `99297499a237104cfb6177ae8175f427cfbea2d7f03ed3de1c4b75018e62c0ab`, two builds byte-identical at 7ec3f5b; version inside `0.2.9`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` -> `7ec3f5b  made for` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.9)

> **0.2.9 - IF/THEN/ELSE.** `IF <condition> THEN … ELSE … END` runs one block or the other, nested and with `ELSE IF` chains. A condition is `TRUE`/`FALSE`, `NOT`/`AND`/`OR` with parentheses, or `<labels> HAS <comparison> <number> [resource] [EXCEPT …]` with the set operators `OVERALL` (the default), `SOME`, `EVERY`/`EACH`, `ONE` and `LONE`, counted per labelled block and overall as upstream does. `REDSTONE` conditions, `WITH` clauses and `ROUND ROBIN` inside a condition are not ported. Everything else is unchanged: same language subset, same content, same gaps.

## Next slice

The next language family from §6's own line ("Language: `IF`/`THEN`/`ELSE`, `REDSTONE TRIGGER`, `EMPTY SLOTS IN`, slot ranges, `ROUND ROBIN`, per-block `EACH`, quoted regex patterns, …"): **quoted regex patterns**. `REDSTONE TRIGGER` is the next word in that line but is gated on a pin surface that does not exist - a grep of the whole SDK api-source for `redstone` returns nothing, so a trigger or condition reading a signal level is `blocked(no-redstone-read)` until a pin exposes it (re-check at every pin). Quoted regex patterns need no game surface: the grammar's `resourceId` has a `string` alternative, and upstream reads a quoted string as a regex where a bare id is exact/glob. It fits the machines tier as the same parser/filter work: a pattern family over `Filter::matches`, proven in game by a program whose quoted pattern moves two differently named ingots while the unquoted exact id moves one. The pin surface to gate first: none - `Pattern` and `Filter` are the port's own; the work is keeping "this token was quoted" through `tokenise` and a documented regex subset (no crate may be added, R9).

## Quoted resource regex patterns (0.2.10, 2026-12-17)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (tools/e2e.sh launches the game --headless only and captures no frames; every assertion is a parsed inventory value), no frames, no visual claim
CI: backend=buildpulse (ROUTE_DECISION backend=buildpulse kind=full runner_label=bp-ubuntu-latest-x64-2x); single backend for the final run: no other backend failed (earlier runs: github red 50040930849, sengi green 50058255476; the final re-run followed the README docs commit c3776d4, not a backend failure)

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/quoted-regex/gate-0.2.10.log`.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (quoted regex patterns), quoted verbatim in the gate log - a known §6 gap line, not new scope. The supplied brief `var/migration/brief-slice-sfm-topup.md` still described the `EMPTY SLOTS IN` slice; the artefact (this file's tail + the task) wins and the stale scope was not re-done. The brief was rewritten to this slice and passes `check-skills.py --brief` (`SKILLS GATE: PASS`).
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> `DO NOT DISPATCH … already ported … continue it` (exit 3, the expected continuation verdict).
- Merge state: PR **#2665** `Update sfm 0.2.9` is OPEN (`submit/sfm-0.2.5`, `mergedAt` null); registry `main`'s `mods/sfm.toml` carries 0.2.1/0.2.2/0.2.3/0.2.4, so 0.2.5..0.2.9 ride the open PR and **0.2.10 is unused**.
- Manifest at gate: `version = "0.2.9"` at `7ec3f5b…` (current pin, no recut); delivered `sfm.hmod` 76,472 B sha `99297499…` -> bumped to 0.2.10 here.
- Author repo `AdLf0208/super_factory_manager_sfm` (default `main`); test branch at `d5cb87f` (0.2.9's docs commit) - no earlier green run was adoptable after the change.

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| the resource pattern | `Pattern`/`Filter` are the port's own (`runtime.rs:348`, `:398`) over `Slot { index, count, item }` | n/a - no SDK symbol needed |
| the quoted token | `tokenise` keeps the quotes; `/sfm program`'s greedy `text` argument passes the raw rest of the line, so the harness can carry a quoted pattern | present |
| `REDSTONE TRIGGER` / `REDSTONE` condition | **re-measured at this pin**: the SDK crates DO expose redstone reads - `LevelTicksHost::{signal(pos, direction) -> i32, best_neighbor_signal(pos) -> i32, has_neighbor_signal(pos) -> bool}`, `HookId::{BlockSignal, IsSignalSource}`, `ShouldRedstoneWireConnectTo`, `block_state_is_redstone_conductor`, `level_is_redstone_conductor` | the old `blocked(no-redstone-read)` is **superseded**; still not implemented in this slice (scope) |

The 0.2.9 section's "grep of the whole SDK api-source for redstone returns nothing" is wrong at 7ec3f5b: it was measured against a missing extraction path. The SDK's crates tree has 97 matching lines (signal reads, fixtures, wire names), and `surface.json` lists `hook:should_redstone_wire_connect_to`.

**The family: upstream's `StringResource` resource pattern.** The grammar has `resourceId : (identifier) (COLON …)? # Resource | string # StringResource` (`SFML.g4:62-63`). `ASTBuilder.visitResource` (line 99) rewrites the unquoted text (`*` -> `.*`, `::` -> `:*:`, a trailing `:` -> `:*`) while `visitStringResource` (line 119) passes the quoted text verbatim; both go to `ResourceIdentifier.fromString`, which splits on `:` (1 part = name with namespace `.*`, 2 = namespace and name, 3-4 = resource-type fields) and matches each part with `RegexCache.buildPredicate`: a Java regex full match when the part holds one of `.?*+^$[](){}|\`, else `equalsIgnoreCase`. The port keeps the quotes in `tokenise`, `Pattern` is now a kind (`Id` keeps the old exact/glob rule; `Quoted` splits and matches per part), labels and `NAME` are unquoted where they are built, and the regex is the port's own engine over a documented subset (no crate may be added): literals, `.`, `[...]` classes, `* + ? {n,m}`, groups and `|`, escapes (`\.`, `\n`, `\d \w \s` and negations), and `^`/`$` only at the ends.

**TDD.** Red first, hosted (run **50040930849**, branch `7a5c6bb`, the push-triggered run): fmt/clippy job `EXIT:0`, `cargo test` **80 passed; 10 failed** of 90 - the new tests failed on the old exact/glob matching (and the two expected-error tests on programs the old parser accepted), `EXIT:101`; the e2e job separately passed on the unchanged harness (`PASS` + `EXIT:0`, inverted `EXIT:1`). Red log: `../_shared/evidence/github-actions-probes/sfm/run-50040930849/unit.log`. Green: **90 passed, 0 failed**.

**Ladder, hosted.** Final run **50068814027** (`test/github-actions-sfm` @ `c3776d4`, BuildPulse 2x runner): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **90 passed, 0 failed** `EXIT:0` · package build twice `BUILD_CMP=identical` · `cargo horizon-mod check` `CHECK_EXIT=0` · `fits --build 7ec3f5b` `7ec3f5b  made for` `FITS_EXIT=0` · native-build + e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1`. The first green run 50058255476 (Sengi) was green on the same code but its archive packed the branch's older README; the README was committed to the branch (`c3776d4`, `[skip ci]`) and the final run rebuilt from the final tree (verify-sdk-package then 1/1).

**In game, hosted** (the final run): default leg `PASS` + `EXIT:0` (phases A-U). The new phase U's parsed values: `quoted: uq iron 2 gold 2, usrc iron 0 gold 0` (the quoted `"minecraft:(iron|gold)_ingot"` moved both kinds), `exact: up iron 1 gold 0, usrc gold 1` (the unquoted exact id moved only iron and left the gold), `condition holds: uth 1 uel 0` and `condition emptied: uth 1 uel 1` (the same quoted pattern in `IF uq HAS >= 4 …` took THEN while the chest held 4 ingots and ELSE after it was emptied).

**Coverage, this slice's families.**

| family | verdict |
|---|---|
| a quoted resource token is a regex over namespace and name (upstream `StringResource`) | tested: unit `a_quoted_pattern_is_a_regex_over_the_resource_name`, `a_quoted_pattern_splits_its_namespace_from_its_name` + e2e U |
| a quoted part without metacharacters is exact, and a one-part pattern matches any namespace | tested: unit `a_quoted_pattern_without_metacharacters_is_exact_and_namespace_free` |
| the regex subset: `.` `[...]` `* + ?` `{n,m}` escapes, groups and `|`, full match, ends-anchors | tested: unit `a_regex_reads_dot_star_plus_question_and_a_class`, `a_regex_is_a_full_match_not_a_substring`, `an_escaped_metacharacter_is_literal` |
| an unsupported construct is refused, not mis-matched | tested: unit `a_regex_the_subset_cannot_read_is_refused`, `a_quoted_star_is_a_regex_quantifier_and_needs_something_before_it` |
| a quoted resource-type pattern (3+ parts) is refused | tested: unit `a_quoted_resource_type_pattern_is_refused` |
| the same pattern in a `HAS` condition | tested: unit `a_condition_reads_a_quoted_pattern_too` + e2e U |
| the bare-token exact/glob rule is unchanged (the differential) | tested: unit `a_bare_pattern_keeps_its_glob` |
| `REDSTONE TRIGGER` / `REDSTONE` condition | **not ported in this slice**; re-measured: the pin DOES expose signal reads (surface table), so the old blocked reason is corrected and it is a next-slice candidate |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Deviations recorded.** The port keeps its own bare-token rule (upstream lowercases and regex-tests any part with a metacharacter, so an unquoted `foo.bar` is a regex upstream but exact here). A quoted pattern is split on `:` like upstream, but exact parts compare ASCII case-insensitively and regex parts are case-sensitive. The regex is the documented subset; Java features outside it (`(?i)`, backreferences, lookarounds) are refused at compile time with a line error. A quoted pattern with 3+ colon parts is refused (upstream reads resource-type fields this item-only port does not serve). A token counts as quoted when it starts and ends with a quote (the tokeniser keeps them).

**Upstream read** (behaviour, not code): `https://github.com/TeamDman/SuperFactoryManager`, tag `4.34.0-1.21.1`, commit `f5366c79c823ff52712130e69dd9c8166c70bd14` (shallow clone at `../_shared/upstream/sfm`, pre-existing and gitignored; left untouched). Files: `platform/minecraft/src/main/antlr/sfml/SFML.g4` (`resourceId`), `ca/teamdman/sfml/ast/{ASTBuilder,ResourceIdentifier}.java`, `ca/teamdman/sfm/common/program/RegexCache.java`, and the jar's `assets/sfm/template_programs/*.sfml`.

**Package:** `sfm.hmod` **81,584 B**, SHA-256 `dcd524959e90c105d623e059125937320ca8f3e2526c611a5ff6877e7cf4cc0a`, built twice by the hosted workflow (`BUILD_CMP=identical`) at 7ec3f5b and deployed by `gh-slice.sh mirror`; version inside `0.2.10`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` -> `7ec3f5b  made for` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.10)

> **0.2.10 - quoted regex resource patterns.** A quoted resource id is upstream's `StringResource`: it is split on `:` into namespace and name, and each part is a regular expression when it holds a regex metacharacter, else an exact case-insensitive string. The port reads a documented regex subset (literals, `.`, `[...]` classes, `* + ?` and `{n,m}`, groups and `|`, escapes, anchors at the ends) and refuses anything outside it with a line error instead of matching differently. Bare ids keep their exact/glob rule. Everything else is unchanged: same language subset, same content, same gaps.

## Next slice

`REDSTONE TRIGGER` / the `REDSTONE` condition, now that the pin's signal reads are re-measured (`LevelTicksHost::{signal, best_neighbor_signal, has_neighbor_signal}`): a trigger that fires on a redstone level and a condition comparing one, read into the snapshot at the manager tick. The in-game assertion: a lever-powered manager runs a program while an unpowered twin does not (the differential is the same program with the lever off), and `IF REDSTONE > 0 THEN … ELSE … END` takes the branch that matches the measured level. The pin surface is present (this section's table); nothing is blocked. Alternatively `WITH` clauses or `MAX`/`EACH` retention are the next §6 language lines.


## REDSTONE trigger and condition (0.2.11, 2026-12-17)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (tools/e2e.sh launches the game --headless only and captures no frames; every assertion is a parsed inventory value), no frames, no visual claim
CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/redstone/gate-0.2.11.log`.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the REDSTONE paragraph), quoted verbatim in the gate log - a known §6 gap line, not new scope. The supplied brief `var/migration/brief-slice-sfm-topup.md` still described the 0.2.10 quoted-regex slice; it was rewritten to this slice and passes `check-skills.py --brief` (`SKILLS GATE: PASS`). The artefact (this file's tail + the task) wins and the 0.2.10 scope was not re-done.
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> `DO NOT DISPATCH … already ported … continue it` (exit 3, the expected continuation verdict).
- Merge state: PR **#2665** `Update sfm 0.2.10` is OPEN (`submit/sfm-0.2.5` @ `6f6b2cb`, `mergedAt` none); registry `main`'s `mods/sfm.toml` carries 0.2.1/0.2.2/0.2.3/0.2.4, so 0.2.5..0.2.10 ride the open PR and **0.2.11 is unused**.
- Manifest at gate: `version = "0.2.10"` at `7ec3f5b…` (current pin, no recut); delivered `sfm.hmod` 81,584 B sha `dcd52495…` -> bumped to 0.2.11 here.
- Author repo `AdLf0208/super_factory_manager_sfm`: `main` `c60fec6` (tag `sfm-0.2.10`), `test/github-actions-sfm` `0f6f604` at gate - no earlier green run was adoptable after the change.

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| the `REDSTONE` condition's signal | `LevelRef::best_neighbor_signal(self, &dyn Host, [i32;3]) -> Option<i32>` (generated handle) over `LevelTicksHost::best_neighbor_signal(pos) -> i32` (vanilla `SignalGetter.getBestNeighborSignal`) | present, used |
| the pulse trigger's power read | `LevelRef::has_neighbor_signal(self, &dyn Host, [i32;3]) -> bool` over `LevelTicksHost::has_neighbor_signal(pos)` | present, used |
| per-side signal | `LevelTicksHost::signal(pos, direction) -> i32`, `direct_signal`, `direct_signal_to`; `LevelRef::signal(...) -> Option<i32>` | present, not needed (upstream's trigger and condition read the best neighbour signal) |
| a signal-source block part | `HookId::BlockSignal`, `HookId::IsSignalSource`, `ShouldRedstoneWireConnectTo`, `BlockSignalEvent`, `IsSignalSourceEvent`, `ShouldRedstoneWireConnectToEvent` | present, not needed: this slice reads the level, it adds no signal-source part |

**The family: the pulse trigger and the signal condition.**
- `TriggerKind::{Timer { interval }, Redstone}` replaces the bare `interval`; `executions(trigger, tick, pulses)` answers 1 for a due timer and the pulse count for the redstone trigger (upstream's `RedstoneTrigger.tick` loops its block over the manager's unprocessed pulse count), and `due` is `executions > 0`.
- `EVERY REDSTONE PULSE DO … END` parses; `EVERY REDSTONE DO` is an error naming `PULSE`.
- `World` gains `redstone: i32` (the manager's best neighbour signal); `BoolExpr::Redstone { comparison, quantity }` tests it, the comparison defaulting to `>= 0` (`ASTBuilder.visitBooleanRedstone`), a strength past `i32::MAX` refused (`Redstone signal strength cannot be greater than …`).
- `redstone` is still a valid label name (the grammar's `identifier` includes the keyword): the condition parser reads it as a label when `HAS`, a comma, `SIDE`, `SLOTS`/`SLOT` or a side word follows.
- `src/support.rs`: the manager entry keeps upstream's `TRIGGERED` debounce and pulse queue (a rising edge of `has_neighbor_signal(pos) || has_neighbor_signal(pos.above())` is one pulse; the queue clears after a valid program tick, as `Program.tick` clears it); the snapshot reads `best_neighbor_signal(manager pos)`; `/sfm show` prints `redstone=<n>`.

**TDD.** Red first, hosted (run **50089276802**, the push-triggered run of the red commit): fmt/clippy job `EXIT:0`; `cargo test` **89 passed; 7 failed** of 96 - the new tests failed on the old behaviour (`REDSTONE is not a number` for the pulse forms, `REDSTONE conditions are not in this slice` for the condition forms), `EXIT:101`; the e2e job separately passed on the unchanged harness (`PASS` + `EXIT:0`, inverted `EXIT:1`). Red log: `../_shared/evidence/github-actions-probes/sfm/run-50089276802/unit.log`. Green: **98 passed, 0 failed** (two tests added in green: the measured-level condition and the pulse-count `executions`).

**Ladder, hosted.** Run **50097062106** (`test/github-actions-sfm` @ `3fcd89a`, GitHub-hosted ubuntu-24.04) was green end to end: fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **98 passed, 0 failed** `EXIT:0` · package build twice `BUILD_CMP=identical` · `cargo horizon-mod check` `CHECK_EXIT=0` · `fits --build 7ec3f5b` `7ec3f5b  made for` `FITS_EXIT=0` · native-build `EXIT:0` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1`. That run's archive packed the branch's older README (the README is inside the package and `prepare` does not copy it), so `verify-sdk-package.py` failed `package matches the tree differs: README.md`; the README was committed to the branch (`c5682b9`, `[skip ci]`) and the final run **50104149401** rebuilt from the final tree: fmt `EXIT:0` · clippy `EXIT:0` · `cargo test` **98 passed, 0 failed** `EXIT:0` · `BUILD_CMP=identical` · `CHECK_EXIT=0` · `FITS_EXIT=0` · native-build `native-7ec3f5b-f8524dcdfbf8 built and selected for its instance.` `EXIT:0` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL` + `EXIT:1`; `verify-sdk-package.py sfm` then 1/1.

**In game, hosted** (the same run), the new phase V's parsed values: `unpowered: vdst 0 vdst2 0` (neither manager runs), `powered once: vdst 5 vdst2 0` (one pulse runs the block once; the unpowered twin moves nothing), `still powered: vdst 5` (a signal that stays on is no new pulse; two more diamonds stayed in the source), `second edge: vdst 7` (the off/on edge runs again), `twin powered: vdst2 5` (the twin is alive and runs when it is powered itself); the state line read `redstone=15` while the redstone block sat beside the manager and `redstone=0` after it was removed; `redstone 15: vth 4 vel 0` (`IF REDSTONE > 0` took THEN), `> 15 at 15: vel 4` (the comparison is read, not just "there is power"), `redstone 0: vel 8` (ELSE unpowered).

**Coverage, this slice's families:**

| family | verdict |
|---|---|
| `EVERY REDSTONE PULSE DO … END` parses, one block run per pulse | tested: unit `a_redstone_pulse_trigger_parses`, `a_pulse_trigger_is_due_only_when_a_pulse_is_pending` + e2e V |
| a pulse trigger needs `PULSE` | tested: unit `a_redstone_pulse_trigger_needs_the_pulse_word` |
| `IF REDSTONE [<comparison> <number>]` parses and compares the signal | tested: unit `a_redstone_condition_parses_inside_an_if`, `a_redstone_condition_is_a_comparison_on_the_signal`, `a_redstone_condition_reads_the_measured_level` + e2e V |
| bare `REDSTONE` defaults to `>= 0` | tested: unit `a_bare_redstone_condition_defaults_to_greater_or_equal_zero` |
| a strength past `i32::MAX` is refused | tested: unit `a_redstone_comparison_is_at_most_an_integer` |
| `redstone` stays a label name | tested: unit `redstone_is_still_a_label_name` |
| the timer trigger is unchanged | tested: unit `a_timer_fires_on_the_manager_tick_its_interval_divides`, `a_pulse_trigger_is_due_only_when_a_pulse_is_pending` (timer runs once, not per pulse) |
| `WITH` clauses, non-item resources | not ported, as listed in §6 |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Deviations recorded.**
- The e2e power source is the tree's established `minecraft:redstone_block` placed/removed by `setblock` (no port drives a lever's `powered` state); "lever-powered" in the brief means externally powered.
- Power is read once per manager tick, so two power transitions inside one tick count as one pulse; upstream counts each `neighborChanged` edge.
- The `TRIGGERED` debounce and the pulse queue live in the manager's unsaved tick state, not a saved blockstate: a chunk reload while powered can count one pulse again (upstream's blockstate persists).
- The condition reads the best neighbour signal at the manager block only (upstream's `BoolRedstone`); the pulse trigger also reads the block above (upstream's `ManagerBlock.neighborChanged`).
- A bare `REDSTONE` condition is `>= 0`, which is true on every non-negative signal - upstream's own default, kept.

**Upstream read** (behaviour, not code): `https://github.com/TeamDman/SuperFactoryManager`, tag `4.34.0-1.21.1`, commit `f5366c79c823ff52712130e69dd9c8166c70bd14` (shallow clone at `../_shared/upstream/sfm`, pre-existing and gitignored; left untouched). Files: `platform/minecraft/src/main/antlr/sfml/SFML.g4` (`trigger`, `boolexpr`, `identifier`), `ca/teamdman/sfml/ast/{RedstoneTrigger,BoolRedstone,ASTBuilder}.java`, `ca/teamdman/sfm/common/block/ManagerBlock.java` (`neighborChanged`), `ca/teamdman/sfm/common/blockentity/ManagerBlockEntity.java` (the pulse counter), `ca/teamdman/sfml/ast/Program.java` (clears the queue), and the jar's `assets/sfm/template_programs/{redstone_item_move,redstone_signals}.sfml`.

**Package:** `sfm.hmod` **84,025 B**, SHA-256 `c1a0508e475929ec1175388a11481689cd1025d96e0b260e414493351c277756`, built twice by the hosted workflow (`BUILD_CMP=identical`) at 7ec3f5b and deployed by `gh-slice.sh mirror` (run 50104149401); version inside `0.2.11`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` -> `7ec3f5b  made for` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.11)

> **0.2.11 - REDSTONE.** `EVERY REDSTONE PULSE DO … END` runs its block once for every rising edge of the manager's redstone power (and not again while the signal stays on), and `IF REDSTONE [<comparison> <number>] THEN … ELSE … END` compares the manager's strongest neighbour signal, defaulting to `>= 0` as upstream does. `/sfm show` reports the level it read. Everything else is unchanged: same language subset otherwise, same content, same gaps.

## Next slice

The next language family from §6's own line ("Language: `IF`/`THEN`/`ELSE`, `REDSTONE TRIGGER`, `EMPTY SLOTS IN`, slot ranges, `ROUND ROBIN`, per-block `EACH`, quoted regex patterns, …"): **`WITH` clauses** (`resourceLimit : limit? resourceIdDisjunction with?`, and `HAS … with?` in a condition) - a known gap line that changes what a limit applies to: `INPUT 8 WITH EACH stone` caps per resource id combination instead of one shared total. It fits the machines tier as the same tracker work (`Budget`/`Spent` already key by item). The in-game assertion: a source chest holding 8 stone and 8 diamonds, `INPUT 8 WITH EACH * FROM src` moves 8 of each where the plain `INPUT 8` moves 8 in total; the condition form `IF src HAS >= 8 WITH EACH * THEN` takes THEN only while both ids hold 8. The pin surface to gate first: nothing new - it is parser and tracker work in `runtime.rs`.

## `WITH` clauses (0.2.12, 2026-12-17)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (tools/e2e.sh launches the game --headless and captures no frames; every assertion is a parsed ctl inventory or container value), no frames, no visual claim
CI: backend=groundbox (ROUTE_DECISION backend=groundbox kind=full runner_label=groundbox-2vcpu-ubuntu-2404, final acceptance run 50137021712); single backend: no other backend tried for that run (earlier TDD/fix dispatches routed github or groundbox as the queue dictated, and none failed as a backend)

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/with/gate-0.2.12.log`.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the `WITH` clauses paragraph), quoted verbatim in the gate log - a known §6 gap line, not new scope. The supplied brief `var/migration/brief-slice-super_factory_manager_sfm-topup.md` was rewritten to this slice and passes `check-skills.py --brief` (`SKILLS GATE: PASS`).
- **Re-derived upstream at the gate, and the tail's paraphrase is wrong**: `WITH` is not "what a limit applies to". `SFML.g4:48-50` `resourceLimit : limit? resourceIdDisjunction with? | limit with? | with`, `:70-77` `with : WITH withClause | WITHOUT withClause` over `withClause` = `TAG/#tag matcher` with `NOT`, `AND`, `OR` and parentheses, `:80-81` `tagMatcher`, `:114` `BooleanHas … resourceIdDisjunction? with? (EXCEPT …)?`. `ResourceLimit.matchesStack` -> `With.matchesStack` -> `ResourceType.getTagsForStack` filters a stack by its item tags. The per-id cap the tail describes is the already-ported `EACH` after a quantity (`quantity : number EACH?`), not `WITH`.
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> `DO NOT DISPATCH … already ported … continue it` (exit 3, the expected continuation verdict).
- Merge state at gate: PR **#2665** `Update sfm 0.2.11` is OPEN (`submit/sfm-0.2.5` @ `bda086f`, `mergedAt` none); registry `main`'s `mods/sfm.toml` carries 0.2.1/0.2.2/0.2.3/0.2.4, so 0.2.5..0.2.11 ride the open PR and **0.2.12 is unused**.
- Manifest at gate: `version = "0.2.11"` at `7ec3f5b…` (current pin, no recut); delivered `sfm.hmod` 84,025 B sha `c1a0508e…` -> bumped to 0.2.12 here.
- Author repo `AdLf0208/super_factory_manager_sfm`: `main` default, `test/github-actions-sfm` `444fa50` at gate - no earlier green run was adoptable after the change. Baseline: 98 unit tests at 0.2.11 (run 50104149401).

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| an item's tags | `Tags::item_tags(ItemKey) -> Option<Vec<TagKey>>` (`horizon-mod-vocab/src/world/tags.rs:85`, vanilla `Holder.tags()`) and `Tags::name(TagKey) -> Option<Identifier>` (`:43`) | present, used |
| the tag service and item keys | `Host::tags(&self) -> &dyn Tags` (`host/tags.rs:11`), `Host::item_key(&Identifier) -> Option<ItemKey>` (`host/items.rs:22`), `Identifier::parse` (`horizon-core/src/identifier.rs:55`) | present, used |
| the tag pattern | the port's own `Matcher`/`Regex` subset (`runtime.rs`), as a quoted resource pattern already is | n/a - no SDK symbol needed |
| the clause's grammar | none - parser and tracker work in `runtime.rs` | n/a |

**The family: upstream's `With`.** A `WITH` clause tests each stack's item tags before a resource limit counts it; `WITHOUT` negates the whole clause. A tag part is `*`-expanded to `.*` and then a full regex when it has a metacharacter, else `equalsIgnoreCase` (`RegexCache.buildPredicate`); a one-part pattern matches any namespace; a path element `**` matches the rest of the path and a pattern with more elements than the tag path fails (`TagMatcher.testPath`). The jar's `template_programs/tag_matching.sfml` documents the forms, and the upstream gametests (`MoveWithTagConjunction`, `MoveWithComplexWithClause`, `MoveWithTagMineable`, …) are the behavioural reference.

**The port's subset.** `Filter` gains `with: With`; `WithClause` is `Tag | Not | And | Or` (a parenthesis is grouping only), and `TagMatcher` reuses the port's documented regex subset. `INPUT`/`OUTPUT` read one `WITH`/`WITHOUT` clause after the resource ids and before `EXCEPT`; `HAS` reads one after its optional resource id and before `EXCEPT`. The with grammar ends an `AND`/`OR` chain when the next word cannot start a clause, so `… WITH TAG a AND b HAS …` keeps the outer `AND`. `World` carries a `TagTable` (item id -> tag ids); `support.rs` fills it once per program tick for the distinct item ids of the reachable labelled slots (`host.item_key` then `host.tags().item_tags/name`), so a tag filter costs one read per distinct item, not per slot.

**TDD.** Red first, hosted (run **50123859816**, the push-triggered run at `264c24b`): fmt `EXIT:0`; `cargo test` **98 passed; 4 failed** of 102 - the four new tests failed on the old behaviour (`WITH TAG` read as three resource ids; the `HAS … WITH` form refused), `EXIT:101`; the e2e job ran the new phase W against the 0.2.11 package and failed `FAIL: WITH #planks did not move the planks` + `EXIT:1` (the assertion is fail-capable against the previous package). Red logs: `../_shared/evidence/github-actions-probes/sfm/run-50123859816/` and `../_shared/evidence/sfm/with/e2e-hosted-red-50123859816.log`. Green attempts each found a real defect: 50128836379 (7 failed: the with parser resumed one token past its clause, so `FROM`/`AND` were eaten), 50130379734 (3 failed: the unit scene had no empty target slot, so the output had no target), 50132587361 (clippy `large_enum_variant` on `BoolExpr::Has`, fixed by boxing). Green: **111 passed, 0 failed** (run 50133884264; repeated in the final run).

**Ladder, hosted.** Final run **50137021712** (`test/github-actions-sfm` @ `06e3654`, `groundbox-2vcpu-ubuntu-2404`): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **111 passed, 0 failed** `EXIT:0` · package built twice `BUILD_CMP=identical` (89,224 B) · `cargo horizon-mod check` `CHECK_EXIT=0` · `fits --build 7ec3f5b` `FITS_EXIT=0` · native-build `native-7ec3f5b-ce7e50039904 built and selected for its instance.` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1`. Mirror: `../_shared/evidence/github-actions-probes/sfm/run-50137021712/`.

**In game, hosted** (the same run), the new phase W's parsed values: `with tag: wdst planks 3 log 0 stone 0, wsrc log 3 stone 3` (`#minecraft:planks` moved only the planks), `without tag: wdst2 planks 0 log 3 stone 3, wsrc log 0 stone 0` (the `WITHOUT` differential moved the log and stone), `composed: wdst log 2 planks 3, wsrc planks 2 stone 2 log 0` (`( TAG planks OR TAG logs ) AND NOT TAG planks` moved only the log), `one element: wdst pickaxe 0` (`minecraft:enchantable` is no tag the pickaxe is in) and `deep: wdst pickaxe 1` (`minecraft:enchantable/**` is), `condition: wth 1 wel 0` (`wcond HAS >= 2 WITH TAG minecraft:planks` took THEN at 2 planks), `> 2 at 2: wth 1 wel 1` (the comparison is read), `logs under planks: wth 1 wel 2` and `logs under logs: wth 2 wel 2` (the chest of logs fails the planks tag and satisfies the logs tag).

**Coverage, this slice's families.**

| family | verdict |
|---|---|
| `WITH TAG`/`#tag` filters an input/output by the stack's item tags | tested: unit `a_with_clause_filters_an_input_by_the_items_tags`, `a_tag_matcher_reads_a_namespace_and_its_path` + e2e W1 |
| `WITHOUT` negates the whole clause | tested: unit `without_tag_is_the_negation_of_the_clause` + e2e W2 |
| `NOT`/`AND`/`OR` and parentheses compose | tested: unit `a_with_clause_composes_with_not_and_or_parens` + e2e W3 |
| a one-part pattern matches any namespace | tested: unit `a_tag_matcher_without_a_namespace_matches_every_namespace` + e2e W2 |
| `*` is one path element, `**` takes the rest | tested: unit `a_tag_matcher_wildcards_one_element_and_double_star_takes_the_rest` + e2e W4 |
| `WITH` in a `HAS` condition, with its comparison | tested: unit `a_has_condition_reads_a_with_clause` + e2e W5-W7 |
| a with clause is not a resource id, and a resource before it survives | tested: unit `a_with_clause_is_not_a_resource_id`, `a_with_clause_after_a_resource_keeps_the_resource` |
| the clause ends before the rest of the condition | tested: unit `a_with_clause_ends_before_the_rest_of_a_condition` |
| a malformed clause is refused | tested: unit `a_with_clause_needs_a_tag` |
| an output with a tag clause still fills an empty slot | tested: unit `an_output_with_a_tag_clause_still_fills_an_empty_slot` |
| non-item resources, the comma-separated resource-limit list, `MAX` retention | not ported, as listed in §6 |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Deviations recorded.**
- One `WITH` clause per statement: the grammar's comma-separated `resourceLimitList` (each entry with its own limit and `WITH`) is not ported; `EXCEPT` stays statement-wide as upstream documents.
- The tag table is read once per program tick: a tag reload is seen on the next tick. An item whose tags the game cannot resolve matches no `WITH TAG` (fail-closed), so `WITHOUT` matches it. Only item tags are read (the pin's `item_tags`), which is what upstream's item resource type consults.
- Parentheses attached to a word are split like the condition parser's (`(TAG`), but a token such as `)AND` is not split.
- A `HAS` condition still reads one resource id (a resource disjunction there remains a gap).

**Upstream read** (behaviour, not code): `https://github.com/TeamDman/SuperFactoryManager`, tag `4.34.0-1.21.1`, commit `f5366c79c823ff52712130e69dd9c8166c70bd14` (shallow clone at `../_shared/upstream/sfm`, pre-existing and gitignored; left untouched). Files: `platform/minecraft/src/main/antlr/sfml/SFML.g4` (`resourceLimit`, `with`, `withClause`, `tagMatcher`, `BooleanHas`), `ca/teamdman/sfml/ast/{With,WithTag,WithConjunction,WithDisjunction,WithNegation,WithParen,TagMatcher,ResourceLimit,BoolHas}.java`, `ca/teamdman/sfml/ast/ASTBuilder.java` (`visitWith`, `visitWithTag`, `visitTagMatcher`), the jar's `assets/sfm/template_programs/tag_matching.sfml`, and the migrated gametests `MoveWith*`.

**Package:** `sfm.hmod` **89,224 B**, SHA-256 `21dd7ba66c166f937adb4c655e5687ff81f92a67dadd8b64996158417bca17a0`, built twice by the hosted workflow (`BUILD_CMP=identical`) at 7ec3f5b and deployed by `gh-slice.sh mirror` from run 50137021712; version inside `0.2.12`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.12)

> **0.2.12 - WITH clauses.** A resource limit and a `HAS` condition take `WITH`/`WITHOUT TAG <matcher>` (`#tag` shorthand, `*` and `**`, `NOT`, `AND`, `OR`, parentheses): a stack counts only when its item tags satisfy the clause, and `WITHOUT` negates the whole clause. One clause per statement; the comma-separated resource-limit list is still a gap. Everything else is unchanged: same language subset otherwise, same content, same gaps.

## Next slice

The comma-separated resource-limit list (`inputResourceLimits : resourceLimitList`), the one part of `WITH`'s own grammar still missing: `INPUT 3 RETAIN 5 stone, 4 dirt, WITH #mineable/axe, minecraft: WITH #ingots FROM a EXCEPT sand` gives every entry its own quantity/retention and its own `WITH` (the port has one filter and one budget per statement). It is parser and tracker work in `runtime.rs` (`Filter` per entry, the `Ledger` keyed per entry), no new pin surface. The in-game assertion: a source holding stone and dirt moves exactly 3 stone and 4 dirt under the two-entry program, where the single-entry `INPUT 3 stone, dirt` moves 3 in total; a `WITH #mineable/axe` entry moves only the axe-mineable item, and `EXCEPT` still applies statement-wide. Alternatively the `SIDE` forms `LEFT`/`RIGHT`/`FRONT`/`BACK` (needs a manager facing) or `MAX` retention.

## The comma-separated resource-limit list (0.2.13, 2026-12-18)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (tools/e2e.sh launches the game --headless and captures no frames; every assertion is a parsed ctl inventory or container value), no frames, no visual claim
CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04, run 50196114714); single backend: no other backend tried

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/resource-limit-list/gate-0.2.13.log`.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the comma-separated resource-limit list paragraph), quoted verbatim in the gate log - a known §6 gap line, not new scope. The supplied brief `var/migration/brief-slice-super_factory_manager_sfm-topup.md` was rewritten to this slice and passes `check-skills.py --brief` (`SKILLS GATE: PASS`).
- **Re-derived upstream at the gate**: `SFML.g4:44-45` (`inputResourceLimits : resourceLimitList`, `outputResourceLimits : resourceLimitList`), `:48-50` (`resourceLimitList : resourceLimit (COMMA resourceLimit)* COMMA?`; `resourceLimit : limit? resourceIdDisjunction with? | limit with? | with`), `:52-55` (`limit : quantity retention | retention | quantity`; `quantity : number EACH?`; `retention : RETAIN number EACH?`). `ASTBuilder:577-590` fills each entry's unset parts from the statement default (quantity max; retention 0 for INPUT, max for OUTPUT; an absent list is TAKE_ALL_LEAVE_NONE / ACCEPT_ALL_WITHOUT_RESTRAINT), `:594-630` defaults a missing id set to MATCH_ALL and a missing with to ALWAYS_TRUE, and `:300-330` puts `EXCEPT` on the whole `ResourceLimits` (statement-wide). `ResourceLimits.createInputTrackers` makes one tracker per entry and `InputStatement.gatherSlotsForCap` offers a slot to every matching tracker, so one slot can feed several entries, each with its own quantity/retention. The tail's contrast sentence ("the single-entry `INPUT 3 stone, dirt` moves 3 in total") describes the pre-slice port, not the grammar: a comma is an entry boundary, so the single-entry contrast is the comma-less `INPUT 3 stone dirt` (the port's lenient extension; upstream wants `OR` between ids of one entry).
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> `DO NOT DISPATCH … already ported … continue it` (exit 3, the expected continuation verdict).
- Merge state at gate: registry `main`'s `mods/sfm.toml` carries **0.2.12** as its newest version (PR #2746 `Update sfm 0.2.12` MERGED; #2665 `Update sfm 0.2.11` merged 2026-12-17T18:37Z); no open sfm PR, so **0.2.13 is unused**.
- Manifest at gate: `version = "0.2.12"` at `7ec3f5b…` (current pin, no recut); delivered `sfm.hmod` 89,224 B sha `21dd7ba6…` -> bumped to 0.2.13 here.
- Author repo `AdLf0208/super_factory_manager_sfm`: `main` default, `test/github-actions-sfm` `52f72d1` at gate - no earlier green run was adoptable after the change. Baseline: 111 unit tests at 0.2.12 (run 50137021712).

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| an item's tags (a `WITH` entry) | `Tags::item_tags(ItemKey) -> Option<Vec<TagKey>>` (`horizon-mod-vocab/src/world/tags.rs:85`) and `Tags::name(TagKey) -> Option<Identifier>` (`:43`), carried since 0.2.12 | present, already carried |
| the tag service and item keys | `Host::tags(&self) -> &dyn Tags` (`host/tags.rs:11`), `Host::item_key(&Identifier) -> Option<ItemKey>` (`host/items.rs:22`) | present, already carried |
| the list's grammar and per-entry trackers | none - parser and tracker work in `runtime.rs` | n/a |

**The family.** Upstream's `resourceLimitList`: a comma-separated list of entries, each `[quantity [EACH]] [RETAIN n [EACH]] [ids…] [WITH clause]` (any part may be absent, but an entry is not empty), with an optional trailing comma; every entry becomes its own input/output tracker with its own budgets and its own tag filter, and `EXCEPT` applies to all of them. The port: `Io` carries `limits: Vec<ResourceLimit>` (`ResourceLimit { quantity, retention, filter }`), the tokeniser keeps a comma as its own token (so a comma starts an entry while a space keeps the port's multi-id extension), `gather` offers each slot to every matching entry, the `Ledger` is keyed by (entry, block) and the output offers each pending stack to every matching output entry. Labels, `EXCEPT` lists, `SLOTS` ranges and `SIDE` lists skip the separator commas. A `HAS` condition keeps its single resource id and single `WITH` (the grammar has no list there).

**TDD.** Red first, hosted, in two runs because the e2e job is gated on a green ladder:
- Red A (the e2e phase alone, run **50145298530**, push-triggered): ladder green; phase X failed against the 0.2.12 package: `list: xdstA stone 3 dirt 0, xsrcA stone 2 dirt 5` / `FAIL: the dirt entry did not move 4 dirt` / `EXIT:1` (the old package read the two entries as one shared budget of 3).
- Red B (the unit tests, run **50148644425**): fmt `EXIT:0`; `cargo test` **114 passed; 8 failed** of 122, `EXIT:101` - `a_resource_limit_list_gives_every_entry_its_own_quantity`, `a_resource_limit_entry_reads_its_own_with_clause`, `the_statement_wide_except_applies_to_every_entry`, `a_resource_limit_entry_reads_its_own_retention`, `an_output_resource_limit_list_caps_each_entry`, `a_resource_limit_entry_can_be_a_bare_with_clause`, `a_resource_limit_list_entry_cannot_be_empty`, `each_block_and_the_resource_limit_list_compose`; e2e skipped (gated on the ladder). The three guard tests (`a_space_separated_id_list_stays_one_entry_with_one_budget`, `a_with_entry_moves_only_the_items_whose_tags_match`, `a_trailing_comma_before_from_is_allowed`) passed in red and stay green.

**Ladder, hosted.** Final run **50196114714** (`test/github-actions-sfm` @ `7e8c353`, GitHub-hosted `ubuntu-24.04`): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **122 passed, 0 failed** `EXIT:0` · package built twice `BUILD_CMP=identical` (91,217 B) · `cargo horizon-mod check` `CHECK_EXIT=0` · `fits --build 7ec3f5b` `7ec3f5b  made for` `FITS_EXIT=0` · native-build `native-7ec3f5b-ea4feadc739c built and selected for its instance.` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1`. Mirror: `../_shared/evidence/github-actions-probes/sfm/run-50196114714/`. Scheduling note: the first dispatch (run 50150814920) was routed to Sengi, sat queued for four hours with no runner, and was cancelled; the slice then ran GitHub-hosted.

**In game, hosted.** Phase X's parsed values (the same run): `list: xdstA stone 3 dirt 4, xsrcA stone 2 dirt 1` (two entries: 3 stone + 4 dirt); `shared: xdstB stone 3 dirt 0, xsrcB stone 2 dirt 5` (the comma-less form is one entry sharing one budget of 3); `per-entry with: xdstC log 3 stone 3, xsrcC log 2 stone 2` (the logs entry and the stone entry each moved under their own filter); `single with: xdstC log 5 stone 3, xsrcC stone 2` (one `WITH` for the whole statement takes the rest of the log and none of the stone); `except: xdstD stone 3 dirt 0 gold 2` (`EXCEPT dirt` applied to every entry).

**Coverage, this slice's families.**

| family | verdict |
|---|---|
| a comma-separated list gives every entry its own quantity | tested: unit `a_resource_limit_list_gives_every_entry_its_own_quantity` + e2e X1 |
| a comma-less id list stays one entry with one shared budget | tested: unit `a_space_separated_id_list_stays_one_entry_with_one_budget` + e2e X2 |
| every entry carries its own `WITH` clause | tested: unit `a_resource_limit_entry_reads_its_own_with_clause` + e2e X3/X3b |
| `EXCEPT` applies to every entry (statement-wide) | tested: unit `the_statement_wide_except_applies_to_every_entry` + e2e X4 |
| every entry has its own retention | tested: unit `a_resource_limit_entry_reads_its_own_retention` |
| an output list caps each entry | tested: unit `an_output_resource_limit_list_caps_each_entry` |
| an entry may be a bare `WITH` clause | tested: unit `a_resource_limit_entry_can_be_a_bare_with_clause` |
| an empty entry is refused; a trailing comma is allowed | tested: unit `a_resource_limit_list_entry_cannot_be_empty`, `a_trailing_comma_before_from_is_allowed` |
| `EACH` after `FROM`/`TO` composes with the list | tested: unit `each_block_and_the_resource_limit_list_compose` |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Deviations recorded.**
- A space-separated id list inside one entry stays one entry (the port's lenient extension); upstream's `resourceIdDisjunction` wants `OR` between ids.
- A `HAS` condition still reads one resource id and one `WITH` (a resource disjunction there remains a gap).
- A slot matching several entries is offered to each of them (upstream does the same through one tracker per entry); the plan may over-book a scarce slot, and the glue's extraction caps it, as upstream's capability extraction does.
- `RETAIN` is still read only before the ids (upstream's `limit` position).
- Only item tags are read (the pin's `item_tags`), as upstream's item resource type consults; `#minecraft:mineable/axe` is a BLOCK tag and never matches an item, so the in-game tag proof uses `#minecraft:logs` (the unit tests fabricate their tag table).

**Upstream read** (behaviour, not code): `https://github.com/TeamDman/SuperFactoryManager`, tag `4.34.0-1.21.1`, commit `f5366c79c823ff52712130e69dd9c8166c70bd14` (shallow clone at `../_shared/upstream/sfm`, pre-existing and gitignored; left untouched). Files: `platform/minecraft/src/main/antlr/sfml/SFML.g4` (`inputResourceLimits`, `outputResourceLimits`, `resourceLimitList`, `resourceLimit`, `limit`, `quantity`, `retention`), `ca/teamdman/sfml/ast/{ResourceLimit,ResourceLimits,Limit,InputStatement,OutputStatement}.java`, `ca/teamdman/sfm/common/program/{IInputResourceTracker,SharedQuantitySharedRetentionInputResourceTracker}.java`, `ca/teamdman/sfml/ast/ASTBuilder.java` (`visitInputResourceLimits`, `visitOutputResourceLimits`, `visitResourceLimitList`, `visitResourceLimit`).

**Package:** `sfm.hmod` **91,217 B**, SHA-256 `0d208f6265426a6a66abd9f583b68eb2b4e9d817ea823b2a4a83e5d9eced54b1`, built twice by the hosted workflow (`BUILD_CMP=identical`) at 7ec3f5b and deployed by `gh-slice.sh mirror` from run 50196114714; version inside `0.2.13`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.13)

> **0.2.13 - comma-separated resource-limit list.** `INPUT`/`OUTPUT` take a comma-separated list of resource limits, each entry with its own quantity, `EACH`, `RETAIN`, resource ids and `WITH`/`WITHOUT` clause (upstream's `resourceLimitList`, one tracker per entry); `EXCEPT` still applies statement-wide. A space-separated id list stays one entry. Everything else is unchanged: same language subset otherwise, same content, same gaps.

## Next slice

The rest of the `EVERY` interval grammar (`interval : NUMBER? GLOBAL? (PLUS NUMBER)? (TICKS|TICK|SECONDS|SECOND)`), the part of the trigger line the port still drops: a leading number (the interval's offset), a `+NUMBER` offset and the `GLOBAL` alignment keyword. It fits as pure timing work in `runtime.rs` (`due`/`executions` already take the manager tick; the parsed `Trigger` keeps only the interval), no new pin surface. The in-game assertion: with a manager tick reset to 0, `EVERY 20 TICKS +5 DO … END` moves nothing at 20 ticks and moves by 25, where `EVERY 20 TICKS DO` already moved at 20; the `GLOBAL` form schedules against the world's game time, proved by the two twins' counters disagreeing after a `/sfm tick` reset. Alternatively `FORGET <label list>` (`forgetStatement : FORGET label? (COMMA label)* COMMA?`, the port's FORGET takes none) or the `HAS` resource disjunction.

## The rest of the `EVERY` interval grammar (0.2.14, 2026-12-18)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (tools/e2e.sh launches the game --headless and captures no frames; every assertion is a parsed ctl inventory or container value), no frames, no visual claim
CI: backend=groundbox (ROUTE_DECISION backend=groundbox kind=full runner_label=groundbox-2vcpu-ubuntu-2404, run 50214156364); single backend: no other backend tried

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/every-interval/gate-0.2.14.log`.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the `EVERY` interval paragraph), quoted verbatim in the gate log - a known gap line, not new scope. The supplied brief `var/migration/brief-slice-super_factory_manager_sfm-topup.md` covers it and passes `check-skills.py --brief` (`SKILLS GATE: PASS`).
- **Re-derived upstream at the gate**: `SFML.g4:21-22` (`interval: NUMBER? GLOBAL? (PLUS NUMBER)? (TICKS | TICK | SECONDS | SECOND)` / `NUMBER_WITH_G_SUFFIX …`), `:243` (`GLOBAL : (G L O B A L) | G`), `:267` (`NUMBER_WITH_G_SUFFIX : [0-9]+[gG]`); `Interval.java` (`record ticks, alignment, offset`; `shouldTick` = `LOCAL -> manager.getTick() % ticks == offset`, `GLOBAL -> manager.getLevel().getGameTime() % ticks == offset`); `ASTBuilder:248-279` / `:281-304` (the first number is the interval, default 1; `SECONDS` ×20; `GLOBAL` sets the alignment; the number after `PLUS` is the offset, ×20 for `SECONDS`; the `Ng` form is GLOBAL).
- **Corrections of the tail's and the brief's paraphrase** (the artefact wins): the leading number is the **interval** (default 1), not "the interval's offset"; and the offset goes **before** the unit (`EVERY 20 +5 TICKS`), not after (`EVERY 20 TICKS +5` is a parse error, as upstream). The port follows the grammar; the e2e uses `EVERY 100 +40 TICKS`.
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> `DO NOT DISPATCH … already ported … continue it` (the expected continuation verdict).
- Merge state at gate: registry `main`'s `mods/sfm.toml` carries **0.2.12** as its newest version; PR #2815 `Update sfm 0.2.13` is **OPEN**, so **0.2.14 is unused**.
- Manifest at gate: `version = "0.2.13"` at `7ec3f5b…` (current pin, no recut); delivered `sfm.hmod` 91,217 B sha `0d208f62…` -> bumped to 0.2.14 here.
- Author repo `AdLf0208/super_factory_manager_sfm`: `main` `c60fec6e`, `test/github-actions-sfm` `68afee7b` at gate (the 0.2.13 docs commit; `src/` identical to this tree, so the previous cancelled attempt left nothing). Baseline: 122 unit tests at 0.2.13 (run 50196114714).

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| the `GLOBAL` clock | `LevelRef::game_time(&dyn Host) -> Option<i64>` (`Level.getGameTime`, API 381, side both; `horizon-mod-vocab` generated/mod_api_generated_host.rs:2079) | present, already carried |
| the grammar, the offset and the residue | none - parser and pure timing work in `runtime.rs` (`Interval::fires`, `due`/`executions`) | n/a |

**The family.** Upstream's `interval`: `[NUMBER] [GLOBAL] [+NUMBER] unit` (or `Ng [+NUMBER] unit`), where the leading number is the modulus (default 1), `SECONDS`/`SECOND` multiplies both numbers by 20, and `TICKS`/`TICK` does not. `Interval.shouldTick` is a residue on one clock: the manager's own tick for `LOCAL`, the level's game time for `GLOBAL`. The port: `TriggerKind::Timer(Interval { ticks, alignment, offset })`, `Clocks { manager_tick, game_time: Option<u64> }` passed to `due`/`executions`, and the glue reads `level.game_time(host)` once per manager tick (a `GLOBAL` interval does not fire when the level reports no game time).

**TDD.** Red first, hosted:
- Red A (the e2e phase alone, run **50203718164**): ladder green; phase Y failed against the 0.2.13 package - `+5 at 22: ya 5 yb 5` / `FAIL: EVERY 20 +5 TICKS did not move by tick 30` / `EXIT:1` (the old package drops `+5`, so the program is invalid and nothing moves).
- Red B (the type skeleton + the tests, run **50207902240**): fmt `EXIT:0`; `cargo test` **122 passed; 3 failed** of 125, `EXIT:101` - `a_global_timer_reads_the_level_game_time`, `a_timer_offset_is_a_residue_not_a_delay`, `an_interval_reads_its_whole_grammar` (all three fail at the parse gate: `GLOBAL is not TICKS or SECONDS`, `+5 is not TICKS or SECONDS`, `TICKS is not a number`); e2e skipped (gated on the ladder). Two earlier attempts were ladder red on formatting only (runs 50205923995, 50206548470: rustfmt hunks in `support.rs`/`runtime.rs`), recorded as spent, not as proofs.

**Ladder, hosted.** Final run **50214156364** (`test/github-actions-sfm` @ `13eec39`, Groundbox `groundbox-2vcpu-ubuntu-2404`; the first green run 50212380727 carried the same source without the README commit): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **125 passed, 0 failed** `EXIT:0` · package built twice `BUILD_CMP=identical` (93,040 B) · `cargo horizon-mod check` `CHECK_EXIT=0` · `fits --build 7ec3f5b` `FITS_EXIT=0` · native-build `native-7ec3f5b-02ea96c6fa92 built and selected for its instance.` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1`. Mirror: `../_shared/evidence/github-actions-probes/sfm/run-50214156364/`.

**In game, hosted (phase Y, parsed values).** `plain at 50: ya 5` then `plain at 110: yb 5` (offset 0 fires at 100, not before); `+40 at 50: ya 0 yb 10` (residue 40 fires by 50 where the plain timer had not); `game time 5493, offset 23` then `after the tick set: yb emerald 0 gold 5` (setting the manager tick to the `+20` residue fired the LOCAL twin at once and the GLOBAL twin not at all) and `fifty ticks later: yb emerald 5 gold 5` (the GLOBAL twin fired on the game-time schedule, exactly once).

**Coverage, this slice's families.**

| family | verdict |
|---|---|
| a missing number is one tick | tested: unit `an_interval_reads_its_whole_grammar` |
| `TICK`/`SECOND` singular units | tested: unit `an_interval_reads_its_whole_grammar` |
| `SECONDS` scales the interval and the offset | tested: unit `an_interval_reads_its_whole_grammar` |
| `GLOBAL` keyword and the `g` suffix | tested: unit `an_interval_reads_its_whole_grammar` + e2e Y3 |
| `+NUMBER` is a residue, not a delay | tested: unit `a_timer_offset_is_a_residue_not_a_delay` + e2e Y2 |
| `+ 5` as two tokens | tested: unit `an_interval_reads_its_whole_grammar` |
| `GLOBAL` reads the level's game time | tested: unit `a_global_timer_reads_the_level_game_time` + e2e Y3 |
| no game time means no `GLOBAL` fire | tested: unit `a_global_timer_reads_the_level_game_time` |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Deviations recorded.**
- An interval of 0 is refused (`an interval of 0 ticks never fires`); upstream's `% 0` would throw.
- An offset at or above the interval never fires (upstream's residue has no clamp; kept as is).
- The postfix order `EVERY 20 TICKS +5` is refused, as upstream's grammar refuses it; only `EVERY 20 +5 TICKS` parses.
- `GLOBAL` reads the level's game time; when the level handle reports none, the trigger does not fire (upstream would have thrown on a null level).

**Upstream read** (behaviour, not code): `https://github.com/TeamDman/SuperFactoryManager`, tag `4.34.0-1.21.1`, commit `f5366c79c823ff52712130e69dd9c8166c70bd14` (shallow clone at `../_shared/upstream/sfm`, pre-existing and gitignored; left untouched). Files: `platform/minecraft/src/main/antlr/sfml/SFML.g4` (`interval`), `platform/minecraft/src/main/java/ca/teamdman/sfml/ast/{Interval,ASTBuilder}.java` (`visitIntervalSpace`, `visitIntervalNoSpace`).

**Package:** `sfm.hmod` **93,040 B**, SHA-256 `ac8bc4b1bbe82e5454a9f992a52317811414654b1d4274ff1bf7bddd230bde17`, built twice by the hosted workflow (`BUILD_CMP=identical`) at 7ec3f5b and deployed by `gh-slice.sh mirror` from run 50214156364 (the README commit included; the same source without it built 92,586 B in run 50212380727); version inside `0.2.14`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.14)

> **0.2.14 - the rest of the `EVERY` interval grammar.** `EVERY [<n>] [GLOBAL] [+<offset>] TICKS|TICK|SECONDS|SECOND`: the number defaults to 1 and may carry the `g` suffix for `GLOBAL`; the `+NUMBER` offset is the residue that fires (`clock % ticks == offset`, both numbers ×20 with `SECONDS`); and a `GLOBAL` interval reads the level's game time instead of the manager's tick counter. An offset at or above the interval never fires, as upstream. Everything else is unchanged: same language subset otherwise, same content, same gaps.

## Next slice

`FORGET <label list>` (`forgetStatement : FORGET label? (COMMA label)* COMMA?`; the port's `FORGET` takes none, so it drops everything the inputs gathered): upstream builds a `LabelAccess` and forgets only the gathered resources whose source blocks carry those labels. It is parser plus ledger work in `runtime.rs` (`Statement::Forget` carries an optional label set, the gather ledger is keyed by source block), no new pin surface. The in-game assertion: source `a` holds diamonds and source `b` gold, `INPUT FROM a, b; FORGET a; OUTPUT TO c` moves the gold only, where the plain `FORGET` moves nothing and no `FORGET` moves both. Alternatively the `HAS` resource disjunction (`HAS >= 2 stone OR dirt`) or the `SIDE` forms `LEFT`/`RIGHT`/`FRONT`/`BACK` (needs a manager facing).

## `FORGET <label list>` (0.2.15, 2026-12-18)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (tools/e2e.sh launches the game --headless and captures no frames; every assertion is a parsed ctl inventory or container value), no frames, no visual claim
CI: backend=github (ROUTE_DECISION backend=github kind=full override=--backend (route said sengi), run 50271881292); single backend that ran: github - the first auto-routed Sengi dispatch (run 50263591536) sat queued with no runner for ~20 minutes and was cancelled; two red attempts before the test red were spent on fmt (run 50269602127) and a compile error (run 50270315424)

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/forget/gate-0.2.15.log`.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the `FORGET` paragraph), quoted verbatim in the gate log - a known §6 gap line, not new scope. The supplied brief `var/migration/brief-slice-sfm-topup.md` covers the same slice and passes `check-skills.py --brief`.
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> `DO NOT DISPATCH … already ported … continue it` (exit 3, the expected continuation verdict).
- Merge state: registry `main`'s `mods/sfm.toml` carries **0.2.13** as its newest version (PR #2815 `Update sfm 0.2.13` merged 2026-12-18T01:58:18Z; #2746 0.2.12 and #2665 0.2.11 merged the day before); `gh pr list --state open --search sfm` is empty, so 0.2.14 (this tree, delivered locally) and **0.2.15 are unused**.
- Manifest at gate: `version = "0.2.14"` at `7ec3f5b…` (current pin, no recut); delivered `sfm.hmod` 93,040 B sha `ac8bc4b1…` -> bumped to 0.2.15 here.
- Author repo `AdLf0208/super_factory_manager_sfm` (default `main` c60fec6); `test/github-actions-sfm` `13eec39` at gate - no earlier green run was adoptable after the change. Baseline: 125 unit tests at 0.2.14 (run 50214156364).

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| the gather ledger | the port's own `Pending { pos, side, slot, item, remaining }` | n/a - no SDK symbol |
| label resolution | `World::labelled` over the manager's label table | present, already carried |
| the grammar | none - parser work in `runtime.rs` (`forgetStatement`) | n/a |

**The family: `FORGET [<labels>]`.** Upstream's `ForgetStatement` holds the labels to forget (`ASTBuilder.visitForgetStatement` defaults an empty list to `USED_LABELS`) and its tick filters every pending input statement's label list, freeing the slots of the forgotten labels. The port: `Statement::Forget` carries `labels: Vec<String>` (`parse_forget` drops separator commas, unquotes, and dedupes in written order), and `plan_block` clears the pending ledger for a label-less `FORGET` or retains only the entries whose source block carries none of the named labels. Labels resolve through `World::labelled` (reachable positions), so an unreachable labelled block has nothing to forget.

**TDD.**
- Red A (the harness phase alone against the 0.2.14 package, run **50267394527**, manually dispatched on the same head): ladder green; e2e failed at phase Z with `forget a: zc diamond 0 gold 0, za 5 zb 5` / `FAIL: FORGET za dropped the gold too` / `EXIT:1` - the old parser ignored the labels and dropped everything.
- Red B (the type skeleton + 3 unit tests, run **50271010218**): fmt `EXIT:0`; `cargo test` **125 passed; 3 failed** of 128, `EXIT:101` - `a_forget_label_drops_only_what_that_label_gathered`, `a_forget_of_a_label_that_gathered_nothing_keeps_everything`, `forget_reads_a_comma_separated_label_list`, all at the parse gate with `ParseError … FORGET labels are not in this slice`; e2e skipped (gated on the ladder).
- Two attempts before Red B were ladder red on the change's own mistakes, recorded as spent, not proofs: run **50269602127** failed `fmt --check` (four hunks, fixed by hand) and run **50270315424** failed to compile (`E0277` - the parse call needed `.map_err(error)`).

**Ladder, hosted.** Final run **50271881292** (`test/github-actions-sfm` @ `6023203`, GitHub-hosted `ubuntu-24.04`, explicit override): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **128 passed, 0 failed** `EXIT:0` · package built twice `BUILD_CMP=identical` (93,670 B) · `cargo horizon-mod check` `CHECK_EXIT=0` · `fits --build 7ec3f5b` `7ec3f5b  made for` `FITS_EXIT=0` · native-build `native-7ec3f5b-2415a409b3c7 built and selected for its instance.` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1`. Mirror: `../_shared/evidence/github-actions-probes/sfm/run-50271881292/`.

**In game, hosted** (the same run), phase Z's parsed values: `forget a: zc diamond 0 gold 5, za 5 zb 0` (the diamonds stayed in za while the gold moved), `plain forget: zd diamond 0 gold 0` (no labels still drops everything), `no forget: ze diamond 5 gold 5` (the differential moves both).

**Coverage, this slice's families:**

| family | verdict |
|---|---|
| `FORGET <label>` forgets only the named source blocks' gathered resources | tested: unit `a_forget_label_drops_only_what_that_label_gathered` + e2e Z1 |
| a forget label that gathered nothing keeps everything | tested: unit `a_forget_of_a_label_that_gathered_nothing_keeps_everything` |
| the label list's parse (commas, a trailing comma, a quoted label, dedupe) | tested: unit `forget_reads_a_comma_separated_label_list` |
| the plain `FORGET` still drops everything | tested: unit `forget_drops_what_the_inputs_gathered` + e2e H and Z2 |
| no `FORGET` moves both (the differential) | tested: e2e Z3 |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Deviations recorded.** The port's ledger is keyed by source block, so a block addressed by two labels, one forgotten, loses everything gathered from it; upstream filters per input statement's label list and would keep the other label's share. An `INPUT` after the `FORGET` re-gathers the world's slots, so forgetting needs none of upstream's slot-transfer bookkeeping.

**Upstream read** (behaviour, not code): `https://github.com/TeamDman/SuperFactoryManager`, tag `4.34.0-1.21.1`, commit `f5366c79c823ff52712130e69dd9c8166c70bd14` (shallow clone at `../_shared/upstream/sfm`, pre-existing and gitignored; left untouched). Files: `platform/minecraft/src/main/antlr/sfml/SFML.g4` (`forgetStatement`), `ca/teamdman/sfml/ast/{ForgetStatement,ASTBuilder}.java` (`tick`, `visitForgetStatement`), and the jar's `assets/sfm/template_programs/forget.sfml`.

**Package:** `sfm.hmod` **93,670 B**, SHA-256 `5bf769ad6bcc222ab30635ae89ef4abf985d25547a4fabdfd58bd7b6274841d1`, built twice by the hosted workflow (`BUILD_CMP=identical`) at 7ec3f5b and deployed by `gh-slice.sh mirror` from run 50271881292; version inside `0.2.15`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.15)

> **0.2.15 - `FORGET <labels>`.** `FORGET` takes an optional comma-separated label list: with labels it drops only what the inputs gathered from those source blocks, so `INPUT FROM a, b; FORGET a; OUTPUT TO c` moves b's items and leaves a's pending; without labels it drops everything, as before. The list accepts a trailing comma and quoted labels, and repeats are read once. Everything else is unchanged: same language subset otherwise, same content, same gaps.

## Next slice

The next language family from §6's own line ("Language: … `HAS >= 2 stone OR dirt` …" is the disjunction): the `HAS` resource disjunction (`resourceIdDisjunction : resourceId (OR resourceId)*`), the one part of a condition's resource list still missing (a `HAS` reads one resource id, so `OR` there is only the boolean operator). It fits the machines tier as condition-parser work over the snapshot the port already reads, with no new pin surface: the disjunction ends where the next word cannot start a resource id, the same split rule the `WITH` grammar uses. The in-game assertion: a condition chest holding 2 stone and 2 dirt takes `IF hd HAS >= 4 stone OR dirt THEN … ELSE … END`'s THEN branch (4 across the disjunction), while `IF hd HAS >= 4 stone THEN` takes ELSE - the differential that proves `OR` joins the resource list and not the boolean expression. Alternatively the `SIDE` forms `LEFT`/`RIGHT`/`FRONT`/`BACK` (needs a manager facing) or `MAX` retention.

## The `HAS` resource disjunction (0.2.16, 2026-12-18)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (tools/e2e.sh launches the game --headless and captures no frames; every assertion is a parsed ctl inventory or container value), no frames, no visual claim
CI: backend=groundbox (ROUTE_DECISION backend=groundbox kind=full runner_label=groundbox-2vcpu-ubuntu-2404, run 50285589559); single backend: no other backend tried

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/has-disjunction/gate-0.2.16.log`.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the `HAS` disjunction paragraph), quoted verbatim in the gate log - a known §6 gap line, not new scope. The supplied brief `var/migration/brief-slice-sfm-topup.md` covers the same slice and passes `check-skills.py --brief`.
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> `DO NOT DISPATCH … already ported … continue it` (exit 3, the expected continuation verdict).
- Registry `main` head: `mods/sfm.toml`'s newest version is **0.2.13**; PR **#2880** `Update sfm 0.2.15` is OPEN (`submit/sfm-0.2.15`, `mergedAt` null), so 0.2.14 (this tree, delivered locally) and 0.2.15 ride it and **0.2.16 is unused**. No PR was opened or touched by this slice.
- Manifest at gate: `version = "0.2.15"` at `7ec3f5b…` (current pin, no recut); delivered `sfm.hmod` 93,670 B sha `5bf769ad…` -> bumped to 0.2.16 here.
- Author repo `AdLf0208/super_factory_manager_sfm` (default `main`); `test/github-actions-sfm` at `6023203` at gate - no earlier green run was adoptable after the change. Baseline: 128 unit tests at 0.2.15 (run 50271881292).
- Jar census (the exact jar): 18 `template_programs/*.sfml`; `changelog.sfml:232` documents `5 stone OR dirt, -- move 5 total (stone|dirt)`.

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| the condition's world reads | `World { labels, slots }`, `World::{slots_at, sides_with_slots}`, `Slot { pos, side, index, item, count }`, `Filter`/`Pattern` - all already in the snapshot | present |
| the grammar | none - parser work in `runtime.rs` (`SFML.g4:67 resourceIdDisjunction`) | n/a |

**The family: `resourceIdDisjunction` in a `HAS` condition.** Upstream's grammar is `resourceIdDisjunction : resourceId (OR resourceId)* OR?` (`SFML.g4:67`), used by both `resourceLimit` (`:48`) and `BooleanHas` (`:114`); `ASTBuilder.visitResourceIdDisjunction` (`:557`) collects every id into a `ResourceIdSet`, and `BoolHas.test` counts a slot when the set contains its item. The port: `has()` reads one resource id and then every `OR <resourceId>` that continues the list. `starts_resource_id` accepts a quoted string or a bare word that is not a reserved word (the grammar's `identifier` excludes the keywords), and `or_continues_resource_list` leaves the `OR` to the boolean operator when what follows reads like a new `HAS` operand (`<word> HAS`, `,`, `SIDE`, `SLOTS`/`SLOT`, `ROUND`) - the same "the clause ends where the next word cannot start one" split the `WITH` parser uses, and the reading upstream's own parser picks (whichever alternative completes).

**TDD.**
- Red A (the e2e phase alone, against the 0.2.15 package; run **50281098097**, Groundbox): ladder green; phase AA failed `disjunction: hthen 0 helse 0` / `FAIL: the HAS disjunction did not count both ids (4 across stone+dirt)` / `EXIT:1` - the old package reported `program set, but it does not compile: line 3: a condition needs <labels> HAS <comparison> <number>`.
- Red B (the 3 unit tests; run **50283370580**, Groundbox): fmt `EXIT:0`; `cargo test` **129 passed; 2 failed** of 131, `EXIT:101` - `a_has_condition_reads_a_resource_disjunction` and `a_resource_disjunction_reads_every_named_id`; the guard `a_resource_disjunction_ends_before_a_new_has_operand` passed in red and stays green. e2e skipped by `needs: ladder`.
- Spent, not a proof: run **50284501242** failed at `fmt --check` with two hunks (the reserved-word array and the `with_slots` call); both were applied verbatim from the hosted fmt log (no local rustfmt is allowed).

**Ladder, hosted.** Final run **50285589559** (`test/github-actions-sfm` @ `5717906`, Groundbox `groundbox-2vcpu-ubuntu-2404`): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **131 passed, 0 failed** `EXIT:0` · package built twice `BUILD_CMP=identical` (94,519 B) · `cargo horizon-mod check` `CHECK_EXIT=0` · `fits --build 7ec3f5b` `7ec3f5b  made for` `FITS_EXIT=0` · native-build `native-7ec3f5b-71875d1ef022 built and selected for its instance.` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1`. Mirror: `../_shared/evidence/github-actions-probes/sfm/run-50285589559/`.

**In game, hosted** (the same run), phase AA's parsed values: `disjunction: hthen 5 helse 0` (the chest held 2 stone + 2 dirt: 4 across the disjunction satisfies `>= 4`, so THEN ran) and `one id: hthen 5 helse 5` (the differential: `HAS >= 4 stone` sees only the 2 stone, so ELSE ran; the THEN chest kept its 5).

**Coverage, this slice's families:**

| family | verdict |
|---|---|
| `HAS` resource disjunction: `stone OR dirt` counts every named id | tested: unit `a_has_condition_reads_a_resource_disjunction` + e2e AA1 |
| the id list reads every `OR`-joined id | tested: unit `a_resource_disjunction_reads_every_named_id` |
| an `OR` that begins a new `HAS` operand stays the boolean operator | tested: unit `a_resource_disjunction_ends_before_a_new_has_operand` |
| one id is the differential (counts only its own resource) | tested: unit `a_has_condition_reads_a_resource_disjunction` + e2e AA2 |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Deviations recorded.**
- The grammar's trailing `OR?` (`stone OR` at the end of a list) is not accepted: the `OR` is left to the boolean parser, which then needs an operand. A degenerate form.
- The IO path's `resourceIdDisjunction` is unchanged: a space-separated id list is the port's lenient extension (the comma is the entry separator), and an `OR` there is still read as a token of that list; no item is named `or`, so the move set is the same.
- `starts_resource_id` treats a word starting with `#` as a tag-clause start, never a resource id (upstream's `identifier` has no `#`).

**Upstream read** (behaviour, not code): `https://github.com/TeamDman/SuperFactoryManager`, tag `4.34.0-1.21.1`, commit `f5366c79c823ff52712130e69dd9c8166c70bd14` (shallow clone at `../_shared/upstream/sfm`, pre-existing and gitignored; left untouched). Files: `platform/minecraft/src/main/antlr/sfml/SFML.g4` (`resourceIdDisjunction`, `resourceLimit`, `BooleanHas`, `identifier`), `platform/minecraft/src/main/java/ca/teamdman/sfml/ast/ASTBuilder.java` (`visitResourceIdDisjunction`, `visitBooleanHas`, `visitResourceLimit`), `.../ast/ResourceIdSet.java`, and the jar's `assets/sfm/template_programs/changelog.sfml` (the OR example) and `if_statements.sfml`.

**Package:** `sfm.hmod` **94,519 B**, SHA-256 `733c5bc7bac5af767319e4ebf03206f17dcc2955b23d1d577200dfe8295f882c`, built twice by the hosted workflow (`BUILD_CMP=identical`) at 7ec3f5b and deployed by `gh-slice.sh mirror` from run 50285589559; version inside `0.2.16`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.16)

> **0.2.16 - the `HAS` resource disjunction.** `IF <labels> HAS <comparison> <number> stone OR dirt THEN …` now counts every id the disjunction names, so `>= 4` is satisfied by 2 stone + 2 dirt; one id alone counts only its own resource. An `OR` that starts a new `HAS` form (`… OR b HAS …`) stays the boolean operator, and the qualifiers (`SIDE`, `SLOTS`, `WITH`, `EXCEPT`) still follow the list. Everything else is unchanged: same language subset otherwise, same content, same gaps.

## Next slice

The `SIDE` forms `LEFT`/`RIGHT`/`FRONT`/`BACK` (`side : … | LEFT | RIGHT | FRONT | BACK`), the one part of `sidequalifier` the port still drops: they resolve through the block's `facing` state where `TOP/BOTTOM/NORTH/…` are fixed directions, and `parse_side` already names `TOP`-style sides. It fits the machines tier as side resolution over the snapshot the port already reads. The pin surface to gate first: `LevelHost::{block_state, state_property}` is present at 7ec3f5b (read the `facing` property), and the port's manager block declaration has no `facing` property yet, so the slice must add one to `data/sfm/horizon/block/manager.json` (its own content) or record `blocked(no-facing-property)`. The in-game assertion: a manager placed with a known facing, a chest in front of it and one behind it, `INPUT FROM a FRONT SIDE` reads only the front chest where `INPUT FROM a` reads both; `RIGHT SIDE` reads the right one. Alternatively the fluid-resource family (`INPUT fluid FROM …`) is the next big machines gap.

## The SIDE forms LEFT/RIGHT/FRONT/BACK (0.2.17, 2026-12-18)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (tools/e2e.sh launches the game --headless and captures no frames; every assertion is a parsed ctl inventory or container value), no frames, no visual claim
CI: backend=github (ROUTE_DECISION backend=github kind=full override=--backend (route said sengi), run 50385128806); single backend: no other backend tried

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/side-forms/gate-0.2.17.log`.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the `SIDE` forms paragraph), quoted verbatim in the gate log - a known §6 gap line, not new scope. The brief `var/migration/brief-slice-sfm-topup.md` covers the same slice.
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> `DO NOT DISPATCH … already ported … continue it` (the expected continuation verdict).
- Merge state: PR **#2880** `Update sfm 0.2.16` is OPEN (`submit/sfm-0.2.15`, `mergedAt` null); registry `main`'s `mods/sfm.toml` carries 0.2.13 as its newest version, so 0.2.14..0.2.16 ride the open PR and **0.2.17 is unused**. No PR was opened or touched by this slice.
- Manifest at gate: `version = "0.2.16"` at `7ec3f5b…` (current pin, no recut); delivered `sfm.hmod` 94,519 B sha `733c5bc7…` -> bumped to 0.2.17 here.
- Author repo `AdLf0208/super_factory_manager_sfm` (default `main`); `test/github-actions-sfm` at `df0a1a2` at the gate - no earlier green run was adoptable after the change. Baseline: 131 unit tests at 0.2.16 (run 50285589559).

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| a labelled block's facing | `LevelRef::block_property(pos, key)` (generated handle, `horizon-mod-vocab/generated/mod_api_generated_host.rs:2021`) over `LevelHost::state_property` (`wire_guest_generated.rs:106`, wire 1387) and `LevelHost::block_state` (`:104`, wire 1385) | present, used |
| the manager's own facing | its template is `minecraft:spawner`, which has no `facing` property, and `default_state` may only change a property the template already has (`docs/modpacks.md:236`) | not available - and not needed: upstream resolves per labelled block (`SideQualifier.resolve(blockState)`, `ResourceType.java:200`) |
| the grammar | none - parser work in `runtime.rs` (`side : … | LEFT | RIGHT | FRONT | BACK`) | n/a |

**The family: relative sides.** `Side`'s one `Relative` variant is split into `Front`/`Back`/`Left`/`Right`; `Side::index(facing: Option<u8>)` resolves `FRONT` to the facing, `BACK` to its opposite, `LEFT` to one quarter turn clockwise and `RIGHT` counter-clockwise (upstream's `Direction.getClockWise`/`getCounterClockWise`), with `LEFT`/`RIGHT` unresolved on a vertical facing (upstream catches the rotation exception, its issue #445 fix) and every relative side unresolved on a block without a facing. `World` carries `facing: Vec<(Pos, u8)>` (the `facing` property of each labelled, reachable block as a `Direction::ALL` index, read once per tick with `block_property`), and `resolve_sides` passes each labelled block's own facing to `index`. `HORIZONTAL_FACING` and `FACING` are the one `facing` property in the state - a horizontal value is never up/down - so one read covers both of upstream's lookups.

**TDD.** Red first, hosted (run **50372960542**, branch `21080ec`): fmt `EXIT:0`; `cargo test` **133 passed; 3 failed** of 136, `EXIT:101` - `a_relative_side_resolves_through_the_blocks_facing`, `a_vertical_facing_has_no_left_or_right`, `a_relative_side_gathers_the_side_it_resolves_to` (each `assertion left == right failed, left: None`); the two guards (`an_absolute_side_ignores_the_facing`, `a_relative_side_without_a_facing_resolves_to_nothing`) passed in red and stay green; the e2e job was skipped by `needs: ladder`. Red log: `../_shared/evidence/sfm/side-forms/unit-hosted-red-50372960542.log`. Green: **136 passed, 0 failed**.

**Runs before the red proof (spent, recorded, no claim):** 50370121637 failed `fmt --check` (one hunk in `support.rs`, applied verbatim from the hosted log); 50371405307 failed to compile `E0560` (`World` had no field `facing` - the pushed tree was mixed: `support.rs` carried the facing read while `runtime.rs` no longer carried the field).

**Ladder, hosted.** Final run **50385128806** (`test/github-actions-sfm`, GitHub-hosted `ubuntu-24.04`, explicit override): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **136 passed, 0 failed** `EXIT:0` · package built twice `BUILD_CMP=identical` (96,542 B) · `cargo horizon-mod check` `CHECK_EXIT=0` · `fits --build 7ec3f5b` `7ec3f5b  made for` `FITS_EXIT=0` · native-build `native-7ec3f5b-2405f97222e7 built and selected for its instance.` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1`. The run before it, **50381540546**, was green on the same sources but its archive packed the author repo's older README (`verify-sdk-package` FAIL: `package matches the tree differs: README.md`; `prepare` copies only `Cargo.toml horizon-mod.toml src assets data tools .cargo`), so the README was committed to the branch (`22eb378`, `[skip ci]`) and the final run rebuilt from the final tree. Two green attempts before it were red on the harness, not the port: 50373757601 failed clippy `collapsible_if` (fixed with the suggested let-chain) and 50375253436 failed the new phase because the furnace had no label (`FAIL: TOP did not reach the furnace's input slot`), and 50378259539 failed at the old plain-furnace leg (below). Mirror: `../_shared/evidence/github-actions-probes/sfm/run-50381540546/`.

**In game, hosted** (the same run), phase AB's parsed values: `fill: f [1, 20]` (a relative side inserted into the furnace's input and fuel slots), `top: at dirt 1, fuel 20` (TOP read the input and not the fuel), `FRONT: af coal 1, fuel 19`, `BACK: ab coal 1, fuel 18`, `LEFT: al coal 1, fuel 17`, `RIGHT: ar coal 1, fuel 16` (each relative side extracted one fuel), `no facing: aw bottles 0, stand 3` (a brewing stand has no `facing`: `FRONT` resolved to no side), `plain stand: aw bottles 3, stand 0` (the plain form read the same stand), `chest front: ad diamond 5, ac 0` (a chest's `FRONT` resolved through its own horizontal facing).

**Coverage, this slice's families:**

| family | verdict |
|---|---|
| `LEFT`/`RIGHT`/`FRONT`/`BACK` resolve through the labelled block's `facing` | tested: unit `a_relative_side_resolves_through_the_blocks_facing` + e2e AB2-AB5 |
| `FRONT` on a vertical facing is the facing, `BACK` its opposite, `LEFT`/`RIGHT` unresolved | tested: unit `a_vertical_facing_has_no_left_or_right` |
| a relative side drives gather and insert | tested: unit `a_relative_side_gathers_the_side_it_resolves_to` + e2e AB0/AB1 |
| a block without a facing property resolves to no side | tested: unit `a_relative_side_without_a_facing_resolves_to_nothing` + e2e AB6 |
| an absolute side ignores the facing | tested: unit `an_absolute_side_ignores_the_facing` |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Deviations recorded.**
- The manager block cannot carry a `facing` property (its spawner template has none and `default_state` cannot add one), and the slice does not need it: upstream resolves the side against the labelled block. Recorded rather than `blocked(no-facing-property)`.
- Measured in run 50378259539 and not explained here: `INPUT FROM f` (furnace, unqualified) moved nothing, while the four explicit relative sides each moved fuel. The unqualified path dedupes sides by their slot-index list (deviation §4.6), so a block whose sides report overlapping lists may lose a side; this is outside this slice's family and is recorded as a measurement, not fixed.
- `block_property` is read once per labelled block per program tick; a facing changed mid-tick is seen on the next tick.

**Upstream read** (behaviour, not code): `https://github.com/TeamDman/SuperFactoryManager`, tag `4.34.0-1.21.1`, commit `f5366c79c823ff52712130e69dd9c8166c70bd14` (shallow clone at `../_shared/upstream/sfm`, pre-existing and gitignored; left untouched). Files: `ca/teamdman/sfml/ast/Side.java` (`resolve`: `HORIZONTAL_FACING` else `FACING`, `getClockWise`/`getCounterClockWise`/`getOpposite`, the caught exception for up/down), `SideQualifier.java` (one resolve per labelled position), `ca/teamdman/sfm/common/resourcetype/ResourceType.java:200` (the block state at the position being read).

**Package:** `sfm.hmod` **96,542 B**, SHA-256 `4bdccdbd54ebb02d9041b7cae726fd90e4c3f761b0d101e4e9de94473937f110`, built twice by the hosted workflow (`BUILD_CMP=identical`) at 7ec3f5b and deployed by `gh-slice.sh mirror` from run 50385128806; version inside `0.2.17`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.17)

> **0.2.17 - relative sides.** `LEFT`, `RIGHT`, `FRONT` and `BACK` in a `SIDE` list now resolve through the labelled block's own `facing` state instead of naming no side: `FRONT` is the facing, `BACK` its opposite, `LEFT`/`RIGHT` the clockwise/counter-clockwise turn (none on a block that faces up or down), and a block without a `facing` property leaves them unresolved. Everything else is unchanged: same language subset otherwise, same content, same gaps.

## Next slice

The fluid-resource family (`INPUT/OUTPUT <n> fluid FROM/TO <labels>`), the next big machines gap from §6 ("fluid/energy/chemical/redstone resources"): a fluid resource in the runtime beside the item one and a fluid-capability read/write in the glue, the same tracker machinery the item path uses. The pin surface to gate first: the FLUID capability key and a block that answers it in game (the SDK's fluids host exposes cauldron reads - `cauldron_content_for_block`, `cauldron_level` - so a water cauldron is the in-game oracle if `level.capability` serves a fluid handler; if no fluid capability key is exposed, record `blocked(no-fluid-capability)` and re-check at the next pin instead of inventing one). The in-game assertion: a water cauldron (level 3) as the source, `INPUT 1000 fluid FROM cauldron; OUTPUT TO tank` moves the water and empties the cauldron (read back by `cauldron_level`), while the item form moves nothing; the differential is the same program without the qualifier. Alternatively the `MAX` retention form.

## Fluid resources (0.2.18, 2026-12-19)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (tools/e2e.sh launches the game --headless and captures no frames; every assertion is a parsed ctl block state or inventory value), no frames, no visual claim
CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04, run 50408424227); single backend: no other backend tried

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/fluid/gate-0.2.18.log`.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the fluid-resource paragraph above), quoted verbatim in the gate log - a known §6 gap line, not new scope. The brief `var/migration/brief-slice-sfm-topup.md` covers the same slice and passes `check-skills.py --brief`.
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> `DO NOT DISPATCH … continue it` (exit 3, the expected continuation verdict).
- Registry `main` head: `mods/sfm.toml`'s newest version is **0.2.13**; PR **#2880** `Update sfm 0.2.17` is OPEN (`submit/sfm-0.2.15`, `mergedAt` null), so 0.2.14..0.2.17 ride it and **0.2.18 is unused**. No PR was opened or touched by this slice.
- Manifest at gate: `version = "0.2.17"` at `7ec3f5b…` (current pin, no recut); delivered `sfm.hmod` 96,542 B sha `4bdccdbd…` -> bumped to 0.2.18 here.
- Author repo `AdLf0208/super_factory_manager_sfm`; `test/github-actions-sfm` at `22eb378` at the gate. Baseline: 136 unit tests at 0.2.17 (run 50385128806).

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| the fluid capability | `FLUIDS: CapabilityKey<dyn ResourceHandler<FluidResource>>` (`horizon-mod-vocab/src/block/fluid_capability.rs:236`), served by `LevelRef::capability` | present, used |
| a block that answers it in game | the same file's contract: "a mod block's tanks and a cauldron: one tank holding the content its block has" (`:228-235`), and the game's `FluidAt::Cauldron` (`horizon-client/src/game/blocks/machines/native_fluids.rs`) | present: a water cauldron is the oracle, so the family is **not** `blocked(no-fluid-capability)` |
| reading the cauldron back | `FluidsHost::cauldron_level(BlockState) -> Option<u32>` (`horizon-mod-vocab/src/host/fluids.rs:20`); the harness reads the block state instead (`ctl block` -> `state`) | present, not needed by the glue |
| a fluid's id | `Host::fluid_key(&str) -> Option<FluidKey>` (`host/block_states.rs:14`) is the only direction exposed; no reverse read exists, so the glue inverts `Host::registry_entries("minecraft:fluid")` once per lookup (`fluid_names`) | present with a workaround, recorded below |
| fluid tags | `Tags::fluid_tags(FluidKey)` (`world/tags.rs:101`) | present, used |
| the grammar and trackers | none - parser and tracker work in `runtime.rs` | n/a |

**The family: a resource type on the resource id.** Upstream's `resourceId` is `mod:type:namespace:name` (`ResourceIdentifier.fromString`; the jar's `resource_types.sfml`: `INPUT fluid:: from a` is `sfm:fluid:*:*`). The port now reads 3-4 field ids (`fluid::`, `fluid::water`, `sfm:fluid:*:water`) into a typed `Pattern`, keeps 1-2 field ids on the port's own bare rule and quoted ids on upstream's four-field rule, and matches a pattern's type against the slot kind (`ResourceKind::Item` = `sfm:item`, `ResourceKind::Fluid` = `sfm:fluid`). An id-less limit is upstream's item `MATCH_ALL` and never reads a tank. `Slot`, `Pending` and `Move` carry the kind and the resource id (renamed from `item`, since a tank is not an item); the glue reads both capabilities for every labelled reachable block (`FLUIDS` beside `ITEMS`) and runs a move through the matching one. `TagTable` entries are keyed by (kind, id).

**The brief's syntax was corrected by the artefact.** The brief writes `INPUT 1000 fluid FROM cauldron`; upstream's `fromString` makes that the **item** type with name `fluid` (it moves nothing), while `resource_types.sfml` documents `fluid::` for fluids. The port implements the jar's forms and the e2e uses `fluid::`.

**TDD.**
- Red A (the harness phase alone against the 0.2.17 package, run **50397012099**): ladder green; phase AC failed `FAIL: the fluid output did not fill the target cauldron` + `EXIT:1`. Log: `../_shared/evidence/sfm/fluid/e2e-hosted-red-50397012099.log`.
- Red B (the type skeleton - every type and test in place, `Pattern::new` still refusing a type field - run **50402336386**): fmt `EXIT:0`; `cargo test` **137 passed; 8 failed** of 145, `EXIT:101` - `a_fluid_input_gathers_a_tank_and_the_output_targets_one`, `a_fluid_quantity_is_capped_in_millibuckets`, `a_full_resource_id_names_its_type_namespace_and_name`, `a_has_condition_counts_a_fluid_tank`, `a_quoted_resource_reads_its_type_field`, `a_resource_id_with_more_than_four_fields_is_refused`, `a_with_clause_filters_a_fluid_by_its_fluid_tags`, `the_fluid_shorthand_names_the_fluid_type_and_matches_water`; e2e skipped (`needs: ladder`). Log: `../_shared/evidence/sfm/fluid/unit-hosted-red-50402336386.log`. Green: **145 passed, 0 failed**.
- Runs before the proofs, kept honestly (all spent, no claim from them): **50394997305** (first harness red: AC's output line was written `OUTPUT TO act`, an item-typed output that cannot move the gathered fluid - a harness defect, superseded by the re-push); **50399439732** and **50400563877** (fmt red on the red skeleton); **50401341215** (compile `E0599`: `fluid_key_id` is not on the mod-facing `Host`; the id is derived from `registry_entries` + `fluid_key` instead); **50403163413** (ladder green, 145 tests, package built; e2e failed because the harness's cauldron helpers read `.name`/`.properties.level` while `ctl block` answers `.block`/`.state` - a harness read bug); **50405652819** and **50406863748** (e2e failed on the `grep -q` + `pipefail` SIGPIPE race in the pre-existing label assertions - harness flakes; the assertions were rewritten as `case` tests and a here-string).

**Ladder, hosted.** Final run **50408424227** (`test/github-actions-sfm`, GitHub-hosted `ubuntu-24.04`): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **145 passed, 0 failed** `EXIT:0` · package built twice `BUILD_CMP=identical` (100,416 B) · `cargo horizon-mod check` `CHECK_EXIT=0` · `fits --build 7ec3f5b` `7ec3f5b  made for` `FITS_EXIT=0` · native-build `native-7ec3f5b-…` built and selected `EXIT:0` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1`. Mirror: `../_shared/evidence/github-actions-probes/sfm/run-50408424227/`.

**In game, hosted** (the same run), phase AC's parsed values (two labelled cauldrons beside the cable network):
- `before: source minecraft:water_cauldron[level=3] target minecraft:cauldron`;
- `INPUT 1000 fluid:: FROM acs; OUTPUT fluid:: TO act` -> `fluid move: source minecraft:cauldron target minecraft:water_cauldron[level=3]` (the bucket moved; the show line read `tanks=12`);
- the item differential `INPUT 1000 FROM acs; OUTPUT TO act` -> `item form: source water_cauldron[level=3] target minecraft:cauldron` (nothing moved);
- `INPUT 500 fluid:: … OUTPUT fluid:: …` into a cauldron at level 2 -> `half bucket: source water_cauldron[level=2] target water_cauldron[level=3]` (one whole level, 334 mB).

**Coverage, this slice's families.**

| family | verdict |
|---|---|
| a resource type on the id: `fluid::`, `fluid::water`, `sfm:fluid:*:water` | tested: unit `the_fluid_shorthand_names_the_fluid_type_and_matches_water`, `a_full_resource_id_names_its_type_namespace_and_name` |
| a quoted id with a type field | tested: unit `a_quoted_resource_reads_its_type_field` |
| more than four fields refused | tested: unit `a_resource_id_with_more_than_four_fields_is_refused` |
| an item pattern never matches a fluid tank (and an id-less limit is item) | tested: unit `a_fluid_limit_does_not_gather_an_item_slot`, `the_item_form_moves_nothing_from_a_fluid_tank` + e2e AC2 |
| a fluid input gathers a tank and a fluid output targets one, in millibuckets | tested: unit `a_fluid_input_gathers_a_tank_and_the_output_targets_one`, `a_fluid_quantity_is_capped_in_millibuckets` + e2e AC1/AC3 |
| a `HAS` condition counts a tank | tested: unit `a_has_condition_counts_a_fluid_tank` |
| `WITH TAG` filters a fluid by its fluid tags | tested: unit `a_with_clause_filters_a_fluid_by_its_fluid_tags` |
| energy/chemical resources | not ported (§6) |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Deviations recorded.**
- The pin exposes no fluid-key-to-name read, so the glue inverts the fluid registry's own name list (`registry_entries("minecraft:fluid")` + `fluid_key`) for every fluid id it needs; a missing registry read leaves a tank's id empty, which matches no named pattern.
- A cauldron answers the fluid capability on every side with the same one tank; a statement dedupes the sides by their (kind, slot-index) list, so it reads it once, as it does a chest.
- Partial transfers between cauldrons are rounded to whole levels: extracting 500 mB from a full cauldron takes 334 and inserting it into an empty one takes 333, and the refused 1 mB rolls the tick back (the SDK's own `move_resources` retries; the port's move settles or rolls back, so nothing is lost). The e2e moves a bucket or into a tank with exactly one level of room.
- Components: a fluid's components ride in the `FluidResource` the glue re-reads from the tank; the runtime sees only the fluid id (a potion fluid and its plain form are one id there), so a filter cannot separate them.

**Upstream read** (behaviour, not code): `https://github.com/TeamDman/SuperFactoryManager`, tag `4.34.0-1.21.1`, commit `f5366c79c823ff52712130e69dd9c8166c70bd14` (shallow clone at `../_shared/upstream/sfm`, pre-existing and gitignored; left untouched). Files: `platform/minecraft/src/main/antlr/sfml/SFML.g4` (`resource`), `ca/teamdman/sfml/ast/{ASTBuilder,ResourceIdentifier}.java` (`visitResource`: `::` -> `:*:`, a trailing `:` -> `:*`, `*` -> `.*`; `fromString`: 1-4 fields, type default `sfm:item`), `ca/teamdman/sfm/common/resourcetype/FluidResourceType.java`, `ca/teamdman/sfm/common/registry/registration/SFMResourceTypes.java`, and the jar's `assets/sfm/template_programs/resource_types.sfml`.

**Package:** `sfm.hmod` **100,416 B**, SHA-256 `523a30f5ac27ea06ea6019b5de6c29aad9c370c7d77d56baa4310b6060ef75a5`, built twice by the hosted workflow (`BUILD_CMP=identical`) at 7ec3f5b and deployed by `gh-slice.sh mirror` from run 50408424227; version inside `0.2.18`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.18)

> **0.2.18 - fluid resources.** A resource id may name its resource type (`fluid::`, `fluid::water`, `sfm:fluid:*:water`) and a statement reads the capability of that type: `INPUT 1000 fluid:: FROM a; OUTPUT fluid:: TO b` moves millibuckets through the pin's fluid capability (a cauldron or a tank block is a fluid container like a chest is an item one), with the same quantities, retention, slots, `EACH`, `WITH` tag clauses and `HAS` conditions. An id-less limit stays an item one. Everything else is unchanged: same language subset otherwise, same content, same gaps.

## The water tank (0.2.19, 2026-12-19)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: headless (tools/e2e.sh launches the game --headless and captures no frames; every assertion is a parsed ctl block state, inventory count or /sfm show value), no frames, no visual claim
CI: backend=github (push-triggered run 50432836767 on test/github-actions-sfm, runner ubuntu-24.04; this slice's dispatched runs routed to github or groundbox by ROUTE_DECISION); single backend per run: no other backend tried in one run

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/water-tank/gate-0.2.19.log`.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the water-tank paragraph), quoted in `var/migration/brief-slice-sfm-topup.md`; the jar was re-derived before choosing the shape, and the brief's fill assertion was corrected by the artefact (below).
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> the expected continuation verdict.
- Registry `main` head: `mods/sfm.toml`'s newest version is **0.2.13**; PR **#2880** `Update sfm 0.2.18` is OPEN (`submit/sfm-0.2.15`), so 0.2.14..0.2.18 ride it and **0.2.19 is unused**. No PR was opened or touched by this slice.
- Manifest at gate: `version = "0.2.18"` at `7ec3f5b`; delivered `sfm.hmod` 100,416 B sha `523a30f5…` -> bumped to 0.2.19 here.
- Author repo `AdLf0208/super_factory_manager_sfm`; branch `test/github-actions-sfm`.

**The jar's tank, measured (the brief's assertion corrected by the artefact).** From the jar's water-tank entries (blockstate, both block models, both textures, loot table, recipe, advancement) and upstream 4.34.0 `WaterTankBlock`, `WaterTankBlockEntity`, `WaterNetworkManager` and the four water-tank gametests:
- the capacity is not a fixed size: `2^(n-1) * 1000` mB over the **active** members of the contiguous (six-way) tank network, 0 when none is active (`updateTankCapacity`; `WaterTankCapacityScalingGameTest` asserts 0/1000/2000/4000/8000/16000);
- a tank is active with two adjacent water **source** fluids (`hasWaterNeighbours`), which is what the block state `in_water` holds;
- the contents are full water while active and empty otherwise; `drain` hands water out **without draining**, and the tank's `FluidTank(0, fluidStack -> false)` refuses every fill.
So `OUTPUT fluid::water TO tank` fills nothing (the brief said it would), and the tank is the fluid family's own **source**, not a fillable container. The slice ports the measured behaviour and the e2e proves it in that direction.

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| the block and its own state property | content `Block` declaration: `state_properties` / `default_state` (`horizon-mod-vocab/src/content/content_declarations.rs:217-221`), carried blockstate | present, used (`in_water` boolean) |
| the active predicate | `neighbor_changed` Part hook (`hooks/neighbor_changed.rs`) + `LevelWriteHost::set_block_property` + `state_for_placement` | present, used |
| the fluid capability | `FLUIDS` (`block/fluid_capability.rs:236`) through `block_capability` (`parts/blocks.rs:68`) | present; `block_fluids`/`ModFluidTanks` declare a **static** tank list (`item/containers.rs:224`) and the artefact's capacity is network-dependent, so the provider answers it per lookup |
| reading water sources | `LevelRef::fluid_state` (`generated/mod_api_generated_host.rs:2245`) and `Host::fluid_key` | present, used |
| the grammar and trackers | none - parser and tracker work in `runtime.rs` | n/a |

**The family.** `runtime::water_tank_capacity(active_members)` is upstream's formula saturated at `i32::MAX`, and `runtime::water_tank_active(water_sources)` is its two-source predicate. `support::WaterTank` is the FLUIDS handler for the block: one tank, capacity over the six-way tank network (each member counted when active), holding water while the block is active, extraction answering water without changing anything, insertion and `is_valid` refusing. `support::WaterTankState` is the block Part that carries `in_water`: computed at placement (`state_for_placement`) and rewritten on the tick after a neighbour change (`neighbor_changed` schedules, `tick_block` writes the property).

**TDD.**
- Red (the family rule first, hosted): run **50419347012** (groundbox) - `cargo test` **145 passed; 2 failed**, exactly the two new tests (`a_water_tank_network_doubles_its_capacity_per_active_member`, `a_water_tank_is_active_from_two_water_sources`); e2e skipped (`needs: ladder`). Log: `../_shared/evidence/sfm/water-tank/unit-hosted-red-50419347012.log`.
- Green: **147 passed, 0 failed** in run 50432836767.
- Runs kept honestly (all spent, no claim from them): **50422065564** (fmt red on the new code); **50422714321** and **50425321933** (ladder green, e2e red: the long scenario left the player dead before AD); **50427710267** (ladder green, e2e red: `no sfm:water_tank in the inventory` - the client's inventory cache had not synced after `item replace`); **50429141099** (ladder green, e2e red: the water current pushed the player out of reach before the loot break; every tank assertion passed).

**Ladder, hosted.** Final run **50432836767** (`test/github-actions-sfm`, GitHub-hosted `ubuntu-24.04`, push-triggered at `6a546bd`): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` (0 warnings) · `cargo test` **147 passed, 0 failed** `EXIT:0` · package built twice `BUILD_CMP=identical` (109,043 B) · `cargo horizon-mod check` `CHECK_EXIT=0` · `fits --build 7ec3f5b` `FITS_EXIT=0` · native build `EXIT:0` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1`. Mirror: `../_shared/evidence/github-actions-probes/sfm/run-50432836767/`.

**In game, hosted** (the same run, phase AD):
- the tank placed through its own block item reads `sfm:water_tank[in_water=false]`, then `in_water=true` with two water sources beside it, and false again when they are removed;
- `/sfm show` counts `tanks=24 -> 30` (six sides of one tank, as a cauldron answers six);
- `INPUT fluid:: FROM tank; OUTPUT fluid:: TO w2` fills a cauldron (`w2 minecraft:water_cauldron[level=3]`) **twice** from the same tank - the second bucket proves the first extraction never drained it;
- the reverse `INPUT 1000 fluid:: FROM w1; OUTPUT fluid:: TO tank` leaves the source cauldron at level 3 (the tank refuses a fill);
- an inactive tank gives nothing (`w2 minecraft:cauldron`), and the item form moves nothing (the same empty cauldron);
- a broken tank drops itself (`drops {"sfm:water_tank":1}`, collected: `1 sfm:water_tank`).
Honest note: the long scenario left the player dead before AD (the log prints `player screen before AD: dead`); the harness respawns and re-enters the arena, and that recovery is in the log.

**Coverage, this slice's families.**

| family | verdict |
|---|---|
| the block, its item and its `in_water` state | tested: e2e AD (placed by its item, `in_water` false -> true -> false) |
| capacity `2^(n-1)` buckets over the network | tested: unit `a_water_tank_network_doubles_its_capacity_per_active_member` (0..5, 22, 23, 30, `u32::MAX`) |
| active from two water sources | tested: unit `a_water_tank_is_active_from_two_water_sources` + e2e AD |
| the fluid capability: a source that never drains, a fill refused | tested: e2e AD (two buckets, the refusal, the item-form differential) |
| the loot table | tested: e2e AD (`ctl break` + `drops`) |
| the recipe and advancement | not ported (content gap; next slice) |
| bucket pickup / place liquid | not ported (no bucket hook in the port) |

**Deviations recorded.**
- The provider is `block_capability` rather than `block_fluids`: the static tank list cannot express a capacity that depends on the active members of the network.
- Upstream's `int` arithmetic wraps (capacity 0 at 30+ active members); the port saturates at `i32::MAX` - recorded as an upstream defect fixed.
- The `in_water` state is corrected on the tick after a neighbour change (upstream writes it in `neighborChanged` itself). The capability read computes the predicate from the world, so a statement is right even in the tick before.
- No block entity: upstream keeps a `FluidTank` in one; the port derives the contents from the world.

**Upstream read** (behaviour, not code): `https://github.com/TeamDman/SuperFactoryManager`, tag `4.34.0-1.21.1`, commit `f5366c79c823ff52712130e69dd9c8166c70bd14` (shallow clone at `../_shared/upstream/sfm`, pre-existing and gitignored; left untouched). Files: `platform/minecraft/src/main/java/ca/teamdman/sfm/common/block/WaterTankBlock.java`, `common/blockentity/WaterTankBlockEntity.java`, `common/block_network/{BlockNetwork,WaterNetworkManager}.java`, `gametest/java/ca/teamdman/sfm/gametest/tests/water_tank/*.java`.

**Package:** `sfm.hmod` **109,043 B**, SHA-256 `c877433c55ca2bba6f71cd51c6cf054321fb7c8b3a24cc6f02214092319a9786`, built twice by the hosted workflow (`BUILD_CMP=identical`) at 7ec3f5b and deployed by `gh-slice.sh mirror` from run 50432836767; version inside `0.2.19`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.19)

> **0.2.19 - the water tank.** The fluid family's own SFM container: `sfm:water_tank` carries its jar blockstate, both models, both textures and its loot table, with its own `in_water` state (two adjacent water sources) and one fluid tank per side whose capacity is its network's (`2^(n-1)` buckets over the active tanks touching it, upstream's formula). It is a water source that can be drained without ever emptying, and it refuses every fill, as upstream's is. Everything else is unchanged: same language subset otherwise, same content, same gaps.

## Next slice

The water tank's carried recipe and advancement: the jar's `data/sfm/recipe/water_tank.json` (6 iron bars, 2 water buckets and 1 light weighted pressure plate as `gbg/gpg/gbg`) is not carried yet, and the parity rule wants every carried recipe crafted in game. In-game assertion: give the ingredients, open a crafting table, click them into the pattern, then assert the result slot reads `1 sfm:water_tank` and the grid is empty afterwards (`ctl screen` slots 100-108 and 200, the dialect proof's sequence). The energy resource family (`sfm:forge_energy`) stays gated: no block in game answers the ENERGY capability, so its e2e has no oracle until one exists.

## The water tank's recipe and advancement (0.2.20, 2026-12-19)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 2 frame(s), sha256 5b4c061e6b46a27e8829d5862ff145d5026103039f0768104d4e4f64e0a68d99 2bb892c889f6ff9a12328722468d3c0f650e5cbb0b47c02a6db1a209e208b76f, verdict recorded, PNGs deleted
CI: backend=github (push-triggered runs 50445700242 and 50448166246 on test/github-actions-sfm, runner ubuntu-24.04); single backend: no other backend tried

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/water-tank-recipe/gate-0.2.20.log`.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the water-tank recipe paragraph), quoted in `var/migration/brief-slice-sfm-topup.md`; the jar was re-derived before the shape was chosen (`unzip -l`/`unzip -p` on the ATM10 jar: `data/sfm/recipe/water_tank.json` and `data/sfm/advancement/recipes/misc/water_tank.json` exist).
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> exit 3 (already ported, continue it).
- Registry `main` head: `mods/sfm.toml`'s newest version is **0.2.13**; PR **#2880** `Update sfm 0.2.19` is OPEN (`submit/sfm-0.2.15`), so 0.2.14..0.2.19 ride it and **0.2.20 is unused**. No PR was opened or touched by this slice.
- Manifest at gate: `version = "0.2.19"` at `7ec3f5b`; delivered `sfm.hmod` 109,043 B sha `c877433c…` -> bumped to 0.2.20 here.
- Author repo `AdLf0208/super_factory_manager_sfm`; branch `test/github-actions-sfm`.

**The family: a carried recipe and its advancement.** The jar's `data/sfm/recipe/water_tank.json` is `gbg/gpg/gbg` with 6 `minecraft:iron_bars`, 2 `minecraft:water_bucket` and 1 `minecraft:light_weighted_pressure_plate`, yielding 1 `sfm:water_tank`; its advancement (`data/sfm/advancement/recipes/misc/water_tank.json`) unlocks it from a water bucket. The recipe is carried in 26.3's bare-string ingredient dialect; the advancement in 26.3's `recipe_unlocked` condition, whose key is `recipes` (a string) where 1.21.1 wrote `recipe`.

**The brief's grid assertion corrected by the artefact.** The brief (and the previous `## Next slice`) said the take leaves the grid empty. The two water buckets are container items, so the take returns two empty buckets into their grid cells (`menu_clicks.rs`'s `craft_grid_remainders`; measured in run 50443786582: `grid after the take: [{"count":1,"item":"minecraft:bucket","slot":101},{"count":1,"item":"minecraft:bucket","slot":107}]`). The harness asserts that no ingredient is left, that exactly those two remainders are there, and that the grid empties once they are taken back.

**Harness changes this slice (product bytes unchanged: `tools/` is not packed).**
- `launch()` runs `--offscreen` instead of `--headless`: a crafting-table menu is a client screen and `ctl screen` never answers without a renderer (the reason actuallyadditions and bigreactors launch offscreen). One frame is captured with the result in the slot.
- The manager's chunk is `forceload`ed: AD reads `/sfm show` from ~183 blocks away and an unloaded chunk reads as `no sfm:manager` (measured: run 50438263897 failed AD that way).

**TDD.**
- Red (the in-game phase alone, against the 0.2.19 package): run **50439480547** (push-triggered, `00011ac`, GitHub-hosted) - ladder green; e2e failed at AE, `result slot: {"item":null,"slot":200}` + `FAIL: the water tank recipe did not produce sfm:water_tank` + `EXIT:1`. No unit rule exists for a carried data file (no Rust change in this slice), so the in-game assertion is the family rule; the 0.2.18 fluid slice's Red A is the same shape. Log: `../_shared/evidence/sfm/water-tank-recipe/e2e-hosted-red-50439480547.log`.
- Runs kept honestly (all spent, no claim from them): **50438263897** (Groundbox; the first red attempt: AD failed on the chunk unload, fixed by the forceload) and **50443786582** (the craft and the grid assertions passed; the advancement assertion was wrong - the craft itself had already granted it - and was rewritten to a revoke/grant round trip).
- Green: **50445700242** at `88d5df0` - **147 passed, 0 failed**.

**Ladder, hosted.** Final run **50445700242** (`test/github-actions-sfm`, GitHub-hosted `ubuntu-24.04`): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` (0 warnings) · `cargo test` **147 passed, 0 failed** `EXIT:0` · package built twice `BUILD_CMP=identical` (108,957 B) · `cargo horizon-mod check` `CHECK_EXIT=0` · `fits --build 7ec3f5b` `FITS_EXIT=0` · native build `EXIT:0` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1`. Mirror: `../_shared/evidence/github-actions-probes/sfm/run-50445700242/`.

**Final bytes run 50448166246** (README only): the port's README is packed in the `.hmod` but `gh-slice.sh prepare` does not copy it, so the package from 50445700242 carried the author repo's older README and `verify-sdk-package.py sfm` reported `package matches the tree differs: README.md`. Per the campaign rule the drift was fixed by pushing `README.md` to the test branch (commit `939f856`) and re-running hosted - never by a host-side rebuild. That run repeated every verdict of 50445700242 (ladder `EXIT:0`s, e2e `PASS` + `EXIT:0`, inverted `SELFTEST=1` `FAIL` + `EXIT:1`); its second frame was read-open too (`2bb892c8…b76f`), verdict recorded, PNG deleted. Mirror: `../_shared/evidence/github-actions-probes/sfm/run-50448166246/`.

**In game, hosted** (the same run), AE's parsed values:
- `result slot: {"count":1,"item":"sfm:water_tank","slot":200}` - the jar's recipe forms in the table and yields one tank;
- `grid after the take: [{"count":1,"item":"minecraft:bucket","slot":101},{"count":1,"item":"minecraft:bucket","slot":107}]` - no ingredient left, the two bucket remainders;
- `advancement grant: Couldn't grant advancement sfm:recipes/misc/water_tank to Player… as they already have it` (the craft itself granted it), `advancement revoke: Revoked the advancement sfm:recipes/misc/water_tank from Player…`, the grant after the revoke confirmed, and `advancement grant @s only sfm:recipes/misc/no_such_recipe` answered `Unknown advancement`;
- the captured frame (read-open) shows the crafting table with the `gbg/gpg/gbg` grid (bars, buckets, plate) and one water tank in the result slot, plus the "New Recipe(s) Unlocked!" toast - it matches the parsed assertion; sha256 `5b4c061e…8d99`, verdict recorded, PNG deleted.

**Coverage, this slice's families.**

| family | verdict |
|---|---|
| the water tank recipe: crafted in a table, result id/count, ingredients consumed | tested: e2e AE |
| the water tank advancement: loads, is granted by the craft, revokes and re-grants, an unknown id refused | tested: e2e AE |
| the water tank block, its state, fluid capability, loot | tested in 0.2.19 (AD) |
| bucket pickup / place liquid | not ported (no bucket hook in the port) |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Deviations recorded.**
- The brief's "the grid is empty afterwards" is asserted as "no ingredients; the two bucket remainders; emptied after taking them" (the container rule above).
- No unit test: a carried recipe/advancement is data; the static dialect checker (`check_261_dialect.py`, exit 0 on the data tree) and the in-game craft are its proof.

**Upstream read** (behaviour, not code): the jar's own data files only (`data/sfm/recipe/water_tank.json`, `data/sfm/advancement/recipes/misc/water_tank.json`); no upstream Java was read for this data carry.

**Package:** `sfm.hmod` **109,830 B**, SHA-256 `d11ddc3984cdc2f37f9d209f2bf97f7237057d5ed2fa3f3bd80f0bec24ed4a43`, built twice by the hosted workflow (`BUILD_CMP=identical`) at 7ec3f5b and deployed by `gh-slice.sh mirror` from run 50448166246 (the README-only re-run after the 50445700242 e2e proof); version inside `0.2.20`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.20)

> **0.2.20 - the water tank's recipe and advancement.** The jar's `sfm:water_tank` recipe (6 iron bars, 2 water buckets and a light weighted pressure plate as gbg/gpg/gbg) and the advancement that unlocks it from a water bucket are carried in 26.3's dialect, so the tank crafts in a real table. The e2e now runs offscreen (a crafting menu needs a renderer), force-loads the manager's chunk, and crafts the recipe, takes the result and asserts the grid. Everything else is unchanged: same language subset, same content, same gaps.

## Next slice

The cable family's variants: §6's "all fancy/tough/tunnelled cables and every facade" line. The six carried cable blocks (`fancy_cable`, `tough_cable`, `tough_fancy_cable`, `tunnelled_cable`, `tunnelled_fancy_cable`, and their blockstates) exist in the jar but the network only accepts `sfm:cable` (`support.rs`'s `CABLE_KEY`), so a variant placed beside a chest would be a dead block. The slice carries the variants with their recipes (the jar's `tough_cable_horizontal`/`vertical` etc.) and makes cable membership accept every cable id, which fits the machines tier as the network's own discovery rule. In-game assertion: a labelled chest beside a `sfm:fancy_cable` that touches the manager is reached - `INPUT FROM x; OUTPUT TO y` moves 5 diamonds (`ctl container` reads 0 in x, 5 in y) - where the same rig with the plain cable removed moves nothing before the change (the differential), and the carried `tough_cable` recipe crafts its declared count in the table (AE's sequence). The energy resource family (`sfm:forge_energy`) stays gated: no block in game answers the ENERGY capability, so its e2e has no oracle until one exists.

## The cable family's variants (0.2.21, 2026-12-19)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 1 frame(s), sha256 5c0977dba03cbced003dbbd7e9c5c57eb069e3fb083109ed4c05f7c1e5672250, verdict recorded, PNGs deleted
CI: backend=groundbox (ROUTE_DECISION backend=groundbox kind=full runner_label=groundbox-2vcpu-ubuntu-2404); single backend: no other backend tried

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the cable variants paragraph), quoted in `var/migration/brief-slice-sfm-topup.md`; the jar was re-derived before the shape was chosen (`unzip -l`/`unzip -p` on the ATM10 jar: the six cable blockstates, models and textures, the eleven further recipes and the advancements listed below).
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> exit 3 (already ported, continue it).
- Registry `main` head: `mods/sfm.toml`'s newest version is **0.2.13** (read 2026-12-19); PR **#2880** `Update sfm 0.2.20` is OPEN (`submit/sfm-0.2.15`, head `4019450`), so 0.2.14..0.2.20 ride it and **0.2.21 is unused**. No PR was opened or touched by this slice.
- Manifest at gate: `version = "0.2.20"` at `7ec3f5b`; delivered `sfm.hmod` 109,830 B sha `d11ddc39…` -> bumped to 0.2.21 here.

**The family: the six cable blocks.** The jar ships `cable`, `fancy_cable`, `tough_cable`, `tough_fancy_cable`, `tunnelled_cable` and `tunnelled_fancy_cable` (each with a facade, not in this slice). Upstream every cable block implements `ICableBlock`, so `CableNetwork` walks through all of them; the port's `is_member` accepted only `sfm:cable`, so a variant beside a chest was a dead block. `runtime::CABLE_BLOCKS` is now the one list, `support.rs` registers a `BlockKey` for each, and both the manager's network walk and the label gun's contiguous discovery accept every one.

**Carried content** (all in 26.3 dialect, `data/sfm/` and `assets/sfm/`): the five missing cable blockstates, models, item models, textures and loot tables; the five block declarations; the twelve further recipes (fancy<->cable, tough from obsidian + cable, tough->cable, tough_fancy->fancy, the two tough ring/cross variants and the four tunnelled ones) and their thirteen advancements. The jar's `tunnelled_manager` recipes and advancements are not in this slice (that block is not one of the six).

**Connection states.** `fancy_cable`, `tough_fancy_cable` and `tunnelled_fancy_cable` are declared on the pin's connecting-block template (`minecraft:chorus_plant` + `connects_to: "#sfm:cable_connects"` + `thickness: 6`), so the engine maintains the six connection booleans their multipart blockstates read: a tag member or the same block on a side. `data/sfm/tags/block/cable_connects.json` holds the six cables and the manager. Upstream additionally connects to any block answering a capability; a block tag cannot say that, so a cable does not draw a stub toward a chest (recorded deviation).

**The tunnelled pass-through.** Upstream answers its tunnelled blocks' capabilities from the block on the opposite side (`createCapabilityProxy`: `blockPos.relative(side.getOpposite())`, asked through the same side). `support.rs` registers `ITEMS` and `FLUIDS` providers on `tunnelled_cable` and `tunnelled_fancy_cable` whose handlers forward every handler method to that opposite-side capability. A nested lookup inside a tunnel answers nothing (`TUNNEL_DEPTH`), so two tunnels facing each other cannot recurse forever - a guard upstream lacks.

**TDD.**
- Red (the two new unit rules first, hosted): run **50451971967** (Groundbox) - fmt `EXIT:0`, clippy `EXIT:0`, `cargo test` **147 passed; 2 failed**, exactly `every_cable_variant_is_a_network_member` and `a_tunnel_face_answers_from_the_opposite_one`, both `not implemented`; e2e skipped (`needs: ladder`). Log: `../_shared/evidence/github-actions-probes/sfm/run-50451971967/unit.log`.
- Green: **149 passed, 0 failed** in run 50457117817.
- Runs kept honestly (all spent, no claim from them): **50453158179** (fmt red: manual formatting not rustfmt's); **50453829031** (clippy red: an unused doc comment on `thread_local!`; unit 149 passed); **50454226192** (package check red: `data/minecraft/...` - a mod may not add files to the vanilla namespace, so the seven recipes and advancements upstream filed under `minecraft` moved to `sfm`); **50454991654** (ladder green; e2e red at the first tunnelled recipe - the jar's `c:fences` tag does not exist at 26.3, so the ingredient resolved to nothing; the four fences recipes now list the vanilla fence items explicitly). Its package was deployed by the mirror (134,546 B) and is superseded.

**Ladder, hosted.** Final run **50457117817** (`test/github-actions-sfm` @ `762d84d`, Groundbox `groundbox-2vcpu-ubuntu-2404`): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` (0 warnings) · `cargo test` **149 passed, 0 failed** `EXIT:0` · package built twice `BUILD_CMP=identical` (135,275 B) · `cargo horizon-mod check` `CHECK_EXIT=0` · `fits --build 7ec3f5b` `FITS_EXIT=0` · native build `EXIT:0` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1`. Mirror: `../_shared/evidence/github-actions-probes/sfm/run-50457117817/`.

**In game, hosted** (the same run, parsed values):
- AF: each of the six variants as the only cable between the manager and the source chest moved 5 diamonds (`cable … tunnelled_fancy_cable: source 0, destination 5`), and the same rig with `minecraft:glass` in the cable's place moved nothing (`source 5, destination 0`).
- AG: each block was given as an item, placed by id, read back by `ctl block`, and broke in survival with a pickaxe, dropping itself once (`cable … tunnelled_fancy_cable drops: 1`).
- AH: twelve carried recipes each put their declared result in the result slot and the take emptied the grid: `sfm:fancy_cable`, `sfm:cable`, `sfm:tough_cable`, `sfm:cable`, `sfm:tough_cable`, `sfm:tough_fancy_cable`, `sfm:tough_fancy_cable`, `sfm:fancy_cable`, `sfm:tunnelled_cable`, `sfm:tunnelled_cable`, `sfm:tunnelled_fancy_cable`, `sfm:tunnelled_fancy_cable` - every one `"count":1` (the run's PASS line still says "eleven" from before the twelfth was added; the per-craft result slots are the record).
- AH2: thirteen advancements each revoked and granted (`Granted the advancement sfm:recipes/misc/… to Player…`).
- AI: the labelled tunnelled cable beside a chest passed the chest's 5 emeralds to the destination (`tunnelled: chest 0, destination 5`), where a plain cable in its place moved nothing (`plain cable: chest 5, destination 0`).
- The one captured frame (the AE water-tank craft) was read-open: the crafting table with the `gbg/gpg/gbg` grid and one water tank in the result slot, plus the recipe toast - it matches the parsed AE assertion; sha256 `5c0977db…2250`, verdict recorded, PNG deleted.

**Coverage, this slice's families.**

| family | verdict |
|---|---|
| the six cable blocks: place, read back, item, loot table | tested: AG |
| network membership (manager walk + contiguous discovery) | tested: unit `every_cable_variant_is_a_network_member` + e2e AF (six variants, glass differential) |
| connection states (multipart booleans) | carried and engine-maintained (the pin's connecting-block template); no in-game assertion |
| tunnelled pass-through | tested: unit `a_tunnel_face_answers_from_the_opposite_one` + e2e AI (tunnel vs plain cable) |
| the twelve recipes: crafted, declared result, ingredients consumed | tested: e2e AH |
| the thirteen advancements: load and grant | tested: e2e AH2 |
| facades, tunnelled manager, buffers, other cables' content | not ported (see the gaps above) |

**Deviations recorded.**
- The seven recipes and advancements upstream filed in the `minecraft` namespace are `sfm:` here: the package check refuses mod files in the vanilla namespace (`horizon-mod check`: "a mod adds files in its own namespaces ... to vanilla and convention (c) tags ..."). Their ids therefore differ from upstream's.
- `c:fences` -> an explicit list of the fourteen vanilla fence items (26.3 ships no `c:` tags; the tag-based ingredient matched nothing in game, measured in run 50454991654). Modded fences are not accepted.
- `c:chests` -> `minecraft:chest`, `c:dyes/black` -> `minecraft:black_dye` (already the port's rule for the plain cable).
- The cable connects visually to tag members (cables, manager), not to every capability block.
- The fancy cables are not waterloggable (no waterlogged property is declared).
- The slim cable shape is the pin's 6-pixel pipe shape, not upstream's 8-pixel core with 6-pixel arms.

**Upstream read** (behaviour, not code): the jar's own data files (`SFMBlocks.java` registration list, the six cable blockstates/models/loot tables/recipes/advancements) and `CableBlock`, `FancyCableBlock`, `ToughCableBlock`, `ToughFancyCableBlock`, `TunnelledCableBlock`, `TunnelledFancyCableBlock`, `SFMBlockCapabilities.createCapabilityProxy` at tag `4.34.0-1.21.1` (`f5366c7`, shallow clone at `../_shared/upstream/sfm`, pre-existing and gitignored).

**Package:** `sfm.hmod` **135,275 B**, SHA-256 `0b6947bb452eafd71127ecc4a85c8e92bdb5dc80f63112eb0cb4912a5623f0ce`, built twice by the hosted workflow (`BUILD_CMP=identical`) at 7ec3f5b and deployed by `gh-slice.sh mirror` from run 50457117817; version inside `0.2.21`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.21)

> **0.2.21 - the cable family's variants.** The six inventory cables the jar ships (plain, fancy, tough, tough fancy, tunnelled and tunnelled fancy) are carried with their blockstates, models, textures, loot tables, twelve further recipes and thirteen advancements, and every one is a member of a manager's network (a variant beside a chest used to be a dead block). The fancy variants keep their connection states on the pin's connecting-block template; the tunnelled ones pass a capability through from the opposite side. Everything else is unchanged: same language subset, same content otherwise, same gaps.

## Next slice (proposed at 0.2.21, done in 0.2.22)

The cable facades: §6's "every cable facade" line. The jar ships `cable_facade`, `fancy_cable_facade`, `tough_cable_facade`, `tough_fancy_cable_facade`, `tunnelled_cable_facade` and `tunnelled_fancy_cable_facade`, each a block entity holding a facade block state that renders in the cable's place (the network tool applies it, and each cable is facadable in pairs). In-game assertion: place a cable with a chest beside it, apply a stone facade with the network tool (or its command stand-in), assert the block reads `sfm:fancy_cable_facade` with the stored facade state and that it still carries the manager's move of 5 diamonds through it, where the same rig without the facade shows the cable's own model. The energy resource family (`sfm:forge_energy`) stays gated: no block in game answers the ENERGY capability, so its e2e has no oracle until one exists.

## The cable facades (0.2.22, 2026-12-19)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 3 frame(s), sha256 0ceedb256257475fba3e68b0f4370beeaf9516c248398b4ce960f1de88a6c957 (facade.png), 1d505d10cdfce8c0ddf7754432382c9ff0c6c225d2b3f4571c1f3c68f46097fc (cable.png), 978fdd1f0c01ba571cb196fbffef1d826d45181baba8d8e0168c51abeadf1236 (water-tank-craft.png), verdict recorded, PNGs deleted
CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the facade paragraph), quoted in `var/migration/brief-slice-sfm-topup.md`; the jar was re-derived before the shape was chosen (`unzip -l`/`unzip -p` on the ATM10 jar: six facade blockstates and loot tables and no facade items, recipes or advancements; six facade block entity classes plus the planner and the client model wrappers).
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> exit 3 (already ported, continue it).
- Registry `main` head: `mods/sfm.toml`'s newest version is **0.2.13**; PR **#2880** is OPEN, now titled `Update sfm 0.2.21` (branch `submit/sfm-0.2.15`), so **0.2.22 is unused**. No PR was opened or touched by this slice.
- Manifest at gate: `version = "0.2.21"` at `7ec3f5b`; delivered `sfm.hmod` 135,275 B sha `0b6947bb…f0ce` -> bumped to 0.2.22 here.

**The family: the six facades and the plan the network tool makes.** The jar ships `cable_facade`, `fancy_cable_facade`, `tough_cable_facade`, `tough_fancy_cable_facade`, `tunnelled_cable_facade` and `tunnelled_fancy_cable_facade`: each facade block extends its cable (`ICableBlock`), carries a block entity holding `FacadeData` (the painted block state, the painted face, the texture mode) and drops its cable. Upstream applies one with the network tool: a right-click with the tool in the off hand and a paint block in the main hand sends `ServerboundFacadePacket`, whose `FacadePlanner` spreads the click over the network (`SINGLE`, `NETWORK` and the two same-paint variants) and makes one of three plans (`ApplyFacadesFacadePlan`, `ClearFacadesFacadePlan`, `ChangeWorldBlockFacadePlan`). The painted state is drawn by a client model wrapper, `CableFacadeBlockModelWrapper`, which replaces the cable's quads with the painted state's model.

**What this slice ports.**
- The six facade blocks with their blockstates, loot tables and names; their own `facade_transparency` state (upstream's `FacadeTransparency`, opaque for a solid-render paint); no item (pick-block gives the cable); one block entity type per facade holding the painted appearance.
- Every facade is a network member (the cable list is now twelve blocks) and the tunnelled facades answer the opposite side's capability proxy exactly as their cables do.
- The pure plan: `CABLE_FACADES`, `FacadeData` (its saved fields, face names, texture modes), `FacadeTransparency`, `FacadeSpread::from_parts`, `FacadePlan` (apply/clear/change) and `facade_plan` over a `FacadeWorld` view, with the network spread reusing `walk_members` and `contiguous_targets`.
- The command stand-ins `/sfm facade [network|same|contiguous] <pos> <block state>` and `/sfm facade show <pos>` (the network tool's item click is not ported).

**Not ported (recorded).** The client model wrapper (a facade shows its cable's model), the network tool item itself, the confirmation screens, the facade `light` state property and the per-state occlusion shape, waterlogging of the fancy facades (as for their cables), and the two same-paint spreads in game (unit-tested only).

**TDD.**
- Red (the five new rules first, hosted): run **50463501631** (`test/github-actions-sfm` @ `7ea5b05`) - fmt `EXIT:0`, `cargo test` **149 passed; 5 failed** - exactly `every_cable_facade_wraps_its_cable_and_joins_the_network`, `a_facade_spread_reads_the_modifier_keys`, `a_facade_round_trips_through_its_saved_fields`, `a_facade_plan_applies_clears_and_changes_the_world_block` and `a_facade_network_spread_paints_the_matching_cables`, every one `not implemented` - and e2e skipped (`needs: ladder`). Log: `../_shared/evidence/github-actions-probes/sfm/run-50463501631/unit.log`.
- Kept honestly (all spent, no claim from them): **50462105813** (fmt red on the first red commit); **50465741003** (fmt red); **50466423611** (compile red: `FacadePart: BlockPart` not satisfied - a block entity Part is also a block Part); **50467807847** (unit 154 passed; clippy red: two `redundant pattern matching`).
- Green: **50468642716** (`9deae3c`) fully green, **50471520735** (`00f374e`) fully green with the tunnelled-facade leg added, and **50474531464** (`061cac7`) fully green with the README the archive embeds committed to the branch. The final record is 50474531464; the two earlier greens are superseded and stay in the record.

**Ladder, hosted.** Final run **50474531464** (`test/github-actions-sfm` @ `061cac7`, GitHub `ubuntu-24.04`; the same package with the README the archive embeds): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` (0 warnings) · `cargo test` **154 passed, 0 failed** `EXIT:0` · package built twice `BUILD_CMP=identical` (150,655 B) · `cargo horizon-mod check` `CHECK_EXIT=0` · `fits --build 7ec3f5b` `FITS_EXIT=0` · native build `EXIT:0` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1`. Mirror: `../_shared/evidence/github-actions-probes/sfm/run-50474531464/`.

**In game, hosted** (the same run, parsed values):
- AJ: painting the fancy cable at 41 made it `sfm:fancy_cable_facade`, and `/sfm facade show` read `block=sfm:fancy_cable_facade wraps=sfm:fancy_cable state=minecraft:stone direction=north texture=FILL transparency=opaque`; the manager's program then moved 5 diamonds (`source 0, destination 5`).
- The same block painted with glass read `state=minecraft:glass … transparency=translucent` (the paint's solid render is read, not assumed).
- Clearing (`air`) gave `block=sfm:fancy_cable state=none`, and the program still moved 5 diamonds; the control with glass in the cable's place moved nothing (`source 5, destination 0`).
- Painting another cable over the facade gave `block=sfm:tough_cable_facade wraps=sfm:tough_cable state=minecraft:stone …` (the appearance survives the world-block change).
- The tunnelled facade in the AI rig proxied the chest (`tunnelled facade: chest 0, destination 5`).
- The three captured frames were read-open: `facade.png` and `cable.png` show the same cable model from the same viewpoint before and after the clear (the chat lines carry the facade readback and `facade cleared`); `water-tank-craft.png` shows the AE crafting table with the gbg/gpg/gbg grid and one water tank in the result slot. Verdicts recorded, PNGs deleted.

**Coverage, this slice's families.**

| family | verdict |
|---|---|
| the six facade blocks: blockstate, loot table, block declaration, name, block entity data | tested: e2e AJ (`ctl block` readback after paint, clear and change; `/sfm facade show`) |
| network membership | tested: unit `every_cable_facade_wraps_its_cable_and_joins_the_network` + e2e AJ (the move through the facade, and the glass control) |
| the stored appearance (state, face, texture mode) | tested: unit `a_facade_round_trips_through_its_saved_fields` + e2e AJ (stone, glass and none read back) |
| the plan: apply / clear / change the world block | tested: unit `a_facade_plan_applies_clears_and_changes_the_world_block` + e2e AJ |
| the spread (single / network / same / contiguous) | tested: unit `a_facade_network_spread_paints_the_matching_cables`; in game only `single` (the command's default) |
| the tunnelled facades' capability proxy | tested: e2e AJ (the AI rig with the tunnel replaced by its facade) |
| the painted appearance's rendering | not ported: the client model wrapper is a client model-data surface the pin does not expose; the frames show the cable's model |
| the network tool, the confirmation screens, the facade `light` property | not ported (see above) |

**Deviations recorded.**
- The painted appearance is stored, never drawn: the block renders its cable's model.
- The painted state saves as its canonical text (`block_state_string`) inside `sfm:facade.block_state` instead of vanilla's NBT block-state payload (`NbtUtils.writeBlockState`): the pin has no `readBlockState`, and `block_state_id` resolves the text back to the same state.
- The command stand-in has no click face, so the stored facade direction is `north`; upstream stores the clicked face.
- The `light` state property is not carried and the occlusion shape does not follow `facade_transparency`.
- The network spread's same-paint filters are unit-tested only; the in-game click is single.

**Upstream read** (behaviour, not code): the jar's own data files (the six facade blockstates and loot tables, `SFMBlocks`, `SFMBlockEntities`) and `CableFacadeBlock`, the five other facade blocks, `CommonFacadeBlockEntity`, `IFacadeBlockEntity`, `FacadeData`, `FacadePlanner`, `FacadeSpreadLogic`, the three facade plans, `ServerboundFacadePacket`, `SFMBlockCapabilities.createCapabilityProxy` and `CableFacadeBlockModelWrapper` at tag `4.34.0-1.21.1` (`f5366c7`, shallow clone at `../_shared/upstream/sfm`, gitignored).

**Package:** `sfm.hmod` **152,075 B**, SHA-256 `d2903b1e57903a2b3d3c0aac641ed9a1f141fc6ae0b81480bd7329c85be1dc2a`, built twice by the hosted workflow (`BUILD_CMP=identical`) at 7ec3f5b and deployed by `gh-slice.sh mirror` from run 50474531464; version inside `0.2.22`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.22)

> **0.2.22 - the cable facades.** The six facade blocks the jar ships are carried with their blockstates, loot tables and names, each block entity storing the painted block state, face and texture mode; a cable is painted through `/sfm facade` (the network tool's command stand-in), read back by `/sfm facade show`, and can be repainted, cleared, or moved to another cable shape with the appearance kept. Every facade is a network member and the tunnelled ones proxy like their cables. The painted appearance is not drawn (a client model wrapper the pin does not expose), and the network tool itself is still unported. Everything else is unchanged: same language subset, same content otherwise, same gaps.

## Next slice

The buffer family: §6's "buffers" line. The jar ships `buffer`, a capability buffer block whose block entity holds item, fluid, energy, chemical and redstone tanks (its models are `buffer_item`, `buffer_fluid`, `buffer_energy`, `buffer_chemical`, `buffer_redstone`, `buffer_unknown`) and answers each capability. In-game assertion: place a buffer beside the manager's cable, put 5 diamonds into it with `/item replace block <buf> container.0`, run `INPUT FROM buf-label; OUTPUT TO chest` and assert the chest holds 5 and the buffer 0; then fill its tank with 1000 mB water, run `INPUT fluid:: FROM buf-label; OUTPUT fluid:: TO cauldron` and assert the cauldron's level; the differential is a plain cable in the buffer's place, which holds nothing and moves nothing. The gate re-derives the jar inventory before the shape is chosen.

## The buffer family (0.2.23, 2026-12-21)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 4 frame(s), sha256 8d393d320e240ffaf0a31aa49ff5ab4b849825beba43f2e90c7fadc14fe20188 37eb78d361d0b38b4df2c3e721643ec117cb26c8526581a24e78d7a2d29bb7f8 e5422c1d34982365e6b926b5ddb8b531460edfff50075b38c4c4172768bd4dd5 c741d463b07feccc19f02d3184402fa318c101ff4eabfb983f91b16e2d7ccfb2, verdict recorded, PNGs deleted
CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the buffer paragraph above), quoted in `var/migration/brief-slice-sfm-topup.md`.
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> the expected continuation verdict (already ported, continue it).
- Registry `main` head at this record: `mods/sfm.toml`'s newest version is **0.2.22** (entry sha `45dfdeea…`); no open sfm pull request, so **0.2.23 is unused**. No PR was opened or touched by this slice.
- Manifest at gate: `version = "0.2.23"` at `7ec3f5b` (current pin, no recut); delivered `sfm.hmod` 164,161 B sha `56d127e3…`.
- Jar census (the exact ATM10 jar): `assets/sfm/blockstates/buffer.json` (one model per `resource` value), six block models + the item model, six textures, `data/sfm/loot_table/blocks/buffer.json`, the `block.sfm.buffer` lang key; **no buffer recipe or advancement** in the jar.

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| block entity type + Part | `Registrar::block_entity_type` / `block_entity_part` (the manager already uses them) | present, used |
| item and fluid capabilities | `block_entity_capability` with `ITEMS` / `FLUIDS`, `ResourceHandler::{size, resource, amount, capacity, is_valid, insert, extract}` | present, used |
| the saved contents | `BlockEntityRef::{data, replace_data}` | present, used |
| the in-game oracle | the manager program reads the buffer as a labelled block; a cauldron is the fluid target | present |

**The family: upstream's capability buffer.** `runtime::BufferContents` is the pure truth: one item slot (vanilla's stack limit, 64) and one fluid tank (`i32::MAX` mB), and `offers(kind)` answers a kind only while the buffer is empty or holds that kind (upstream's `getCapability`, which answers a handler only when it or all of them are empty). `insert`/`extract` keep the two handlers exclusive, and `state_word` is the blockstate's `resource` value (`item`, `fluid`, `unknown`). `support::BufferItems`/`BufferTank` are the `ITEMS`/`FLUIDS` handlers over the block entity's saved `Item:{id,count,damage?,components?}` / `Fluid:{id,amount}` compound, and `BufferPart` keeps the `resource` state following the contents. Content: the jar's blockstate, six models, item model, six textures, 26.3-dialect loot table, the block declaration (stone template, its own `resource` enum state, default `unknown`), the lang key and the creative-tab entry.

**TDD.**
- Red (hosted, the unit rules first): run **50504630648** - fmt `EXIT:0`, `cargo test` **154 passed; 9 failed**, exactly the seven `runtime::tests` buffer rules and the two `support::tests` round trips, `EXIT:101`; e2e skipped (`needs: ladder`). Log: `../_shared/evidence/github-actions-probes/sfm/run-50504630648/unit.log`.
- Spent before it (kept honestly, no claim from them): **50485495950** fmt red; **50497862729** compile red (`E0433 BufferContents`, `E0599 state_property`); **50500483836** fmt red; **50502724664** compile red (`E0308`); **50503802027** fmt red.
- First e2e run: **50529190969** - ladder green (163 passed), package built twice identical and deployed, e2e failed `FAIL: the buffer did not drop itself (2)`. The phase's AK1-AK4 assertions passed; the drop count was read with an unasserted inventory precondition.
- Second e2e run: **50530842361** - ladder green, e2e `PASS` + `EXIT:0` (`buffer drops: 1`), inverted `SELFTEST=1` `FAIL` + `EXIT:1`, 4 frames captured; its shots artifact was gone by the time this record was written, so no frame from it could be read-open.
- Final (this record): run **50718256629** - the AK5 precondition hardened in the harness first (`clear @s` before the place and before the break, with an explicit asserted-empty `inventory_count sfm:buffer`), then fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **163 passed, 0 failed** `EXIT:0` · package built twice `BUILD_CMP=identical` (164,161 B) · `CHECK_EXIT=0` · `FITS_EXIT=0` · native-build `native-7ec3f5b-c430c0ef383a built and selected for its instance.` `EXIT:0` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1`. Mirror: `../_shared/evidence/github-actions-probes/sfm/run-50718256629/`.

**In game, hosted** (the final run), phase AK's parsed values: `buffer seeded with items: state sfm:buffer[resource=item], data … 5` and `items moved: chest 5` (then `moved=0 moves=0` on the second firing, `state=unknown` after it), `buffer seeded with water: state sfm:buffer[resource=fluid], data … 1000` and `fluid moved: cauldron minecraft:water_cauldron[level=3]`, `item program on a fluid buffer: chest 0` (the ITEM handler is not offered while it holds water), `item program after the drain: chest 5` (drained, it answers ITEMS again), `plain cable: chest 5` (the differential: a plain cable in the buffer's place holds nothing and moves nothing), and `buffer drops: 1` from an asserted-empty inventory.

**Coverage, this slice's families.**

| family | verdict |
|---|---|
| the block, its item, its `resource` state, the loot table | tested: e2e AK5 (placed by its item, broke, dropped itself once) |
| one resource kind at a time: an empty buffer offers both, a held kind closes the other | tested: unit `an_empty_buffer_offers_every_resource_kind`, `a_buffer_holding_one_kind_refuses_the_other` + e2e AK3 |
| the item handler: 5 diamonds moved out, a second firing plans nothing | tested: unit `an_item_insert_is_capped_at_one_stack`, `one_slot_takes_no_other_resource` + e2e AK1 |
| the fluid tank: 1000 mB fills a cauldron | tested: unit `a_tank_holds_an_ints_worth_of_millibuckets` + e2e AK2 |
| an emptied buffer accepts another kind | tested: unit `extracting_everything_frees_the_buffer_for_another_kind` + e2e AK3 |
| the saved compound round trip (a write replaces both keys) | tested: `support::tests::a_buffer_item_round_trips_through_its_saved_compound`, `a_buffer_tank_round_trips_and_a_write_replaces_both_keys` |
| the state word names what is held | tested: unit `the_state_word_names_what_is_held` |
| the differential: a plain cable in its place holds nothing | tested: e2e AK4 |
| energy / chemical / redstone handlers | not ported: this port has the item and fluid resource types only (§6); the blockstate's other values exist but nothing sets them |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Deviations recorded.**
- The buffer keeps one item slot and one fluid tank; upstream's energy, chemical and redstone handlers are not ported (no such resource types exist in this port).
- The item fields are vanilla's `Item` compound names (`id`, `count`, `damage`, `components`), read and written whole; the e2e seeds them with `/data merge block`.
- A `setblock` buffer starts empty and `unknown`; the `resource` state follows the saved contents on the next read.
- The e2e's in-game red against the previous package was not captured separately: the family's TDD red is the unit run above, and the AK4 differential (a plain cable holds nothing) is the in-run counterfactual that the buffer's capability is what moves the items.

**Upstream read** (behaviour, not code): the jar's own data files (`assets/sfm/blockstates/buffer.json`, the six block models, the item model, the six textures, `data/sfm/loot_table/blocks/buffer.json`, the lang key) and `BufferBlock`, `BufferBlockTier`, `BufferBlockEntity`, `BufferBlockEntityContents`, `BufferBlockCapabilityProvider` at tag `4.34.0-1.21.1` (`f5366c7`, shallow clone at `../_shared/upstream/sfm`, pre-existing and gitignored).

**Package:** `sfm.hmod` **164,161 B**, SHA-256 `56d127e38ea3d7213ae768328d93f05a734db2545af578a19b9d6634b8ee1107`, built twice by the hosted workflow (`BUILD_CMP=identical`) at 7ec3f5b and deployed by `gh-slice.sh mirror` from run 50718256629; version inside `0.2.23`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` -> `7ec3f5b  made for` exit 0; `verify-sdk-package.py sfm` 1/1. The harness fix changed no product bytes, so the version stays 0.2.23.

### Changelog (0.2.23)

> **0.2.23 - the buffer.** `sfm:buffer` is the capability buffer: one item slot (64) or one fluid tank (i32::MAX mB), one kind at a time, answering the ITEMS or FLUIDS capability of whatever it holds (either while empty), with its own `resource` state following its contents and the jar's blockstate, six models, six textures, item model, loot table, lang entry and creative-tab entry. An SFM program reads it like any labelled container: `INPUT FROM buf; OUTPUT TO chest` drains it, `INPUT fluid:: FROM buf` moves its tank. Its energy, chemical and redstone handlers are not ported. Everything else is unchanged: same language subset otherwise, same content otherwise, same gaps.

## The network tool (0.2.24, 2026-12-21)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 5 frame(s), sha256 1a281057da6ffdc6fdd81060caeb766c0de45d58f67c1ebab26f5328937e4c45 d902e4582c4fe3ba6cb3eb2d25d5a33303194afc94b2fed6dc0c97038a203397 e5a336f130f16f25d857616ec1dc40d29fbe60e2d054a2fbcf867e0957d7222f 0c8ac6941e465a836dd3dea8e9db9c6f817e95ba2abfc863ac9d9c422aaccbc1 94133d18db48b0c34a2105a910ab658059ea43d8bf4a59db2a50da1530ff6727, verdict recorded, PNGs deleted
CI: backend=github (push-triggered run 50767526487 on test/github-actions-sfm, GitHub-hosted ubuntu-24.04); single backend: no other backend tried

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/network-tool/gate-0.2.24.log`.

**Gate (first, quoted).**
- Scope source: this file's §6 gap line ("the network tool … still unported") and the dispatch brief's paragraph, quoted verbatim in the gate log. Not a pin re-verification: the brief names a live family.
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> the expected continuation verdict (already ported, continue it).
- Registry `main` head at the gate: `mods/sfm.toml`'s newest version is **0.2.22**; `gh pr list --state open --search sfm` is empty, so **0.2.23 (this tree) and 0.2.24 are unused** before the bump. No PR was opened or touched by this slice.
- Manifest at gate: `version = "0.2.23"` at `7ec3f5b` (current pin, no recut); delivered `sfm.hmod` **164,161 B**, sha256 `56d127e3…1107` -> bumped to 0.2.24 here.
- Author repo `AdLf0208/super_factory_manager_sfm`; `test/github-actions-sfm` at `c71b3b7` at the gate. Baseline: 163 unit tests at 0.2.23 (run 50718256629).
- Jar census (the exact ATM10 jar): `assets/sfm/models/item/network_tool.json`, `assets/sfm/textures/item/network_tool.png`, `data/sfm/recipe/network_tool.json` and its advancement, and the `NetworkToolItem` class; no blockstate or loot table (an item).

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| the click on a block | `Hooks::use_item_on_block` (`UseItemOnBlockEvent`, the label gun's proven hook) and `Hooks::right_click_block` (`RightClickBlockEvent`, which also fires for an empty hand) | present, used |
| the other hand's stack | `PlayerRef::inventory_slots` -> `Vec<(u32, ItemStack)>` by vanilla's numbers (40 is the off hand, after the 36 main slots and the four armour ones) | present, used |
| the paint | `BlockStatesHost::item_block` (vanilla `Block.byItem`), `block_state_default`, `block_state_string`, `is_solid_render` | present, used |
| the plan and its write | the port's own `runtime::facade_plan` + `apply_facade_plan` (0.2.22) | present, reused |
| the clicked face | `BlockClick.hit.face` (the direction as its offset) -> `runtime::face_of_offset` | present, used |
| the tool's mode keybind | no mod keybind surface at this pin; the spread modes stay on `/sfm facade [network|same|contiguous]` | not ported |

**The family: the network tool's click.** Upstream (behaviour read, not code): `NetworkToolItem` is a one-stack item whose `onItemUseFirst` shows diagnostic information about the clicked block, and a click on a cable with the tool in the off hand and a paint block in the main hand makes `CableBlock.useItemOn` send `ServerboundFacadePacket`; `FacadePlanner.getFacadePlan` then clears (paint is air, or the same cable shape), changes the world block (paint is another cable shape) or applies the paint's placement state with the clicked face, `FILL` texture and a transparency read from the paint's solid render. The spread comes from Ctrl/Alt (`SINGLE` by default).

**The port.** The item is carried (`assets/sfm/items/network_tool.json`, the jar's model and texture, `data/sfm/horizon/item/network_tool.json` on the stick template at one stack, the lang name). A click with the network tool on a cable or facade drives the facade plan:
- `use_item_on_block` (the tool held, the paint in the off hand - the brief's arrangement) and `right_click_block` (the tool in the off hand, the paint in the main one, where an empty main hand is a clear - upstream's tooltip arrangement) both dispatch to one handler; `runtime::network_tool_paint_hand` is the rule that picks the paint hand.
- The paint stack resolves through `item_block`; an item that places no block (a stick) plans nothing but the click is still the tool's. The paint's default state is used (the pin has no placement-state helper), the clicked face is saved as the facade direction, the spread is `SINGLE` and the transparency is the paint's solid render.
- The client pass cancels a held-tool click on a facadable block too, so the client does not predict an off-hand block placement the server refuses (measured: without it, a predicted stone blocked the next click's aim).
- A click on a block that cannot carry a facade is left alone (upstream intercepts only cable clicks), so the off hand still places its block elsewhere.

**TDD.** Red first, hosted (run **50722823924**, the push-triggered run of the red commit): fmt `EXIT:0`; `cargo test` **163 passed; 2 failed** of 165 - exactly `a_click_face_reads_as_its_direction` and `the_network_tool_paints_from_the_other_hand`, both panicking at their `todo!()` - `EXIT:101`; e2e skipped (`needs: ladder`). Red log: `../_shared/evidence/github-actions-probes/sfm/run-50722823924/unit.log`. Green: **165 passed, 0 failed**.

**Runs kept honestly (all spent, no green claimed from them):**
- **50723736898**: fmt red on two import wraps (the fix applied verbatim from the hosted log);
- **50738580587**: clippy red, `explicit_auto_deref` on one `*stack` (unit tests already 165 passed);
- **50740750429**: ladder green, package deployed, e2e red at AL1's `ctl select sfm:network_tool` ("no sfm:network_tool in the inventory" - the client's inventory cache had not synced after `item replace`; the harness now selects the hotbar slot by number);
- **50752845896**: ladder green, e2e red at AL3's aim ("minecraft:stone at [41, 101, 330] is in the way") - the client had predicted the off-hand stone placement; fixed by the client-side cancel and ghost-proof click faces;
- **50759208489**: fmt red on the `ClientHost` import wrap;
- **50767526487 attempts 1 and 2**: ladder green and the package deployed, e2e red at pre-existing phases - attempt 1 at M (the manager block read air during a label-gun click) and attempt 2 at O1 (the manager's label table read empty on a pull though N had read `labels=1`). Both phases pass in attempt 3 on the identical bytes, so they are recorded as harness flakes, not port defects; no port change was made for them.

**Ladder, hosted.** Final: run **50767526487** attempt 3 (`test/github-actions-sfm` @ `4a3c734`, GitHub-hosted `ubuntu-24.04`): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **165 passed, 0 failed** `EXIT:0` · package built twice `BUILD_CMP=identical` (168,968 B) · `CHECK_EXIT=0` · `FITS_EXIT=0` · native-build `EXIT:0` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1` · `SHOT_GATE=PASS` frames=5. Mirror: `../_shared/evidence/github-actions-probes/sfm/run-50767526487/`.

**In game, hosted** (the same run), phase AL's parsed values:
- the painted cable: the click reply changed `[41,100,330]` to `sfm:fancy_cable_facade[facade_transparency=opaque,…]` and `/sfm facade show` read `block=sfm:fancy_cable_facade wraps=sfm:fancy_cable state=minecraft:stone direction=up texture=FILL transparency=opaque` (the clicked up face saved as the direction);
- `painted cable: source 0, destination 5` - the manager's program still moves through the facade;
- the stick differential: `[43,100,330]` stayed `sfm:fancy_cable`, `state=none`;
- the clear: `[41,100,330]` back to `sfm:fancy_cable`, `state=none`;
- the off-hand arrangement: the paint click turned it into the facade again, and the empty main hand cleared it back.

**Coverage, this slice's families.**

| family | verdict |
|---|---|
| `sfm:network_tool` item: carried model, texture, item declaration, lang name, one stack | tested: e2e AL (`item replace … with sfm:network_tool` answers ok, and the click replies name the block) |
| the tool held paints from the off hand; the tool in the off hand paints from the main hand | tested: unit `the_network_tool_paints_from_the_other_hand` + e2e AL1/AL4 |
| a paint applies the facade with the clicked face as its direction | tested: unit `a_click_face_reads_as_its_direction` + e2e AL1 (`direction=up`) |
| an empty hand clears; a non-block paint plans nothing | tested: e2e AL2/AL3 |
| the facade stays a network member | tested: e2e AL1 (5 diamonds moved through it) |
| the four spreads, the confirmation screens, the tool's overlay/diagnostic readout, the mode keybinds | not ported: the spreads stay on `/sfm facade`, the click is `SINGLE` |
| the tool's recipe and advancement | not carried yet (next slice) |

**Deviations recorded.**
- The paint's state is the paint block's default state: upstream calls `getStateForPlacement` with the player and hit; the pin exposes no helper to compute it (a stairs paint is not oriented by the click).
- The click is always the `SINGLE` spread: Ctrl/Alt are key states the pin cannot read from a hook, so `NETWORK`/same-paint/contiguous stay on `/sfm facade`.
- The tool works from either hand (the brief's main-hand arrangement and upstream's off-hand one); upstream has only the off-hand one, and its diagnostic overlay and "attune" click are not ported.
- A success prints a one-line feedback (the command's summary); upstream is silent.
- `ctl interact` clicks are the in-game driver; the client's own prediction on the off-hand arrangement is worked around by clicking distinct faces (recorded in the harness comment).

**Upstream read** (behaviour, not code): `https://github.com/TeamDman/SuperFactoryManager`, tag `4.34.0-1.21.1`, commit `f5366c79c823ff52712130e69dd9c8166c70bd14` (shallow clone at `../_shared/upstream/sfm`, pre-existing and gitignored; left untouched). Files: `common/item/NetworkToolItem.java`, `common/block/CableBlock.java` (`useItemOn`), `common/facade/FacadePlanner.java`, `common/net/ServerboundFacadePacket.java`, `common/net/ServerboundNetworkToolUsePacket.java`, and the jar's `assets/sfm/models/item/network_tool.json` and `textures/item/network_tool.png`.

**Package:** `sfm.hmod` **168,968 B**, SHA-256 `b04d84cd4b0ae89e00b6c4217bfd860218086aff76344f2c8966cba01825fc90`, built twice by the hosted workflow (`BUILD_CMP=identical`) at 7ec3f5b and deployed by `gh-slice.sh mirror` from run 50767526487; version inside `0.2.24`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.24)

> **0.2.24 - the network tool.** `sfm:network_tool` is carried with its model and texture, and its click drives the facade plan: with the tool in one hand and a block in the other, a click on a cable paints its facade with that block (the clicked face is saved as its direction), a click with an empty hand clears it, and a cable paint changes the cable shape with the appearance kept. A stick (an item that places no block) plans nothing. It works from either hand (upstream's tooltip says off hand with the block in the main one). The four spread modes stay on `/sfm facade`, and the tool's recipe, advancement, overlay and keybinds are not ported. Everything else is unchanged: same language subset otherwise, same content otherwise, same gaps.

## The network tool's recipe and advancement (0.2.25, 2026-12-21)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 6 frame(s), sha256 75fcb7225744dff7eabeb3892a636a997374f8549551bf1c7360c391c56772df (network-tool-craft.png), 9a4b5de7ab64eff272da11136d98e6fce250c360083e232cb68bed17c058f743 (water-tank-craft.png), 972a04443242399c8397be0d0491b61e73577bea24ba371086cae1c81205fc6a (facade.png), 42a3f72e6f33d8b1a0abc8291f08625f247a2c72ea38282d72b94201c08d6d86 (cable.png), fbda6f97c7f2719b49ee18adaf5c76934a4b306e6596266fc9fd50ec526afe1a (buffer.png), e71bc97ed78cac23942fecd0da366b6139f02808c02f9bb79d7b474945ae284b (network-tool.png), verdict recorded, PNGs deleted
CI: backend=github (push-triggered run 50836154994 on test/github-actions-sfm, GitHub-hosted ubuntu-24.04); single backend: no other backend tried

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/network-tool-recipe/gate-0.2.25.log`.

**Gate (first, quoted).**
- Scope source: this file's 0.2.24 coverage row ("the tool's recipe and advancement | not carried yet (next slice)") and the dispatch brief `var/migration/brief-slice-sfm-topup.md`, both quoted in the gate log - a known gap line, not new scope. The brief passes `check-skills.py --brief`.
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> the expected continuation verdict (already ported, continue it).
- Registry `main` head at the gate: `mods/sfm.toml`'s newest version is **0.2.22**; PR **#3466** `Update sfm 0.2.23` is OPEN (`submit/sfm-0.2.23`, `mergedAt` null), so 0.2.23 rides it and **0.2.24 (this tree, delivered) and 0.2.25 are unused**. No PR was opened or touched by this slice.
- Manifest at gate: `version = "0.2.24"` at `7ec3f5b` (current pin, no recut); delivered `sfm.hmod` 168,968 B sha `b04d84cd…` -> bumped to 0.2.25 here.
- Author repo `AdLf0208/super_factory_manager_sfm`; `test/github-actions-sfm` at `4a3c734` at the gate. Baseline: 165 unit tests at 0.2.24 (run 50767526487).
- Jar census (the exact ATM10 jar): `data/sfm/recipe/network_tool.json` and `data/sfm/advancement/recipes/misc/network_tool.json` both exist; `#minecraft:signs` is a real 26.3 item tag (13 members, read from the prepared resources `data/minecraft/tags/item/signs.json`).

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| the crafting recipe | the vanilla recipe loader reads the port's own `data/sfm/recipe/*.json` (a carried data file, as the water tank's recipe) | n/a - data |
| the advancement | the vanilla advancement loader reads `data/sfm/advancement/*.json` | n/a - data |
| the menu assertions | `ctl screen` / `ctl click-slot` (the AE sequence), available because the harness launches `--offscreen` | harness, already used |

**The family: the network tool's carried recipe and advancement.** The jar's recipe is `" LC"` / `" SP"` / `"S  "` with `#minecraft:signs`, a redstone lamp, a heavy weighted pressure plate and 2 iron ingots, yielding 1 `sfm:network_tool`; its advancement unlocks it from a redstone lamp (`inventory_changed`) and the recipe itself (`recipe_unlocked`). Both are carried in 26.3's dialect: bare-string ingredients (`"#minecraft:signs"`, `"minecraft:redstone_lamp"`, …) and the advancement's `recipes` key (a string) where 1.21.1 wrote `recipe`.

**TDD.**
- Red (the in-game phase alone, against the 0.2.24 package; run **50828249141**, push-triggered at `4c409df`): ladder `EXIT:0`; e2e failed at AM with `FAIL: the network tool recipe did not produce its exact slot: {"item":null,"slot":200}` + `EXIT:1`. No unit rule exists for a carried data file (no Rust change in this slice), so the in-game assertion is the family rule (the same shape as 0.2.20's Red). Log: `../_shared/evidence/github-actions-probes/sfm/run-50828249141/`.
- Runs before it, kept honestly (all spent, no claim from them): **50801572650** failed in the e2e job's first apt step (`packages.microsoft.com … 403 Forbidden`, infra, before any port code); its rerun reached the harness but failed at AL1 - the teleport was not applied before `ctl interact` (the reply named the pre-teleport position, 9.1 blocks away), a harness race fixed by adding `ctl wait 2` after the AL1-AL3 teleports (AL then passed in the red run). Neither run is a TDD red.

**Ladder, hosted.** Final run **50836154994** (`test/github-actions-sfm` @ `7346e89`, GitHub-hosted `ubuntu-24.04`, push-triggered): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **165 passed, 0 failed** `EXIT:0` · package built twice `BUILD_CMP=identical` (169,752 B) · `cargo horizon-mod check` `CHECK_EXIT=0` · `fits --build 7ec3f5b` `7ec3f5b  made for` `FITS_EXIT=0` · native-build `EXIT:0` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1` · `SHOT_GATE=PASS` frames=6. Mirror: `../_shared/evidence/github-actions-probes/sfm/run-50836154994/`.

**In game, hosted** (the same run), AM's parsed values:
- `result slot: {"count":1,"item":"sfm:network_tool","slot":200}` - the jar's pattern forms in the table and yields one tool (the exact slot object is asserted, not just the id);
- `grid: [{"count":1,"item":"minecraft:redstone_lamp","slot":101},{"count":1,"item":"minecraft:oak_sign","slot":102},{"count":1,"item":"minecraft:iron_ingot","slot":104},{"count":1,"item":"minecraft:heavy_weighted_pressure_plate","slot":105},{"count":1,"item":"minecraft:iron_ingot","slot":106}]` before the take - the tag ingredient accepts an oak sign and the pattern is the jar's;
- the take emptied the grid and every given ingredient was consumed (sign, lamp, 2 ingots, plate all read 0 after it);
- `advancement grant: Couldn't grant advancement sfm:recipes/misc/network_tool to Player27138 as they already have it` (the craft itself granted it), `advancement revoke: Revoked the advancement sfm:recipes/misc/network_tool from Player27138`, the re-grant confirmed, and `advancement grant @s only sfm:recipes/misc/no_such_recipe` answered `Unknown advancement` (the differential);
- the captured `network-tool-craft.png` (read-open) shows the crafting table with the lamp/sign, iron/plate, iron grid and one network tool in the result slot, plus the "New Recipe(s) Unlocked!" toast - it matches the parsed assertion; sha256 `75fcb722…72df`, verdict recorded, PNG deleted.

**Coverage, this slice's families:**

| family | verdict |
|---|---|
| the network tool recipe: crafted in a table, exact result slot, ingredients consumed | tested: e2e AM |
| the network tool advancement: loads, granted by the craft, revoked, re-granted, an unknown id refused | tested: e2e AM |
| the network tool item and its click behaviour | tested in 0.2.24 (AL) |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Deviations recorded.** None for the carried data: both files are the jar's, upgraded only where the 26.3 format moved. The AL harness waits are a harness fix (`tools/` is not packed, so no product byte changed) for a measured teleport/interact race, not a port deviation.

**Upstream read** (behaviour, not code): the jar's own data files only (`data/sfm/recipe/network_tool.json`, `data/sfm/advancement/recipes/misc/network_tool.json`); no upstream Java was read for this data carry.

**Package:** `sfm.hmod` **169,752 B**, SHA-256 `7ebadf1c3b8890f64bdf920da5edda910debcf177579aca0bab059a9de4fda95`, built twice by the hosted workflow (`BUILD_CMP=identical`) at 7ec3f5b and deployed by `gh-slice.sh mirror` from run 50836154994; version inside `0.2.25`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.25)

> **0.2.25 - the network tool's recipe and advancement.** The jar's `sfm:network_tool` recipe (` LC/ SP/S  ` with a sign, a redstone lamp, a heavy weighted pressure plate and 2 iron ingots) and the advancement that unlocks it from a redstone lamp are carried in 26.3's dialect, so the tool crafts in a real table and the advancement loads. The e2e now also waits for its teleports before clicking (a measured race). Everything else is unchanged: same language subset, same content otherwise, same gaps.

## Next slice

The remaining carried recipes of already-ported things: `disk`, `enchanted_book_copy`, `map_copy` and `written_book_copy` (the disk item shipped in 0.2.4; the three copies are over vanilla items), plus the `disk` advancement. They are the same pure-data family as this slice: `unzip -p` the jar's four recipe files and the disk advancement, upgrade to 26.3's dialect, and prove each in a real table. In-game assertion: craft a disk from its jar ingredients and assert the exact result slot plus the emptied grid (AE's sequence), then each copy recipe with its declared ingredients and result count, where a wrong ingredient pair stays empty (the differential). The printing press, form/form_base and XP items stay gated on porting their own blocks/items first, and the energy resource family (`sfm:forge_energy`) stays gated: no block in game answers the ENERGY capability, so its e2e has no oracle until one exists.

## The disk's recipe and advancement (0.2.26, 2026-12-22)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 7 frame(s), sha256 efa14c6af8ae3d4cd69d9b2e7e48e7916b9bae11c7beb7e39eb69ee48a22b7f3 (disk-craft.png), 3948110808336e46627d9a07a0a42acfd9c65ee33b072c87e58fd0c1651c1b2f (network-tool-craft.png), c5ad49db6d9b8a92b489407fc9cf9183ecef3328102e9ee6630ca15e3ba057b4 (water-tank-craft.png), 348f8dfe5f2b43f81b242efb2d1f6f33fb9f9992cfbebec27d39277d49620c08 (facade.png), 90977dcf338c5bc1e6a14e812f47f47a4fa565df06c15f17c8d88ab1ba402712 (cable.png), 1b23f8a75e8606c0e57880f5c88378bf6b448ec9bea8b1e42249056ff8d85885 (buffer.png), 7f17ee57ed8325789a53b229ec28f949d40a7b83b599f74ad98b3c38d2e1a7c7 (network-tool.png), verdict recorded, PNGs deleted
CI: backend=github (push-triggered run 50936924089 on test/github-actions-sfm, GitHub-hosted ubuntu-24.04); single backend: no other backend tried

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/disk-recipe/gate-0.2.26.log`.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the disk/copies paragraph), quoted in `var/migration/brief-slice-sfm-topup.md`. The jar was re-derived before the shape was chosen (`unzip -l`/`unzip -p`): the three `*_copy` recipes are `"type": "sfm:printing_press"` files, not crafting recipes, so the artefact narrowed the slice (below).
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> the expected continuation verdict (exit 3, already ported, continue it).
- Registry `main` head at the gate: `mods/sfm.toml`'s newest version is **0.2.22**; PR **#3466** `Update sfm 0.2.25` is OPEN (`submit/sfm-0.2.23`, `mergedAt` null), so 0.2.23/0.2.24/0.2.25 ride it and **0.2.26 is unused**. No PR was opened or touched by this slice.
- Manifest at gate: `version = "0.2.25"` at `7ec3f5b` (current pin, no recut); delivered `sfm.hmod` 169,752 B sha `7ebadf1c…da95` -> bumped to 0.2.26 here.
- Author repo `AdLf0208/super_factory_manager_sfm`; `test/github-actions-sfm` at `7346e89` at the gate. Baseline: 165 unit tests at 0.2.25 (run 50836154994).

**The family: the disk's carried recipe and advancement.** The jar's `data/sfm/recipe/disk.json` is `crafting_shaped` (`pbp/aRc/ede`: paper, green dye, paper / red dye, redstone block, blue dye / redstone, repeater, redstone -> 1 `sfm:disk`) and its `data/sfm/advancement/recipes/misc/disk.json` unlocks it from redstone (`inventory_changed`) and the recipe (`recipe_unlocked`). Both are carried in 26.3's dialect: bare-string ingredients and the advancement's `recipes` key (a string) where 1.21.1 wrote `recipe`. The `c:dyes/{red,green,blue}` tags are the vanilla dyes (26.3 ships no `c:` tags - the port's rule since the cable recipe).

**Narrowed by the artefact: the three copies are not crafting recipes.** `enchanted_book_copy`, `map_copy` and `written_book_copy` are `sfm:printing_press` recipe-type files (form/ink/paper), consumed by the printing press block entity, whose block, block entity, menu and recipe serializer are not ported (§6's "the printing press and its data recipes"). A crafting table cannot craft them, and no printing-press oracle exists in this package, so they are `blocked(printing_press)` (the same for the jar's `sfm:disk_reset` recipe type). The next slice that ports the press can carry them.

**TDD.**
- Red (the in-game phase alone, against the 0.2.25 package; push-triggered run **50931603296** at `937ec39`): ladder `EXIT:0` (fmt/clippy/unit 165 passed), e2e failed at AN with `FAIL: the disk recipe did not produce its exact slot: {"item":null,"slot":200}` + `EXIT:1`. No unit rule exists for a carried data file (no Rust change), so the in-game assertion is the family rule (the same shape as 0.2.20's and 0.2.25's reds). Log: `../_shared/evidence/github-actions-probes/sfm/run-50931603296/`.
- Green: run **50936924089** (`test/github-actions-sfm` @ `8aae959`, the final bytes).

**Ladder, hosted.** Final run **50936924089** (GitHub-hosted `ubuntu-24.04`, push-triggered): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` · `cargo test` **165 passed, 0 failed** `EXIT:0` · package built twice `BUILD_CMP=identical` (170,484 B) · `cargo horizon-mod check` `CHECK_EXIT=0` · `fits --build 7ec3f5b` `7ec3f5b  made for` `FITS_EXIT=0` · native-build `EXIT:0` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1` · `SHOT_GATE=PASS` frames=7. Mirror: `../_shared/evidence/github-actions-probes/sfm/run-50936924089/`.

**In game, hosted** (the same run), AN's parsed values:
- `result slot: {"count":1,"item":"sfm:disk","slot":200}` - the jar's pattern forms in the table and yields one disk (the exact slot object, not just the id);
- the grid before the take read all nine ingredients in place (`paper` 100/102, `green_dye` 101, `red_dye` 103, `redstone_block` 104, `blue_dye` 105, `redstone` 106/108, `repeater` 107);
- the take emptied the grid and every given ingredient was consumed (0 of each in the inventory);
- the differential: the same pattern with a black dye in the red one's place left `wrong ingredient: {"item":null,"slot":200}`;
- `advancement grant: Couldn't grant advancement sfm:recipes/misc/disk to Player17466 as they already have it` (the craft itself granted it), the revoke confirmed, the re-grant confirmed, and an unknown id answered `Unknown advancement`;
- the seven frames of the run (the new `disk-craft.png` plus the six earlier phases') were read-open against their parsed assertions: all MATCH; sha256 hashes and verdicts in `../_shared/evidence/sfm/shots-verdict-50936924089.txt`; PNGs deleted.

**Coverage, this slice's families:**

| family | verdict |
|---|---|
| the disk recipe: crafted in a table, exact result slot, ingredients consumed | tested: e2e AN |
| the disk advancement: loads, granted by the craft, revoked, re-granted, an unknown id refused | tested: e2e AN |
| the wrong-ingredient differential (no result slot) | tested: e2e AN |
| `enchanted_book_copy`, `map_copy`, `written_book_copy` | blocked(printing_press): the jar's recipes are `sfm:printing_press` type; the printing press block/recipe type is not ported (§6) |
| the `sfm:disk_reset` recipe | not ported (custom recipe type; out of this slice) |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Deviations recorded.** `c:dyes/{red,green,blue}` -> the vanilla dyes (26.3 ships no `c:` tags), so a modded dye is not accepted; the rest of the recipe is the jar's.

**Upstream read** (behaviour, not code): the jar's own data files only (`data/sfm/recipe/disk.json`, `data/sfm/advancement/recipes/misc/disk.json`, and the three `sfm:printing_press` recipe files that evidence the block); no upstream Java was read for this data carry.

**Package:** `sfm.hmod` **170,484 B**, SHA-256 `85b4e075aae0c891eba9dcbc8f26fa46bd932c259e8c5199ad5b139dfddd917b`, built twice by the hosted workflow (`BUILD_CMP=identical`) at 7ec3f5b and deployed by `gh-slice.sh mirror` from run 50936924089; version inside `0.2.26`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.26)

> **0.2.26 - the disk's recipe and advancement.** The jar's `sfm:disk` recipe (3 paper, red/green/blue dyes, a redstone block, a repeater and 2 redstone as `pbp/aRc/ede`) and the advancement that unlocks it from redstone are carried in 26.3's dialect, so the disk crafts in a real table. The three copy recipes (`enchanted_book_copy`, `map_copy`, `written_book_copy`) are printing-press recipes, not crafting ones: they stay blocked until the printing press is ported. Everything else is unchanged: same language subset, same content otherwise, same gaps.

## Next slice

The printing press family: the `printing_press` block with its block entity and menu, its `PrintingPressRecipe` serializer, and the `form`/`form_base`/`xp_goop` items the three copy recipes consume - it is the one gate that turns `enchanted_book_copy`, `map_copy` and `written_book_copy` from `blocked(printing_press)` into craftable data, and it completes the jar's recipe census. It fits the machines tier as a block entity with three inventory slots (form, ink, paper) and a recipe type. The in-game assertion: place the press, put an enchanted book in the form slot, an `sfm:xp_goop` in ink and a book in paper, tick it, and take a copied enchanted book with the same enchantment; then a map copy and a written book copy with black dye as ink, where a wrong form item leaves the output empty (the differential). The pin surface to gate first: `Registrar::register_recipe_type` (or the pin's recipe-registration surface - grep the SDK api-source), a `MenuPart`/`open_menu` (the harness is `--offscreen`, so `ctl click-slot` works as in AE), and the block-entity Part with three item handlers. The energy resource family (`sfm:forge_energy`) stays gated: no block in game answers the ENERGY capability, so its e2e has no oracle until one exists.

## The printing press (0.2.27, 2026-12-22)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 8 frame(s), sha256 1d452ad4789e4e91cdcd9e38c9eab8417e8544a818815eee1848c7683ce881ff (printing-press.png), d1cff8eb49ce75dc16d4cc28463ac13d4a476d5064bb57b54e543cb5e41d731a (water-tank-craft.png), 1aee2f8537ebb4098b72d399ea4fc27b5c12f2454923937f10da53f2a17d78fb (disk-craft.png), a1cd07ef69cbae79b88a07ca2664390bb2df0e284fde438b862cf3f50e1de5f3 (network-tool-craft.png), 4a1fca9c86c10e7cbf7d26034839c0a71c57f9079a1485d611a245d1b0c2edef (facade.png), f009e42ff49edac2537455e70e1898806eff965e51d916ae7f27da5b33425aab (cable.png), 1aa10c6479421b8e9cdb0f657ef4e883ab1e61c916d87b25b6a063de34709acb (buffer.png), 72e5b3f33d62f1107576addc43ff83ca48a0b13cf51493ff772826ba0a36d308 (network-tool.png), verdict recorded, PNGs deleted
CI: backend=github (push-triggered run 51021867706 on test/github-actions-sfm, GitHub-hosted ubuntu-24.04); single backend: no other backend tried

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/gate-0.2.27.log` (the gate commands' own output is quoted below).

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the printing press family), quoted in `var/migration/brief-slice-sfm-topup.md`. The jar was re-derived before the shape was chosen (`unzip -l`/`unzip -p`): the printing press has **no menu** (no menu class, no container texture - only the JEI category), so the brief's "menu" is not in the artefact and is not ported.
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> the expected continuation verdict (exit 3, already ported, continue it).
- Registry `main` head at the gate: `mods/sfm.toml`'s newest version is **0.2.22**; PR **#3466** `Update sfm 0.2.25` is OPEN (`submit/sfm-0.2.23`, `mergedAt` null), so 0.2.23/0.2.24/0.2.25 ride it. **0.2.26** (the disk's recipe and advancement, the section above) was delivered in this tree but is **not yet appended** to that PR; this slice's **0.2.27 supersedes it in the tree**, so the PR append must add 0.2.26 first and then 0.2.27. No PR was opened or touched by this slice.
- Manifest at gate: `version = "0.2.26"` at `7ec3f5b` (current pin, no recut); delivered `sfm.hmod` 170,484 B sha `85b4e075…d917b` -> bumped to 0.2.27 here (the slice changes product bytes).
- Author repo `AdLf0208/super_factory_manager_sfm`; `test/github-actions-sfm` at `8aae959` at the gate. Baseline: 165 unit tests at 0.2.25 (run 50836154994), 171 after the disk slice's section.

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| press recipe type + serializer | `RecipeSerializersRegistrar::{register_recipe_type, add_recipe_serializer}`, `Registrar::register_raw_recipe_serializer` (`parts/recipe_serializers.rs`, `parts/crafting_recipes.rs`) | **present, read-only**: `Host::recipes_of_type` "never matches" a mod-owned type; the docs' route is "cache other mod-owned types once per load/reload and match those in mod memory". The press does exactly that with `Host::recipe_ingredient` + `Ingredient::test` |
| three item handlers | upstream's FORM/INK/PAPER are internal `ItemStackHandler`s behind `useItemOn`, not a capability; the port keeps them in the block entity compound and serves them through `BlockPart::{use_item_on, use_without_item}` | present |
| block entity | `BlockEntitiesRegistrar::{declare_block_entity_type, attach_block_entity_part}`, `BlockEntityPart::{block_entity_ticks, block_entity_tick}`, `Hooks::level_tick_post` (the write that survives the entity's own tick) | present |
| the piston trigger | `BlockPart::neighbor_changed` receives only `LevelTicksHost` (no `Host`: it cannot read recipes or the block entity), so the trigger is detected in the entity's tick instead | present, routed |
| the menu | `MenusRegistrar::attach_menu_part` exists, but the jar has no printing press menu (no menu class, no container texture) | not ported (nothing to port) |
| form creation | upstream: a falling anvil onto an iron/copper block (`anvil_printing_press_forming`); the pin has **no falling-block landing hook** | `/sfm form <item>` stand-in, recorded |
| shots | the harness launches `--offscreen` and takes `ctl screenshot` (`SHOT_DIR`) | used, `SHOT_GATE=PASS` |

**The family: the printing press.** The `printing_press` block (spawner template, hardness 5, blast resistance 6, no occlusion, stone sounds, pickaxe-mineable) holds a block entity with three slots saved under upstream's `form`/`ink`/`paper` keys. A click with a stack fills the first accepting slot (form: a `sfm:form` only; ink/paper: any stack a carried `sfm:printing_press` recipe names there); an empty-hand click takes the first occupied one out (paper, form, ink) into a free inventory slot. A piston head above the block is a press: the entity's tick notices the rising edge and queues the position, and at `level_tick_post` the port matches a carried recipe against the form's inner reference, the ink and the paper, then writes the paper as a copy of the inner stack (same item, same components, count = the paper's) and spends one ink. `sfm:form` wraps a saved reference in its `CustomData` (upstream's `sfm:form_reference` component); `/sfm form <item>` makes one (the anvil stand-in) and `/sfm press <x y z>` reads the three slots plus `recipes=`/`parsed=` for diagnosis. The press's own crafting recipe and advancement, `xp_goop`'s (9 `sfm:xp_shard`), the `xp_goop`/`xp_shard` items and the three copy recipes are carried.

**TDD.**
- Red (the unit red, hosted): run **50955183476** (`test/github-actions-sfm` @ `5e18d88`): fmt `EXIT:0`; `cargo test` **165 passed; 6 failed** `EXIT:101` - exactly the six new `runtime::tests` press tests, all `not yet implemented` - and the e2e job skipped by the `needs: ladder` gate. Log: `../_shared/evidence/github-actions-probes/sfm/run-50955183476/`.
- An earlier red attempt **50951021620** failed at `fmt --check` on hand-written code (not a TDD red; kept honestly). Its fmt diff is what was applied.
- Green: run **51021867706** (`test/github-actions-sfm` @ the final bytes).

**Ladder, hosted.** Final run **51021867706** (GitHub-hosted `ubuntu-24.04`, push-triggered): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` (0 warnings) · `cargo test` **172 passed, 0 failed** `EXIT:0` · package built twice `BUILD_CMP=identical` (189,953 B) · `cargo horizon-mod check` `sfm 0.2.27 (native-mod, format native-1/7ec3f5b…/e59da90…, for 26.3)` `EXIT:0` · `fits --build 7ec3f5b` `EXIT:0` · native-build `EXIT:0` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1` · `SHOT_GATE=PASS` frames=8. Mirror: `../_shared/evidence/github-actions-probes/sfm/run-51021867706/`.

**In game, hosted** (the same run), the new phases' parsed values:
- AO: the readout after the clicks `press pos=200,100,200 form=sfm:form#1 ink=sfm:xp_goop#1 paper=minecraft:book#1 recipes=3 parsed=3 ink0="sfm:xp_goop"`; after the piston `ink=none paper=minecraft:enchanted_book#1`; the taken stack is `minecraft:enchanted_book`.
- AO differential: with a form of a diamond and the same ink and paper, the piston leaves `paper=minecraft:book#1`.
- AO component copy: a form given directly (`FormReference` to an enchanted book carrying `{PressBook:1b}`) prints, and the taken copy carries `PressBook`.
- AP: the map copy reads `paper=minecraft:filled_map#1 ink=none` and the taken stack is a filled map; the written book copy reads `paper=minecraft:written_book#1` and the taken stack is a written book.
- AQ: `press result slot: {"count":1,"item":"sfm:printing_press","slot":200}` (grid emptied), `xp_goop result slot: {"count":1,"item":"sfm:xp_goop","slot":200}`, and both advancements grant/revoke/grant (the crafts granted them; an unknown id refused).
- AR: the broken press's drop reads `{components: {"minecraft:block_entity_data": {form: {... FormReference: {count: 1, id: "minecraft:written_book"}}}, id: "sfm:printing_press"}, count: 1, id: "sfm:printing_press"}`; placed again it reads `form=sfm:form#1` - the contents travelled and restored.

**Runs before the green one, kept honestly (all harness/format/marker defects, no port defect):** 50951021620 fmt; 50959468946 fmt (applied rustfmt's own diff); 50961973841 and 50964514090 compile errors (`UseItemOnEvent` vs `UseItemOnBlockEvent`, a let-else `Some(..)`, `Vec` vs `HashSet` methods, a `feedback` borrow, a moved payload, a temporary `block_states()` borrow); 50966041817 one test literal (the compacting helper strips whitespace inside strings, so the expected value had to be compacted); 50968984824 `/enchant` refuses books and the press area had no floor; 50972572032 the player fell into the void (a `fill` in an unloaded chunk does nothing - teleport first); 50978106837, 50981062966, 50984990023 and 50993466499 the `press_form` helper sent `/form …` without the `sfm` prefix (the command tree was never at fault; the /help listing and the probes showed it); 50998731172 fmt on a probe line; 51000569023 the malformed probes; 51003854261 and 51006867972 the recipe-field extractor accepted only object-valued ingredients (`parsed=0` with `recipes=3`), so the 26.3 bare-string dialect read none; 51010562362 and 51016094283 the AR break/aim harness steps.

**Coverage, this slice's families:**

| family | verdict |
|---|---|
| the press block places, reads back, holds three slots served by clicks | tested: e2e AO/AP |
| insert order form -> ink -> paper; extract order paper -> form -> ink | tested: unit `the_insert_order_is_form_ink_paper_and_the_extract_order_reverses_it` + e2e AO (readouts after each click and take) |
| the piston-head press prints a carried recipe | tested: e2e AO/AP |
| `enchanted_book_copy` (xp_goop ink) | tested: e2e AO |
| `map_copy`, `written_book_copy` (black dye ink) | tested: e2e AP |
| the output is the form's inner stack, components kept, count = paper | tested: e2e AO (the `PressBook` marker) |
| a wrong form prints nothing (differential) | tested: e2e AO |
| `printing_press` and `xp_goop` crafting recipes + advancements | tested: e2e AQ |
| a broken press carries its contents and restores them | tested: e2e AR |
| `sfm:form` item + `/sfm form` stand-in | tested: e2e AO (the command replies) |
| `sfm:xp_goop`, `sfm:xp_shard` items | carried; xp_goop crafts in AQ; xp_shard's falling-anvil source not ported |
| `program_copy` (disk -> disk) | not carried (needs a disk payload round trip through the press; next slice) |
| the press's JEI category, the form's inner-item renderer | not ported (client surfaces; a form shows its base model) |
| the falling-anvil form creation, the anvil's disenchanting | not ported (no falling-block landing hook at the pin) |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Deviations recorded.** No menu exists upstream, so none is ported. Forms are made by `/sfm form <item>` (the falling anvil is not expressible); a form given with components keeps them. The extracted stacks go to a free inventory slot, not the hand. `c:dyes/black` -> `minecraft:black_dye` (26.3 ships no `c:` tags). The recipe serializer is registered read-only and the press matches in memory, as the pin documents for mod-owned types. The press's slots are not an external item capability (upstream exposes none either).

**Upstream defects fixed.** None found.

**Package:** `sfm.hmod` **189,953 B**, SHA-256 `49bc791a398299aafe9c9c06097dc20a3715636f01eb4c6369ac01394226d9fa`, built twice by the hosted workflow (`BUILD_CMP=identical`) at 7ec3f5b and deployed by `gh-slice.sh mirror` from run 51021867706; version inside `0.2.27`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.27)

> **0.2.27 - the printing press.** The `printing_press` block is a machine with three slots (form, ink, paper): click it with a form, an ink and the paper, press it with a piston head above, and the paper becomes a copy of the form's inner stack (same item, same components, the paper's count) while one ink is spent. A form is made by `/sfm form <item>` (upstream drops items under a falling anvil) and wraps a reference stack; `/sfm press <x y z>` reads the slots. The three carried press recipes (`enchanted_book_copy` with xp goop, `map_copy` and `written_book_copy` with black dye) now work, so the jar's recipe census is complete apart from the disk copy. It also carries the press's and xp_goop's crafting recipes and advancements, and the experience goop and shard items. Everything else is unchanged: same language subset, same content otherwise, same gaps.

## The disk copy and the disk reset (0.2.28, 2026-12-22)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 9 frame(s), sha256 dd7f16e52531a0c632a855ef060dfdb65fd3cd3987dee76be2358b31e1981ec4 (printing-press.png), df6e6cef90a91da9a5e25c47dd3618a1ac7cf865afaf36b931069891a03bd015 (program-copy.png), 8c52dd7e5aabf570853b5f9db9ada9e8413418dc1da07353f5e4a1110b64c2d7 (buffer.png), 631ff8c2bef65ead59d7b00bb2d5a870872cddf26a4b384820643bbba8b1e40e (cable.png), 9ded70d7744f3a71a812d94d029af4b2843d8d2e379cb3dc9fc82d76f82a4e2c (disk-craft.png), ffd5987c8779b50b3b60d3af0781f882388156936db9a9060ebd6a51ae9c290c (facade.png), c1372272016b4627ae6a3c2cb84db270d5809ab7acf85eb7e1341ca61571be55 (network-tool-craft.png), 6062148ee57974b48351145ca8fd40f764469766d4cfd8cd719fe68402907fa9 (network-tool.png), 9c0db6cdef0dfcdc1d145b19563eb480131deca81f84e6b2c8ac5e1d4ae800f4 (water-tank-craft.png), verdict recorded, PNGs deleted
CI: backend=github (push-triggered run 51039289917 on test/github-actions-sfm, GitHub-hosted ubuntu-24.04); single backend: no other backend tried

Pin: Horizon **7ec3f5b46c2cd06bff377e8080bffef3e7edff19** + mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, launcher 0.2.110, package_format 6, content_api "0.2", Rust 1.99.1.

**Gate (re-checked at record time, 2026-12-23; the slice's own gate log was not written before the session restarted, so only what is re-readable is quoted).**
- Scope source: the 0.2.27 slice's `## Next slice` in `var/migration/slice-sfm-topup.md` (the disk copy recipe and the `sfm:disk_reset` recipe type), from §6's language/content lines. The supplied brief still quoted the 0.2.27 printing-press family; the artefact (the report's Next slice + the task) wins and the stale scope was not re-done.
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0).
- Registry `main` head: the entry's newest version is **0.2.27**; `gh pr list --state open --search sfm` returns no open `submit/sfm-*` PR. **0.2.28** is the next unused version; this slice does not publish.
- Manifest: `version = "0.2.28"` at 7ec3f5b (no recut); delivered `sfm.hmod` **192,733 B** sha `780e9861f8c433b931dd7f7294e0ba845aabddff6249719caf1253ffb08151a3`, matching run 51039289917's hosted `package-manifest.txt` (`HOSTED_MANIFEST_SHA256` equal; `CHECK_EXIT=0`, `FITS_EXIT=0`).
- Author repo `AdLf0208/super_factory_manager_sfm`; `test/github-actions-sfm` at `1d505ca97b1a57709db1766a80d4f611723454bc` for the green run.
- Jar census re-read: the press's fourth `sfm:printing_press` recipe (`program_copy`: form `sfm:disk`, ink `#c:dyes/black`, paper `sfm:disk`) and the special `disk_reset` recipe (a grid of disks yields that many empty disks).

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| `program_copy` press recipe | no new surface: a carried `sfm:printing_press` file matched in memory through `Host::recipes_of_type` + `Host::recipe_ingredient` (the documented route for mod-owned types), and the form carries the held stack's components (`ItemStack::{components, set_components}`, 0.2.27), so the disk's program payload travels into the printed copy | present |
| disk reset crafting kind | `Registrar::register_crafting_recipe_serializer` + `CraftingRecipeKind` (`codec`/`decode`/`write`/`matches`/`assemble`) and `CraftingGrid` (`horizon-mod-vocab/src/parts/crafting_recipes.rs:79,162`; the SDK's own example registers a `diagonal` kind) | present |
| the crafting table used to click the grid | `ctl click-slot` on the `--offscreen` harness (the AE precedent) | used |

**The family: the disk copy and the disk reset.** Two carried pieces turn the press's last two jar recipes from data into proved behaviour. `data/sfm/recipe/program_copy.json` is the fourth `sfm:printing_press` recipe (form `sfm:disk`, ink `minecraft:black_dye`, paper `sfm:disk`): `/sfm form` wraps the *held* disk and keeps its components, the press prints the form's inner stack onto the paper disk, and the printed disk runs the same program on a second manager. `data/sfm/recipe/disk_reset.json` is upstream's `DiskResetRecipe` (`extends CustomRecipe`): `ResetCell`/`disk_reset_count` in `runtime.rs` (pure: empty cells ignored, a disk counted, any other item refuses) and `DiskResetKind` in `support.rs`, registered against vanilla's crafting type as the `sfm:disk_reset` serializer - a grid holding only disks (at least one) matches and assembles that many empty disks.

**TDD.**
- Red (the unit red, hosted): run **51035150949** (`test/github-actions-sfm` @ `472d1dd`): fmt `EXIT:0`; `cargo test` **172 passed; 2 failed** `EXIT:101` - exactly the two new `runtime::tests` (`a_grid_of_only_disks_yields_that_many`, `an_empty_grid_or_a_foreign_item_yields_none`, both `not yet implemented: the disk reset count` at `src/runtime.rs:4101`) - and the e2e job skipped by the `needs: ladder` gate. Mirror: `../_shared/evidence/github-actions-probes/sfm/run-51035150949/`.
- A second red before the green, kept honestly (a packaging defect, not a port defect): run **51038348381** (`@ f183963`): fmt/clippy `EXIT:0`, **174 passed** `EXIT:0`, but the package build x2 failed `EXIT:1` with `error: data/minecraft/recipe/disk_reset.json: a mod adds files in its own namespaces ... or to vanilla's atlases` - the jar's vanilla-namespace path is refused by the pin's package check; the file is carried at `data/sfm/recipe/disk_reset.json` instead (the serializer id is `sfm:disk_reset` either way). e2e skipped. Mirror: `../_shared/evidence/github-actions-probes/sfm/run-51038348381/`.
- Green: run **51039289917** (`@ 1d505ca9`).

**Ladder, hosted.** Final run **51039289917** (GitHub-hosted `ubuntu-24.04`, push-triggered): fmt `EXIT:0` · clippy `-D warnings` `EXIT:0` (0 warnings) · `cargo test` **174 passed, 0 failed** `EXIT:0` · package built twice `BUILD_CMP=identical` (192,733 B) · `cargo horizon-mod check` `sfm 0.2.28 (native-mod, format native-1/7ec3f5b46c2cd06bff377e8080bffef3e7edff19/e59da9094f0c2fdda6c627fe9eff22dec6a906f0, for 26.3)` `EXIT:0` · `fits --build 7ec3f5b` `EXIT:0` · native-build `EXIT:0` · e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1` `FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1` · `SHOT_GATE=PASS` frames=9. Mirror: `../_shared/evidence/github-actions-probes/sfm/run-51039289917/`.

**In game, hosted** (the same run), the new phases' parsed values:
- AS: the press readout after the clicks `press pos=200,100,200 form=sfm:form#1 ink=minecraft:black_dye#1 paper=sfm:disk#1 recipes=4 parsed=4 ink0="sfm:xp_goop"`; after the piston `ink=none paper=sfm:disk#1`; the taken stack is `{components: {"minecraft:custom_data": {Program: 'NAME "copy"\nEVERY 20 TICKS DO\nINPUT FROM a\nOUTPUT TO b\nEND'}}, count: 1, id: "sfm:disk"}` and the second manager reads `state=running triggers=1` with `disk=sfm:disk`.
- AT: `disk reset: {"count":1,"item":"sfm:disk","slot":200}` from a grid holding the program disk (`{"components":"{\"minecraft:custom_data\":{Program:'NAME \"copy\"...'}}","count":1,"item":"sfm:disk","slot":100}`); inserted into the manager that ran it, `state=no_program`; `two disks: {"count":2,"item":"sfm:disk","slot":200}`; `disk + diamond: {"item":null,"slot":200}`.
- AU (the differential): with a written book form and the same ink and a disk paper, the piston leaves `ink=minecraft:black_dye#1 paper=sfm:disk#1` (no ink spent, nothing printed), the taken stack is `{count: 1, id: "sfm:disk"}`, and the manager reads `state=no_program`.

**Coverage, this slice's families:**

| family | verdict |
|---|---|
| `program_copy` carried and printed by the press | tested: e2e AS |
| the printed disk's payload (components kept) | tested: e2e AS (the `Program` CustomData read back; the second manager `state=running triggers=1`) |
| a wrong form (written book) leaves a disk paper untouched and spends no ink (differential) | tested: e2e AU |
| `sfm:disk_reset`: one disk -> one empty, two -> two, a foreign item -> none | tested: unit `a_grid_of_only_disks_yields_that_many`, `an_empty_grid_or_a_foreign_item_yields_none` + e2e AT |
| a reset disk loses the program (the manager that ran it reads `no_program`) | tested: e2e AT |
| the jar's recipe census | complete: the press's four recipes are carried and proved (AO/AP in 0.2.27, AS here) and the last special recipe (`disk_reset`) is proved in AT |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Deviations recorded.** The jar's `data/minecraft/recipe/disk_reset.json` is carried at `data/sfm/recipe/disk_reset.json`: the pin's package check refuses a mod's files in the vanilla namespace, and the serializer id `sfm:disk_reset` makes the path irrelevant (proved by AT crafting in a real table). The press's other deviations (form stand-in, extracted stacks to a free slot, `c:dyes/black` -> `minecraft:black_dye`) are unchanged from 0.2.27.

**Upstream defects fixed.** None found.

**Package:** `sfm.hmod` **192,733 B**, SHA-256 `780e9861f8c433b931dd7f7294e0ba845aabddff6249719caf1253ffb08151a3`, built twice by the hosted workflow (`BUILD_CMP=identical`) at 7ec3f5b and deployed by `gh-slice.sh mirror` from run 51039289917; version inside `0.2.28`; `cargo horizon-mod check` exit 0; `fits --build 7ec3f5b` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.28)

> **0.2.28 - the disk copy and the disk reset.** The press copies a program disk: `/sfm form` wraps the held disk with its program, black dye is the ink and a disk the paper, and the printed disk runs the same program on a second manager (the jar's `program_copy`). Any disks in a crafting grid reset to that many empty ones (the jar's `sfm:disk_reset` special recipe), so a disk that ran a program comes back empty and a foreign item in the grid yields nothing. Everything else is unchanged: same language subset, same content otherwise, same gaps.

## Next slice

**The tunnelled manager**, from §6's own content line ("... the tunnelled manager ...") and the 0.2.21 record's explicit deferral ("the jar's `tunnelled_manager` recipes and advancements are not in this slice"). It fits the machines/deep tier as another manager-shaped block reusing the manager's block entity and cable network, so it needs no new pin surface beyond what the manager already uses. The in-game assertion: place `sfm:tunnelled_manager` beside a chest `a` and a cable to a chest `b`, `ctl chat "/sfm program <x y z> NAME \"t\";EVERY 20 TICKS DO;INPUT FROM a;OUTPUT TO b;END"`, then `SFM pos=<x>, <y>, <z> ... state=running triggers=1` and the destination chest holds the moved stack while the source is empty; craft its carried recipe in a real table (result slot `{"count":1,"item":"sfm:tunnelled_manager","slot":200}`, grid emptied) and grant/revoke/re-grant its advancement by id with an unknown id refused.

## The tunnelled manager (0.2.30, 2026-12-24)

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 10 frame(s), sha256 7cd5c2c65ed56055e99fac97005e896b6bf3f43c2f8cafdbcb84d6e8386d60f1 (tunnelled-manager-craft.png), fac159cad52efcca9acf6d2f3771ac5e45d588d7a82bc44a905f4283493fa26a (water-tank-craft.png), f8f28a58aa30ec8ae38366e726a03553dc8c5ed57278e8ea438dc8e93426fa35 (disk-craft.png), 99a0b85d9187506c4f773ff66fdf5ff8d9481fc56096b5f13a13949dcc06bc1b (network-tool-craft.png), 74bd6492c989a0fb46304533e8cb5976aa78d23f156166dd163be3d723ca52cc (facade.png), 18b3400adca00b747d6053f7a4b65847957c4067c4b18d235d95d642d282f948 (cable.png), e6d390f87e4697c0d8919bdbd6183ae602d692da230b85ffe63814a24be28ece (buffer.png), eafd4266133ab7895e86996ceef5e5c91e7934f2c8724bf7400b84c41c88d95d (network-tool.png), 49731db51343f2a0de7cd0a8fa685c7418accb83e82f160d34e060a823c1ecf2 (printing-press.png), 394459c2c7fc83b6803ca1dd73c9ec717865142a2e256dc711dddf8928260df5 (program-copy.png), verdict recorded, PNGs deleted
CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04, push-triggered final run 51675373988 on test/github-actions-sfm @ 3f9b0ce904453b13ff6642550ec4d1de9f88b442); single backend: no other backend tried
CF: not-applicable (this slice does not publish; the brief forbids registry PRs/releases, so the orchestrator owns publication and post-publish Cloudflare release validation)

Pin: Horizon **ee172b7b26ebc080a62d0914363e5e3c4de68c84** + mixins `4b21053b491513f3991272cca1898e39889de06c`, launcher 0.2.123, game 26.4.1, package_format 6, content_api "0.2", Rust 1.99.1. Gate log: `../_shared/evidence/sfm/tunnelled-manager/gate-0.2.30.log`.

**Gate (first, quoted).**
- Scope source: this file's tail `## Next slice` (the tunnelled manager from §6's own content line and 0.2.21's explicit deferral), quoted in `var/migration/brief-slice-sfm-next.md`; the jar's carried content (block, blockstate, models, textures, loot table, three recipes and three advancements) was already in the tree from the previous session's 0.2.29 preparation.
- `licence-gate.py sfm` -> `sfm: MPL-2.0  status=ported -> dispatchable` (exit 0); `dispatch-gate.py sfm` -> `sfm: licence -> MPL-2.0: ok` / `sfm: registry -> OURS on main (status=ported): publish an Update, never an Add` (exit 0); `precheck-mod.py sfm` -> exit 3 (expected continuation verdict).
- Registry `main` head: `mods/sfm.toml` newest **0.2.28** (PR #3719 merged 2026-12-23T02:35:57Z), no open sfm PR, so **0.2.29** and **0.2.30** are unused. No PR was opened or touched by this slice.
- Manifest re-cut: `horizon-mod.toml` was 0.2.29 at retired pin `c666da0` with game 26.3; `ports/tools/repin-port.sh sfm --bump patch --apply` -> **0.2.30**, `[native] horizon = ee172b7…`, `mixins = 4b21053b…`, `game = "26.4.1"`, `.horizon/sdk/` restaged from `ports/_shared/sdk/ee172b7/`; `Cargo.toml` version follows to 0.2.30; `tools/e2e.sh`'s local defaults re-pointed to `ports/_shared/bin/horizon-ee172b7` and the 26.4.1 prepared-resources root.

**Pin surface per part.**

| part | pin surface | verdict |
|---|---|---|
| shared manager block entity + Part | `Registrar::block_entity_type(id).blocks(&[..])`, `block_entity_part` | present, reused |
| tunnelled manager's own block entity type | `TunnelledManagerBlockEntity extends ManagerBlockEntity`: declared as `sfm:tunnelled_manager` with `TunnelledManagerPart` (same tick queue as `ManagerPart`) | present, added |
| manager family membership | `runtime::MANAGER_BLOCKS` now `["sfm:manager", "sfm:tunnelled_manager"]`; `MANAGER_KEYS`, `is_manager`, `is_member`, `manager_at` | present, extended |
| capability proxy | `runtime::TUNNELLED_BLOCKS` now includes `sfm:tunnelled_manager` first (upstream's proxy list), so `register_tunnels` answers WEST from the opposite EAST side via `LevelRef::capability` | present, extended |
| carried content | the jar's block, blockstate, models, textures, loot table, three recipes and three advancements (already carried in 26.3 dialect with the explicit 14 vanilla fence list) | present |

No new pin symbol beyond what the manager and the tunnelled cables already use.

**What was done.** Upstream's `TunnelledManagerBlock` is a `ManagerBlock` with a `TunnelledManagerBlockEntity` (`extends ManagerBlockEntity`) whose capability proxy answers each face from the block on the opposite side (`SFMBlockCapabilities.createCapabilityProxy`). The port now registers a `sfm:tunnelled_manager` block entity type with its own `TunnelledManagerPart`, adds the block to `MANAGER_BLOCKS` (so `/sfm program|show|label`, the tick queue, the network walk, disk drops and clicks all accept it) and to `TUNNELLED_BLOCKS` first (so its faces proxy like a tunnelled cable's). A second manager placed as a tunnelled manager runs the same SFML programs over the manager's cable network and passes a labelled chest through from the opposite side where a plain manager has no face capability.

**TDD.** Red first, hosted (run **51655093275**, branch `test/github-actions-sfm` @ `5554179`): fmt `EXIT:0`, `cargo test` **174 passed; 1 failed** `EXIT:101` - exactly the new `runtime::tests::the_tunnelled_manager_is_a_manager_and_a_tunnel` asserting `left: ["sfm:manager"]` vs `right: ["sfm:manager", "sfm:tunnelled_manager"]`; e2e skipped by `needs: ladder`. Runs before the final green were spent on formatting/compile errors, kept honestly: **51655677074** (`fmt --check` EXIT:1 on two `assert!` lines in `runtime.rs` and `is_manager` in `support.rs`, applied verbatim from the hosted diff), **51666970298** (compile errors `E0425` missing `MANAGER_BLOCKS` import and `E0277` missing `BlockPart` impl for `TunnelledManagerPart`, both fixed).

**Ladder, hosted (final run 51675373988**, `test/github-actions-sfm` @
`3f9b0ce904453b13ff6642550ec4d1de9f88b442`, GitHub-hosted `ubuntu-24.04`, push-triggered):
fmt `EXIT:0` (empty diff) · clippy `-D warnings` `EXIT:0` (0 warnings) · `cargo test`
**175 passed, 0 failed** `EXIT:0` · package built twice `BUILD_CMP=identical`
(**201,530 B**, sha256 `7f1b95ad38f1ec2ee1480728fda40a0ee56bb14b3a225f1bd243367c5a09df0f`,
`SDK_PIN=ee172b7b26ebc080a62d0914363e5e3c4de68c84`) · `cargo horizon-mod check`
`CHECK_EXIT=0` · `fits --build ee172b7` `FITS_EXIT=0` · native-build `EXIT:0` ·
e2e default `PASS` + `EXIT:0` · inverted `SELFTEST=1`
`FAIL: SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)` + `EXIT:1`
· `SHOT_GATE=PASS` `frames=10`. Mirror:
`../_shared/evidence/github-actions-probes/sfm/run-51675373988/`.

**Runs before the final green, kept honestly (no green claimed from them):**
**51655093275** (the TDD red above); **51655677074** (`fmt --check` EXIT:1 on two
`assert!` lines in `runtime.rs` and `is_manager` in `support.rs`; applied verbatim
from the hosted diff); **51666970298** (compile `E0425` missing `MANAGER_BLOCKS`
import and `E0277` missing `BlockPart` for `TunnelledManagerPart`, both fixed);
**51667683297** (ladder green, deployed the same 201,530 B package; e2e failed at
AD with `no visible face to place sfm:water_tank against at [4, 100, 180]` because
the player teleported inside the cable row at x=3 - at 26.4.1 `ctl place`'s raycast
cannot see a support face from inside a cable; the AD teleport now stands east at
`4.5 100 183.5`); **51671272876** (ladder green; e2e failed at AE's unknown
advancement assertion because 26.4.1's error text is
`Can't find element '…' of type 'minecraft:advancement'` rather than
`Unknown advancement`; the harness now accepts both). Both harness fixes changed
no product bytes (`tools/` is not packed), so the version stayed 0.2.30 and the
package sha is identical across those runs.

**In game, hosted** (the final run), phase AV's parsed values:
- `SFM pos=2, 100, 358 tick=1 state=running triggers=1 labels=2 fired=0 moved=0 moves=0 reachable=44 slots=324 tanks=0 disk=none redstone=0` (the tunnelled manager runs a compiled program);
- `ta: 0, tb: 5` (5 diamonds moved from the source chest to the destination chest on the 20-tick timer);
- `tunnel: east 0, west 0, b 4` (a chest east of the second tunnelled manager was read through its WEST face), `plain manager: east 4, b 4` (the differential: a plain manager in that block answers no face capability);
- AV2: three `result slot:` lines `{"count":1,"item":"sfm:tunnelled_manager","slot":200}`, `{"count":1,"item":"sfm:tunnelled_manager","slot":200}` and `{"count":1,"item":"sfm:manager","slot":200}` (the cross, the ring and the uncraft), each with the grid emptied after the take; AV3: the three advancements loaded, were granted by the crafts, revoked and re-granted, and an unknown id was refused.

The ten frames of the run were read-open against their parsed assertions: all
MATCH; hashes and verdicts in `../_shared/evidence/sfm/shots-verdict-51675373988.txt`,
manifest in `../_shared/evidence/sfm/shots-51675373988/shots-manifest.txt`; PNGs deleted.

**Coverage, this slice's families.**

| family | verdict |
|---|---|
| `sfm:tunnelled_manager` block entity and tick queue | tested: e2e AV (program compiled `state=running triggers=1`, 5 diamonds moved a -> b) |
| tunnelled capability proxy on the manager | tested: unit `the_tunnelled_manager_is_a_manager_and_a_tunnel` + e2e AV (east chest read through WEST side, plain manager differential) |
| the three carried recipes (`tunnelled_manager`, `tunnelled_manager_horizontal`, `uncraft_tunnelled_manager`) | tested: e2e AV2 |
| the three carried advancements | tested: e2e AV3 |
| the rest of §6 (language, content, engine) | not ported / blocked, as listed there |

**Deviations recorded.** Upstream's `TunnelledManagerBlockEntity` is a subclass of `ManagerBlockEntity`; the port declares a separate block entity type with the same Part shape (`TunnelledManagerPart`) because the pin's registrar attaches one Part per declared type. The jar's `tunnelled_manager_vertical.json` is the label gun's recipe (a misnamed upstream file), so it is not carried here. The rest of the 0.2.29 preparation's deviations stand.

**Upstream read** (behaviour, not code): `ports/_shared/upstream/sfm` at tag `4.34.0-1.21.1` (`f5366c79`): `common/block/TunnelledManagerBlock.java`, `common/blockentity/TunnelledManagerBlockEntity.java`, `common/registry/registration/SFMBlockCapabilities.java:128-141` and `:165-182`, `gametest/.../cable/tunnelled/TunnelledManagerGameTest.java`; the jar's own data files for the block and its recipes/advancements.

**Package:** `sfm.hmod` **201,530 B**, SHA-256
`7f1b95ad38f1ec2ee1480728fda40a0ee56bb14b3a225f1bd243367c5a09df0f`, built twice
by the hosted workflow (`BUILD_CMP=identical`) at `ee172b7` and deployed by
`gh-slice.sh mirror` from run 51675373988; version inside `0.2.30`; `cargo horizon-mod check`
exit 0; `fits --build ee172b7` exit 0; `verify-sdk-package.py sfm` 1/1.

### Changelog (0.2.30)

> **0.2.30 - the tunnelled manager, re-cut to Horizon ee172b7 (game 26.4.1).** `sfm:tunnelled_manager` is now a real second manager: it has its own block entity and tick queue, runs the same SFML programs over the manager's cable network, and answers each face from the block on the opposite side like the tunnelled cables (a plain manager has no face capability, proved as the differential). Its three carried crafting recipes and three advancements are proved in game. The package is re-cut to Horizon `ee172b7` / mixins `4b21053b` / game 26.4.1. Everything else is unchanged: same language subset, same content otherwise, same gaps.
