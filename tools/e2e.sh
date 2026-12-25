#!/usr/bin/env bash
# In-game check for Super Factory Manager slice 1: a Factory Manager runs an
# SFML program over its cable network and moves items between chests.
#
# HISTORICAL since 2026-11-18: this scenario was written for the retired `.hnmod`
# bundle (0.1.0), which carried its content embedded and ran on a
# `tools/horizon.py build` game. The 0.2.0 SDK package is one flat `.hmod` whose
# native code the **launcher** compiles into the game, so a run needs a game the
# launcher built with it:
#
#   horizon-launcher native-build ports/sfm --instance <instance> --trust-native-code
#   GAME=<that horizon-client> tools/e2e.sh
#   # optional negative control on a game built WITHOUT the package:
#   CONTROL_GAME=<that horizon-client> GAME=<the modded one> tools/e2e.sh
#
# `horizon-launcher` is not installed in this campaign's environment, so no
# 0.2.0 in-game run is claimed; the 0.1.0 logs under
# `ports/_shared/evidence/sfm/` are the behaviour's evidence, and the behaviour
# is unchanged (`src/runtime.rs` is byte-identical). See notes.md, "Migration to
# the SDK format", trap 15.
#
# The End arena (stone floor at y=99, everything at y=100): an empty level keeps
# ambient item entities out of the container counts.
#
#  Rig  manager (2) - cable (3) - chest A (4, label "a") - cable (3,1) -
#       cable (3,2) - chest B (4,2, label "b"), and chest C (6, label "c") with
#       no cable beside it.
#
#  A  a manager placed from the world (`setblock`) has a block entity and
#     `/sfm show` reads state=no_program, triggers=0;
#  B  `/sfm label` puts a, b and c on the three chests; `/sfm labels` counts one
#     block each;
#  C  `EVERY 20 TICKS DO; INPUT FROM a; OUTPUT TO b; END` compiles
#     (state=running, triggers=1);
#  D  five diamonds in A move to B on the program's 20-tick timer, and
#     `/sfm show` reports the tick that moved them;
#  E  control: the same program with `OUTPUT TO c` (a label whose block has no
#     cable) moves nothing — upstream's "missing adjacent cable";
#  F  control: `EVERY 40 TICKS` does not fire in the first 25 ticks and does
#     later (the timer is the interval's, not every tick);
#  G  `INPUT 3 FROM a` moves exactly three of five and leaves two (a quantity);
#  H  control: `FORGET` between the input and the output moves nothing;
#  I  a program this slice cannot read (an unknown statement) is stored but
#     reported state=invalid with its line;
#  J  the manager, its program and its labels survive a relaunch.
#
#  K  EACH after FROM/TO gives every block its own tracker: with two source
#     chests, a shared quantity moves 1 in total while `FROM EACH` moves 1 from
#     each; with two target chests, `TO EACH` fills both where a shared
#     quantity fills only the first.
#
#  L  the disk: a disk inserted into the manager shows in `/sfm show`
#     (`disk=sfm:disk`) and, being the program's home, replaces the manager's
#     program; an empty-hand click takes it out with the program on it and a
#     reinsertion restores it; a manager broken with a disk gives it back
#     carrying the program, and a fresh manager runs that program once the disk
#     is reinserted. A manager with no disk gives back none (differential).
#
#  M  the label gun: with no active label a click stores nothing and a push adds
#     nothing (differential); after `/sfm gun g` a click on a chest stores g
#     there and a click on the manager pushes it, so `/sfm labels` lists
#     `label "g": 1 block(s)`.
#
#  N  after a relaunch the manager still reads `disk=sfm:disk` `state=running`
#     and the pushed label is still listed.
#
#  O  the label gun's modes: pull copies the manager's table onto the gun; clear
#     takes the active label off the gun's block table; pick adopts the label
#     after the active one (wrapping) from the clicked block; toggle puts it on
#     and takes it off. A click on a block with no labels changes nothing.
#
#  P  contiguous: with the modifier on, one click on a chest of a 3-chest row
#     beside a cable touches all three (and not the fourth chest further along
#     that touches no cable); with it off, one click touches only the clicked
#     chest. The toggle is all-or-nothing over the target set (2 -> 3).
#
#  Q  EMPTY SLOTS IN fills only empty destination slots: two target chests
#     each hold 3 diamonds in one slot; a source holds 5 diamonds. With
#     `OUTPUT TO EMPTY SLOTS IN` the 5 land in a different slot (the counts are
#     3 and 5), while the plain `OUTPUT TO` lets the handler stack onto the
#     occupied slot first (one slot of 8).
#
#  R  slot ranges: `SLOTS <n>` / `SLOTS <n>-<m>` (a comma-separated set of
#     ranges) keep only the named slots of a label access. With diamonds in
#     slot 0 and stone in slot 1, `INPUT FROM rs SLOTS 1` reads only slot 1
#     while the plain form reads both; `SLOTS 2` extracts from slot 2, never
#     from an earlier slot holding the same item; and `OUTPUT TO t2r SLOTS 1`
#     lands the stack in slot 1 of a fresh chest where the plain output takes
#     slot 0. (R's labels are unique: a reused name addresses every block it
#     was ever put on.)
#
#  S  ROUND ROBIN rotates the target: `OUTPUT 1 TO rr1, rr2 ROUND ROBIN BY
#     BLOCK` puts the first tick's item in rr1 and the second tick's in rr2,
#     while the plain differential `OUTPUT 1 TO rp1, rp2` puts both ticks'
#     items in the first target.
#
#  T  IF/THEN/ELSE runs one block or the other from the world snapshot:
#     `IF tcond has >= 3 diamond THEN OUTPUT TO tthen ELSE OUTPUT TO telse
#     END` sends the source's items to tthen while the condition chest holds
#     3 diamonds, and to telse once another program has emptied it; the
#     comparison differential `IF tcond has > 3 diamond` with 3 diamonds
#     takes ELSE too, so the operator is read and not just the branch.
#
#  U  quoted resource patterns are regexes (upstream's StringResource): a
#     quoted `"minecraft:(iron|gold)_ingot"` moves both a gold and an iron
#     ingot out of one chest, while the unquoted exact id moves only iron
#     (the differential). The condition form `IF uq HAS >= 4
#     "minecraft:(iron|gold)_ingot"` takes THEN while the chest holds the
#     four ingots and ELSE once it is emptied.
#
#  V  REDSTONE: a rising edge of the manager's neighbour signal runs
#     `EVERY REDSTONE PULSE DO … END` once per pulse, and a signal that stays
#     on runs it no further; the twin manager on the same network runs only
#     when it is powered itself. `IF REDSTONE > 0 THEN … ELSE … END` takes
#     THEN while the manager is powered and ELSE when it is not, and the
#     comparison is read (`> 15` is false at 15). The power source is this
#     tree's established redstone_block (placed and removed by setblock).
#
#  W  WITH clauses filter a statement by the item tags of each stack
#     (upstream's `With`: `WITH TAG <matcher>`, `WITHOUT`, `NOT`, `AND`, `OR`,
#     parentheses). `INPUT WITH #minecraft:planks` moves only the planks out
#     of a chest holding planks, a log and stone, while `INPUT WITHOUT TAG
#     planks` moves the log and the stone (the differential); the composition
#     `WITH ( TAG planks OR TAG logs ) AND NOT TAG planks` moves only the log;
#     `minecraft:enchantable` matches nothing where `minecraft:enchantable/**`
#     matches the pickaxe (`**` takes the rest of the path). In a condition,
#     `IF wcond HAS >= 2 WITH TAG minecraft:planks THEN … ELSE … END` takes
#     THEN only while the chest holds planks (a `> 2` comparison and a chest of
#     logs take ELSE, the differentials).
#
#  Y  the EVERY interval grammar: `EVERY 100 +40 TICKS` fires on residue 40 by
#     tick 50, where the plain 100-tick timer has not moved yet; with a `GLOBAL`
#     offset placed 20..50 ticks ahead of the level's game time, a manager-tick
#     set fires the LOCAL twin at once and the GLOBAL twin only later, on the
#     game-time schedule.
#
#  Z  `FORGET <labels>` forgets only what those source blocks gathered: with
#     diamonds in za and gold in zb, `INPUT FROM za, zb; FORGET za; OUTPUT TO zc`
#     moves the gold only, the plain `FORGET` moves nothing, and no `FORGET`
#     moves both (the differentials).
#
#  AA a `HAS` resource disjunction counts every named id: a condition chest
#     holding 2 stone + 2 dirt satisfies `HAS >= 4 stone OR dirt` (THEN), while
#     `HAS >= 4 stone` sees only the 2 stone (ELSE, the differential).
#
#  AB LEFT/RIGHT/FRONT/BACK resolve through the target block's own `facing`
#     state (upstream's `Side.resolve` reads HORIZONTAL_FACING, else FACING).
#     On a north-facing furnace (input on top, fuel on the sides, output
#     below), FRONT/BACK/LEFT/RIGHT each read the fuel side, TOP reads the
#     input and leaves the fuel alone (the differential: the qualifier
#     selects a side instead of reading them all), a chest's FRONT moves its
#     diamonds, and a brewing stand (no facing property) moves nothing by
#     FRONT while the plain form reads it.
#
#  AC fluid resources: a cauldron answers the pin's fluid capability, so a
#     water cauldron (level 3, one bucket) is a tank. `INPUT 1000 fluid::
#     FROM acs; OUTPUT fluid:: TO act` empties it into an empty cauldron, the item
#     form of the same program moves nothing (the differential), and a 500 mB
#     limit moves exactly one whole level (334 mB) into a target with that
#     much room.
#
#  AD the water tank (sfm:water_tank) is the fluid family's own SFM container:
#     its own `in_water` state follows two adjacent water sources, it answers
#     the fluid capability on every side (six more tank slots in `/sfm show`),
#     it is a water source that fills a cauldron twice without ever draining,
#     an inactive tank gives nothing, it refuses a fill (a level-3 cauldron
#     beside it stays full), the item form moves nothing, and it drops itself
#     when broken. Upstream's capacity is 2^(n-1) buckets over the network of
#     active tanks; the unit rule covers the formula and the in-game leg
#     proves one tank.
#
#  AE the water tank's carried recipe crafts in a real table: the jar's
#     gbg/gpg/gbg pattern (6 iron bars, 2 water buckets, 1 light weighted
#     pressure plate) puts 1 sfm:water_tank in the result slot, the take
#     empties the grid of every ingredient (the two buckets leave their
#     vanilla empty-bucket remainders, measured), and the carried advancement
#     loads: the craft grants it, a revoke/grant round trip confirms, and an
#     unknown id is refused.
#
#  AF every cable variant (plain, fancy, tough, tough fancy, tunnelled,
#     tunnelled fancy) is one network member: a chest beside the variant
#     carries the manager's 5 diamonds, where a non-cable in its place moves
#     nothing (the differential).
#  AG every cable block places by id, reads back, and drops itself when broken
#     (survival, with a pickaxe).
#  AH the cable family's carried recipes each craft their declared result in a
#     real table, and their advancements load.
#  AI a tunnelled cable answers the opposite side's capability: a labelled
#     tunnel beside a chest passes the chest's items to the manager's program,
#     where a plain cable in its place reaches nothing (the differential).
#
#  AJ the cable facades: painting a fancy cable with a stone facade through the
#     `/sfm facade` command stand-in (the network tool's item click is not
#     ported) turns it into `sfm:fancy_cable_facade`, whose block entity reads
#     back `state=minecraft:stone wraps=sfm:fancy_cable transparency=opaque`,
#     and the manager's program still moves 5 diamonds through it; a glass
#     facade is translucent (the paint's render shape is read); clearing gives
#     the cable back and it still moves, while a non-cable in its place moves
#     nothing (the control); painting another cable changes the world block
#     under the facade and keeps the painted state; and the tunnelled facade
#     proxies like its cable (the AI rig with the tunnel replaced by its
#     facade still moves the chest's emeralds). The facade overlay is a
#     client model wrapper this pin has no surface for, so the two frames
#     (facade, then cleared cable) show the cable's own model.
#
#  AK the buffer holds one resource kind at a time and answers that kind's
#     capability: 5 diamonds seeded into it move out to a chest and a second
#     firing plans nothing; 1000 mB of water seeded into it fills a cauldron;
#     while it holds water an item program moves nothing, and the same program
#     moves again once the water is drained and an item seeded (the
#     differential); a plain cable in its place holds nothing (the control);
#     and the buffer item places the block, whose loot table drops it.
#
#  AL the network tool (its item is carried now): with the tool held and a
#     stone in the off hand, a click on a fancy cable paints it into
#     `sfm:fancy_cable_facade` with the clicked face as its saved direction,
#     and the manager's program still moves through it; a stick in the off
#     hand names no block, so the same click changes nothing; an empty off
#     hand clears the facade back to the cable; and with the tool in the off
#     hand (upstream's tooltip arrangement) a stone in the main hand paints
#     and an empty main hand clears.
#
#  AS the press copies a program disk (the jar's program_copy: form sfm:disk,
#     black dye ink, sfm:disk paper): /sfm form wraps the *held* disk so its
#     program is kept, the piston prints, and the printed disk runs the same
#     program on a second manager (state=running triggers=1). A written book
#     form with the same ink and a disk paper matches nothing: the paper disk
#     is untouched and no ink is spent (the differential), and inserted it
#     leaves the manager at state=no_program.
#
#  AT the disk reset (a special crafting recipe): a program disk in the grid
#     yields one empty disk (the manager that ran it reads no_program after),
#     two disks yield two, and a foreign item in the grid yields none.
#
#  AV the tunnelled manager is a manager (it runs a program over the network:
#     state=running triggers=1, 5 diamonds move from a to b) and a tunnel (a
#     chest east of it is read through its WEST side, while a plain manager in
#     its place has no face capability and moves nothing); its three carried
#     recipes (the cross, the ring and the uncraft) craft in a real table and
#     its three advancements load.
#
#  AW the label gun reset (the jar's sfm:label_gun_reset special crafting
#     recipe): a labelled gun with the pull mode and contiguous on yields one
#     fresh gun with no labels, active label, mode or contiguous modifier;
#     two guns yield two, and a foreign item (or a disk in the gun's place)
#     makes the grid refuse, proving the two reset recipes stay distinct.
#
# SELFTEST=1 flips D's assertion (the target must still be empty), so the
# scenario must FAIL; that proves the check can fail.
#
# Every mod command is typed with `ctl chat "/cmd"` because `ctl command` runs
# the console path and bypasses the mod-command hook.
set -euo pipefail
export LC_ALL=C

# Hosted runs pass their own paths; these defaults serve a local fallback leg.
CLONE=${CLONE:-$PWD}
PORT=${PORT:-$CLONE}
SHARED_BIN=$CLONE/ports/_shared/bin/horizon-ee172b7
CTL=${CTL:-$SHARED_BIN/horizon-ctl}
# The launcher-built game carrying this package. The old default below is the
# retired `tools/horizon.py build` output and does not exist any more, so the
# script fails with "missing binary" rather than running an unmodded game.
GAME=${GAME:-$PORT/target/horizon-cargo/fast/horizon-client}
# Optional negative control: a game built WITHOUT this package, where the ids
# must be unknown.
CONTROL_GAME=${CONTROL_GAME:-}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.4.1}}
SOCK=${SOCK:-/tmp/opencode/sfm-e2e.sock}
SELFTEST=${SELFTEST:-0}
KEEP=${KEEP:-0}
# The scratch homes and, when the runner asks for one, a transcript copy.
SCRATCH_ROOT=${E2E_TMP:-/tmp/opencode}
LOG=${LOG:-}
WORLD=SfmE2E
CONTROL_WORLD=SfmControl
MANAGER="2 100 0"
CHEST_A="4 100 0"
CHEST_B="4 100 2"
CHEST_C="6 100 0"

command -v jq >/dev/null || { echo "missing jq (every assertion parses a ctl reply)" >&2; exit 1; }
for f in "$CTL" "$GAME"; do
    [ -x "$f" ] || { echo "missing binary: $f" >&2; exit 1; }
done
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }

mkdir -p "$SCRATCH_ROOT"
SCRATCH=$(mktemp -d "$SCRATCH_ROOT/sfm-home.XXXXXX")
export HORIZON_HOME=$SCRATCH/game
export HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
export XDG_DATA_HOME=$SCRATCH/data
export XDG_CONFIG_HOME=$SCRATCH/config
export HORIZON_NO_AUDIO=1
mkdir -p "$(dirname "$SOCK")" "$XDG_CONFIG_HOME"
rm -f "$SOCK"
# Where in-game frames land (hosted: $PWD/e2e-shots, exported as the artifact).
SHOT_DIR=${SHOT_DIR:-$SCRATCH/shots}
mkdir -p "$SHOT_DIR"

if [ -n "$LOG" ]; then
    # A transcript the hosted mirror step reads; the EXIT line stays last.
    exec > >(tee "$LOG") 2>&1
fi

ctl() { "$CTL" --socket "$SOCK" "$@"; }
say() { ctl chat "/$1" >/dev/null; }
fail() { echo "FAIL: $*" >&2; ctl logs --lines 80 >&2 || true; exit 1; }
on_error() { echo "FAIL: line $1: '$2' exited $?" >&2; ctl logs --lines 40 >&2 || true; }
trap 'on_error "$LINENO" "$BASH_COMMAND"' ERR

# count X Y Z ITEM: how many of ITEM the container at X,Y,Z holds.
count() {
    ctl container "$1" "$2" "$3" \
        | jq -r --arg i "$4" '[.slots[] | select(.item == $i) | .count] | add // 0'
}
block_name() { ctl block "$1" "$2" "$3" | jq -r '.name // .block // empty'; }
# inventory_count ITEM: how many of ITEM the player carries.
inventory_count() {
    ctl inventory \
        | jq -r --arg i "$1" '[.hotbar[], .main[], (.offhand // empty)] | map(select(.item == $i) | .count) | add // 0'
}

cleanup() {
    local status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    if [ "$KEEP" = 1 ]; then
        echo "kept scratch: $SCRATCH" >&2
    else
        rm -rf "$SCRATCH" 2>/dev/null || true
    fi
    # Last line of every run: `check-e2e-logs.py` reads it as the verdict.
    echo "EXIT:$status"
}
trap cleanup EXIT

launch() { # launch GAME [WORLD]
    local game=$1 world=${2:-$WORLD}
    rm -f "$SOCK"
    cd "$SCRATCH"
    # `--offscreen`, not `--headless`: AE opens a crafting-table menu and clicks
    # its slots, and a menu is a client screen a renderer-less game never has
    # (`ctl screen` then never answers). The offscreen renderer keeps the run
    # windowless and still writes screenshots.
    "$CTL" --socket "$SOCK" launch \
        --game "$game" --world "$world" --seed 20261105 --creative --offscreen --wait \
        --resources "$RES" >/dev/null
    ctl wait-ready 120 >/dev/null
    ctl wait 40
}

# Put the player back in the End and wait until the arena's chunk is loaded. A
# relaunch spawns them in the Overworld, where the manager's chunk is not loaded
# and its block entity does not tick.
arrive() {
    ctl command "execute in minecraft:the_end run tp @s 0.5 100 3.5"
    for _ in $(seq 1 120); do
        ctl wait 5
        if [ "$(ctl block 0 99 0 | jq -r '.loaded // false')" = true ]; then
            return
        fi
    done
    fail "the End arena chunk never loaded"
}

# A stone floor at y=99 in the End with clear air above, the player on it. It
# clears everything above the floor, so it runs before the rig is built and
# never after a relaunch (the rig stays).
arena() {
    arrive
    ctl command "execute in minecraft:the_end run fill -8 99 -8 12 99 8 minecraft:stone"
    ctl command "execute in minecraft:the_end run fill -8 100 -8 12 108 8 minecraft:air"
    ctl command "execute in minecraft:the_end run kill @e[type=!player]"
    ctl wait 20
}

block_at() { ctl command "execute in minecraft:the_end run setblock $1 100 $2 $3"; }

# `/sfm show X Y Z`: the state line, echoed, in SHOW (also prints the program
# error line when there is one).
show() { # show X Y Z
    say "sfm show $1 $2 $3"
    ctl wait 3 >/dev/null
    SHOW=$(ctl messages 8 | jq -r '.chat[]' | grep -m1 '^SFM pos=' || true)
    [ -n "$SHOW" ] || fail "no /sfm show reply for $1 $2 $3"
    echo "  $SHOW"
}
expect_show() { # expect_show KEY=VALUE
    case " $SHOW " in
        *" $1 "*) ;;
        *) fail "the state line has no '$1': $SHOW" ;;
    esac
}

# The program text for an `/sfm program` command: `;` is the line break, because
# a chat line cannot hold one.
set_program() { # set_program TEXT…
    say "sfm program $MANAGER $*"
    ctl wait 3 >/dev/null
}

# A program with a name and no trigger: `state=running`, `triggers=0`, so
# nothing moves while a phase fills a chest.
idle() { set_program "NAME \"idle\""; }

# Arm a program from a known tick: reset the counter while the idle program is
# still in place, then set the program, so the first firing is exactly one
# interval later and never lands in the setup.
arm() { # arm PROGRAM
    say "sfm tick $MANAGER 0"
    ctl wait 1 >/dev/null
    set_program "$1"
}

# The optional control: a game built WITHOUT this package, where every id and
# command of the mod must be unknown. It proves the rig above came from the
# package and not from the engine.
control_leg() {
    echo "== control: a game built without this package =="
    launch "$CONTROL_GAME" "$CONTROL_WORLD"
    arena
    ctl command "item replace entity @s hotbar.0 with sfm:manager 1" >/dev/null || true
    ctl wait 4
    ctl inventory | jq -e '[.hotbar[], .main[] | select(.item == "sfm:manager")] | length == 0' >/dev/null \
        || fail "the control game has the manager item, so the package is in it too"
    ctl command "execute in minecraft:the_end run setblock 40 100 0 sfm:manager" >/dev/null || true
    ctl wait 4
    local name
    name=$(block_name 40 100 0)
    [ "$name" = "minecraft:air" ] || fail "the control game holds $name, so the block id was known"
    echo "  without the package: no manager item, the block stayed $name"
    ctl quit >/dev/null 2>&1 || true
}

echo "  ctl: $CTL"
echo "  game: $GAME"
if [ -n "$CONTROL_GAME" ]; then control_leg; fi

echo "== launch (The End arena, one package: code and content) =="
launch "$GAME"
arena

echo "== the rig: manager 2, cable 3, chest A 4 (label a), cable 3:1, cable 3:2, chest B 4:2 (label b), chest C 6 (label c) =="
block_at 2 0 sfm:manager
block_at 3 0 sfm:cable
block_at 4 0 minecraft:chest
block_at 3 1 sfm:cable
block_at 3 2 sfm:cable
block_at 4 2 minecraft:chest
block_at 6 0 minecraft:chest
# Keep the manager's chunk loaded for the whole scenario: later phases read
# `/sfm show` from hundreds of blocks away, and an unloaded chunk reads as
# "no sfm:manager" (measured: run 50438263897 failed AD that way).
ctl command "execute in minecraft:the_end run forceload add 0 0" >/dev/null
ctl wait 6
[ "$(block_name 2 100 0)" = "sfm:manager" ] || fail "the manager did not place"
[ "$(block_name 3 100 1)" = "sfm:cable" ] || fail "the second cable did not place"
[ "$(block_name 4 100 2)" = "minecraft:chest" ] || fail "chest B did not place"

echo "== A: a manager with no program yet =="
show 2 100 0
expect_show "state=no_program"
expect_show "triggers=0"

echo "== B: three labels on the manager =="
say "sfm label $MANAGER $CHEST_A a"
ctl wait 2 >/dev/null
say "sfm label $MANAGER $CHEST_B b"
ctl wait 2 >/dev/null
say "sfm label $MANAGER $CHEST_C c"
ctl wait 3 >/dev/null
show 2 100 0
expect_show "labels=3"
say "sfm labels $MANAGER"
ctl wait 3 >/dev/null
LABELS=$(ctl messages 10 | jq -r '.chat[]' | grep '^label ' || true)
echo "$LABELS" | sed 's/^/  /'
for name in a b c; do
    # A case test, not `echo | grep -q`: grep -q exits at its first match and
    # the echo then dies of SIGPIPE, which `set -o pipefail` turns into a
    # spurious failure (measured: run 50405652819).
    case "$LABELS" in
        *"label \"$name\": 1 block(s)"*) ;;
        *) fail "the label list does not show $name once" ;;
    esac
done

