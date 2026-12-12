# 6502projs

Projects for the MOS 6502: assembly sources, plus a zero-install runner that
assembles them and lets you play — no toolchain to set up.

Everything here targets the **6502asm.com / easy6502** environment (the same one
the classic browser snake demos used): a 32×32 colour screen, a random-byte
register, and a last-key register.

## Layout

```
game/   6502 assembly sources
run/    runner: build.py, run.sh (Linux/macOS), run.bat (Windows),
        bundled assembler+simulator
```

## Projects

| file | what |
| --- | --- |
| `game/snake6502.asm` | Snake. `WASD` steer, `B` turbo, any key starts. |
| `game/snake6502_auto.asm` | The same game plus an autopilot. `P` toggles it (cyan corner lamp = on), `WASD` takes over. |
| `game/autopilot_module.asm` | The autopilot on its own, as a drop-in module — not standalone, it needs the game's `define`s. Merged into `snake6502_auto.asm`. |

The autopilot covers the 30×30 playfield with one Hamiltonian cycle so following
it can never trap the snake, then takes shortcuts toward the apple whenever that
doesn't cut into its own tail. It steers by writing `W/A/S/D` into `$FF`, so the
manual game code is untouched — the module only needs two hooks:

```asm
loop:
  jsr autopilot        ; before jsr readKey
  ...
delay:
  jsr apPoll           ; before jsr readKey
```

## Requirements

- `python3`
- Google Chrome or Chromium (`--headless --screenshot`); on Windows, Edge works too
- `bash` (Linux/macOS only — Windows uses `cmd` via `run.bat`)

## Run

### Linux / macOS

```bash
cd run

# assemble + run headlessly, write a screenshot
./run.sh ../game/snake6502_auto.asm

# open it in your browser and play it (no demo keys injected)
./run.sh --live ../game/snake6502_auto.asm
```

### Windows

```bat
cd run

:: assemble + run headlessly, write a screenshot
run.bat ..\game\snake6502_auto.asm

:: open it in your browser and play it (no demo keys injected)
run.bat --live ..\game\snake6502_auto.asm
```

`run.bat` probes for Python as `py -3`, then `python3`, then `python`, and finds
Chrome or Edge in the usual install paths. Quote the keys argument — cmd splits
an unquoted one on commas (PowerShell drops the quotes you type):

```bat
run.bat ..\game\snake6502.asm "[[1600,13],[2600,119],[5000,97]]" 14000
```

Both runners print the path of the screenshot they wrote. Full form:

```bash
./run.sh <file.asm> ['[[ms,keycode],...]'] [virtual-time-budget-ms]
```
```bat
run.bat <file.asm> ["[[ms,keycode],...]"] [virtual-time-budget-ms]
```

Keycodes for the scripted demo keys:

| code | key | | code | key |
| --- | --- | --- | --- | --- |
| `13` | Enter (leave title screen) | | `119` | `w` |
| `112` | `p` (autopilot) | | `97` | `a` |
| `98` | `b` (turbo) | | `115` | `s` |
| | | | `100` | `d` |

Example — play the manual game with a scripted opening:

```bash
./run.sh ../game/snake6502.asm '[[1600,13],[2600,119],[5000,97],[8000,115]]' 14000
```
```bat
run.bat ..\game\snake6502.asm "[[1600,13],[2600,119],[5000,97],[8000,115]]" 14000
```

Add a project by dropping a `.asm` file in `game/` and pointing `run.sh` or
`run.bat` at it.

## How the runner works

`build.py` embeds the assembly source into a single HTML page that loads the
bundled simulator, auto-clicks **Assemble** / **Run**, and injects the scripted
keycodes on a timer. `run.sh` / `run.bat` open that page in headless Chrome with
`--virtual-time-budget`, which fast-forwards the simulator's timers, then take a
screenshot.

The budget is the knob for "how long the program gets to run": the simulator
executes 97 instructions every 15 ms of virtual time, so `400000` ≈ 2.6M
instructions.

## Target environment

| address | what |
| --- | --- |
| `$0000–$00FF` | zero page (game variables live here) |
| `$0100–$01FF` | stack |
| `$0200–$05FF` | 32×32 screen, low nibble = colour |
| `$0600+` | assembled code |
| `$FE` | fresh random byte on every instruction |
| `$FF` | ASCII code of the last key pressed |

Palette (low nibble of a screen byte):

```
0 black   1 white   2 red     3 cyan
4 purple  5 green   6 blue    7 yellow
8 orange  9 brown   a lt-red  b dk-gray
c gray    d lt-grn  e lt-blu  f lt-gray
```

## Known quirks

- **One-byte key buffer.** `$FF` holds a single key, and `delay` reads it several
  times per move — so taps faster than one move (~430 ms) overwrite each other
  and only the last direction survives. A U-turn is also swallowed silently.
  Tap one direction per move.
- **Code size.** Code starts at `$0600`; the snake's body ring buffer sits at
  `$1000`/`$1100`. Keep a program under ~2.5 KB or it will corrupt its own state.

## Third-party

`run/assembler.js` is GPL-3.0 (Stian Soreng / Nick Morgan), `run/jquery-1.7.2.min.js`
is MIT — see [THIRD_PARTY.md](THIRD_PARTY.md).