echo "== C: a program the slice runs =="
idle
set_program "NAME \"first\";EVERY 20 TICKS DO;INPUT FROM a;OUTPUT TO b;END"
show 2 100 0
expect_show "state=running"
expect_show "triggers=1"

echo "== D: five diamonds move from a to b on the 20-tick timer =="
idle
show 2 100 0
expect_show "triggers=0"
ctl container 4 100 0 minecraft:diamond 5 >/dev/null
ctl wait 4 >/dev/null
BEFORE_A=$(count 4 100 0 minecraft:diamond)
BEFORE_B=$(count 4 100 2 minecraft:diamond)
[ $((BEFORE_A + BEFORE_B)) = 5 ] || fail "the rig holds $((BEFORE_A + BEFORE_B)) diamonds, expected 5"
arm "EVERY 20 TICKS DO;INPUT FROM a;OUTPUT TO b;END"
ctl wait 30 >/dev/null
show 2 100 0
idle
AFTER_A=$(count 4 100 0 minecraft:diamond)
AFTER_B=$(count 4 100 2 minecraft:diamond)
echo "  a: $BEFORE_A -> $AFTER_A, b: $BEFORE_B -> $AFTER_B"
if [ "$SELFTEST" = 1 ]; then
    [ "$AFTER_B" = "$BEFORE_B" ] || fail "SELFTEST: chest B gained diamonds, so the scenario is alive (selftest, must fail)"
else
    [ "$AFTER_A" = 0 ] || fail "chest A still holds $AFTER_A diamonds after the program tick"
    [ "$AFTER_B" = 5 ] || fail "chest B holds $AFTER_B diamonds, expected 5"
fi

echo "== D2: one timer tick moves its whole stack, and the state line counts it =="
idle
ctl container 4 100 0 minecraft:diamond 3 >/dev/null
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM a;OUTPUT TO b;END"
ctl wait 25 >/dev/null
show 2 100 0
expect_show "moved=3"
expect_show "moves=1"
idle
echo "  a: $(count 4 100 0 minecraft:diamond), b: $(count 4 100 2 minecraft:diamond)"
[ "$(count 4 100 0 minecraft:diamond)" = 0 ] || fail "the second tick did not take the three diamonds"
[ "$(count 4 100 2 minecraft:diamond)" = 8 ] || fail "chest B holds $(count 4 100 2 minecraft:diamond) diamonds, expected 8"

echo "== E: control — a label with no cable beside it moves nothing =="
idle
ctl container 4 100 0 minecraft:stone 5 >/dev/null
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM a;OUTPUT TO c;END"
ctl wait 40 >/dev/null
idle
echo "  a: $(count 4 100 0 minecraft:stone), c: $(count 6 100 0 minecraft:stone)"
[ "$(count 4 100 0 minecraft:stone)" = 5 ] || fail "stone left a chest whose target label has no cable"
[ "$(count 6 100 0 minecraft:stone)" = 0 ] || fail "the off-network chest took stone"

echo "== F: EVERY 40 TICKS does not fire in 25 ticks =="
arm "EVERY 40 TICKS DO;INPUT FROM a;OUTPUT TO b;END"
ctl wait 25 >/dev/null
EARLY_A=$(count 4 100 0 minecraft:stone)
EARLY_B=$(count 4 100 2 minecraft:stone)
echo "  after 25 ticks — a: $EARLY_A, b: $EARLY_B"
[ "$EARLY_A" = 5 ] || fail "a 40-tick program moved at 25 ticks ($EARLY_A stone left)"
[ "$EARLY_B" = 0 ] || fail "a 40-tick program moved at 25 ticks (b holds $EARLY_B)"
ctl wait 25 >/dev/null
idle
echo "  after 50 ticks — a: $(count 4 100 0 minecraft:stone), b: $(count 4 100 2 minecraft:stone)"
[ "$(count 4 100 0 minecraft:stone)" = 0 ] || fail "the 40-tick program did not fire by 50 ticks"
[ "$(count 4 100 2 minecraft:stone)" = 5 ] || fail "the 40-tick program moved the wrong amount"

echo "== G: INPUT 3 moves exactly three of five =="
idle
ctl container 4 100 0 minecraft:gold_ingot 5 >/dev/null
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT 3 FROM a;OUTPUT TO b;END"
# One firing only: the next is at tick 40.
ctl wait 25 >/dev/null
idle
echo "  a: $(count 4 100 0 minecraft:gold_ingot), b: $(count 4 100 2 minecraft:gold_ingot)"
[ "$(count 4 100 2 minecraft:gold_ingot)" = 3 ] || fail "a quantity of 3 did not move 3 gold"
[ "$(count 4 100 0 minecraft:gold_ingot)" = 2 ] || fail "a quantity of 3 took more than three gold"

echo "== H: control — FORGET between the input and the output moves nothing =="
idle
ctl container 4 100 0 minecraft:emerald 5 >/dev/null
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM a;FORGET;OUTPUT TO b;END"
ctl wait 30 >/dev/null
idle
echo "  a: $(count 4 100 0 minecraft:emerald), b: $(count 4 100 2 minecraft:emerald)"
[ "$(count 4 100 0 minecraft:emerald)" = 5 ] || fail "FORGET still moved the emeralds"
[ "$(count 4 100 2 minecraft:emerald)" = 0 ] || fail "the target took emeralds after FORGET"

echo "== I: a program this slice cannot read is reported, not run =="
set_program "EVERY 20 TICKS DO;TELEPORT TO a;END"
show 2 100 0
expect_show "state=invalid"
ERROR_LINE=$(ctl messages 8 | jq -r '.chat[]' | grep -m1 '^program error: line' || true)
[ -n "$ERROR_LINE" ] || fail "no program error line for an unreadable program"
echo "  $ERROR_LINE"

echo "== J: the manager, its program and its labels survive a relaunch =="
set_program "EVERY 20 TICKS DO;INPUT FROM a;OUTPUT TO b;END"
ctl wait 4 >/dev/null
ctl quit >/dev/null
sleep 2
launch "$GAME"
arrive
ctl wait 10 >/dev/null
[ "$(block_name 2 100 0)" = "sfm:manager" ] || fail "the manager did not come back after the relaunch"
show 2 100 0
expect_show "state=running"
expect_show "triggers=1"
expect_show "labels=3"
idle
ctl container 4 100 0 minecraft:redstone 4 >/dev/null
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM a;OUTPUT TO b;END"
ctl wait 30 >/dev/null
idle
echo "  after relaunch — a: $(count 4 100 0 minecraft:redstone), b: $(count 4 100 2 minecraft:redstone)"
[ "$(count 4 100 2 minecraft:redstone)" = 4 ] || fail "the program did not run after a relaunch"

echo "== K: EACH after FROM/TO gives every block its own tracker =="
# A fresh rig on the same network, clear of the phases above:
# cables 3:(1 already there),3,4; source chests S1 4,3 and S2 4,4; target T 4,1.
block_at 3 3 sfm:cable
block_at 3 4 sfm:cable
block_at 4 3 minecraft:chest
block_at 4 4 minecraft:chest
block_at 4 1 minecraft:chest
ctl wait 6
[ "$(block_name 3 100 4)" = "sfm:cable" ] || fail "the K cable did not place"
[ "$(block_name 4 100 4)" = "minecraft:chest" ] || fail "the K source chest S2 did not place"
say "sfm label $MANAGER 4 100 3 k1"
ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 4 k2"
ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 1 kt"
ctl wait 3 >/dev/null
ctl container 4 100 3 minecraft:diamond 5 >/dev/null
ctl container 4 100 4 minecraft:diamond 5 >/dev/null
ctl wait 4 >/dev/null

# INPUT: a shared quantity takes 1 in total, EACH takes 1 from each block.
arm "EVERY 20 TICKS DO;INPUT 1 FROM k1, k2;OUTPUT TO kt;END"
ctl wait 25 >/dev/null
idle
SHARED_IN=$(count 4 100 1 minecraft:diamond)
arm "EVERY 20 TICKS DO;INPUT 1 FROM EACH k1, k2;OUTPUT TO kt;END"
ctl wait 25 >/dev/null
idle
EACH_IN=$(count 4 100 1 minecraft:diamond)
echo "  input: shared moved $SHARED_IN, then EACH moved $((EACH_IN - SHARED_IN)) more"
[ "$SHARED_IN" = 1 ] || fail "a shared input quantity moved $SHARED_IN diamonds, expected 1"
[ "$((EACH_IN - SHARED_IN))" = 2 ] || fail "FROM EACH moved $((EACH_IN - SHARED_IN)) diamonds, expected one per source block (2)"

# OUTPUT: a shared quantity fills only the first target, EACH fills both.
BEFORE_S2=$(count 4 100 4 minecraft:diamond)
arm "EVERY 20 TICKS DO;INPUT FROM k1;OUTPUT 1 TO kt, k2;END"
ctl wait 25 >/dev/null
idle
AFTER_SHARED_OUT=$(count 4 100 4 minecraft:diamond)
arm "EVERY 20 TICKS DO;INPUT FROM k1;OUTPUT 1 TO EACH kt, k2;END"
ctl wait 25 >/dev/null
idle
AFTER_EACH_OUT=$(count 4 100 4 minecraft:diamond)
echo "  output: S2 $BEFORE_S2 -> $AFTER_SHARED_OUT (shared) -> $AFTER_EACH_OUT (EACH)"
[ "$AFTER_SHARED_OUT" = "$BEFORE_S2" ] || fail "a shared output quantity reached a second target block"
[ "$((AFTER_EACH_OUT - AFTER_SHARED_OUT))" = 1 ] || fail "TO EACH did not give the second target block its own quantity"

echo "== L: the disk slot carries the program, and a broken manager gives it back =="
ctl command "item replace entity @s hotbar.0 with sfm:disk" | jq -e '.ok' >/dev/null
ctl select 1
ctl wait 2
ctl interact 2 100 0
ctl wait 3
show 2 100 0
expect_show "disk=sfm:disk"
# The disk is the program's home upstream: a fresh one leaves no program.
expect_show "state=no_program"
set_program "NAME \"disk\";EVERY 20 TICKS DO;INPUT FROM a;OUTPUT TO b;END"
show 2 100 0
expect_show "state=running"

# Extraction: an empty-hand click takes the disk out with the program on it.
ctl command "item replace entity @s hotbar.8 with air" | jq -e '.ok' >/dev/null
ctl select 9
ctl wait 2
ctl interact 2 100 0
ctl wait 3
show 2 100 0
expect_show "disk=none"
[ "$(inventory_count sfm:disk)" = 1 ] || fail "the empty-hand click did not give the disk back"
# Reinsertion: the disk's program is the manager's again.
ctl select sfm:disk
ctl wait 2
ctl interact 2 100 0
ctl wait 3
show 2 100 0
expect_show "disk=sfm:disk"
expect_show "state=running"

# The break: the disk drops with the program on it. A creative break drops
# nothing (no loot path), so the break runs in survival.
ctl command "gamemode survival @s" | jq -e '.ok' >/dev/null
ctl wait 2
ctl break 2 100 0
ctl wait 4
ctl command "gamemode creative @s" | jq -e '.ok' >/dev/null
ctl collect 8 >/dev/null || true
ctl wait 4
[ "$(inventory_count sfm:disk)" = 1 ] || fail "the broken manager did not give its disk back"
# Differential: a manager with no disk gives back no disk on the same break.
block_at 2 2 sfm:manager
ctl wait 4
ctl command "gamemode survival @s" | jq -e '.ok' >/dev/null
ctl wait 2
ctl break 2 100 2
ctl wait 4
ctl command "gamemode creative @s" | jq -e '.ok' >/dev/null
ctl collect 8 >/dev/null || true
ctl wait 4
[ "$(inventory_count sfm:disk)" = 1 ] || fail "a manager with no disk dropped one"
# A fresh manager runs the disk's program.
block_at 2 0 sfm:manager
ctl wait 4
ctl select sfm:disk
ctl wait 2
ctl interact 2 100 0
ctl wait 3
show 2 100 0
expect_show "disk=sfm:disk"
expect_show "state=running"
expect_show "triggers=1"

echo "== M: the label gun labels a block and pushes its labels to the manager =="
# Close enough to reach both the chest and the manager (reach is five blocks).
ctl command "execute in minecraft:the_end run tp @s 3.5 100 1.5"
ctl wait 2
ctl command "item replace entity @s hotbar.1 with sfm:labelgun" >/dev/null
ctl select 2
ctl wait 2
# Differential: no active label, so the click stores nothing and the push adds nothing.
ctl interact 6 100 0
ctl wait 2
ctl interact 2 100 0
ctl wait 3
say "sfm labels 2 100 0"
ctl wait 3
NO_LABEL_CHAT=$(ctl messages 12 | jq -r '.chat[]')
case "$NO_LABEL_CHAT" in
    *'label "g"'*) fail "the gun labelled a block with no active label" ;;
esac
ctl chat "/sfm gun g"
ctl wait 2
ctl interact 6 100 0
ctl wait 2
ctl interact 2 100 0
ctl wait 3
say "sfm labels 2 100 0"
ctl wait 3
GUN_LABELS=$(ctl messages 12 | jq -r '.chat[]' | grep '^label ' || true)
echo "$GUN_LABELS" | sed 's/^/  /'
case "$GUN_LABELS" in
    *'label "g": 1 block(s)'*) ;;
    *) fail "the gun's label did not reach the manager" ;;
esac

echo "== N: the disk and its labels survive a relaunch =="
ctl quit >/dev/null
sleep 2
launch "$GAME"
arrive
ctl wait 10
show 2 100 0
expect_show "disk=sfm:disk"
expect_show "state=running"
say "sfm labels 2 100 0"
ctl wait 3
RELAUNCH_LABELS=$(ctl messages 12 | jq -r '.chat[]' | grep '^label ' || true)
case "$RELAUNCH_LABELS" in
    *'label "g": 1 block(s)'*) ;;
    *) fail "the label did not survive a relaunch" ;;
esac

echo "== O: the label gun's modes: pull, clear, pick, toggle =="
# A fresh gun; the manager's disk table is the known {g: chest C} from M/N.
# Stand where the manager and chest C are both in reach (the relaunch spawned us
# in the Overworld at 0.5 100 3.5, too far from chest C).
ctl command "execute in minecraft:the_end run tp @s 3.5 100 1.5"
ctl wait 2
ctl command "item replace entity @s hotbar.1 with sfm:labelgun" | jq -e '.ok' >/dev/null
ctl select 2
ctl wait 2
# The held label gun's state comes from the direct inventory reply (a slot
# selection), never from the chat window: chat has no cursor and its delivery
# lags, which cost two runs.
gun_json() { ctl select 2 | jq -r '.held.components // ""'; }
# The gun's table, one "label pos" line per entry (the shape /sfm labels
# prints), parsed out of the component text.
gun_table() {
    gun_json | python3 -c '
import re, sys

text = sys.stdin.read()
table = re.search(r"Labels:\{([^}]*)\}", text)
rows = []
if table:
    for label in re.finditer(r"([^:,]+):\[(.*?)\]", table.group(1)):
        for pos in re.findall(r"\"([^\"]*)\"", label.group(2)):
            rows.append(label.group(1) + " " + pos)
print("\n".join(sorted(rows)))
'
}
# gun_rows LABEL: how many positions the gun names under LABEL.
gun_rows() { gun_table | grep -c "^$1 " || true; }
# expect_gun TEXT: the held gun's data contains TEXT (a mode, the active label).
expect_gun() {
    local data
    data=$(gun_json)
    case "$data" in
        *"$1"*) echo "  gun: $1" ;;
        *) fail "the gun has no '$1': $data" ;;
    esac
}
# O1 pull: an empty gun copies the manager's table.
say "sfm gun g"
ctl wait 2
say "sfm gun mode pull"
ctl wait 2
ctl interact 2 100 0
ctl wait 3
expect_gun 'Labels:{g:["6, 100, 0"]}'
# O2 clear: the active label comes off the gun's table for the clicked block.
say "sfm gun mode clear"
ctl wait 2
ctl interact 6 100 0
ctl wait 3
[ "$(gun_rows g)" = 0 ] || fail "clear left g on the block: $(gun_table)"
# O3 differential: a toggle puts it back and a clear takes it off again.
say "sfm gun mode toggle"
ctl wait 2
ctl interact 4 100 2
ctl wait 3
[ "$(gun_rows g)" = 1 ] || fail "the toggle did not put g on the chest: $(gun_table)"
say "sfm gun mode clear"
ctl wait 2
ctl interact 4 100 2
ctl wait 3
[ "$(gun_rows g)" = 0 ] || fail "clear did not take g off the chest: $(gun_table)"
# O4 pick: the manager's table gains h and g on B; a pick on B adopts h (the
# label after g) and the next pick wraps back to g (both labels are on B).
say "sfm label 2 100 0 4 100 2 h"
ctl wait 3
say "sfm label 2 100 0 4 100 2 g"
ctl wait 3
say "sfm gun mode pull"
ctl wait 2
ctl interact 2 100 0
ctl wait 3
[ "$(gun_rows g)" = 2 ] || fail "pull did not copy g at both blocks: $(gun_table)"
[ "$(gun_rows h)" = 1 ] || fail "pull did not copy h: $(gun_table)"
say "sfm gun mode pick"
ctl wait 2
ctl interact 4 100 2
ctl wait 3
expect_gun 'ActiveLabel:"h"'
ctl interact 4 100 2
ctl wait 3
expect_gun 'ActiveLabel:"g"'
# O5 toggle both ways: B carries g, so the first click takes it off and the
# second puts it back.
say "sfm gun mode toggle"
ctl wait 2
ctl interact 4 100 2
ctl wait 3
[ "$(gun_rows g)" = 1 ] || fail "the toggle did not take g off the second block: $(gun_table)"
ctl interact 4 100 2
ctl wait 3
[ "$(gun_rows g)" = 2 ] || fail "the second toggle did not put g back: $(gun_table)"

echo "== P: contiguous touches the whole run of one block beside a cable =="
# A row of four chests at z=-4 (x 8..11) with cables at z=-5 under x 8..10 only:
# the fourth chest is the same block but touches no cable, so the flood stops.
for x in 8 9 10 11; do block_at "$x" -4 minecraft:chest; done
for x in 8 9 10; do block_at "$x" -5 sfm:cable; done
ctl wait 6
ctl command "execute in minecraft:the_end run tp @s 9.5 100 -2.5"
ctl wait 2
say "sfm gun q"
ctl wait 2
say "sfm gun contiguous on"
ctl wait 2
say "sfm gun mode toggle"
ctl wait 2
ctl interact 9 100 -4
ctl wait 3
[ "$(gun_rows q)" = 3 ] || fail "contiguous did not touch the three cable-adjacent chests: $(gun_table)"
if grep -qx 'q 11, 100, -4' <<<"$(gun_table)"; then fail "the flood touched a chest with no cable beside it"; fi
# Differential: contiguous off touches only the clicked chest, so one comes off.
say "sfm gun contiguous off"
ctl wait 2
ctl interact 9 100 -4
ctl wait 3
[ "$(gun_rows q)" = 2 ] || fail "a non-contiguous toggle touched more than the clicked chest: $(gun_table)"
# Back on: one target lacks q, so the gesture puts it on all three.
say "sfm gun contiguous on"
ctl wait 2
ctl interact 9 100 -4
ctl wait 3
[ "$(gun_rows q)" = 3 ] || fail "the contiguous toggle was not all-or-nothing: $(gun_table)"

echo "== Q: EMPTY SLOTS IN inserts only into empty destination slots =="
# A fresh rig on the manager's network: cables 3:5..3:7 (3:4 exists), source
# chest 4,5, targets 4,6 (EMPTY SLOTS IN) and 4,7 (the plain differential).
ctl command "execute in minecraft:the_end run tp @s 3.5 100 5.5"
ctl wait 2
block_at 3 5 sfm:cable
block_at 3 6 sfm:cable
block_at 3 7 sfm:cable
block_at 4 5 minecraft:chest
block_at 4 6 minecraft:chest
block_at 4 7 minecraft:chest
ctl wait 6
[ "$(block_name 4 100 7)" = "minecraft:chest" ] || fail "the Q target chest did not place"
say "sfm label $MANAGER 4 100 5 q"
ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 6 t1"
ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 7 t2"
ctl wait 3 >/dev/null
# Both targets start with 3 diamonds in one slot; the source holds 5.
ctl container 4 100 6 minecraft:diamond 3
ctl container 4 100 7 minecraft:diamond 3
ctl container 4 100 5 minecraft:diamond 5
ctl wait 4 >/dev/null
# The counts of the non-empty slots, sorted: [3,5] is two slots, [8] is one.
slot_counts() { ctl container "$1" "$2" "$3" | jq -c '[.slots[] | select(.count > 0) | .count] | sort'; }
arm "EVERY 20 TICKS DO;INPUT FROM q;OUTPUT TO EMPTY SLOTS IN t1;END"
ctl wait 25 >/dev/null
idle
T1=$(slot_counts 4 100 6)
echo "  t1 slots after EMPTY SLOTS IN: $T1"
[ "$T1" = "[3,5]" ] || fail "EMPTY SLOTS IN did not put the 5 in a different slot: $T1"
# Differential: the same 5 into the same starting chest without the modifier.
ctl container 4 100 5 minecraft:diamond 5
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM q;OUTPUT TO t2;END"
ctl wait 25 >/dev/null
idle
T2=$(slot_counts 4 100 7)
echo "  t2 slots after plain OUTPUT: $T2"
[ "$T2" = "[8]" ] || fail "the plain output did not stack onto the occupied slot: $T2"
# The brief's literal case: stone into a chest holding only diamonds lands in
# another slot and leaves the 3 diamonds alone (the handler cannot stack it).
ctl container 4 100 5 minecraft:stone 4
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM q;OUTPUT TO EMPTY SLOTS IN t2;END"
ctl wait 25 >/dev/null
idle
[ "$(count 4 100 7 minecraft:diamond)" = 8 ] || fail "the stone leg changed the diamonds"
[ "$(count 4 100 7 minecraft:stone)" = 4 ] || fail "the stone did not reach the empty slots"

echo "== R: SLOTS ranges keep only the named slots =="
# A fresh rig on the manager's network east of Q's row (Q's last chest is
# 4:7): clear and floor z 9..19 first (the arena's own fill stops at z 8),
# then one cable row 3:8..3:18 and chests two apart (rs 4:10, rt 4:12, s2
# 4:14, t2 4:16, t3 4:18) - adjacent chests merge into one double chest,
# which would make a source and a target the same container.
ctl command "execute in minecraft:the_end run tp @s 3.5 100 14.5"
ctl wait 2
ctl command "execute in minecraft:the_end run fill -8 99 9 12 99 19 minecraft:stone"
ctl command "execute in minecraft:the_end run fill -8 100 9 12 108 19 minecraft:air"
for z in 8 9 10 11 12 13 14 15 16 17 18; do block_at 3 "$z" sfm:cable; done
for z in 10 12 14 16 18; do block_at 4 "$z" minecraft:chest; done
ctl wait 6
[ "$(block_name 4 100 18)" = "minecraft:chest" ] || fail "the R chest did not place"
say "sfm label $MANAGER 4 100 10 rs"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 12 rt"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 14 s2"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 16 t2r"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 18 t3r"; ctl wait 3 >/dev/null
# slot_count X Y Z N: the count in slot N (the ctl reply is positional).
slot_count() { ctl container "$1" "$2" "$3" | jq -r --argjson i "$4" '(.slots[$i].count // 0)'; }
# rs holds diamonds in slot 0 and stone in slot 1: the range reads only slot 1.
ctl container 4 100 10 minecraft:diamond 5
ctl container 4 100 10 minecraft:stone 5
ctl wait 4 >/dev/null
echo "  setup: rs [$(slot_count 4 100 10 0), $(slot_count 4 100 10 1)]"
[ "$(slot_count 4 100 10 0)" = 5 ] || fail "the setup did not put diamonds in slot 0"
[ "$(slot_count 4 100 10 1)" = 5 ] || fail "the setup did not put stone in slot 1"
arm "EVERY 20 TICKS DO;INPUT FROM rs SLOTS 1;OUTPUT TO rt;END"
ctl wait 25 >/dev/null
idle
echo "  ranged: rs [$(slot_count 4 100 10 0), $(slot_count 4 100 10 1)] rt stone $(count 4 100 12 minecraft:stone) diamond $(count 4 100 12 minecraft:diamond)"
[ "$(slot_count 4 100 12 0)" = 5 ] || fail "the ranged input did not move the stone"
[ "$(count 4 100 12 minecraft:diamond)" = 0 ] || fail "the ranged input moved the diamonds from slot 0"
[ "$(slot_count 4 100 10 0)" = 5 ] || fail "the ranged input emptied slot 0"
# Differential: the plain form reads both slots.
ctl container 4 100 10 minecraft:stone 5
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM rs;OUTPUT TO rt;END"
ctl wait 25 >/dev/null
idle
[ "$(count 4 100 12 minecraft:diamond)" = 5 ] || fail "the plain input did not move the diamonds"
[ "$(count 4 100 12 minecraft:stone)" = 10 ] || fail "the plain input did not move the second stone stack"
# The range names the exact source slot: diamonds in slots 0 and 2, SLOTS 2 takes slot 2's.
ctl container 4 100 10 minecraft:diamond 5
ctl container 4 100 10 minecraft:stone 5
ctl container 4 100 10 minecraft:diamond 5
ctl wait 4 >/dev/null
echo "  setup: rs [$(slot_count 4 100 10 0), $(slot_count 4 100 10 1), $(slot_count 4 100 10 2)]"
[ "$(slot_count 4 100 10 0)" = 5 ] || fail "the setup did not put diamonds in slot 0"
[ "$(slot_count 4 100 10 1)" = 5 ] || fail "the setup did not put stone in slot 1"
[ "$(slot_count 4 100 10 2)" = 5 ] || fail "the setup did not put diamonds in slot 2"
BEFORE_RT=$(count 4 100 12 minecraft:diamond)
arm "EVERY 20 TICKS DO;INPUT FROM rs SLOTS 2;OUTPUT TO rt;END"
ctl wait 25 >/dev/null
idle
echo "  exact slot: rs [$(slot_count 4 100 10 0), $(slot_count 4 100 10 1), $(slot_count 4 100 10 2)]"
[ "$(slot_count 4 100 10 0)" = 5 ] || fail "SLOTS 2 took the diamonds from slot 0"
[ "$(slot_count 4 100 10 2)" = 0 ] || fail "SLOTS 2 did not take slot 2's diamonds"
[ "$(count 4 100 12 minecraft:diamond)" = $((BEFORE_RT + 5)) ] || fail "the target did not gain the slot-2 stack"
# OUTPUT: a fresh chest receives in slot 1, not slot 0.
ctl container 4 100 14 minecraft:gold_ingot 5
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM s2;OUTPUT TO t2r SLOTS 1;END"
ctl wait 25 >/dev/null
show 2 100 0
ctl wait 3 >/dev/null
idle
echo "  output: s2 $(count 4 100 14 minecraft:gold_ingot) t2 [$(slot_count 4 100 16 0), $(slot_count 4 100 16 1)]"
[ "$(slot_count 4 100 16 0)" = 0 ] || fail "SLOTS 1 landed in slot 0"
[ "$(slot_count 4 100 16 1)" = 5 ] || fail "SLOTS 1 did not land in slot 1"
# Differential: the plain output takes slot 0 of a fresh chest.
ctl container 4 100 14 minecraft:gold_ingot 5
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM s2;OUTPUT TO t3r;END"
ctl wait 25 >/dev/null
idle
echo "  plain output: t3 [$(slot_count 4 100 18 0), $(slot_count 4 100 18 1)]"
[ "$(slot_count 4 100 18 0)" = 5 ] || fail "the plain output did not take slot 0"
[ "$(slot_count 4 100 18 1)" = 0 ] || fail "the plain output used slot 1"

echo "== S: ROUND ROBIN rotates the target between ticks =="
# The R cable row extended east: cables 3:19..3:28, source sr 4:20, round-robin
# targets rr1 4:22 / rr2 4:24, plain differential targets rp1 4:26 / rp2 4:28
# (chests two apart, so none merges into a double chest).
ctl command "execute in minecraft:the_end run tp @s 3.5 100 25.5"
ctl wait 2
ctl command "execute in minecraft:the_end run fill -8 99 19 12 99 29 minecraft:stone"
ctl command "execute in minecraft:the_end run fill -8 100 19 12 108 29 minecraft:air"
for z in 19 20 21 22 23 24 25 26 27 28; do block_at 3 "$z" sfm:cable; done
for z in 20 22 24 26 28; do block_at 4 "$z" minecraft:chest; done
ctl wait 6
[ "$(block_name 4 100 28)" = "minecraft:chest" ] || fail "the S chest did not place"
say "sfm label $MANAGER 4 100 20 sr"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 22 rr1"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 24 rr2"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 26 rp1"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 28 rp2"; ctl wait 3 >/dev/null
ctl container 4 100 20 minecraft:diamond 10
ctl wait 4 >/dev/null
# EVERY 100 TICKS: the two waits below straddle exactly one firing each.
arm "EVERY 100 TICKS DO;INPUT 1 FROM sr;OUTPUT 1 TO rr1, rr2 ROUND ROBIN BY BLOCK;END"
ctl wait 105 >/dev/null
echo "  first tick: rr1 $(count 4 100 22 minecraft:diamond) rr2 $(count 4 100 24 minecraft:diamond)"
[ "$(count 4 100 22 minecraft:diamond)" = 1 ] || fail "the first round-robin tick did not target rr1"
[ "$(count 4 100 24 minecraft:diamond)" = 0 ] || fail "the first round-robin tick used rr2 too"
ctl wait 105 >/dev/null
echo "  second tick: rr1 $(count 4 100 22 minecraft:diamond) rr2 $(count 4 100 24 minecraft:diamond)"
[ "$(count 4 100 22 minecraft:diamond)" = 1 ] || fail "the second round-robin tick went to rr1 again"
[ "$(count 4 100 24 minecraft:diamond)" = 1 ] || fail "the second round-robin tick did not rotate to rr2"
idle
# Differential: without the modifier every tick fills the first target.
arm "EVERY 100 TICKS DO;INPUT 1 FROM sr;OUTPUT 1 TO rp1, rp2;END"
ctl wait 105 >/dev/null
ctl wait 105 >/dev/null
echo "  plain: rp1 $(count 4 100 26 minecraft:diamond) rp2 $(count 4 100 28 minecraft:diamond)"
[ "$(count 4 100 26 minecraft:diamond)" = 2 ] || fail "the plain output did not fill the first target twice"
[ "$(count 4 100 28 minecraft:diamond)" = 0 ] || fail "the plain output used the second target"
idle

echo "== T: IF/THEN/ELSE runs one block or the other from the snapshot =="
# The S cable row extended east: cables 3:29..3:38, source 4:30, condition
# chest 4:32, THEN target 4:34, ELSE target 4:36, sink 4:38 (chests two apart).
ctl command "execute in minecraft:the_end run tp @s 3.5 100 35.5"
ctl wait 2
ctl command "execute in minecraft:the_end run fill -8 99 29 12 99 39 minecraft:stone"
ctl command "execute in minecraft:the_end run fill -8 100 29 12 108 39 minecraft:air"
for z in 29 30 31 32 33 34 35 36 37 38; do block_at 3 "$z" sfm:cable; done
for z in 30 32 34 36 38; do block_at 4 "$z" minecraft:chest; done
ctl wait 6
[ "$(block_name 4 100 38)" = "minecraft:chest" ] || fail "the T chest did not place"
say "sfm label $MANAGER 4 100 30 tsrc"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 32 tcond"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 34 tthen"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 36 telse"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 38 tsink"; ctl wait 3 >/dev/null
# T1: the condition chest holds 3 diamonds, so `>= 3` runs the THEN block.
ctl container 4 100 32 minecraft:diamond 3
ctl container 4 100 30 minecraft:gold_ingot 5
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM tsrc;IF tcond has >= 3 diamond THEN;OUTPUT TO tthen;ELSE;OUTPUT TO telse;END;END"
ctl wait 25 >/dev/null
idle
echo "  count holds: tthen $(count 4 100 34 minecraft:gold_ingot) telse $(count 4 100 36 minecraft:gold_ingot)"
[ "$(count 4 100 34 minecraft:gold_ingot)" = 5 ] || fail "the THEN block did not run while the count held"
[ "$(count 4 100 36 minecraft:gold_ingot)" = 0 ] || fail "the ELSE block ran while the count held"
# T2: another program empties the condition chest, then the same IF takes ELSE.
arm "EVERY 20 TICKS DO;INPUT FROM tcond;OUTPUT TO tsink;END"
ctl wait 25 >/dev/null
idle
[ "$(count 4 100 32 minecraft:diamond)" = 0 ] || fail "the condition chest was not emptied"
ctl container 4 100 30 minecraft:gold_ingot 5
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM tsrc;IF tcond has >= 3 diamond THEN;OUTPUT TO tthen;ELSE;OUTPUT TO telse;END;END"
ctl wait 25 >/dev/null
idle
echo "  count emptied: tthen $(count 4 100 34 minecraft:gold_ingot) telse $(count 4 100 36 minecraft:gold_ingot)"
[ "$(count 4 100 34 minecraft:gold_ingot)" = 5 ] || fail "the THEN block ran on an emptied condition chest"
[ "$(count 4 100 36 minecraft:gold_ingot)" = 5 ] || fail "the ELSE block did not run after the count was emptied"
# T3: the operator is read: 3 diamonds is not `> 3`, so ELSE again.
ctl container 4 100 32 minecraft:diamond 3
ctl container 4 100 30 minecraft:gold_ingot 5
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM tsrc;IF tcond has > 3 diamond THEN;OUTPUT TO tthen;ELSE;OUTPUT TO telse;END;END"
ctl wait 25 >/dev/null
idle
echo "  > 3 with 3: tthen $(count 4 100 34 minecraft:gold_ingot) telse $(count 4 100 36 minecraft:gold_ingot)"
[ "$(count 4 100 34 minecraft:gold_ingot)" = 5 ] || fail "> 3 was true at 3 diamonds"
[ "$(count 4 100 36 minecraft:gold_ingot)" = 10 ] || fail "the comparison differential did not take the ELSE branch"

echo "== U: quoted resource patterns are regexes =="
# The T row extended east: cables 39..54, source usrc 4:40, quoted-filter
# target uq 4:42, exact-id target up 4:44, sink usink 4:46, condition targets
# uth 4:48 / uel 4:50, second source usrc2 4:52 (chests two apart).
ctl command "execute in minecraft:the_end run tp @s 3.5 100 46.5"
ctl wait 2
ctl command "execute in minecraft:the_end run fill -8 99 39 12 99 55 minecraft:stone"
ctl command "execute in minecraft:the_end run fill -8 100 39 12 108 55 minecraft:air"
for z in $(seq 39 54); do block_at 3 "$z" sfm:cable; done
for z in 40 42 44 46 48 50 52; do block_at 4 "$z" minecraft:chest; done
ctl wait 6
[ "$(block_name 4 100 52)" = "minecraft:chest" ] || fail "the U chest did not place"
say "sfm label $MANAGER 4 100 40 usrc"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 42 uq"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 44 up"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 46 usink"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 48 uth"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 50 uel"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 52 usrc2"; ctl wait 3 >/dev/null
# U1: the quoted pattern is a regex over the resource name, so it moves both
# differently named ingots out of one chest.
ctl container 4 100 40 minecraft:iron_ingot 2
ctl container 4 100 40 minecraft:gold_ingot 2
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM usrc;OUTPUT \"minecraft:(iron|gold)_ingot\" TO uq;END"
ctl wait 25 >/dev/null
idle
echo "  quoted: uq iron $(count 4 100 42 minecraft:iron_ingot) gold $(count 4 100 42 minecraft:gold_ingot), usrc iron $(count 4 100 40 minecraft:iron_ingot) gold $(count 4 100 40 minecraft:gold_ingot)"
[ "$(count 4 100 42 minecraft:iron_ingot)" = 2 ] || fail "the quoted pattern did not move the iron"
[ "$(count 4 100 42 minecraft:gold_ingot)" = 2 ] || fail "the quoted pattern did not move the gold"
[ "$(count 4 100 40 minecraft:gold_ingot)" = 0 ] || fail "the quoted pattern left gold in the source"
# U2: the differential - the unquoted exact id moves only iron; gold stays.
ctl container 4 100 40 minecraft:iron_ingot 1
ctl container 4 100 40 minecraft:gold_ingot 1
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM usrc;OUTPUT minecraft:iron_ingot TO up;END"
ctl wait 25 >/dev/null
idle
echo "  exact: up iron $(count 4 100 44 minecraft:iron_ingot) gold $(count 4 100 44 minecraft:gold_ingot), usrc gold $(count 4 100 40 minecraft:gold_ingot)"
[ "$(count 4 100 44 minecraft:iron_ingot)" = 1 ] || fail "the exact id did not move its iron"
[ "$(count 4 100 44 minecraft:gold_ingot)" = 0 ] || fail "the exact id moved the gold too"
[ "$(count 4 100 40 minecraft:gold_ingot)" = 1 ] || fail "the exact id did not leave the gold"
# U3: the same quoted pattern in a HAS condition: uq holds 4 ingots, THEN.
ctl container 4 100 52 minecraft:diamond 1
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM usrc2;IF uq HAS >= 4 \"minecraft:(iron|gold)_ingot\" THEN;OUTPUT TO uth;ELSE;OUTPUT TO uel;END;END"
ctl wait 25 >/dev/null
idle
echo "  condition holds: uth $(count 4 100 48 minecraft:diamond) uel $(count 4 100 50 minecraft:diamond)"
[ "$(count 4 100 48 minecraft:diamond)" = 1 ] || fail "the quoted condition did not take THEN while uq held the ingots"
[ "$(count 4 100 50 minecraft:diamond)" = 0 ] || fail "the quoted condition took ELSE while uq held the ingots"
# U4: empty uq, then the same condition takes ELSE.
arm "EVERY 20 TICKS DO;INPUT FROM uq;OUTPUT TO usink;END"
ctl wait 25 >/dev/null
idle
[ "$(count 4 100 42 minecraft:iron_ingot)" = 0 ] || fail "uq was not emptied"
ctl container 4 100 52 minecraft:diamond 1
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM usrc2;IF uq HAS >= 4 \"minecraft:(iron|gold)_ingot\" THEN;OUTPUT TO uth;ELSE;OUTPUT TO uel;END;END"
ctl wait 25 >/dev/null
idle
echo "  condition emptied: uth $(count 4 100 48 minecraft:diamond) uel $(count 4 100 50 minecraft:diamond)"
[ "$(count 4 100 48 minecraft:diamond)" = 1 ] || fail "the THEN target moved after uq was emptied"
[ "$(count 4 100 50 minecraft:diamond)" = 1 ] || fail "the quoted condition did not take ELSE after uq was emptied"

echo "== V: REDSTONE pulses run the pulse trigger; REDSTONE conditions read the level =="
# The U row extended east: cables 55..74, chests two apart. The power source is
# this tree's established redstone_block (placed and removed by setblock, no
# port drives a lever state), beside the manager at 2,100,1. A twin manager at
# 2,100,70 runs the same program on the same network and is never powered.
ctl command "execute in minecraft:the_end run tp @s 3.5 100 60.5"
ctl wait 2
ctl command "execute in minecraft:the_end run fill -8 99 55 12 99 75 minecraft:stone"
ctl command "execute in minecraft:the_end run fill -8 100 55 12 108 75 minecraft:air"
for z in $(seq 55 74); do block_at 3 "$z" sfm:cable; done
for z in 56 58 60 62 64 66; do block_at 4 "$z" minecraft:chest; done
block_at 2 70 sfm:manager
block_at 2 1 minecraft:air
ctl wait 6
[ "$(block_name 2 100 70)" = "sfm:manager" ] || fail "the twin manager did not place"
say "sfm label $MANAGER 4 100 56 vsrc"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 58 vdst"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 60 vth"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 62 vel"; ctl wait 2 >/dev/null
say "sfm label 2 100 70 4 100 64 vsrc"; ctl wait 2 >/dev/null
say "sfm label 2 100 70 4 100 66 vdst"; ctl wait 3 >/dev/null

# V1: one run per rising edge, none while the signal stays on.
ctl container 4 100 56 minecraft:diamond 5 >/dev/null
ctl container 4 100 64 minecraft:diamond 5 >/dev/null
ctl wait 4 >/dev/null
PULSE="EVERY REDSTONE PULSE DO;INPUT FROM vsrc;OUTPUT TO vdst;END"
say "sfm program $MANAGER $PULSE"; ctl wait 2 >/dev/null
say "sfm program 2 100 70 $PULSE"; ctl wait 4 >/dev/null
ctl wait 10 >/dev/null
echo "  unpowered: vdst $(count 4 100 58 minecraft:diamond) vdst2 $(count 4 100 66 minecraft:diamond)"
[ "$(count 4 100 58 minecraft:diamond)" = 0 ] || fail "the pulse trigger ran unpowered"
[ "$(count 4 100 66 minecraft:diamond)" = 0 ] || fail "the unpowered twin ran"
block_at 2 1 minecraft:redstone_block
ctl wait 10 >/dev/null
echo "  powered once: vdst $(count 4 100 58 minecraft:diamond) vdst2 $(count 4 100 66 minecraft:diamond)"
[ "$(count 4 100 58 minecraft:diamond)" = 5 ] || fail "one pulse did not run the block once"
[ "$(count 4 100 66 minecraft:diamond)" = 0 ] || fail "the twin ran from the other manager's power"
ctl container 4 100 56 minecraft:diamond 2 >/dev/null
ctl wait 10 >/dev/null
echo "  still powered: vdst $(count 4 100 58 minecraft:diamond)"
[ "$(count 4 100 58 minecraft:diamond)" = 5 ] || fail "a still-powered manager ran again without a pulse"
block_at 2 1 minecraft:air
ctl wait 5 >/dev/null
block_at 2 1 minecraft:redstone_block
ctl wait 10 >/dev/null
echo "  second edge: vdst $(count 4 100 58 minecraft:diamond)"
[ "$(count 4 100 58 minecraft:diamond)" = 7 ] || fail "the second rising edge did not run"
[ "$(count 4 100 64 minecraft:diamond)" = 5 ] || fail "the twin moved its source"
# The twin is alive: powering it runs its own copy (the zeros above were its
# lack of power, not a dead block entity).
block_at 2 71 minecraft:redstone_block
ctl wait 10 >/dev/null
echo "  twin powered: vdst2 $(count 4 100 66 minecraft:diamond)"
[ "$(count 4 100 66 minecraft:diamond)" = 5 ] || fail "the twin did not run when powered"
block_at 2 71 minecraft:air
ctl wait 5 >/dev/null

# V2: `IF REDSTONE > 0` takes THEN powered and ELSE unpowered; the number is read.
idle
show 2 100 0
expect_show "redstone=15"
ctl container 4 100 56 minecraft:gold_ingot 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM vsrc;IF REDSTONE > 0 THEN;OUTPUT TO vth;ELSE;OUTPUT TO vel;END;END"
ctl wait 25 >/dev/null
idle
echo "  redstone 15: vth $(count 4 100 60 minecraft:gold_ingot) vel $(count 4 100 62 minecraft:gold_ingot)"
[ "$(count 4 100 60 minecraft:gold_ingot)" = 4 ] || fail "REDSTONE > 0 did not take THEN while powered"
[ "$(count 4 100 62 minecraft:gold_ingot)" = 0 ] || fail "REDSTONE > 0 took ELSE while powered"
ctl container 4 100 56 minecraft:gold_ingot 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM vsrc;IF REDSTONE > 15 THEN;OUTPUT TO vth;ELSE;OUTPUT TO vel;END;END"
ctl wait 25 >/dev/null
idle
echo "  > 15 at 15: vel $(count 4 100 62 minecraft:gold_ingot)"
[ "$(count 4 100 62 minecraft:gold_ingot)" = 4 ] || fail "REDSTONE > 15 was true at 15"
block_at 2 1 minecraft:air
ctl wait 3 >/dev/null
show 2 100 0
expect_show "redstone=0"
ctl container 4 100 56 minecraft:gold_ingot 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM vsrc;IF REDSTONE > 0 THEN;OUTPUT TO vth;ELSE;OUTPUT TO vel;END;END"
ctl wait 25 >/dev/null
idle
echo "  redstone 0: vel $(count 4 100 62 minecraft:gold_ingot)"
[ "$(count 4 100 62 minecraft:gold_ingot)" = 8 ] || fail "REDSTONE > 0 took THEN with no power"

echo "== W: WITH clauses filter by item tags =="
# The V row extended east: cables 75..94, chests two apart at x=4.
ctl command "execute in minecraft:the_end run tp @s 3.5 100 80.5"
ctl wait 2
ctl command "execute in minecraft:the_end run fill -8 99 75 12 99 95 minecraft:stone"
ctl command "execute in minecraft:the_end run fill -8 100 75 12 108 95 minecraft:air"
for z in $(seq 75 94); do block_at 3 "$z" sfm:cable; done
for z in 76 78 80 82 84 86 88 90; do block_at 4 "$z" minecraft:chest; done
ctl wait 6
[ "$(block_name 4 100 90)" = "minecraft:chest" ] || fail "the W chest did not place"
say "sfm label $MANAGER 4 100 76 wsrc"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 78 wdst"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 80 wdst2"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 82 wsrc2"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 84 wth"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 86 wel"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 88 wcond"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 90 wcond2"; ctl wait 3 >/dev/null

# W1: `#tag` is `TAG tag`: only the planks leave the mixed chest.
ctl container 4 100 76 minecraft:oak_planks 3
ctl container 4 100 76 minecraft:oak_log 3
ctl container 4 100 76 minecraft:stone 3
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT WITH #minecraft:planks FROM wsrc;OUTPUT TO wdst;END"
ctl wait 25 >/dev/null
idle
echo "  with tag: wdst planks $(count 4 100 78 minecraft:oak_planks) log $(count 4 100 78 minecraft:oak_log) stone $(count 4 100 78 minecraft:stone), wsrc log $(count 4 100 76 minecraft:oak_log) stone $(count 4 100 76 minecraft:stone)"
[ "$(count 4 100 78 minecraft:oak_planks)" = 3 ] || fail "WITH #planks did not move the planks"
[ "$(count 4 100 78 minecraft:oak_log)" = 0 ] || fail "WITH #planks moved the log"
[ "$(count 4 100 78 minecraft:stone)" = 0 ] || fail "WITH #planks moved the stone"
[ "$(count 4 100 76 minecraft:oak_log)" = 3 ] || fail "WITH #planks emptied the log slot"
[ "$(count 4 100 76 minecraft:stone)" = 3 ] || fail "WITH #planks emptied the stone slot"
# W2: the differential - WITHOUT the tag moves everything else.
arm "EVERY 20 TICKS DO;INPUT WITHOUT TAG planks FROM wsrc;OUTPUT TO wdst2;END"
ctl wait 25 >/dev/null
idle
echo "  without tag: wdst2 planks $(count 4 100 80 minecraft:oak_planks) log $(count 4 100 80 minecraft:oak_log) stone $(count 4 100 80 minecraft:stone), wsrc log $(count 4 100 76 minecraft:oak_log) stone $(count 4 100 76 minecraft:stone)"
[ "$(count 4 100 80 minecraft:oak_log)" = 3 ] || fail "WITHOUT TAG planks did not move the log"
[ "$(count 4 100 80 minecraft:stone)" = 3 ] || fail "WITHOUT TAG planks did not move the stone"
[ "$(count 4 100 80 minecraft:oak_planks)" = 0 ] || fail "WITHOUT TAG planks moved the planks"
[ "$(count 4 100 76 minecraft:oak_log)" = 0 ] || fail "WITHOUT TAG planks left the log"
# W3: AND/OR/NOT with parentheses: ( planks OR logs ) AND NOT planks = the log.
ctl container 4 100 76 minecraft:oak_planks 2
ctl container 4 100 76 minecraft:oak_log 2
ctl container 4 100 76 minecraft:stone 2
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT WITH ( TAG minecraft:planks OR TAG minecraft:logs ) AND NOT TAG minecraft:planks FROM wsrc;OUTPUT TO wdst;END"
ctl wait 25 >/dev/null
idle
echo "  composed: wdst log $(count 4 100 78 minecraft:oak_log) planks $(count 4 100 78 minecraft:oak_planks), wsrc planks $(count 4 100 76 minecraft:oak_planks) stone $(count 4 100 76 minecraft:stone) log $(count 4 100 76 minecraft:oak_log)"
[ "$(count 4 100 78 minecraft:oak_log)" = 2 ] || fail "the composed clause did not move the log"
[ "$(count 4 100 78 minecraft:oak_planks)" = 3 ] || fail "the composed clause moved the planks past NOT"
[ "$(count 4 100 76 minecraft:oak_planks)" = 2 ] || fail "the composed clause emptied the planks"
[ "$(count 4 100 76 minecraft:stone)" = 2 ] || fail "the composed clause moved the stone"
# W4: `*` is one path element, `**` takes the rest: the pickaxe is in
# `minecraft:enchantable/mining`, not in `minecraft:enchantable`.
ctl container 4 100 76 minecraft:diamond_pickaxe 1
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT WITH TAG minecraft:enchantable FROM wsrc;OUTPUT TO wdst;END"
ctl wait 25 >/dev/null
idle
echo "  one element: wdst pickaxe $(count 4 100 78 minecraft:diamond_pickaxe)"
[ "$(count 4 100 78 minecraft:diamond_pickaxe)" = 0 ] || fail "a one-element tag matched a two-element tag path"
arm "EVERY 20 TICKS DO;INPUT WITH TAG minecraft:enchantable/** FROM wsrc;OUTPUT TO wdst;END"
ctl wait 25 >/dev/null
idle
echo "  deep: wdst pickaxe $(count 4 100 78 minecraft:diamond_pickaxe)"
[ "$(count 4 100 78 minecraft:diamond_pickaxe)" = 1 ] || fail "the ** pattern did not match the pickaxe"
# W5: the same clause in a HAS condition: 2 planks (and 2 logs) satisfy
# `>= 2 WITH TAG minecraft:planks`.
ctl container 4 100 88 minecraft:oak_planks 2
ctl container 4 100 88 minecraft:oak_log 2
ctl container 4 100 82 minecraft:diamond 1
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM wsrc2;IF wcond HAS >= 2 WITH TAG minecraft:planks THEN;OUTPUT TO wth;ELSE;OUTPUT TO wel;END;END"
ctl wait 25 >/dev/null
idle
echo "  condition: wth $(count 4 100 84 minecraft:diamond) wel $(count 4 100 86 minecraft:diamond)"
[ "$(count 4 100 84 minecraft:diamond)" = 1 ] || fail "the WITH condition did not take THEN at 2 planks"
[ "$(count 4 100 86 minecraft:diamond)" = 0 ] || fail "the WITH condition took ELSE at 2 planks"
# W6: the comparison is read: `> 2` at 2 planks takes ELSE.
ctl container 4 100 82 minecraft:diamond 1
ctl wait 2 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM wsrc2;IF wcond HAS > 2 WITH TAG minecraft:planks THEN;OUTPUT TO wth;ELSE;OUTPUT TO wel;END;END"
ctl wait 25 >/dev/null
idle
echo "  > 2 at 2: wth $(count 4 100 84 minecraft:diamond) wel $(count 4 100 86 minecraft:diamond)"
[ "$(count 4 100 86 minecraft:diamond)" = 1 ] || fail "the > 2 comparison was true at 2 planks under WITH"
# W7: the WITH clause is read, not the count alone: a chest of logs takes ELSE
# under the planks tag and THEN under the logs tag.
ctl container 4 100 90 minecraft:oak_log 2
ctl container 4 100 82 minecraft:diamond 1
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM wsrc2;IF wcond2 HAS >= 2 WITH TAG minecraft:planks THEN;OUTPUT TO wth;ELSE;OUTPUT TO wel;END;END"
ctl wait 25 >/dev/null
idle
echo "  logs under planks: wth $(count 4 100 84 minecraft:diamond) wel $(count 4 100 86 minecraft:diamond)"
[ "$(count 4 100 86 minecraft:diamond)" = 2 ] || fail "the logs chest satisfied the planks tag"
ctl container 4 100 82 minecraft:diamond 1
ctl wait 2 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM wsrc2;IF wcond2 HAS >= 2 WITH TAG minecraft:logs THEN;OUTPUT TO wth;ELSE;OUTPUT TO wel;END;END"
ctl wait 25 >/dev/null
idle
echo "  logs under logs: wth $(count 4 100 84 minecraft:diamond) wel $(count 4 100 86 minecraft:diamond)"
[ "$(count 4 100 84 minecraft:diamond)" = 2 ] || fail "the logs chest did not satisfy the logs tag"

echo "== X: the comma-separated resource-limit list =="
# The W row extended east: cables 95..114, chests two apart at x=4.
ctl command "execute in minecraft:the_end run tp @s 3.5 100 100.5"
ctl wait 2
ctl command "execute in minecraft:the_end run fill -8 99 95 12 99 115 minecraft:stone"
ctl command "execute in minecraft:the_end run fill -8 100 95 12 108 115 minecraft:air"
for z in $(seq 95 114); do block_at 3 "$z" sfm:cable; done
for z in 96 98 100 102 104 106 108 110; do block_at 4 "$z" minecraft:chest; done
ctl wait 6
[ "$(block_name 4 100 110)" = "minecraft:chest" ] || fail "the X chest did not place"
say "sfm label $MANAGER 4 100 96 xsrcA"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 98 xdstA"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 100 xsrcB"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 102 xdstB"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 104 xsrcC"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 106 xdstC"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 108 xsrcD"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 110 xdstD"; ctl wait 3 >/dev/null

# X1: two entries, each with its own quantity: 3 stone and 4 dirt.
ctl container 4 100 96 minecraft:stone 5
ctl container 4 100 96 minecraft:dirt 5
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT 3 stone, 4 dirt FROM xsrcA;OUTPUT TO xdstA;END"
ctl wait 25 >/dev/null
idle
echo "  list: xdstA stone $(count 4 100 98 minecraft:stone) dirt $(count 4 100 98 minecraft:dirt), xsrcA stone $(count 4 100 96 minecraft:stone) dirt $(count 4 100 96 minecraft:dirt)"
[ "$(count 4 100 98 minecraft:stone)" = 3 ] || fail "the stone entry did not move 3 stone"
[ "$(count 4 100 98 minecraft:dirt)" = 4 ] || fail "the dirt entry did not move 4 dirt"
[ "$(count 4 100 96 minecraft:stone)" = 2 ] || fail "the stone entry took more than 3"
[ "$(count 4 100 96 minecraft:dirt)" = 1 ] || fail "the dirt entry took more than 4"
# X2: the differential - without the comma the ids share one quantity.
ctl container 4 100 100 minecraft:stone 5
ctl container 4 100 100 minecraft:dirt 5
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT 3 stone dirt FROM xsrcB;OUTPUT TO xdstB;END"
ctl wait 25 >/dev/null
idle
echo "  shared: xdstB stone $(count 4 100 102 minecraft:stone) dirt $(count 4 100 102 minecraft:dirt), xsrcB stone $(count 4 100 100 minecraft:stone) dirt $(count 4 100 100 minecraft:dirt)"
[ "$(count 4 100 102 minecraft:stone)" = 3 ] || fail "the shared form did not take its 3"
[ "$(count 4 100 102 minecraft:dirt)" = 0 ] || fail "the shared form took more than 3 in total"
[ "$(count 4 100 100 minecraft:dirt)" = 5 ] || fail "the shared form moved the dirt"
# X3: one WITH per entry: the logs entry moves the log, the stone entry the stone.
# `minecraft:mineable/axe` is a BLOCK tag: item tags carry `minecraft:logs`.
ctl container 4 100 104 minecraft:oak_log 5
ctl container 4 100 104 minecraft:stone 5
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT 3 WITH TAG minecraft:logs, 3 stone FROM xsrcC;OUTPUT TO xdstC;END"
ctl wait 25 >/dev/null
idle
echo "  per-entry with: xdstC log $(count 4 100 106 minecraft:oak_log) stone $(count 4 100 106 minecraft:stone), xsrcC log $(count 4 100 104 minecraft:oak_log) stone $(count 4 100 104 minecraft:stone)"
[ "$(count 4 100 106 minecraft:oak_log)" = 3 ] || fail "the WITH entry did not move the tagged item"
[ "$(count 4 100 106 minecraft:stone)" = 3 ] || fail "the stone entry did not move beside the WITH entry"
# X3b: the differential - one WITH for the whole statement moves no stone.
arm "EVERY 20 TICKS DO;INPUT 3 WITH TAG minecraft:logs FROM xsrcC;OUTPUT TO xdstC;END"
ctl wait 25 >/dev/null
idle
echo "  single with: xdstC log $(count 4 100 106 minecraft:oak_log) stone $(count 4 100 106 minecraft:stone), xsrcC stone $(count 4 100 104 minecraft:stone)"
[ "$(count 4 100 106 minecraft:oak_log)" = 5 ] || fail "the single WITH did not take the rest of the log"
[ "$(count 4 100 106 minecraft:stone)" = 3 ] || fail "the single WITH moved the stone"
[ "$(count 4 100 104 minecraft:stone)" = 2 ] || fail "the single WITH emptied the stone"
# X4: EXCEPT is statement-wide: it applies to every entry.
ctl container 4 100 108 minecraft:stone 5
ctl container 4 100 108 minecraft:dirt 5
ctl container 4 100 108 minecraft:gold_ingot 5
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT 3 stone, 4 dirt, 2 gold_ingot EXCEPT dirt FROM xsrcD;OUTPUT TO xdstD;END"
ctl wait 25 >/dev/null
idle
echo "  except: xdstD stone $(count 4 100 110 minecraft:stone) dirt $(count 4 100 110 minecraft:dirt) gold $(count 4 100 110 minecraft:gold_ingot)"
[ "$(count 4 100 110 minecraft:stone)" = 3 ] || fail "EXCEPT blocked the stone entry"
[ "$(count 4 100 110 minecraft:dirt)" = 0 ] || fail "EXCEPT did not apply to the dirt entry"
[ "$(count 4 100 110 minecraft:gold_ingot)" = 2 ] || fail "EXCEPT did not leave the gold entry alone"

echo "== Y: the EVERY interval grammar: the offset, +NUMBER and GLOBAL =="
# A fresh rig east of the X row: cables 3:115..3:118, source ya 4:115,
# target yb 4:117 (chests two apart, so none merges into a double chest).
ctl command "execute in minecraft:the_end run tp @s 3.5 100 116.5"
ctl wait 2
ctl command "execute in minecraft:the_end run fill -8 99 115 12 99 119 minecraft:stone"
ctl command "execute in minecraft:the_end run fill -8 100 115 12 108 119 minecraft:air"
for z in 115 116 117 118; do block_at 3 "$z" sfm:cable; done
block_at 4 115 minecraft:chest
block_at 4 117 minecraft:chest
ctl wait 6
[ "$(block_name 4 100 117)" = "minecraft:chest" ] || fail "the Y target chest did not place"
say "sfm label $MANAGER 4 100 115 ya"; ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 117 yb"; ctl wait 3 >/dev/null

# Y1: the plain 100-tick timer does not move at ~50 and does by ~110 (the
# differential for Y2).
idle
ctl container 4 100 115 minecraft:diamond 5 >/dev/null
ctl wait 4 >/dev/null
arm "EVERY 100 TICKS DO;INPUT FROM ya;OUTPUT TO yb;END"
ctl wait 50 >/dev/null
echo "  plain at 50: ya $(count 4 100 115 minecraft:diamond)"
[ "$(count 4 100 115 minecraft:diamond)" = 5 ] || fail "EVERY 100 TICKS moved before tick 100"
ctl wait 60 >/dev/null
idle
echo "  plain at 110: yb $(count 4 100 117 minecraft:diamond)"
[ "$(count 4 100 117 minecraft:diamond)" = 5 ] || fail "EVERY 100 TICKS did not move by tick 110"

# Y2: `EVERY 100 +40 TICKS` fires on the residue 40 (the +NUMBER is an offset,
# not a delay): moved by ~50, where the plain timer had not moved yet (Y1). The
# 100-tick modulus keeps the window far wider than the ctl round-trip overhead.
ctl container 4 100 115 minecraft:diamond 5 >/dev/null
ctl wait 4 >/dev/null
arm "EVERY 100 +40 TICKS DO;INPUT FROM ya;OUTPUT TO yb;END"
ctl wait 50 >/dev/null
idle
echo "  +40 at 50: ya $(count 4 100 115 minecraft:diamond) yb $(count 4 100 117 minecraft:diamond)"
[ "$(count 4 100 115 minecraft:diamond)" = 0 ] || fail "EVERY 100 +40 TICKS did not fire on residue 40 by tick 50"
[ "$(count 4 100 117 minecraft:diamond)" = 10 ] || fail "EVERY 100 +40 TICKS moved the wrong amount"

# Y3: GLOBAL reads the level's game time, not the manager tick. The offset is
# placed 20..50 ticks ahead of the game time (read from the level), so setting
# the manager tick to the residue that fires a LOCAL trigger fires the LOCAL
# twin immediately and must NOT fire the GLOBAL one; the GLOBAL one fires on
# the game-time schedule instead.
game_time() { ctl command "time query gametime" | jq -r '.chat | join("\n")' | grep -oE '[0-9]+' | head -1; }
ctl container 4 100 115 minecraft:emerald 5 >/dev/null
ctl container 4 100 115 minecraft:gold_ingot 5 >/dev/null
G=$(game_time)
OFF=$(( (G % 100 + 30) % 100 ))
while [ "$OFF" -lt 20 ] || [ "$OFF" -gt 50 ]; do
    ctl wait 5 >/dev/null
    G=$(game_time)
    OFF=$(( (G % 100 + 30) % 100 ))
done
echo "  game time $G, offset $OFF"
set_program "EVERY 100 GLOBAL +$OFF TICKS DO;INPUT emerald FROM ya;OUTPUT TO yb;END;EVERY 100 +$OFF TICKS DO;INPUT gold_ingot FROM ya;OUTPUT TO yb;END"
say "sfm tick $MANAGER $(( (OFF + 99) % 100 ))"
ctl wait 5 >/dev/null
echo "  after the tick set: yb emerald $(count 4 100 117 minecraft:emerald) gold $(count 4 100 117 minecraft:gold_ingot)"
[ "$(count 4 100 117 minecraft:gold_ingot)" -ge 5 ] || fail "the LOCAL twin did not fire on the tick set, so the GLOBAL check would prove nothing"
[ "$(count 4 100 117 minecraft:emerald)" = 0 ] || fail "the GLOBAL twin fired on the manager tick, so it does not read game time"
ctl wait 50 >/dev/null
idle
echo "  fifty ticks later: yb emerald $(count 4 100 117 minecraft:emerald) gold $(count 4 100 117 minecraft:gold_ingot)"
[ "$(count 4 100 117 minecraft:emerald)" = 5 ] || fail "the GLOBAL twin did not fire on the game-time schedule"

echo "== Z: FORGET <labels> forgets only what those source blocks gathered =="
# A fresh rig east of the Y row: cables 3:119..3:130, source za 4:121,
# source zb 4:123, targets zc 4:125 (FORGET za), zd 4:127 (plain FORGET) and
# ze 4:129 (no FORGET). Chests two apart, so none merges into a double chest.
ctl command "execute in minecraft:the_end run tp @s 3.5 100 124.5"
ctl wait 2
ctl command "execute in minecraft:the_end run fill -8 99 119 12 99 130 minecraft:stone"
ctl command "execute in minecraft:the_end run fill -8 100 119 12 108 130 minecraft:air"
for z in $(seq 119 130); do block_at 3 "$z" sfm:cable; done
block_at 4 121 minecraft:chest
block_at 4 123 minecraft:chest
block_at 4 125 minecraft:chest
block_at 4 127 minecraft:chest
block_at 4 129 minecraft:chest
ctl wait 6
[ "$(block_name 4 100 129)" = "minecraft:chest" ] || fail "the Z target chest did not place"
say "sfm label $MANAGER 4 100 121 za"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 123 zb"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 125 zc"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 127 zd"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 129 ze"; ctl wait 3 >/dev/null

# Z1: FORGET za drops the diamonds and keeps the gold.
idle
ctl container 4 100 121 minecraft:diamond 5 >/dev/null
ctl container 4 100 123 minecraft:gold_ingot 5 >/dev/null
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM za, zb;FORGET za;OUTPUT TO zc;END"
ctl wait 25 >/dev/null
idle
echo "  forget a: zc diamond $(count 4 100 125 minecraft:diamond) gold $(count 4 100 125 minecraft:gold_ingot), za $(count 4 100 121 minecraft:diamond) zb $(count 4 100 123 minecraft:gold_ingot)"
[ "$(count 4 100 125 minecraft:gold_ingot)" = 5 ] || fail "FORGET za dropped the gold too"
[ "$(count 4 100 125 minecraft:diamond)" = 0 ] || fail "FORGET za did not drop the diamonds"
[ "$(count 4 100 121 minecraft:diamond)" = 5 ] || fail "the diamond source moved when it was forgotten"

# Z2: the plain FORGET (no labels) drops everything, as before.
ctl container 4 100 123 minecraft:gold_ingot 5 >/dev/null
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM za, zb;FORGET;OUTPUT TO zd;END"
ctl wait 25 >/dev/null
idle
echo "  plain forget: zd diamond $(count 4 100 127 minecraft:diamond) gold $(count 4 100 127 minecraft:gold_ingot)"
[ "$(count 4 100 127 minecraft:diamond)" = 0 ] || fail "a plain FORGET moved diamonds"
[ "$(count 4 100 127 minecraft:gold_ingot)" = 0 ] || fail "a plain FORGET moved gold"

# Z3: the differential - no FORGET moves both.
arm "EVERY 20 TICKS DO;INPUT FROM za, zb;OUTPUT TO ze;END"
ctl wait 25 >/dev/null
idle
echo "  no forget: ze diamond $(count 4 100 129 minecraft:diamond) gold $(count 4 100 129 minecraft:gold_ingot)"
[ "$(count 4 100 129 minecraft:diamond)" = 5 ] || fail "the no-FORGET differential did not move the diamonds"
[ "$(count 4 100 129 minecraft:gold_ingot)" = 5 ] || fail "the no-FORGET differential did not move the gold"

echo "== AA: a HAS resource disjunction =="
# A fresh rig east of the Z row: cables 3:131..3:142, source ha 4:133,
# condition hd 4:135, targets hthen 4:137 and helse 4:139. Chests two apart,
# so none merges into a double chest.
ctl command "execute in minecraft:the_end run tp @s 3.5 100 136.5"
ctl wait 2
ctl command "execute in minecraft:the_end run fill -8 99 131 12 99 142 minecraft:stone"
ctl command "execute in minecraft:the_end run fill -8 100 131 12 108 142 minecraft:air"
for z in $(seq 131 142); do block_at 3 "$z" sfm:cable; done
for z in 133 135 137 139; do block_at 4 "$z" minecraft:chest; done
ctl wait 6
[ "$(block_name 4 100 139)" = "minecraft:chest" ] || fail "the AA target chest did not place"
say "sfm label $MANAGER 4 100 133 ha"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 135 hd"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 137 hthen"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 139 helse"; ctl wait 3 >/dev/null

# AA1: the condition chest holds 2 stone + 2 dirt: the disjunction counts both
# ids (4), so `>= 4` takes THEN; one id alone would count 2 and take ELSE.
idle
ctl container 4 100 135 minecraft:stone 2 >/dev/null
ctl container 4 100 135 minecraft:dirt 2 >/dev/null
ctl container 4 100 133 minecraft:diamond 5 >/dev/null
ctl wait 4 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM ha;IF hd HAS >= 4 stone OR dirt THEN;OUTPUT TO hthen;ELSE;OUTPUT TO helse;END;END"
ctl wait 25 >/dev/null
idle
echo "  disjunction: hthen $(count 4 100 137 minecraft:diamond) helse $(count 4 100 139 minecraft:diamond)"
[ "$(count 4 100 137 minecraft:diamond)" = 5 ] || fail "the HAS disjunction did not count both ids (4 across stone+dirt)"
[ "$(count 4 100 139 minecraft:diamond)" = 0 ] || fail "the HAS disjunction took ELSE"

# AA2: the differential - one resource id sees only the 2 stone, so ELSE.
ctl container 4 100 133 minecraft:diamond 5 >/dev/null
ctl wait 2 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM ha;IF hd HAS >= 4 stone THEN;OUTPUT TO hthen;ELSE;OUTPUT TO helse;END;END"
ctl wait 25 >/dev/null
idle
echo "  one id: hthen $(count 4 100 137 minecraft:diamond) helse $(count 4 100 139 minecraft:diamond)"
[ "$(count 4 100 139 minecraft:diamond)" = 5 ] || fail "the single-id HAS condition counted the dirt too"
[ "$(count 4 100 137 minecraft:diamond)" = 5 ] || fail "the single-id HAS condition took THEN"

echo "== AB: LEFT/RIGHT/FRONT/BACK resolve through the target block's facing =="
# A fresh rig east of the AA row: cables 3:143..3:164, a furnace f 4:145 facing
# north (input on top, fuel on the horizontal sides), a fill source asrc 4:143
# and one target chest per leg: at 4:147 (TOP), af 4:149 (FRONT), ab 4:151
# (BACK), al 4:153 (LEFT), ar 4:155 (RIGHT), aw 4:159 (plain), plus a chest ac
# 4:161 read by FRONT into ad 4:163. Chests two apart, so none merges into a
# double chest.
ctl command "execute in minecraft:the_end run tp @s 3.5 100 150.5"
ctl wait 2
ctl command "execute in minecraft:the_end run fill -8 99 143 12 99 164 minecraft:stone"
ctl command "execute in minecraft:the_end run fill -8 100 143 12 108 164 minecraft:air"
for z in $(seq 143 164); do block_at 3 "$z" sfm:cable; done
ctl command "execute in minecraft:the_end run setblock 4 100 145 minecraft:furnace[facing=north]"
for z in 143 147 149 151 153 155 159 161 163; do block_at 4 "$z" minecraft:chest; done
ctl wait 6
[ "$(block_name 4 100 145)" = "minecraft:furnace" ] || fail "the AB furnace did not place"
[ "$(block_name 4 100 163)" = "minecraft:chest" ] || fail "the AB target chest did not place"
say "sfm label $MANAGER 4 100 143 asrc"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 145 f"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 147 at"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 149 af"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 151 ab"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 153 al"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 155 ar"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 159 aw"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 161 ac"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 163 ad"; ctl wait 3 >/dev/null
ctl container 4 100 143 minecraft:dirt 5 >/dev/null
ctl container 4 100 143 minecraft:coal 30 >/dev/null
ctl container 4 100 161 minecraft:diamond 5 >/dev/null
ctl wait 4 >/dev/null

# AB0: filling through named sides already proves the side is real: TOP is the
# input slot, FRONT the fuel slot of a north-facing furnace.
idle
arm "EVERY 20 TICKS DO;INPUT dirt FROM asrc;OUTPUT 1 TO f TOP SIDE;END"
ctl wait 25 >/dev/null
idle
arm "EVERY 20 TICKS DO;INPUT coal FROM asrc;OUTPUT 20 TO f FRONT SIDE;END"
ctl wait 25 >/dev/null
idle
show $MANAGER
echo "  fill: f [$(slot_count 4 100 145 0), $(slot_count 4 100 145 1)]"
[ "$(slot_count 4 100 145 0)" = 1 ] || fail "TOP did not reach the furnace's input slot"
[ "$(slot_count 4 100 145 1)" = 20 ] || fail "FRONT did not reach the furnace's fuel slot"

# AB1: TOP reads the input slot and not the fuel.
arm "EVERY 20 TICKS DO;INPUT 1 FROM f TOP SIDE;OUTPUT TO at;END"
ctl wait 25 >/dev/null
idle
echo "  top: at dirt $(count 4 100 147 minecraft:dirt), fuel $(slot_count 4 100 145 1)"
[ "$(count 4 100 147 minecraft:dirt)" = 1 ] || fail "TOP did not gather the furnace's input slot"
[ "$(slot_count 4 100 145 1)" = 20 ] || fail "TOP gathered the fuel slot too"

# AB2-AB5: FRONT, BACK, LEFT and RIGHT each read the horizontal (fuel) side.
for leg in "FRONT af 149" "BACK ab 151" "LEFT al 153" "RIGHT ar 155"; do
    set -- $leg
    side_name=$1 target=$2 tz=$3
    arm "EVERY 20 TICKS DO;INPUT 1 FROM f $side_name SIDE;OUTPUT TO $target;END"
    ctl wait 25 >/dev/null
    idle
    echo "  $side_name: $target coal $(count 4 100 "$tz" minecraft:coal), fuel $(slot_count 4 100 145 1)"
    [ "$(count 4 100 "$tz" minecraft:coal)" = 1 ] \
        || fail "$side_name did not gather the furnace's fuel slot"
done

# AB6: a block without a `facing` property leaves a relative side unresolved:
# a brewing stand has none, so FRONT names no side and moves nothing, while
# the plain form reads its slots (the differential).
ctl command "execute in minecraft:the_end run setblock 4 100 157 minecraft:brewing_stand" >/dev/null
ctl wait 2 >/dev/null
say "sfm label $MANAGER 4 100 157 bs"; ctl wait 1 >/dev/null
ctl container 4 100 157 minecraft:glass_bottle 3 >/dev/null
ctl wait 2 >/dev/null
arm "EVERY 20 TICKS DO;INPUT FROM bs FRONT SIDE;OUTPUT TO aw;END"
ctl wait 25 >/dev/null
idle
echo "  no facing: aw bottles $(count 4 100 159 minecraft:glass_bottle), stand $(count 4 100 157 minecraft:glass_bottle)"
[ "$(count 4 100 159 minecraft:glass_bottle)" = 0 ] || fail "FRONT resolved on a block without a facing"
arm "EVERY 20 TICKS DO;INPUT FROM bs;OUTPUT TO aw;END"
ctl wait 25 >/dev/null
idle
echo "  plain stand: aw bottles $(count 4 100 159 minecraft:glass_bottle), stand $(count 4 100 157 minecraft:glass_bottle)"
[ "$(count 4 100 159 minecraft:glass_bottle)" = 3 ] || fail "the plain input did not read the brewing stand"

# AB7: a chest's FRONT is a real side too: its diamonds move.
arm "EVERY 20 TICKS DO;INPUT FROM ac FRONT SIDE;OUTPUT TO ad;END"
ctl wait 25 >/dev/null
idle
echo "  chest front: ad diamond $(count 4 100 163 minecraft:diamond), ac $(count 4 100 161 minecraft:diamond)"
[ "$(count 4 100 163 minecraft:diamond)" = 5 ] || fail "FRONT did not select the chest"

echo "== AC: fluid resources: INPUT/OUTPUT fluid:: over cauldrons =="
# A fresh rig east of the AB row: cables 3:165..3:176, a source cauldron acs
# 4:167 and a target cauldron act 4:169. A cauldron answers the pin's fluid
# capability with one tank (water is a bucket over three levels), so it is both
# the source and the destination oracle; its level is read from the block state.
ctl command "execute in minecraft:the_end run tp @s 3.5 100 170.5"
ctl wait 2
ctl command "execute in minecraft:the_end run fill -8 99 165 12 99 176 minecraft:stone"
ctl command "execute in minecraft:the_end run fill -8 100 165 12 108 176 minecraft:air"
for z in $(seq 165 176); do block_at 3 "$z" sfm:cable; done
ctl wait 4
say "sfm label $MANAGER 4 100 167 acs"; ctl wait 1 >/dev/null
say "sfm label $MANAGER 4 100 169 act"; ctl wait 3 >/dev/null
# cauldron X Z: the block id and state at X,100,Z (`ctl block` answers
# {"block":"minecraft:water_cauldron","state":"minecraft:water_cauldron[level=3]"}).
cauldron() { ctl block "$1" 100 "$2" | jq -r '(.block // "?") + " " + (.state // "")'; }
# cauldron_level X Z: the water level from the state (0 for an empty cauldron,
# which carries no level property).
cauldron_level() {
    ctl block "$1" 100 "$2" \
        | jq -r '(.state // "") | if test("level=[0-9]+") then capture("level=(?<n>[0-9]+)").n else "0" end'
}
refill_cauldrons() {
    ctl command "execute in minecraft:the_end run setblock 4 100 167 minecraft:water_cauldron[level=3]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock 4 100 169 minecraft:cauldron" >/dev/null
    ctl wait 2 >/dev/null
}

# AC1: `fluid::` moves the water out of a level-3 cauldron into an empty one.
idle
refill_cauldrons
echo "  before: source $(cauldron 4 167) target $(cauldron 4 169)"
[ "$(cauldron_level 4 167)" = 3 ] || fail "the water cauldron did not place at level 3"
arm "EVERY 20 TICKS DO;INPUT 1000 fluid:: FROM acs;OUTPUT fluid:: TO act;END"
ctl wait 25 >/dev/null
idle
show $MANAGER
echo "  fluid move: source $(cauldron 4 167) target $(cauldron 4 169)"
[ "$(cauldron_level 4 167)" = 0 ] || fail "the fluid input did not empty the cauldron"
[ "$(cauldron_level 4 169)" = 3 ] || fail "the fluid output did not fill the target cauldron"

# AC2: the differential - the item form of the same program moves nothing.
idle
refill_cauldrons
arm "EVERY 20 TICKS DO;INPUT 1000 FROM acs;OUTPUT TO act;END"
ctl wait 25 >/dev/null
idle
echo "  item form: source $(cauldron 4 167) target $(cauldron 4 169)"
[ "$(cauldron_level 4 167)" = 3 ] || fail "the item form drained the cauldron"
[ "$(cauldron_level 4 169)" = 0 ] || fail "the item form filled the target cauldron"

# AC3: a quantity is millibuckets over whole cauldron levels: 500 asks for more
# than one level (334 mB), so exactly one level moves into a target that has room
# for exactly that level (level 2 -> 3). A target with a whole bucket free would
# take 333 of the 334 and the refused 1 mB would roll the tick back.
idle
ctl command "execute in minecraft:the_end run setblock 4 100 167 minecraft:water_cauldron[level=3]" >/dev/null
ctl command "execute in minecraft:the_end run setblock 4 100 169 minecraft:water_cauldron[level=2]" >/dev/null
ctl wait 2 >/dev/null
arm "EVERY 20 TICKS DO;INPUT 500 fluid:: FROM acs;OUTPUT fluid:: TO act;END"
ctl wait 25 >/dev/null
idle
echo "  half bucket: source $(cauldron 4 167) target $(cauldron 4 169)"
[ "$(cauldron_level 4 167)" = 2 ] || fail "the 500 mB input did not take one whole level"
[ "$(cauldron_level 4 169)" = 3 ] || fail "the 500 mB output did not fill the last level"

echo "== AD: the water tank is a drain-only water source =="
# A fresh rig east of AC: the cable line continues 3:177..3:190, a source
# cauldron w1 4:178, the tank 4:180 with two water sources beside it, and an
# empty target cauldron w2 4:184.
ctl command "execute in minecraft:the_end run fill -8 99 177 12 99 190 minecraft:stone"
ctl command "execute in minecraft:the_end run fill -8 100 177 12 108 190 minecraft:air"
for z in $(seq 177 190); do block_at 3 "$z" sfm:cable; done
# Teleport only after the ground is cleared: standing inside End stone suffocates.
# Stand east of the cable row at x=3 (not inside it): at 26.4.1 ctl place's ray
# from inside a cable block cannot reach any support face for 4,100,180.
ctl command "execute in minecraft:the_end run tp @s 4.5 100 183.5"
ctl wait 4
# The long scenario can leave the player dead (the screen is printed either way,
# so the log shows what it was); the tank's item and break steps need a live
# player, so a death screen is respawned out of and the arena re-entered.
echo "  player screen before AD: $(ctl state | jq -r '.screen')"
if [ "$(ctl state | jq -r '.screen')" != "playing" ]; then
    ctl respawn
    ctl wait 40
    ctl command "gamemode creative @s" >/dev/null
    ctl command "execute in minecraft:the_end run tp @s 4.5 100 183.5"
    ctl wait 4
    echo "  player screen after respawn: $(ctl state | jq -r '.screen')"
fi
# Nothing hostile interferes with the tank's reads in the End.
ctl command "difficulty peaceful" >/dev/null
ctl command "execute in minecraft:the_end run kill @e[type=minecraft:enderman]" >/dev/null
block_at 4 178 'minecraft:water_cauldron[level=3]'
block_at 4 184 minecraft:cauldron
say "sfm label $MANAGER 4 100 178 w1"
say "sfm label $MANAGER 4 100 184 w2"
ctl wait 3
show $MANAGER
before_tanks=$(printf '%s\n' "$SHOW" | sed -n 's/.* tanks=\([0-9]*\).*/\1/p')
# The tank is placed through its own block item, so the placement hook runs
# (the hotbar slot is selected by number: the client's inventory cache syncs a
# tick after the server-side item replace).
ctl command "item replace entity @s hotbar.0 with sfm:water_tank" | jq -e '.ok' >/dev/null
ctl wait 2
ctl select 1
ctl wait 2
ctl place 4 100 180
ctl wait 2
[ "$(block_name 4 100 180)" = "sfm:water_tank" ] || fail "the water tank item did not place"
# A tank with no water beside it is inactive.
tank_state() { ctl block 4 100 180 | jq -r '(.state // "")'; }
case "$(tank_state)" in
    *in_water=false*) ;;
    *) fail "a lone water tank is not in_water=false: $(tank_state)" ;;
esac
block_at 4 179 minecraft:water
block_at 4 181 minecraft:water
ctl wait 4
# Two water sources flip the block's own state, as upstream's neighborChanged does.
case "$(tank_state)" in
    *in_water=true*) ;;
    *) fail "two water sources did not set in_water: $(tank_state)" ;;
esac
say "sfm label $MANAGER 4 100 180 tank"
ctl wait 3
show $MANAGER
after_tanks=$(printf '%s\n' "$SHOW" | sed -n 's/.* tanks=\([0-9]*\).*/\1/p')
echo "  tank slots: $before_tanks -> $after_tanks"
[ "$after_tanks" = "$((before_tanks + 6))" ] || fail "the water tank did not answer the fluid capability on its six sides"

# AD1: the tank is a water source: it fills a cauldron and is still full for
# the next bucket (a drained tank would give nothing the second time).
arm "EVERY 20 TICKS DO;INPUT fluid:: FROM tank;OUTPUT fluid:: TO w2;END"
ctl wait 25 >/dev/null
idle
echo "  first bucket: w2 $(cauldron 4 184)"
[ "$(cauldron_level 4 184)" = 3 ] || fail "the water tank did not fill the target cauldron"
ctl command "execute in minecraft:the_end run setblock 4 100 184 minecraft:cauldron" >/dev/null
ctl wait 2 >/dev/null
arm "EVERY 20 TICKS DO;INPUT fluid:: FROM tank;OUTPUT fluid:: TO w2;END"
ctl wait 25 >/dev/null
idle
echo "  second bucket: w2 $(cauldron 4 184)"
[ "$(cauldron_level 4 184)" = 3 ] || fail "the water tank did not fill it again: the tank was drained"

# AD2: the differential - the tank refuses water. A full cauldron as source
# and the tank as target moves nothing, and the cauldron stays full.
ctl command "execute in minecraft:the_end run setblock 4 100 178 minecraft:water_cauldron[level=3]" >/dev/null
ctl wait 2 >/dev/null
arm "EVERY 20 TICKS DO;INPUT 1000 fluid:: FROM w1;OUTPUT fluid:: TO tank;END"
ctl wait 25 >/dev/null
idle
echo "  fill refused: w1 $(cauldron 4 178)"
[ "$(cauldron_level 4 178)" = 3 ] || fail "the water tank accepted water: it is drain-only"

# AD3: an inactive tank (fewer than two water sources) is an empty tank.
ctl command "execute in minecraft:the_end run setblock 4 100 179 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run setblock 4 100 181 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run setblock 4 100 184 minecraft:cauldron" >/dev/null
ctl wait 4 >/dev/null
case "$(tank_state)" in
    *in_water=false*) ;;
    *) fail "removing the water did not clear in_water: $(tank_state)" ;;
esac
arm "EVERY 20 TICKS DO;INPUT fluid:: FROM tank;OUTPUT fluid:: TO w2;END"
ctl wait 25 >/dev/null
idle
echo "  inactive: w2 $(cauldron 4 184)"
[ "$(cauldron_level 4 184)" = 0 ] || fail "an inactive water tank still gave water"
block_at 4 179 minecraft:water
block_at 4 181 minecraft:water
ctl wait 4

# AD4: the item form moves nothing - the tank has no item slots.
arm "EVERY 20 TICKS DO;INPUT FROM tank;OUTPUT TO w2;END"
ctl wait 25 >/dev/null
idle
echo "  item form: w2 $(cauldron 4 184)"
[ "$(cauldron_level 4 184)" = 0 ] || fail "the item form moved an item out of the tank"

# AD5: the block's loot table drops it (survival, as the manager's disk break).
# A fresh tank in a dry spot: the water beside the first one pushes the player,
# and a break out of reach is no proof of anything.
block_at 4 189 sfm:water_tank
ctl command "execute in minecraft:the_end run tp @s 4.5 100 190.5"
ctl wait 4
ctl command "gamemode survival @s" | jq -e '.ok' >/dev/null
ctl command "clear @s" | jq -e '.ok' >/dev/null
ctl command "give @s minecraft:iron_pickaxe 1" | jq -e '.ok' >/dev/null
ctl wait 4
ctl select minecraft:iron_pickaxe
ctl wait 2
ctl break 4 100 189
ctl wait 4
ctl command "gamemode creative @s" | jq -e '.ok' >/dev/null
ctl collect 8 >/dev/null || true
ctl wait 4
echo "  broken tank gives: $(inventory_count sfm:water_tank) sfm:water_tank"
[ "$(inventory_count sfm:water_tank)" = 1 ] || fail "the broken water tank did not drop itself"

echo "== AE: the water tank's carried recipe crafts in a real table =="
# The jar's data/sfm/recipe/water_tank.json: gbg/gpg/gbg with 6 iron bars,
# 2 water buckets and 1 light weighted pressure plate. A fresh floor east of
# the AD row; the crafting table is replaced first so its block entity is new.
ctl command "execute in minecraft:the_end run fill -8 99 195 12 99 205 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill -8 100 195 12 108 205 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 2.5 100 200.5" >/dev/null
ctl wait 4
block_at 4 200 minecraft:air
block_at 4 200 minecraft:crafting_table
ctl wait 2
ctl command "gamemode creative @s" >/dev/null
ctl command "clear @s" >/dev/null || true
ctl give minecraft:iron_bars 6 >/dev/null
ctl give minecraft:water_bucket 2 >/dev/null
ctl give minecraft:light_weighted_pressure_plate 1 >/dev/null
ctl wait 4
ctl look-at-block 4 100 200 >/dev/null 2>&1 || true
ctl interact 4 100 200 >/dev/null
ctl wait 5
ctl screen | jq -e '.slots' >/dev/null || fail "the crafting table did not open a menu"

# slot_of ITEM: the first open-menu slot holding ITEM.
slot_of() { ctl screen | jq -r --arg i "$1" '[.slots[] | select(.item == $i)][0].slot // empty'; }
# put_one ITEM TARGET: pick the stack up, right-click one into the target and
# put the rest back (the dialect proof's sequence).
put_one() {
    local slot
    slot=$(slot_of "$1")
    [ -n "$slot" ] || fail "missing ingredient $1 in the inventory"
    ctl click-slot "$slot" >/dev/null; ctl wait 1
    ctl click-slot "$2" right >/dev/null; ctl wait 1
    ctl click-slot "$slot" >/dev/null; ctl wait 1
}
for target in 100 102 103 105 106 108; do put_one minecraft:iron_bars "$target"; done
for target in 101 107; do put_one minecraft:water_bucket "$target"; done
put_one minecraft:light_weighted_pressure_plate 104

RESULT=$(ctl screen | jq -c '[.slots[] | select(.slot == 200)][0]')
echo "  result slot: $RESULT"
[ "$(jq -r '.item // empty' <<<"$RESULT")" = "sfm:water_tank" ] || fail "the water tank recipe did not produce sfm:water_tank: $RESULT"
[ "$(jq -r '.count // 0' <<<"$RESULT")" = 1 ] || fail "the result is not 1 water tank: $RESULT"

# The frame is taken before the take, with the result in the slot; the hosted
# run exports it (e2e-shots) and it is read back then deleted.
ctl screenshot "$SHOT_DIR/water-tank-craft.png" >/dev/null

ctl click-slot 200 shift >/dev/null
ctl wait 4
[ "$(inventory_count sfm:water_tank)" = 1 ] || fail "the crafted water tank did not reach the inventory"
# The grid after the take: no ingredient is left. The two water buckets leave
# their vanilla empty-bucket remainders in their cells (measured here, not
# assumed), so the assertion is "buckets only" first, then an emptied grid.
GRID=$(ctl screen | jq -c '[.slots[] | select(.slot >= 100 and .slot <= 108) | select(.item)]')
echo "  grid after the take: $GRID"
[ "$(jq '[.[] | select(.item != "minecraft:bucket")] | length' <<<"$GRID")" = 0 ] || fail "the grid still holds ingredients: $GRID"
[ "$(jq '[.[] | select(.item == "minecraft:bucket")] | length' <<<"$GRID")" = 2 ] || fail "the two water buckets left no empty-bucket remainders: $GRID"
for slot in $(jq -r '.[].slot' <<<"$GRID"); do ctl click-slot "$slot" shift >/dev/null; ctl wait 1; done
[ "$(ctl screen | jq '[.slots[] | select(.slot >= 100 and .slot <= 108) | select(.item)] | length')" = 0 ] || fail "the grid did not empty"
[ "$(inventory_count minecraft:iron_bars)" = 0 ] || fail "iron bars left in the inventory"
[ "$(inventory_count minecraft:light_weighted_pressure_plate)" = 0 ] || fail "the pressure plate was not consumed"

# The advancement is carried and loads. Crafting the tank itself grants it
# (inventory_changed on the water bucket + recipe_unlocked), so a first grant
# answers "already have it" - a revoke, then a grant, then a revoke again is the
# round trip; an unknown id is refused (the differential).
ADV=sfm:recipes/misc/water_tank
GRANT=$(ctl command "advancement grant @s only $ADV" | jq -r '.chat | join(" ")')
echo "  advancement grant: $GRANT"
case "$GRANT" in
    *"Unknown advancement"*|*"Can't find element"*) fail "the carried advancement did not load: $GRANT" ;;
    *"Granted the advancement"*) ;;
    *"already have it"*) echo "  (the craft itself granted it)" ;;
    *) fail "no grant reply: $GRANT" ;;
esac
REVOKE=$(ctl command "advancement revoke @s only $ADV" | jq -r '.chat | join(" ")')
echo "  advancement revoke: $REVOKE"
case "$REVOKE" in
    *"Revoked the advancement"*) ;;
    *) fail "the revoke did not confirm: $REVOKE" ;;
esac
GRANT2=$(ctl command "advancement grant @s only $ADV" | jq -r '.chat | join(" ")')
case "$GRANT2" in
    *"Granted the advancement"*) ;;
    *) fail "the grant after the revoke did not confirm: $GRANT2" ;;
esac
ctl command "advancement revoke @s only $ADV" >/dev/null || true
UNKNOWN=$(ctl command "advancement grant @s only sfm:recipes/misc/no_such_recipe" | jq -r '.chat | join(" ")')
case "$UNKNOWN" in
    *"Unknown advancement"*|*"Can't find element"*) ;;
    *) fail "an unknown advancement id was accepted: $UNKNOWN" ;;
esac
ctl close >/dev/null 2>&1 || true

echo "== AF: every cable variant is a network member =="
# A fresh row south of AE: manager 40, one cable 41, source chest 42 (beside the
# cable), destination chest 39 (beside the manager). Each variant replaces the
# cable; the program moves 5 diamonds through it. Then the differential: the
# same rig with a non-cable at 41 moves nothing.
ctl command "execute in minecraft:the_end run fill 30 99 215 55 99 235 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill 30 100 215 55 108 235 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 32.5 100 220.5" >/dev/null
ctl command "execute in minecraft:the_end run forceload add 32 208" >/dev/null
ctl wait 4
block_at 40 220 sfm:manager
block_at 42 220 minecraft:chest
block_at 39 220 minecraft:chest
ctl wait 4
say "sfm label 40 100 220 42 100 220 afs"
say "sfm label 40 100 220 39 100 220 afd"
ctl wait 2
af_arm() {
    say "sfm tick 40 100 220 0"
    ctl wait 1
    say "sfm program 40 100 220 EVERY 20 TICKS DO;INPUT FROM afs;OUTPUT TO afd;END"
    ctl wait 1
}
af_idle() {
    say "sfm program 40 100 220 NAME \"idle\""
    ctl wait 1
}
af_reset() {
    ctl command "execute in minecraft:the_end run item replace block 42 100 220 container.0 with minecraft:diamond 5" >/dev/null
    ctl command "execute in minecraft:the_end run item replace block 39 100 220 container.0 with air" >/dev/null
    ctl wait 2
}
for variant in cable fancy_cable tough_cable tough_fancy_cable tunnelled_cable tunnelled_fancy_cable; do
    block_at 41 220 sfm:$variant
    ctl wait 2
    af_reset
    af_arm
    ctl wait 25
    af_idle
    left=$(count 42 100 220 minecraft:diamond)
    moved=$(count 39 100 220 minecraft:diamond)
    echo "  $variant: source $left, destination $moved"
    [ "$moved" = 5 ] || fail "$variant is not a network member: the destination took $moved of 5"
    [ "$left" = 0 ] || fail "$variant left $left diamonds in the source"
done
# The differential: a non-cable in the cable's place, and nothing moves.
block_at 41 220 minecraft:glass
ctl wait 2
af_reset
af_arm
ctl wait 30
af_idle
echo "  no cable (glass): source $(count 42 100 220 minecraft:diamond), destination $(count 39 100 220 minecraft:diamond)"
[ "$(count 42 100 220 minecraft:diamond)" = 5 ] || fail "the source emptied with no cable in the network"
[ "$(count 39 100 220 minecraft:diamond)" = 0 ] || fail "the destination took diamonds with no cable in the network"

echo "== AG: every cable block places, reads back and drops itself =="
ctl command "execute in minecraft:the_end run fill 30 99 240 40 99 250 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill 30 100 240 40 108 250 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 32.5 100 245.5" >/dev/null
ctl wait 4
for variant in cable fancy_cable tough_cable tough_fancy_cable tunnelled_cable tunnelled_fancy_cable; do
    ctl command "clear @s" >/dev/null || true
    ctl give sfm:$variant 1 >/dev/null
    ctl wait 2
    [ "$(inventory_count sfm:$variant)" = 1 ] || fail "the $variant item is missing"
    ctl command "clear @s" >/dev/null || true
    block_at 35 245 sfm:$variant
    ctl wait 2
    [ "$(block_name 35 100 245)" = "sfm:$variant" ] || fail "placed $variant but read $(block_name 35 100 245)"
    # The drop runs in survival with the right tool (a creative break drops
    # nothing); the tough cables require one.
    ctl command "gamemode survival @s" >/dev/null
    ctl command "give @s minecraft:diamond_pickaxe 1" >/dev/null
    ctl wait 2
    ctl select minecraft:diamond_pickaxe >/dev/null
    ctl wait 2
    ctl break 35 100 245 --timeout 60 >/dev/null
    ctl wait 4
    ctl command "gamemode creative @s" >/dev/null
    ctl collect 8 >/dev/null || true
    ctl wait 4
    [ "$(block_name 35 100 245)" = "minecraft:air" ] || fail "$variant did not break"
    echo "  $variant drops: $(inventory_count sfm:$variant)"
    [ "$(inventory_count sfm:$variant)" = 1 ] || fail "$variant did not drop itself ($(inventory_count sfm:$variant))"
    ctl command "clear @s" >/dev/null || true
done

echo "== AH: the cable family's carried recipes craft in a real table =="
ctl command "clear @s" >/dev/null || true
ctl command "execute in minecraft:the_end run tp @s 2.5 100 200.5" >/dev/null
ctl wait 2
ctl look-at-block 4 100 200 >/dev/null 2>&1 || true
ctl interact 4 100 200 >/dev/null
ctl wait 5
ctl screen | jq -e '.slots' >/dev/null || fail "the crafting table did not open for the cable recipes"
# put ITEM SLOT...: give exactly one per slot, pick the stack up once, right-click
# one into each slot, put the rest back.
put() {
    local item=$1
    shift
    ctl command "give @s $item $#" >/dev/null
    local from=""
    for _ in $(seq 1 20); do
        ctl wait 1
        from=$(slot_of "$item")
        [ -n "$from" ] && break
    done
    [ -n "$from" ] || fail "missing $item in the inventory"
    ctl click-slot "$from" >/dev/null; ctl wait 1
    for target in "$@"; do
        ctl click-slot "$target" right >/dev/null; ctl wait 1
    done
    ctl click-slot "$from" >/dev/null; ctl wait 1
}
# take ITEM COUNT: the result slot declares ITEM COUNT, the take puts it in the
# inventory and the grid is empty afterwards.
take() {
    local result grid
    result=$(ctl screen | jq -c '[.slots[] | select(.slot == 200)][0]')
    grid=$(ctl screen | jq -c '[.slots[] | select(.slot >= 100 and .slot <= 108) | select(.item)]')
    echo "  result slot: $result"
    echo "  grid: $grid"
    [ "$(jq -r '.item // empty' <<<"$result")" = "$1" ] || fail "the recipe did not produce $1: $result"
    [ "$(jq -r '.count // 0' <<<"$result")" = "$2" ] || fail "the result is not $2 x $1: $result"
    ctl click-slot 200 shift >/dev/null; ctl wait 3
    [ "$(inventory_count "$1")" = "$2" ] || fail "the crafted $1 did not reach the inventory ($(inventory_count "$1"))"
    [ "$(ctl screen | jq '[.slots[] | select(.slot >= 100 and .slot <= 108) | select(.item)] | length')" = 0 ] || fail "the grid did not empty after $1"
}
fresh() {
    ctl command "clear @s" >/dev/null || true
    ctl wait 1
}
# sfm:fancy_cable <- 1 sfm:cable (shapeless)
fresh; put sfm:cable 100; take sfm:fancy_cable 1
# sfm:cable <- 1 sfm:fancy_cable (shapeless)
fresh; put sfm:fancy_cable 100; take sfm:cable 1
# sfm:tough_cable <- 5 obsidian around 1 cable (the cross)
fresh; put minecraft:obsidian 100 102 103 105 106 108; put sfm:cable 104; take sfm:tough_cable 1
# sfm:cable <- 1 sfm:tough_cable (shapeless)
fresh; put sfm:tough_cable 100; take sfm:cable 1
# sfm:tough_cable <- 8 obsidian around 1 cable (the ring, minecraft:tough_cable_horizontal)
fresh; put minecraft:obsidian 100 101 102 106 107 108; put sfm:cable 104; take sfm:tough_cable 1
# sfm:tough_fancy_cable <- 8 obsidian around 1 fancy cable (minecraft:tough_cable_vertical)
fresh; put minecraft:obsidian 100 102 103 105 106 108; put sfm:fancy_cable 104; take sfm:tough_fancy_cable 1
# sfm:tough_fancy_cable <- the ring (minecraft:tough_fancy_cable_horizontal)
fresh; put minecraft:obsidian 100 101 102 106 107 108; put sfm:fancy_cable 104; take sfm:tough_fancy_cable 1
# sfm:fancy_cable <- 1 sfm:tough_fancy_cable (shapeless)
fresh; put sfm:tough_fancy_cable 100; take sfm:fancy_cable 1
# sfm:tunnelled_cable <- 8 fences around 1 cable (tunnelled_cable_horizontal)
fresh; put minecraft:oak_fence 100 101 102 106 107 108; put sfm:cable 104; take sfm:tunnelled_cable 1
# sfm:tunnelled_cable <- the cross (minecraft:tunnelled_cable_vertical)
fresh; put minecraft:oak_fence 100 102 103 105 106 108; put sfm:cable 104; take sfm:tunnelled_cable 1
# sfm:tunnelled_fancy_cable <- 8 fences around 1 fancy cable (horizontal)
fresh; put minecraft:oak_fence 100 101 102 106 107 108; put sfm:fancy_cable 104; take sfm:tunnelled_fancy_cable 1
# sfm:tunnelled_fancy_cable <- the cross (vertical)
fresh; put minecraft:oak_fence 100 102 103 105 106 108; put sfm:fancy_cable 104; take sfm:tunnelled_fancy_cable 1
ctl close >/dev/null 2>&1 || true

echo "== AH2: every carried cable advancement loads =="
for ADV in \
    sfm:recipes/misc/cable sfm:recipes/misc/fancy_cable sfm:recipes/misc/fancy_to_cable \
    sfm:recipes/misc/tough_cable sfm:recipes/misc/tough_to_cable sfm:recipes/misc/tough_fancy_to_fancy \
    sfm:recipes/misc/tough_cable_horizontal sfm:recipes/misc/tough_cable_vertical \
    sfm:recipes/misc/tough_fancy_cable_horizontal \
    sfm:recipes/misc/tunnelled_cable_horizontal sfm:recipes/misc/tunnelled_cable_vertical \
    sfm:recipes/misc/tunnelled_fancy_cable_horizontal sfm:recipes/misc/tunnelled_fancy_cable_vertical; do
    ctl command "advancement revoke @s only $ADV" >/dev/null || true
    GRANTED=$(ctl command "advancement grant @s only $ADV" | jq -r '.chat | join(" ")')
    echo "  $ADV: $GRANTED"
    case "$GRANTED" in
        *"Granted the advancement"*) ;;
        *) fail "the carried advancement $ADV did not grant: $GRANTED" ;;
    esac
done

echo "== AI: a tunnelled cable answers the opposite side's capability =="
# manager 40, a cable line 41..45, the tunnelled cable 46, a chest 47 beside it.
# The tunnel is labelled: the program reads the chest through it. The
# differential replaces the tunnel with a plain cable, which reaches nothing.
ctl command "execute in minecraft:the_end run fill 30 99 245 55 99 260 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill 30 100 245 55 108 260 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 32.5 100 252.5" >/dev/null
ctl wait 4
block_at 40 252 sfm:manager
for x in 41 42 43 44 45; do block_at $x 252 sfm:cable; done
block_at 46 252 sfm:tunnelled_cable
block_at 47 252 minecraft:chest
block_at 39 252 minecraft:chest
ctl wait 4
say "sfm label 40 100 252 46 100 252 ait"
say "sfm label 40 100 252 39 100 252 aid"
ctl wait 2
ai_arm() {
    say "sfm tick 40 100 252 0"
    ctl wait 1
    say "sfm program 40 100 252 EVERY 20 TICKS DO;INPUT FROM ait;OUTPUT TO aid;END"
    ctl wait 1
}
ai_idle() {
    say "sfm program 40 100 252 NAME \"idle\""
    ctl wait 1
}
ctl command "execute in minecraft:the_end run item replace block 47 100 252 container.0 with minecraft:emerald 5" >/dev/null
ctl command "execute in minecraft:the_end run item replace block 39 100 252 container.0 with air" >/dev/null
ctl wait 2
ai_arm
ctl wait 25
ai_idle
echo "  tunnelled: chest $(count 47 100 252 minecraft:emerald), destination $(count 39 100 252 minecraft:emerald)"
[ "$(count 39 100 252 minecraft:emerald)" = 5 ] || fail "the tunnelled cable did not pass the chest's items through"
[ "$(count 47 100 252 minecraft:emerald)" = 0 ] || fail "the tunnelled cable left emeralds in the chest"
# The differential: a plain cable in the tunnel's place reaches nothing.
block_at 46 252 sfm:cable
ctl command "execute in minecraft:the_end run item replace block 47 100 252 container.0 with minecraft:emerald 5" >/dev/null
ctl command "execute in minecraft:the_end run item replace block 39 100 252 container.0 with air" >/dev/null
ctl wait 2
ai_arm
ctl wait 30
ai_idle
echo "  plain cable: chest $(count 47 100 252 minecraft:emerald), destination $(count 39 100 252 minecraft:emerald)"
[ "$(count 47 100 252 minecraft:emerald)" = 5 ] || fail "the plain cable reached the chest"
[ "$(count 39 100 252 minecraft:emerald)" = 0 ] || fail "the plain cable moved emeralds"

echo "== AJ: the cable facades store a painted state and stay network members =="
# A fresh row south of AI: manager 40, cable 41, source chest 42, destination
# chest 39. The cable is painted through the command stand-in for the network
# tool (its item click is not ported), the painted state is read back from the
# block entity, and the manager's program still moves items through the facade.
ctl command "execute in minecraft:the_end run fill 30 99 265 55 99 285 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill 30 100 265 55 108 285 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 32.5 100 272.5" >/dev/null
ctl wait 4
block_at 40 272 sfm:manager
block_at 41 272 sfm:fancy_cable
block_at 42 272 minecraft:chest
block_at 39 272 minecraft:chest
ctl wait 4
say "sfm label 40 100 272 42 100 272 ajs"
say "sfm label 40 100 272 39 100 272 ajd"
ctl wait 2
aj_arm() {
    say "sfm tick 40 100 272 0"
    ctl wait 1
    say "sfm program 40 100 272 EVERY 20 TICKS DO;INPUT FROM ajs;OUTPUT TO ajd;END"
    ctl wait 1
}
aj_idle() {
    say "sfm program 40 100 272 NAME \"idle\""
    ctl wait 1
}
aj_reset() {
    ctl command "execute in minecraft:the_end run item replace block 42 100 272 container.0 with minecraft:diamond 5" >/dev/null
    ctl command "execute in minecraft:the_end run item replace block 39 100 272 container.0 with air" >/dev/null
    ctl wait 2
}
# facade_show X Y Z: the `/sfm facade show` line, echoed, in FACADE.
facade_show() {
    say "sfm facade show $1 $2 $3"
    ctl wait 3 >/dev/null
    FACADE=$(ctl messages 8 | jq -r '.chat[]' | grep -m1 '^SFM facade pos=' || true)
    [ -n "$FACADE" ] || fail "no /sfm facade show reply for $1 $2 $3"
    echo "  $FACADE"
}
expect_facade() {
    case " $FACADE " in
        *" $1 "*) ;;
        *) fail "the facade line has no '$1': $FACADE" ;;
    esac
}
# Paint the fancy cable with a stone facade: the block becomes the facade variant
# and the block entity holds the painted state.
say "sfm facade 41 100 272 minecraft:stone"
ctl wait 2
[ "$(block_name 41 100 272)" = "sfm:fancy_cable_facade" ] || fail "the facade was not applied: $(block_name 41 100 272)"
facade_show 41 100 272
expect_facade "state=minecraft:stone"
expect_facade "wraps=sfm:fancy_cable"
expect_facade "transparency=opaque"
# It still carries the manager's move of 5 diamonds.
aj_reset
aj_arm
ctl wait 25
aj_idle
echo "  facade cable: source $(count 42 100 272 minecraft:diamond), destination $(count 39 100 272 minecraft:diamond)"
[ "$(count 39 100 272 minecraft:diamond)" = 5 ] || fail "the facade cable did not carry the move"
[ "$(count 42 100 272 minecraft:diamond)" = 0 ] || fail "the facade cable left diamonds in the source"
# A glass facade is translucent: the paint's render shape is read, not assumed.
say "sfm facade 41 100 272 minecraft:glass"
ctl wait 2
facade_show 41 100 272
expect_facade "state=minecraft:glass"
expect_facade "transparency=translucent"
# Clearing gives the cable back, and it still moves: the facade was not what made
# it a member (the differential).
say "sfm facade 41 100 272 air"
ctl wait 2
[ "$(block_name 41 100 272)" = "sfm:fancy_cable" ] || fail "the clear left $(block_name 41 100 272)"
facade_show 41 100 272
expect_facade "state=none"
aj_reset
aj_arm
ctl wait 25
aj_idle
[ "$(count 39 100 272 minecraft:diamond)" = 5 ] || fail "the cleared cable did not move"
# The control that can fail: no cable in its place moves nothing.
block_at 41 272 minecraft:glass
aj_reset
aj_arm
ctl wait 30
aj_idle
echo "  no cable (glass): source $(count 42 100 272 minecraft:diamond), destination $(count 39 100 272 minecraft:diamond)"
[ "$(count 42 100 272 minecraft:diamond)" = 5 ] || fail "the source emptied with no cable in the network"
[ "$(count 39 100 272 minecraft:diamond)" = 0 ] || fail "the destination took diamonds with no cable in the network"
block_at 41 272 sfm:fancy_cable
# Changing the cable under the facade keeps the painted state (upstream's
# ChangeWorldBlockFacadePlan).
say "sfm facade 41 100 272 minecraft:stone"
ctl wait 2
say "sfm facade 41 100 272 sfm:tough_cable"
ctl wait 2
[ "$(block_name 41 100 272)" = "sfm:tough_cable_facade" ] || fail "the world block did not change: $(block_name 41 100 272)"
facade_show 41 100 272
expect_facade "state=minecraft:stone"
expect_facade "wraps=sfm:tough_cable"
# The tunnelled facade proxies like its cable: the AI rig (manager 40, cables
# 41..45, tunnel 46, chest 47, destination 39) with the tunnel replaced by its
# facade still reads the chest through the opposite side.
block_at 46 252 sfm:tunnelled_cable_facade
ctl command "execute in minecraft:the_end run item replace block 47 100 252 container.0 with minecraft:emerald 5" >/dev/null
ctl command "execute in minecraft:the_end run item replace block 39 100 252 container.0 with air" >/dev/null
ctl wait 2
say "sfm tick 40 100 252 0"
ctl wait 1
say "sfm program 40 100 252 EVERY 20 TICKS DO;INPUT FROM ait;OUTPUT TO aid;END"
ctl wait 25
say "sfm program 40 100 252 NAME \"idle\""
ctl wait 1
echo "  tunnelled facade: chest $(count 47 100 252 minecraft:emerald), destination $(count 39 100 252 minecraft:emerald)"
[ "$(count 39 100 252 minecraft:emerald)" = 5 ] || fail "the tunnelled facade did not proxy the chest's items"
[ "$(count 47 100 252 minecraft:emerald)" = 0 ] || fail "the tunnelled facade left emeralds in the chest"
# The visual record: the facade block and, after a clear, the plain cable, from
# the same viewpoint. The facade overlay is a client model wrapper this pin has
# no surface for, so both frames must show the cable's own model.
ctl command "execute in minecraft:the_end run tp @s 38.5 100 272.5" >/dev/null
ctl look-at-block 41 100 272 >/dev/null 2>&1 || true
ctl wait 3
ctl screenshot "$SHOT_DIR/facade.png" >/dev/null
say "sfm facade 41 100 272 air"
ctl wait 2
ctl screenshot "$SHOT_DIR/cable.png" >/dev/null

echo "== AK: the buffer holds one resource kind and answers its capability =="
# A fresh row south of AJ: manager 40, cable 41, buffer 42, destination chest 39,
# and a target cauldron 40:306 beside the manager.
ctl command "execute in minecraft:the_end run fill 30 99 295 55 99 315 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill 30 100 295 55 108 315 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 32.5 100 305.5" >/dev/null
ctl command "execute in minecraft:the_end run forceload add 32 304" >/dev/null
ctl wait 4
block_at 40 305 sfm:manager
block_at 41 305 sfm:cable
block_at 42 305 sfm:buffer
block_at 39 305 minecraft:chest
block_at 40 306 minecraft:cauldron
ctl wait 4
say "sfm label 40 100 305 42 100 305 bkb"
say "sfm label 40 100 305 39 100 305 bkc"
say "sfm label 40 100 305 40 100 306 bkd"
ctl wait 3
# The buffer's own state property and its saved contents, read back.
bk_state() { ctl block 42 100 305 | jq -r '(.state // "")'; }
bk_get() { ctl command "data get block 42 100 305 $1" | jq -r '(.chat // []) | join(" ")'; }
bk_arm() { # bk_arm PROGRAM
    say "sfm tick 40 100 305 0"
    ctl wait 1
    say "sfm program 40 100 305 $1"
    ctl wait 1
}
bk_idle() {
    say "sfm program 40 100 305 NAME \"idle\""
    ctl wait 1
}

# AK1: five diamonds seeded into the buffer move out through its ITEM
# capability, and the block shows the item state while it holds them.
ctl command "execute in minecraft:the_end run data merge block 42 100 305 {Item:{id:\"minecraft:diamond\",count:5}}" >/dev/null
ctl command "execute in minecraft:the_end run item replace block 39 100 305 container.0 with air" >/dev/null
ctl wait 4
echo "  buffer seeded with items: state $(bk_state), data $(bk_get Item.count)"
case "$(bk_state)" in
    *resource=item*) ;;
    *) fail "the buffer did not show its item state: $(bk_state)" ;;
esac
bk_arm "EVERY 20 TICKS DO;INPUT FROM bkb;OUTPUT TO bkc;END"
ctl wait 25
echo "  items moved: chest $(count 39 100 305 minecraft:diamond)"
[ "$(count 39 100 305 minecraft:diamond)" = 5 ] || fail "the buffer's 5 diamonds did not reach the chest"
# A second firing plans nothing (the manager's own count), so the buffer is empty.
bk_arm "EVERY 20 TICKS DO;INPUT FROM bkb;OUTPUT TO bkc;END"
ctl wait 25
show 40 100 305
expect_show "moved=0"
expect_show "moves=0"
bk_idle
case "$(bk_state)" in
    *resource=unknown*) ;;
    *) fail "the emptied buffer did not return to unknown: $(bk_state)" ;;
esac

# AK2: 1000 mB of water seeded into the buffer fill a cauldron through its FLUID
# capability.
ctl command "execute in minecraft:the_end run setblock 40 100 306 minecraft:cauldron" >/dev/null
ctl command "execute in minecraft:the_end run data merge block 42 100 305 {Fluid:{id:\"minecraft:water\",amount:1000}}" >/dev/null
ctl wait 4
echo "  buffer seeded with water: state $(bk_state), data $(bk_get Fluid.amount)"
case "$(bk_state)" in
    *resource=fluid*) ;;
    *) fail "the buffer did not show its fluid state: $(bk_state)" ;;
esac
bk_arm "EVERY 20 TICKS DO;INPUT fluid:: FROM bkb;OUTPUT fluid:: TO bkd;END"
ctl wait 25
bk_idle
echo "  fluid moved: cauldron $(cauldron 40 306)"
[ "$(cauldron_level 40 306)" = 3 ] || fail "the buffer's 1000 mB did not fill the cauldron"

# AK3: while the buffer holds water, its ITEM capability is not offered - the
# item program moves nothing; drained, the same program moves a seeded item.
ctl command "execute in minecraft:the_end run setblock 40 100 306 minecraft:cauldron" >/dev/null
ctl command "execute in minecraft:the_end run data merge block 42 100 305 {Fluid:{id:\"minecraft:water\",amount:1000}}" >/dev/null
ctl command "execute in minecraft:the_end run item replace block 39 100 305 container.0 with air" >/dev/null
ctl wait 4
bk_arm "EVERY 20 TICKS DO;INPUT FROM bkb;OUTPUT TO bkc;END"
ctl wait 25
bk_idle
echo "  item program on a fluid buffer: chest $(count 39 100 305 minecraft:diamond)"
[ "$(count 39 100 305 minecraft:diamond)" = 0 ] || fail "the buffer answered ITEMS while holding water"
bk_arm "EVERY 20 TICKS DO;INPUT fluid:: FROM bkb;OUTPUT fluid:: TO bkd;END"
ctl wait 25
bk_idle
ctl command "execute in minecraft:the_end run data merge block 42 100 305 {Item:{id:\"minecraft:diamond\",count:5}}" >/dev/null
ctl wait 4
bk_arm "EVERY 20 TICKS DO;INPUT FROM bkb;OUTPUT TO bkc;END"
ctl wait 25
bk_idle
echo "  item program after the drain: chest $(count 39 100 305 minecraft:diamond)"
[ "$(count 39 100 305 minecraft:diamond)" = 5 ] || fail "the drained buffer did not answer ITEMS again"

# AK4: a plain cable in the buffer's place holds nothing: the same program with
# the chest as source leaves its items where they are (the differential).
block_at 42 305 sfm:cable
ctl command "execute in minecraft:the_end run item replace block 39 100 305 container.0 with minecraft:diamond 5" >/dev/null
ctl wait 4
bk_arm "EVERY 20 TICKS DO;INPUT FROM bkc;OUTPUT TO bkb;END"
ctl wait 25
bk_idle
echo "  plain cable: chest $(count 39 100 305 minecraft:diamond)"
[ "$(count 39 100 305 minecraft:diamond)" = 5 ] || fail "the plain cable took the chest's items"

# AK5: the buffer item places the block, and its loot table drops it.
block_at 42 305 sfm:buffer
ctl command "execute in minecraft:the_end run setblock 44 100 305 air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 43.5 100 306.5" >/dev/null
# A clean inventory first: the drop count below must be the broken block's alone.
ctl command "clear @s" >/dev/null || true
ctl command "item replace entity @s hotbar.0 with sfm:buffer" | jq -e '.ok' >/dev/null
ctl wait 2
ctl select 1
ctl wait 2
ctl place 44 100 305
ctl wait 2
[ "$(block_name 44 100 305)" = "sfm:buffer" ] || fail "the buffer item did not place: $(block_name 44 100 305)"
# A creative place does not consume the item: clear it and prove the inventory is
# empty, so a leftover can never be counted as a drop (measured: run 50529190969
# read 2 here and failed, run 50530842361 read 1 - the count is only meaningful
# from an asserted-empty start).
ctl command "clear @s" >/dev/null || true
ctl wait 2
[ "$(inventory_count sfm:buffer)" = 0 ] || fail "the buffer item was not cleared before the break ($(inventory_count sfm:buffer))"
ctl command "gamemode survival @s" >/dev/null
ctl command "give @s minecraft:diamond_pickaxe 1" >/dev/null
ctl wait 2
ctl select minecraft:diamond_pickaxe >/dev/null
ctl wait 2
ctl break 44 100 305 --timeout 60 >/dev/null
ctl wait 4
ctl command "gamemode creative @s" >/dev/null
ctl collect 8 >/dev/null || true
ctl wait 4
[ "$(block_name 44 100 305)" = "minecraft:air" ] || fail "the placed buffer did not break"
echo "  buffer drops: $(inventory_count sfm:buffer)"
[ "$(inventory_count sfm:buffer)" = 1 ] || fail "the buffer did not drop itself ($(inventory_count sfm:buffer))"

# The visual record: the buffer holding an item, from a clear viewpoint.
ctl command "execute in minecraft:the_end run tp @s 42.5 100 307.5" >/dev/null
ctl command "execute in minecraft:the_end run data merge block 42 100 305 {Item:{id:\"minecraft:diamond\",count:5}}" >/dev/null
ctl wait 4
ctl look-at-block 42 100 305 >/dev/null 2>&1 || true
ctl wait 3
ctl screenshot "$SHOT_DIR/buffer.png" >/dev/null

echo "== AL: the network tool paints a cable's facade from the other hand =="
# A fresh row south of AK: manager 40, a fancy cable 41 beside it, source chest
# 42, destination chest 39, and a second fancy cable 43 for the non-block paint.
# The tool works from the main hand with the paint in the off hand (this port's
# arrangement), and from the off hand with the paint in the main one (upstream's
# tooltip arrangement) at the end.
ctl command "execute in minecraft:the_end run fill 30 99 320 55 99 340 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill 30 100 320 55 108 340 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 32.5 100 330.5" >/dev/null
ctl command "execute in minecraft:the_end run forceload add 32 328" >/dev/null
ctl wait 4
block_at 40 330 sfm:manager
block_at 41 330 sfm:fancy_cable
block_at 43 330 sfm:fancy_cable
block_at 42 330 minecraft:chest
block_at 39 330 minecraft:chest
ctl wait 4
say "sfm label 40 100 330 42 100 330 als"
say "sfm label 40 100 330 39 100 330 ald"
ctl wait 2
al_arm() {
    say "sfm tick 40 100 330 0"
    ctl wait 1
    say "sfm program 40 100 330 EVERY 20 TICKS DO;INPUT FROM als;OUTPUT TO ald;END"
    ctl wait 1
}
al_idle() {
    say "sfm program 40 100 330 NAME \"idle\""
    ctl wait 1
}
al_reset() {
    ctl command "execute in minecraft:the_end run item replace block 42 100 330 container.0 with minecraft:diamond 5" >/dev/null
    ctl command "execute in minecraft:the_end run item replace block 39 100 330 container.0 with air" >/dev/null
    ctl wait 2
}
# The tool in the selected hotbar slot, and the off hand set to $1 (air empties).
al_hands() { # al_hands OFFHAND_ITEM
    ctl command "item replace entity @s hotbar.0 with sfm:network_tool" | jq -e '.ok' >/dev/null
    ctl command "item replace entity @s weapon.offhand with $1" >/dev/null
    ctl wait 4
    # By slot number: the client's inventory cache lags the server's replace
    # (measured: a select by item answered "no sfm:network_tool" right after).
    ctl select 1 >/dev/null
}

# AL1: the tool held, a stone in the off hand: the clicked face is painted.
al_hands minecraft:stone
ctl command "execute in minecraft:the_end run tp @s 41.5 100 331.5" >/dev/null
ctl wait 2
ctl interact 41 100 330 up
ctl wait 2
[ "$(block_name 41 100 330)" = "sfm:fancy_cable_facade" ] || fail "the network tool did not paint: $(block_name 41 100 330)"
facade_show 41 100 330
expect_facade "state=minecraft:stone"
expect_facade "wraps=sfm:fancy_cable"
expect_facade "direction=up"
# The painted facade still carries the manager's move of 5 diamonds.
al_reset
al_arm
ctl wait 25
al_idle
echo "  painted cable: source $(count 42 100 330 minecraft:diamond), destination $(count 39 100 330 minecraft:diamond)"
[ "$(count 39 100 330 minecraft:diamond)" = 5 ] || fail "the painted facade did not carry the move"
[ "$(count 42 100 330 minecraft:diamond)" = 0 ] || fail "the painted facade left diamonds in the source"

# The visual record: the painted facade from a clear viewpoint (it renders its
# cable's model; the painted overlay is a client surface this pin lacks).
ctl command "execute in minecraft:the_end run tp @s 38.5 100 330.5" >/dev/null
ctl look-at-block 41 100 330 >/dev/null 2>&1 || true
ctl wait 3
ctl screenshot "$SHOT_DIR/network-tool.png" >/dev/null

# AL2: a stick in the off hand names no block: the same click changes nothing.
al_hands minecraft:stick
ctl command "execute in minecraft:the_end run tp @s 43.5 100 331.5" >/dev/null
ctl wait 2
ctl interact 43 100 330 up
ctl wait 2
[ "$(block_name 43 100 330)" = "sfm:fancy_cable" ] || fail "a non-block paint changed the cable: $(block_name 43 100 330)"
facade_show 43 100 330
expect_facade "state=none"

# AL3: an empty off hand clears the facade back to the cable (clicked from the
# south face, which no earlier click could have left a predicted block on).
al_hands air
ctl command "execute in minecraft:the_end run tp @s 41.5 100 331.5" >/dev/null
ctl wait 2
ctl interact 41 100 330 south
ctl wait 2
[ "$(block_name 41 100 330)" = "sfm:fancy_cable" ] || fail "the empty-hand click did not clear: $(block_name 41 100 330)"
facade_show 41 100 330
expect_facade "state=none"

# AL4: upstream's arrangement - the tool in the off hand, the paint in the main
# one; an empty main hand is the clear. The client predicts the stone's
# placement on the clicked face (it cannot see the off-hand tool), so each
# click uses a face no earlier one could have predicted a block onto.
ctl command "item replace entity @s hotbar.1 with minecraft:stone" >/dev/null
ctl select 2
ctl command "item replace entity @s weapon.offhand with sfm:network_tool" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 41.5 100 328.5" >/dev/null
ctl wait 2
ctl interact 41 100 330 north
ctl wait 2
[ "$(block_name 41 100 330)" = "sfm:fancy_cable_facade" ] || fail "the off-hand tool did not paint: $(block_name 41 100 330)"
ctl command "item replace entity @s hotbar.1 with air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 41.5 100 331.5" >/dev/null
ctl wait 2
ctl interact 41 100 330 south
ctl wait 2
[ "$(block_name 41 100 330)" = "sfm:fancy_cable" ] || fail "the off-hand tool with an empty main hand did not clear: $(block_name 41 100 330)"

echo "== AM: the network tool's carried recipe crafts in a real table =="
# The jar's data/sfm/recipe/network_tool.json: " LC" / " SP" / "S  " with
# #minecraft:signs, a redstone lamp, a heavy weighted pressure plate and 2 iron
# ingots, yielding 1 sfm:network_tool. The AE crafting table is reused (its
# block entity is still there); the grid is 100..108, the result slot 200.
ctl command "execute in minecraft:the_end run tp @s 2.5 100 200.5" >/dev/null
ctl wait 4
ctl command "gamemode creative @s" >/dev/null
ctl look-at-block 4 100 200 >/dev/null 2>&1 || true
ctl interact 4 100 200 >/dev/null
ctl wait 5
ctl screen | jq -e '.slots' >/dev/null || fail "the crafting table did not open for the network tool"
fresh
put minecraft:oak_sign 102
put minecraft:redstone_lamp 101
put minecraft:iron_ingot 104 106
put minecraft:heavy_weighted_pressure_plate 105

RESULT=$(ctl screen | jq -c '[.slots[] | select(.slot == 200)][0]')
echo "  result slot: $RESULT"
[ "$(jq -c -S . <<<"$RESULT")" = '{"count":1,"item":"sfm:network_tool","slot":200}' ] || fail "the network tool recipe did not produce its exact slot: $RESULT"

# The frame is taken before the take, with the result in the slot.
ctl screenshot "$SHOT_DIR/network-tool-craft.png" >/dev/null
take sfm:network_tool 1
[ "$(inventory_count minecraft:oak_sign)" = 0 ] || fail "the sign was not consumed"
[ "$(inventory_count minecraft:redstone_lamp)" = 0 ] || fail "the redstone lamp was not consumed"
[ "$(inventory_count minecraft:iron_ingot)" = 0 ] || fail "the iron ingots were not consumed"
[ "$(inventory_count minecraft:heavy_weighted_pressure_plate)" = 0 ] || fail "the pressure plate was not consumed"

# The advancement is carried and loads. Crafting the tool grants it (the
# inventory_changed on the redstone lamp + recipe_unlocked), so the first grant
# says "already have it"; a revoke, a grant and a revoke is the round trip, and
# an unknown id is refused (the differential).
ADV=sfm:recipes/misc/network_tool
GRANT=$(ctl command "advancement grant @s only $ADV" | jq -r '.chat | join(" ")')
echo "  advancement grant: $GRANT"
case "$GRANT" in
    *"Unknown advancement"*|*"Can't find element"*) fail "the carried advancement did not load: $GRANT" ;;
    *"Granted the advancement"*) ;;
    *"already have it"*) echo "  (the craft itself granted it)" ;;
    *) fail "no grant reply: $GRANT" ;;
esac
REVOKE=$(ctl command "advancement revoke @s only $ADV" | jq -r '.chat | join(" ")')
echo "  advancement revoke: $REVOKE"
case "$REVOKE" in
    *"Revoked the advancement"*) ;;
    *) fail "the revoke did not confirm: $REVOKE" ;;
esac
GRANT2=$(ctl command "advancement grant @s only $ADV" | jq -r '.chat | join(" ")')
case "$GRANT2" in
    *"Granted the advancement"*) ;;
    *) fail "the grant after the revoke did not confirm: $GRANT2" ;;
esac
ctl command "advancement revoke @s only $ADV" >/dev/null || true
UNKNOWN=$(ctl command "advancement grant @s only sfm:recipes/misc/no_such_recipe" | jq -r '.chat | join(" ")')
case "$UNKNOWN" in
    *"Unknown advancement"*|*"Can't find element"*) ;;
    *) fail "an unknown advancement id was accepted: $UNKNOWN" ;;
esac
ctl close >/dev/null 2>&1 || true

echo "== AN: the disk's carried recipe crafts in a real table =="
# The jar's data/sfm/recipe/disk.json: pbp/aRc/ede with 3 paper, green/red/blue
# dyes, a redstone block, a repeater and 2 redstone, yielding 1 sfm:disk. The
# AE crafting table is reused; the grid is 100..108, the result slot 200.
ctl command "execute in minecraft:the_end run tp @s 2.5 100 200.5" >/dev/null
ctl wait 4
ctl command "gamemode creative @s" >/dev/null
ctl look-at-block 4 100 200 >/dev/null 2>&1 || true
ctl interact 4 100 200 >/dev/null
ctl wait 5
ctl screen | jq -e '.slots' >/dev/null || fail "the crafting table did not open for the disk"
fresh
put minecraft:paper 100 102
put minecraft:green_dye 101
put minecraft:red_dye 103
put minecraft:redstone_block 104
put minecraft:blue_dye 105
put minecraft:redstone 106 108
put minecraft:repeater 107

RESULT=$(ctl screen | jq -c '[.slots[] | select(.slot == 200)][0]')
echo "  result slot: $RESULT"
[ "$(jq -c -S . <<<"$RESULT")" = '{"count":1,"item":"sfm:disk","slot":200}' ] || fail "the disk recipe did not produce its exact slot: $RESULT"

# The frame is taken before the take, with the result in the slot.
ctl screenshot "$SHOT_DIR/disk-craft.png" >/dev/null
take sfm:disk 1
[ "$(inventory_count minecraft:paper)" = 0 ] || fail "the paper was not consumed"
[ "$(inventory_count minecraft:green_dye)" = 0 ] || fail "the green dye was not consumed"
[ "$(inventory_count minecraft:red_dye)" = 0 ] || fail "the red dye was not consumed"
[ "$(inventory_count minecraft:blue_dye)" = 0 ] || fail "the blue dye was not consumed"
[ "$(inventory_count minecraft:redstone_block)" = 0 ] || fail "the redstone block was not consumed"
[ "$(inventory_count minecraft:redstone)" = 0 ] || fail "the redstone was not consumed"
[ "$(inventory_count minecraft:repeater)" = 0 ] || fail "the repeater was not consumed"

# The differential: one wrong ingredient (a black dye where the red one
# belongs) leaves the result slot empty.
fresh
put minecraft:paper 100 102
put minecraft:green_dye 101
put minecraft:black_dye 103
put minecraft:redstone_block 104
put minecraft:blue_dye 105
put minecraft:redstone 106 108
put minecraft:repeater 107
WRONG=$(ctl screen | jq -c '[.slots[] | select(.slot == 200)][0]')
echo "  wrong ingredient: $WRONG"
[ "$(jq -c -S . <<<"$WRONG")" = '{"item":null,"slot":200}' ] || fail "a wrong ingredient still produced a result: $WRONG"
# Empty the grid again (the wrong pattern's items back to the inventory).
for slot in $(ctl screen | jq -r '[.slots[] | select(.slot >= 100 and .slot <= 108) | select(.item) | .slot] | .[]'); do
    ctl click-slot "$slot" shift >/dev/null
    ctl wait 1
done

# The advancement is carried and loads. Crafting the disk grants it (the
# inventory_changed on redstone + recipe_unlocked), so the first grant says
# "already have it"; a revoke, a grant and a revoke is the round trip, and an
# unknown id is refused (the differential).
ADV=sfm:recipes/misc/disk
GRANT=$(ctl command "advancement grant @s only $ADV" | jq -r '.chat | join(" ")')
echo "  advancement grant: $GRANT"
case "$GRANT" in
    *"Unknown advancement"*|*"Can't find element"*) fail "the carried advancement did not load: $GRANT" ;;
    *"Granted the advancement"*) ;;
    *"already have it"*) echo "  (the craft itself granted it)" ;;
    *) fail "no grant reply: $GRANT" ;;
esac
REVOKE=$(ctl command "advancement revoke @s only $ADV" | jq -r '.chat | join(" ")')
echo "  advancement revoke: $REVOKE"
case "$REVOKE" in
    *"Revoked the advancement"*) ;;
    *) fail "the revoke did not confirm: $REVOKE" ;;
esac
GRANT2=$(ctl command "advancement grant @s only $ADV" | jq -r '.chat | join(" ")')
case "$GRANT2" in
    *"Granted the advancement"*) ;;
    *) fail "the grant after the revoke did not confirm: $GRANT2" ;;
esac
ctl command "advancement revoke @s only $ADV" >/dev/null || true
UNKNOWN=$(ctl command "advancement grant @s only sfm:recipes/misc/no_such_recipe" | jq -r '.chat | join(" ")')
case "$UNKNOWN" in
    *"Unknown advancement"*|*"Can't find element"*) ;;
    *) fail "an unknown advancement id was accepted: $UNKNOWN" ;;
esac
ctl close >/dev/null 2>&1 || true

echo "== AO: the printing press copies an enchanted book (xp_goop ink) =="
# Upstream's press has no menu: a click with a stack fills the first accepting
# slot (form, ink, paper), an empty-hand click takes the first occupied one out
# (paper, form, ink), and a piston head arriving above the block prints a
# carried sfm:printing_press recipe - the paper becomes a copy of the form's
# inner stack (same item, same components) and one ink is spent. The form of an
# item is made by /sfm form here: upstream drops items under a falling anvil, a
# hook this pin lacks.
press_read() { # read the press's three slots into PP_LINE
    say "sfm press 200 100 200"
    ctl wait 3 >/dev/null
    PP_LINE=$(ctl messages 8 | jq -r '.chat[]' | grep -m1 '^press pos=' || true)
    [ -n "$PP_LINE" ] || fail "no /sfm press reply"
    echo "  $PP_LINE"
}
press_expect() { # expect one key=value field
    case " $PP_LINE " in
        *" $1 "*) ;;
        *) fail "the press line has no '$1': $PP_LINE" ;;
    esac
}
press_put() { # click the press with one ITEM
    ctl command "item replace entity @s hotbar.0 with $1" >/dev/null
    ctl select 1
    ctl wait 2
    ctl interact 200 100 200 up
    ctl wait 3
}
press_form() { # wrap ITEM (a plain id) in a form and click it in
    ctl command "item replace entity @s hotbar.0 with air" >/dev/null
    ctl select 1
    ctl wait 2
    say "sfm form $1"
    ctl wait 3
    FORM_REPLY=$(ctl messages 8 | jq -r '.chat[]' | grep -m1 '^sfm: made a form' || true)
    [ -n "$FORM_REPLY" ] || fail "no /sfm form reply for $1"
    echo "  $FORM_REPLY"
    ctl interact 200 100 200 up
    ctl wait 3
}
press_out() { # empty-hand click: the taken item lands in the selected slot
    ctl command "item replace entity @s hotbar.8 with air" >/dev/null
    ctl select 9
    ctl wait 2
    ctl interact 200 100 200 up
    ctl wait 3
}
press_piston() {
    ctl command "execute in minecraft:the_end run setblock 201 102 200 minecraft:redstone_block" >/dev/null
    ctl wait 8
    ctl command "execute in minecraft:the_end run setblock 201 102 200 minecraft:air" >/dev/null
    ctl wait 5
}
press_held() { ctl command "data get entity @s SelectedItem" | jq -r '.chat | join(" ")'; }

# Teleport first (it loads the chunk), then a floor: the player at y=100 would
# otherwise fall into the void, and a fill in an unloaded chunk does nothing.
ctl command "execute in minecraft:the_end run tp @s 200.5 100 202.5" >/dev/null
ctl wait 10
ctl command "execute in minecraft:the_end run fill 197 99 197 203 99 203 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 200.5 100 202.5" >/dev/null
ctl wait 5
[ "$(block_name 200 99 200)" = "minecraft:stone" ] || fail "the press floor did not place: $(block_name 200 99 200)"
ctl command "execute in minecraft:the_end run setblock 200 100 200 sfm:printing_press" >/dev/null
ctl command "execute in minecraft:the_end run setblock 200 102 200 minecraft:piston[facing=down]" >/dev/null
ctl wait 3
[ "$(block_name 200 100 200)" = "sfm:printing_press" ] || fail "the printing press did not place: $(block_name 200 100 200)"
ctl look-at-block 200 100 200 >/dev/null 2>&1 || true
ctl wait 2

press_form minecraft:enchanted_book
case "$FORM_REPLY" in *minecraft:enchanted_book*) ;; *) fail "the form did not wrap an enchanted book: $FORM_REPLY" ;; esac
press_put sfm:xp_goop
press_put minecraft:book
press_read
press_expect "form=sfm:form#1"
press_expect "ink=sfm:xp_goop#1"
press_expect "paper=minecraft:book#1"
ctl screenshot "$SHOT_DIR/printing-press.png" >/dev/null
press_piston
press_read
press_expect "ink=none"
press_expect "paper=minecraft:enchanted_book#1"
press_out
COPIED=$(press_held)
echo "  copied: $COPIED"
case "$COPIED" in *minecraft:enchanted_book*) ;; *) fail "the print did not make an enchanted book: $COPIED" ;; esac
ctl command "item replace entity @s hotbar.8 with air" >/dev/null

# The differential: a form of another item matches no recipe, so the piston
# leaves the paper as it was (the same ink and paper, a wrong form).
press_out
press_form minecraft:diamond
press_put minecraft:black_dye
press_put minecraft:book
press_read
press_expect "ink=minecraft:black_dye#1"
press_expect "paper=minecraft:book#1"
press_piston
press_read
press_expect "paper=minecraft:book#1"
press_out
press_out
press_out

# The component copy: a form given directly (the console item command carries
# components) wraps an enchanted book with a marker; the copy keeps it.
ctl command "item replace entity @s hotbar.0 with sfm:form[minecraft:custom_data={FormReference:{id:\"minecraft:enchanted_book\",count:1,components:{\"minecraft:custom_data\":{PressBook:1b}}}}]" >/dev/null
ctl select 1
ctl wait 2
ctl interact 200 100 200 up
ctl wait 3
press_put sfm:xp_goop
press_put minecraft:book
press_read
press_expect "paper=minecraft:book#1"
press_piston
press_read
press_expect "paper=minecraft:enchanted_book#1"
press_out
MARKED=$(press_held)
echo "  marked copy: $MARKED"
case "$MARKED" in *PressBook*) ;; *) fail "the copy lost the form's component: $MARKED" ;; esac
press_out
ctl command "item replace entity @s hotbar.8 with air" >/dev/null

echo "== AP: a map copy and a written book copy (black dye ink) =="
press_form minecraft:filled_map
press_put minecraft:black_dye
press_put minecraft:map
press_read
press_expect "paper=minecraft:map#1"
press_piston
press_read
press_expect "ink=none"
press_expect "paper=minecraft:filled_map#1"
press_out
MAP=$(press_held)
echo "  map copy: $MAP"
case "$MAP" in *minecraft:filled_map*) ;; *) fail "the map copy is not a filled map: $MAP" ;; esac
ctl command "item replace entity @s hotbar.8 with air" >/dev/null
press_out

press_form minecraft:written_book
press_put minecraft:black_dye
press_put minecraft:book
press_read
press_expect "paper=minecraft:book#1"
press_piston
press_read
press_expect "paper=minecraft:written_book#1"
press_out
WRITTEN=$(press_held)
echo "  written book copy: $WRITTEN"
case "$WRITTEN" in *minecraft:written_book*) ;; *) fail "the written book copy is not a written book: $WRITTEN" ;; esac
ctl command "item replace entity @s hotbar.8 with air" >/dev/null

echo "== AQ: the press's and xp_goop's carried recipes craft in a real table =="
ctl command "execute in minecraft:the_end run tp @s 2.5 100 200.5" >/dev/null
ctl wait 4
ctl command "gamemode creative @s" >/dev/null
ctl look-at-block 4 100 200 >/dev/null 2>&1 || true
ctl interact 4 100 200 >/dev/null
ctl wait 5
ctl screen | jq -e '.slots' >/dev/null || fail "the crafting table did not open for the printing press"
fresh
put minecraft:light_weighted_pressure_plate 100 102
put minecraft:black_dye 101
put minecraft:stone 103 105
put minecraft:anvil 104
put minecraft:iron_bars 106 108
put minecraft:piston 107
RESULT=$(ctl screen | jq -c '[.slots[] | select(.slot == 200)][0]')
echo "  press result slot: $RESULT"
[ "$(jq -c -S . <<<"$RESULT")" = '{"count":1,"item":"sfm:printing_press","slot":200}' ] || fail "the printing press recipe did not produce its exact slot: $RESULT"
take sfm:printing_press 1

fresh
for slot in 100 101 102 103 104 105 106 107 108; do put sfm:xp_shard "$slot"; done
RESULT=$(ctl screen | jq -c '[.slots[] | select(.slot == 200)][0]')
echo "  xp_goop result slot: $RESULT"
[ "$(jq -c -S . <<<"$RESULT")" = '{"count":1,"item":"sfm:xp_goop","slot":200}' ] || fail "the xp_goop recipe did not produce its exact slot: $RESULT"
take sfm:xp_goop 1

for ADV in sfm:recipes/misc/printing_press sfm:recipes/misc/xp_goop; do
    GRANT=$(ctl command "advancement grant @s only $ADV" | jq -r '.chat | join(" ")')
    echo "  advancement grant $ADV: $GRANT"
    case "$GRANT" in
        *"Unknown advancement"*|*"Can't find element"*) fail "the carried advancement did not load: $GRANT" ;;
        *"Granted the advancement"*) ;;
        *"already have it"*) echo "  (the craft itself granted it)" ;;
        *) fail "no grant reply: $GRANT" ;;
    esac
    REVOKE=$(ctl command "advancement revoke @s only $ADV" | jq -r '.chat | join(" ")')
    case "$REVOKE" in
        *"Revoked the advancement"*) ;;
        *) fail "the revoke did not confirm: $REVOKE" ;;
    esac
    GRANT2=$(ctl command "advancement grant @s only $ADV" | jq -r '.chat | join(" ")')
    case "$GRANT2" in
        *"Granted the advancement"*) ;;
        *) fail "the grant after the revoke did not confirm: $GRANT2" ;;
    esac
    ctl command "advancement revoke @s only $ADV" >/dev/null || true
done
UNKNOWN=$(ctl command "advancement grant @s only sfm:recipes/misc/no_such_recipe" | jq -r '.chat | join(" ")')
case "$UNKNOWN" in
    *"Unknown advancement"*|*"Can't find element"*) ;;
    *) fail "an unknown advancement id was accepted: $UNKNOWN" ;;
esac
ctl close >/dev/null 2>&1 || true

echo "== AR: a broken press gives its contents back with it =="
# The press still holds the written book form. Break it in survival (the loot
# table drops it only there) and read what the drop carries.
# Stand beyond the pickup radius but inside the break reach so the drop stays
# on the ground, where it can be read directly.
ctl command "execute in minecraft:the_end run tp @s 200.5 100 203.5" >/dev/null
ctl wait 6
press_read
press_expect "form=sfm:form#1"
ctl command "execute in minecraft:the_end run fill 197 99 197 205 99 203 minecraft:stone" >/dev/null
ctl command "gamemode survival @s" >/dev/null
# Empty the inventory so the dropped press is the only press item; keep only
# the pickaxe.
ctl command "clear @s" >/dev/null || true
ctl wait 1
ctl command "give @s minecraft:diamond_pickaxe 1" >/dev/null
ctl wait 2
ctl select minecraft:diamond_pickaxe >/dev/null
ctl wait 2
ctl command "execute in minecraft:the_end run kill @e[type=item]" >/dev/null || true
ctl wait 1
ctl break 200 100 200 --timeout 60
ctl wait 4
[ "$(block_name 200 100 200)" = "minecraft:air" ] || fail "the press did not break"
# Read the dropped press from the ground item entity, or from the inventory's
# NBT path once collected if it was picked up instead.
GROUND=$(ctl command 'data get entity @e[type=item,nbt={Item:{id:"sfm:printing_press"}},limit=1,sort=nearest] Item' | jq -r '.chat | join(" ")')
echo "  ground press: $GROUND"
ctl command "gamemode creative @s" >/dev/null
ctl collect 8 >/dev/null || true
ctl wait 4
if printf '%s' "$GROUND" | grep -q 'block_entity_data'; then
    DROP="$GROUND"
else
    DROP=$(ctl command 'data get entity @s Inventory[{id:"sfm:printing_press"}].components' | jq -r '.chat | join(" ")')
    echo "  inventory press: $DROP"
fi
echo "  dropped press components: $DROP"
case "$DROP" in *block_entity_data*) ;; *) fail "the broken press did not carry its contents: $DROP" ;; esac
case "$DROP" in *FormReference*written_book*) ;; *) fail "the broken press lost its written book form: $DROP" ;; esac
[ "$(inventory_count sfm:printing_press)" -ge 1 ] || fail "the dropped press was not picked up"
ctl command "execute in minecraft:the_end run setblock 200 99 204 minecraft:stone" >/dev/null
ctl select sfm:printing_press >/dev/null
ctl command "execute in minecraft:the_end run tp @s 200.5 100 205.5" >/dev/null
ctl look-at-block 200 99 204 >/dev/null 2>&1 || true
ctl wait 3
ctl interact 200 99 204 up
ctl wait 3
[ "$(block_name 200 100 204)" = "sfm:printing_press" ] || fail "the press did not place back: $(block_name 200 100 204)"
say "sfm press 200 100 204"
ctl wait 3 >/dev/null
RESTORED=$(ctl messages 8 | jq -r '.chat[]' | grep -m1 '^press pos=' || true)
echo "  restored: $RESTORED"
case "$RESTORED" in *"form=sfm:form#1"*) ;; *) fail "the placed press lost its contents: $RESTORED" ;; esac

echo "== AS: the press copies a program disk onto another disk =="
# The jar's program_copy: form sfm:disk, ink #c:dyes/black, paper sfm:disk.
# The form wraps the *held* program disk (the /sfm form stand-in keeps the
# stack's components), so the printed disk carries the program; a written book
# form with the same ink and a disk paper matches nothing (the differential).
ctl command "execute in minecraft:the_end run setblock 200 100 200 sfm:printing_press" >/dev/null
ctl wait 3
[ "$(block_name 200 100 200)" = "sfm:printing_press" ] || fail "the press did not place again: $(block_name 200 100 200)"
ctl command "execute in minecraft:the_end run tp @s 200.5 100 202.5" >/dev/null
ctl wait 6
ctl command "gamemode creative @s" >/dev/null
ctl look-at-block 200 100 200 >/dev/null 2>&1 || true
# The source disk: a manager beside the press takes it, a program is written,
# and the disk leaves with the program (phase L's round trip).
block_at 202 200 sfm:manager
ctl wait 3
fresh
ctl command "item replace entity @s hotbar.0 with sfm:disk" >/dev/null
ctl select 1
ctl wait 2
ctl interact 202 100 200
ctl wait 3
say "sfm program 202 100 200 NAME \"copy\";EVERY 20 TICKS DO;INPUT FROM a;OUTPUT TO b;END"
ctl wait 3
show 202 100 200
expect_show "state=running"
expect_show "triggers=1"
ctl command "item replace entity @s hotbar.7 with air" >/dev/null
ctl select 8
ctl wait 2
ctl interact 202 100 200
ctl wait 3
[ "$(inventory_count sfm:disk)" = 1 ] || fail "the program disk did not come back"

ctl select sfm:disk
ctl wait 2
say "sfm form sfm:disk"
ctl wait 3
FORM_REPLY=$(ctl messages 8 | jq -r '.chat[]' | grep -m1 '^sfm: made a form' || true)
[ -n "$FORM_REPLY" ] || fail "no /sfm form reply for the program disk"
echo "  $FORM_REPLY"
ctl select sfm:form
ctl wait 2
ctl interact 200 100 200 up
ctl wait 3
press_put minecraft:black_dye
press_put sfm:disk
press_read
press_expect "form=sfm:form#1"
press_expect "ink=minecraft:black_dye#1"
press_expect "paper=sfm:disk#1"
ctl screenshot "$SHOT_DIR/program-copy.png" >/dev/null
press_piston
press_read
press_expect "ink=none"
press_expect "paper=sfm:disk#1"
press_out
COPIED=$(press_held)
echo "  copied: $COPIED"
case "$COPIED" in *sfm:disk*) ;; *) fail "the press left no disk: $COPIED" ;; esac
# The copied disk runs the program on a second manager.
block_at 202 202 sfm:manager
ctl wait 3
ctl interact 202 100 202
ctl wait 3
show 202 100 202
expect_show "state=running"
expect_show "triggers=1"
# Take it back out for the reset below.
ctl command "item replace entity @s hotbar.7 with air" >/dev/null
ctl select 8
ctl wait 2
ctl interact 202 100 202
ctl wait 3

echo "== AT: the disk reset turns disks into empty ones =="
# The jar's data/minecraft/recipe/disk_reset.json is a special crafting recipe
# (upstream's DiskResetRecipe extends CustomRecipe): a grid of disks yields that
# many empty disks. The program disk that just ran on the manager resets to an
# empty one, so the same manager reads no_program afterwards (the differential
# is the running read above).
ctl command "execute in minecraft:the_end run tp @s 2.5 100 200.5" >/dev/null
ctl wait 4
ctl look-at-block 4 100 200 >/dev/null 2>&1 || true
ctl interact 4 100 200
ctl wait 5
ctl screen | jq -e '.slots' >/dev/null || fail "the crafting table did not open for the disk reset"
FROM=$(slot_of sfm:disk)
[ -n "$FROM" ] || fail "missing the program disk in the inventory"
ctl click-slot "$FROM" >/dev/null
ctl wait 1
ctl click-slot 100 right >/dev/null
ctl wait 1
ctl click-slot "$FROM" >/dev/null
ctl wait 1
RESET=$(ctl screen | jq -c '[.slots[] | select(.slot == 200)][0]')
echo "  disk reset: $RESET"
[ "$(jq -c -S . <<<"$RESET")" = '{"count":1,"item":"sfm:disk","slot":200}' ] || fail "the disk reset did not produce a disk: $RESET"
take sfm:disk 1
ctl close >/dev/null 2>&1 || true
ctl command "execute in minecraft:the_end run tp @s 200.5 100 202.5" >/dev/null
ctl wait 6
ctl select sfm:disk
ctl wait 2
ctl interact 202 100 202
ctl wait 3
show 202 100 202
expect_show "state=no_program"
# Take it back out: the AU differential inserts its own disk into the same manager.
ctl command "item replace entity @s hotbar.7 with air" >/dev/null
ctl select 8
ctl wait 2
ctl interact 202 100 202
ctl wait 3
ctl command "execute in minecraft:the_end run tp @s 2.5 100 200.5" >/dev/null
ctl wait 4
ctl interact 4 100 200
ctl wait 5
fresh
put sfm:disk 100 101
TWO=$(ctl screen | jq -c '[.slots[] | select(.slot == 200)][0]')
echo "  two disks: $TWO"
[ "$(jq -c -S . <<<"$TWO")" = '{"count":2,"item":"sfm:disk","slot":200}' ] || fail "two disks did not reset to two: $TWO"
take sfm:disk 2
fresh
put sfm:disk 100
put minecraft:diamond 101
FOREIGN=$(ctl screen | jq -c '[.slots[] | select(.slot == 200)][0]')
echo "  disk + diamond: $FOREIGN"
[ "$(jq -c -S . <<<"$FOREIGN")" = '{"item":null,"slot":200}' ] || fail "a foreign item still reset the disks: $FOREIGN"
ctl close >/dev/null 2>&1 || true

echo "== AU: a written book form leaves a paper disk untouched (differential) =="
ctl command "execute in minecraft:the_end run tp @s 200.5 100 202.5" >/dev/null
ctl wait 6
press_out
press_form minecraft:written_book
press_put minecraft:black_dye
press_put sfm:disk
press_read
press_expect "ink=minecraft:black_dye#1"
press_expect "paper=sfm:disk#1"
press_piston
press_read
press_expect "ink=minecraft:black_dye#1"
press_expect "paper=sfm:disk#1"
press_out
UNTOUCHED=$(press_held)
echo "  untouched: $UNTOUCHED"
ctl interact 202 100 202
ctl wait 3
show 202 100 202
expect_show "state=no_program"

echo "== AV: the tunnelled manager is a manager and a tunnel =="
# A fresh row: the tunnelled manager at 2,100,358, a cable reaching chest b at
# 4,100,360, and the labelled source chest a at 4,100,358.
ctl command "execute in minecraft:the_end run fill -2 99 356 16 99 372 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill -2 100 356 16 108 372 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 2.5 100 366.5" >/dev/null
ctl wait 4
block_at 2 358 sfm:tunnelled_manager
block_at 3 358 sfm:cable
block_at 4 358 minecraft:chest
block_at 3 359 sfm:cable
block_at 3 360 sfm:cable
block_at 4 360 minecraft:chest
# The tunnel rig is its own manager, so it must touch the network too: a cable
# line south from 3,360 to 2,363, then the tunnelled manager at 2,364.
block_at 3 361 sfm:cable
block_at 3 362 sfm:cable
block_at 3 363 sfm:cable
block_at 2 363 sfm:cable
block_at 2 364 sfm:tunnelled_manager
block_at 3 364 minecraft:chest
block_at 1 364 minecraft:chest
ctl wait 4
[ "$(block_name 2 100 358)" = "sfm:tunnelled_manager" ] || fail "the tunnelled manager did not place"
say "sfm label 2 100 358 4 100 358 ta"
ctl wait 2 >/dev/null
say "sfm label 2 100 358 4 100 360 tb"
ctl wait 2 >/dev/null
say "sfm program 2 100 358 NAME \"t\";EVERY 20 TICKS DO;INPUT FROM ta;OUTPUT TO tb;END"
ctl wait 3 >/dev/null
say "sfm tick 2 100 358 0"
ctl wait 1 >/dev/null
show 2 100 358
expect_show "state=running"
expect_show "triggers=1"
ctl container 4 100 358 minecraft:diamond 5 >/dev/null
ctl wait 30 >/dev/null
echo "  ta: $(count 4 100 358 minecraft:diamond), tb: $(count 4 100 360 minecraft:diamond)"
[ "$(count 4 100 358 minecraft:diamond)" = 0 ] || fail "the source chest still holds diamonds"
[ "$(count 4 100 360 minecraft:diamond)" = 5 ] || fail "the destination chest holds $(count 4 100 360 minecraft:diamond) diamonds, expected 5"

# The pass-through: a capability asked on one face is the block on the opposite
# side's (upstream's createCapabilityProxy). A chest east of the manager is read
# through its WEST face; a plain manager in its place has no face capability.
say "sfm label 2 100 358 2 100 364 tm"
ctl wait 2 >/dev/null
ctl container 3 100 364 minecraft:emerald 4 >/dev/null
ctl wait 3 >/dev/null
say "sfm program 2 100 358 NAME \"tun\";EVERY 20 TICKS DO;INPUT FROM tm WEST SIDE;OUTPUT TO tb;END"
ctl wait 3 >/dev/null
say "sfm tick 2 100 358 0"
ctl wait 30 >/dev/null
echo "  tunnel: east $(count 3 100 364 minecraft:emerald), west $(count 1 100 364 minecraft:emerald), b $(count 4 100 360 minecraft:emerald)"
[ "$(count 3 100 364 minecraft:emerald)" = 0 ] || fail "the tunnelled manager did not pass the east chest through its west side"
[ "$(count 1 100 364 minecraft:emerald)" = 0 ] || fail "the west chest was read instead of the east one"
[ "$(count 4 100 360 minecraft:emerald)" = 4 ] || fail "the destination did not take the tunnelled emeralds"
block_at 2 364 sfm:manager
ctl wait 3
say "sfm label 2 100 358 2 100 364 tm"
ctl wait 2 >/dev/null
ctl container 3 100 364 minecraft:emerald 4 >/dev/null
ctl wait 3 >/dev/null
say "sfm program 2 100 358 NAME \"plain\";EVERY 20 TICKS DO;INPUT FROM tm WEST SIDE;OUTPUT TO tb;END"
ctl wait 3 >/dev/null
say "sfm tick 2 100 358 0"
ctl wait 30 >/dev/null
echo "  plain manager: east $(count 3 100 364 minecraft:emerald), b $(count 4 100 360 minecraft:emerald)"
[ "$(count 3 100 364 minecraft:emerald)" = 4 ] || fail "the plain manager moved the east chest"
[ "$(count 4 100 360 minecraft:emerald)" = 4 ] || fail "the plain manager added emeralds"

echo "== AV2: the tunnelled manager's carried recipes craft in a real table =="
ctl command "execute in minecraft:the_end run tp @s 2.5 100 200.5" >/dev/null
ctl wait 4
block_at 4 200 minecraft:air
block_at 4 200 minecraft:crafting_table
ctl wait 3
ctl look-at-block 4 100 200 >/dev/null 2>&1 || true
ctl interact 4 100 200 >/dev/null
ctl wait 5
ctl screen | jq -e '.slots' >/dev/null || fail "the crafting table did not open for the tunnelled manager recipes"
# sfm:tunnelled_manager <- 6 fences around 1 manager (the jar's A A/ABA/A A)
fresh; put minecraft:oak_fence 100 102 103 105 106 108; put sfm:manager 104
ctl screenshot "$SHOT_DIR/tunnelled-manager-craft.png" >/dev/null
take sfm:tunnelled_manager 1
# sfm:tunnelled_manager <- the ring (the jar's minecraft:tunnelled_manager_horizontal)
fresh; put minecraft:oak_fence 100 101 102 106 107 108; put sfm:manager 104; take sfm:tunnelled_manager 1
# sfm:manager <- 1 tunnelled manager (the jar's uncraft_tunnelled_manager, shapeless)
fresh; put sfm:tunnelled_manager 100; take sfm:manager 1
ctl close >/dev/null 2>&1 || true

echo "== AV3: the tunnelled manager's carried advancements load =="
for ADV in \
    sfm:recipes/misc/tunnelled_manager sfm:recipes/misc/tunnelled_manager_horizontal \
    sfm:recipes/misc/uncraft_tunnelled_manager; do
    GRANT=$(ctl command "advancement grant @s only $ADV" | jq -r '.chat | join(" ")')
    echo "  $ADV grant: $GRANT"
    case "$GRANT" in
        *"Unknown advancement"*|*"Can't find element"*) fail "the carried advancement $ADV did not load: $GRANT" ;;
        *"Granted the advancement"*|*"already have it"*) ;;
        *) fail "no grant reply for $ADV: $GRANT" ;;
    esac
    REVOKE=$(ctl command "advancement revoke @s only $ADV" | jq -r '.chat | join(" ")')
    case "$REVOKE" in
        *"Revoked the advancement"*) ;;
        *) fail "the revoke of $ADV did not confirm: $REVOKE" ;;
    esac
    AGAIN=$(ctl command "advancement grant @s only $ADV" | jq -r '.chat | join(" ")')
    case "$AGAIN" in
        *"Granted the advancement"*) ;;
        *) fail "the re-grant of $ADV did not confirm: $AGAIN" ;;
    esac
done
UNKNOWN=$(ctl command "advancement grant @s only sfm:recipes/misc/no_such_recipe" | jq -r '.chat | join(" ")')
case "$UNKNOWN" in
    *"Unknown advancement"*|*"Can't find element"*) ;;
    *) fail "an unknown advancement was not refused: $UNKNOWN" ;;
esac

echo "== AW: the label gun reset turns guns into fresh ones =="
# Seed one label gun with the manager's label table, the pull mode and the
# contiguous modifier, so the craft must clear all four pieces of state.
ctl command "execute in minecraft:the_end run tp @s 3.5 100 1.5" >/dev/null
ctl wait 4
ctl command "clear @s" >/dev/null
ctl wait 1
# A fresh chest so the toggle always puts g on it.
ctl command "execute in minecraft:the_end run setblock 5 100 1 minecraft:chest" >/dev/null
# Put the gun in hotbar slot 2: the gun helpers read the selected stack there.
ctl command "item replace entity @s hotbar.1 with sfm:labelgun" >/dev/null
ctl select 2
ctl wait 2
[ "$(ctl select 2 | jq -r '.held.item // empty')" = "sfm:labelgun" ] || fail "the seeded label gun did not arrive"
say "sfm gun g"
ctl wait 2
ctl interact 5 100 1
ctl wait 3
say "sfm gun mode pull"
ctl wait 2
say "sfm gun contiguous on"
ctl wait 2
expect_gun 'Labels:{g:["5, 100, 1"]}'
expect_gun 'ActiveLabel:"g"'
expect_gun 'Mode:"pull"'
expect_gun 'Contiguous:1'
[ "$(gun_rows g)" -ge 1 ] || fail "the seeded gun has no labels: $(gun_table)"
echo "  seeded gun: $(gun_json)"
ctl command "execute in minecraft:the_end run tp @s 2.5 100 200.5" >/dev/null
ctl wait 4
ctl look-at-block 4 100 200 >/dev/null 2>&1 || true
ctl interact 4 100 200 >/dev/null
ctl wait 5
ctl screen | jq -e '.slots' >/dev/null || fail "the crafting table did not open for the label gun reset"
FROM=$(slot_of sfm:labelgun)
[ -n "$FROM" ] || fail "missing the seeded label gun in the inventory"
ctl click-slot "$FROM" >/dev/null
ctl wait 1
ctl click-slot 100 right >/dev/null
ctl wait 1
RESET=$(ctl screen | jq -c '[.slots[] | select(.slot == 200)][0]')
echo "  label gun reset: $RESET"
[ "$(jq -c -S . <<<"$RESET")" = '{"count":1,"item":"sfm:labelgun","slot":200}' ] || fail "the label gun reset did not produce a gun: $RESET"
ctl screenshot "$SHOT_DIR/label-gun-reset.png" >/dev/null
take sfm:labelgun 1
ctl close >/dev/null 2>&1 || true
ctl select sfm:labelgun >/dev/null
ctl wait 2
RESET_GUN=$(ctl select sfm:labelgun | jq -r '.held.components // ""')
echo "  crafted gun components: $RESET_GUN"
case "$RESET_GUN" in
    *'Labels:'*|*'Mode:'*|*'Contiguous:'*|*'ActiveLabel:'*) fail "the crafted gun kept its state: $RESET_GUN" ;;
esac
say "sfm gun"
ctl wait 2
GUN_READ=$(ctl messages 12 | jq -r '.chat[]' | grep 'label gun: active label' | tail -n 1 || true)
echo "  crafted gun readout: $GUN_READ"
[ "$GUN_READ" = 'label gun: active label "" mode=toggle contiguous=off labels=0' ] || fail "the crafted gun did not reset to defaults: $GUN_READ"
ctl command "execute in minecraft:the_end run tp @s 2.5 100 200.5" >/dev/null
ctl wait 4
ctl look-at-block 4 100 200 >/dev/null 2>&1 || true
ctl interact 4 100 200 >/dev/null
ctl wait 5
ctl screen | jq -e '.slots' >/dev/null || fail "the crafting table did not open for the two-gun reset"
fresh; put sfm:labelgun 100 101; take sfm:labelgun 2
fresh; put sfm:labelgun 100; put minecraft:diamond 101
FOREIGN=$(ctl screen | jq -c '[.slots[] | select(.slot == 200)][0]')
echo "  gun + diamond: $FOREIGN"
[ "$(jq -c -S . <<<"$FOREIGN")" = '{"item":null,"slot":200}' ] || fail "a diamond beside a gun produced a result: $FOREIGN"
fresh; put sfm:disk 100; put sfm:labelgun 101
CROSS=$(ctl screen | jq -c '[.slots[] | select(.slot == 200)][0]')
echo "  disk + gun: $CROSS"
[ "$(jq -c -S . <<<"$CROSS")" = '{"item":null,"slot":200}' ] || fail "the disk reset mixed with a gun: $CROSS"
ctl close >/dev/null 2>&1 || true

echo "PASS: the manager ran EVERY 20 TICKS DO INPUT FROM a OUTPUT TO b and moved 5 diamonds; a label with no cable moved nothing; EVERY 40 TICKS did nothing at 25 ticks and fired by 50; INPUT 3 moved exactly 3 of 5; FORGET moved nothing; an unreadable program reported its line; the program and labels survived a relaunch; EACH gave every block its own tracker; a disk carried the program across a manager break (and a disk-less break gave none) and survived a relaunch; the label gun's label reached the manager; its pull/clear/pick/toggle modes and the contiguous modifier behaved; EMPTY SLOTS IN filled a different destination slot while the plain output stacked onto the occupied one; SLOTS ranges read and wrote only the named slots; ROUND ROBIN alternated between two targets while the plain output filled the first one twice; IF/THEN/ELSE sent the items to THEN while the condition held, to ELSE once it was emptied, and to ELSE for a comparison that is false at the count; a quoted regex pattern moved both ingot kinds where the unquoted exact id moved one (the HAS condition followed the same pattern); and a redstone pulse ran the pulse trigger once per rising edge (not again while the signal stayed on) on the powered manager only (the twin ran only when it was powered), while IF REDSTONE > 0 took THEN powered and ELSE unpowered, with > 15 false at 15; and WITH clauses filtered by item tags (the #tag shorthand moved only the planks, WITHOUT moved the log and stone, a composed AND/OR/NOT clause moved only the log, a single star matched one path element where a double star took the rest, and a HAS condition with WITH took THEN on planks, ELSE on a > 2 comparison and ELSE for a logs chest under the planks tag); and the comma-separated resource-limit list gave each entry its own quantity (3 stone + 4 dirt where the comma-less form shared 3), its own WITH clause (the logs entry took the log while the stone entry took the stone, and one WITH alone took no stone), and EXCEPT applied to every entry (the dirt entry moved nothing while stone and gold did); and the EVERY interval grammar read its offset and clock (EVERY 100 +40 TICKS fired on residue 40 by tick 50 where the plain timer had not moved yet, and a GLOBAL twin ignored the manager-tick set that fired its LOCAL twin, then fired on the game-time schedule; and FORGET <labels> forgot only the named source blocks (the gold moved while the diamonds stayed, the plain FORGET moved nothing and no FORGET moved both); and a HAS resource disjunction counted every named id (2 stone + 2 dirt took THEN at >= 4 where stone alone took ELSE); and LEFT/RIGHT/FRONT/BACK resolved through the target's facing (each read the furnace's fuel side, TOP its input and not the fuel, a chest's FRONT moved its diamonds, and a brewing stand with no facing moved nothing by FRONT while the plain form read it); and a fluid resource moved a bucket of water out of a cauldron into another (the item form moved nothing, and 500 mB moved exactly one whole level); and the water tank kept its own in_water state from the water beside it, answered the fluid capability on every side (six more tank slots in /sfm show), filled a cauldron twice without ever draining, gave nothing when inactive, refused a fill, moved nothing in the item form, and dropped itself when broken; and the water tank's carried recipe crafted 1 sfm:water_tank in a real table, the take emptied the grid of ingredients (the two buckets' empty-bucket remainders aside), and the carried advancement loaded (granted by id, revoked, an unknown id refused); and every one of the six cable variants (cable, fancy, tough, tough fancy, tunnelled, tunnelled fancy) carried the manager's move of 5 diamonds where a non-cable in the cable's place moved nothing; and every cable block placed, read back and dropped itself when broken; and the cable family's twelve carried recipes each crafted their declared result in a real table with the grid emptied, and their thirteen advancements each loaded and granted; and a tunnelled cable passed a chest's items through from the opposite side where a plain cable in its place reached nothing; and a stone facade applied to a fancy cable made it sfm:fancy_cable_facade with the painted state stored and the manager's 5 diamonds still moving through it, a glass facade read translucent, a clear gave the cable back (still moving) where a non-cable moved nothing, and painting another cable changed the world block under the kept facade, and a tunnelled cable's facade proxied a chest's items like the cable did; and the buffer held one resource kind at a time (5 diamonds moved out to a chest and a second firing planned nothing, 1000 mB of water filled a cauldron, an item program on a water buffer moved nothing while the drained buffer moved a seeded item, a plain cable in its place held nothing, and the buffer item placed the block whose loot table dropped it); and the network tool painted a cable's facade from the off-hand stone (the clicked face saved as its direction) with the manager still moving through it, ignored a stick as a paint, cleared the facade with an empty off hand, and painted and cleared from the off hand (upstream's arrangement) too; and the network tool's carried recipe crafted exactly 1 sfm:network_tool from the jar's sign/lamp/plate/2-ingot pattern with every ingredient consumed, and its carried advancement loaded (granted by id, revoked, re-granted, an unknown id refused); and the disk's carried recipe crafted exactly 1 sfm:disk from the jar's paper/dye/redstone-block/repeater/redstone pattern with every ingredient consumed, a wrong dye left the result slot empty, and its carried advancement loaded (granted by id, revoked, re-granted, an unknown id refused); and the printing press copied an enchanted book through its clicked-in form/ink/paper slots on a piston press, the copy keeping the enchantment, a map copy and a written book copy ran on black dye, a wrong form left the paper untouched (the differential), the press's and xp_goop's carried recipes crafted in a real table with their advancements loading, and a broken press carried its contents back on its dropped item and restored them when placed again; and the press copied a program disk (the form wrapped the held disk, black dye as its ink) so the printed disk ran the same program on a second manager, while a written book form with the same ink left a disk paper untouched (no ink spent, the differential) and that disk left the manager at no_program; and the disk reset turned a program disk into an empty one (the manager that ran it read no_program), two disks into two, and a foreign item into nothing; and the tunnelled manager ran a manager's program (state=running triggers=1) and moved 5 diamonds from a source chest to a destination one while passing a chest through from its opposite side (a plain manager in its place moved nothing), and its three carried recipes (the cross, the ring and the uncraft) crafted in a real table with their advancements loading; and the label gun reset turned a labelled gun in the pull mode with contiguous on into a fresh gun with no labels or modifiers, two guns into two, and a grid with a diamond or a disk beside a gun into nothing"
