# I Need Coffee Please — Multi-Unit Coffee Machine Controller on FPGA

A Verilog controller for **three independent coffee machines that share one ice dispenser**, implemented on an FPGA board.
Each machine runs its own 5-state FSM and ingredient stock, while a central arbiter queues ice requests and serves the **closest machine first**, locking the dispenser until that drink is finished.

Course project for *EE3044 Digital System Design and Implementation*, National Central University.

<!-- Add a short demo GIF or photo of the board here, e.g. ![demo](docs/demo.gif) -->

## Features

- **3 machines, one shared resource**: water / coffee / milk stock is per machine; the ice dispenser is shared and arbitrated.
- **16 drinks**: 4 types × 2 sizes (M / L) × hot or iced, each with its own price and recipe.
- **Per-machine FSM**: Idle → Selection → Payment → Processing, plus an Out-of-Ingredients state for refills.
- **Ice dispenser arbitration**: nearest-first scheduling, ties broken by request order, dispenser moves one LED per 0.5 s and stays locked until the served machine finishes brewing.
- **Real-time feedback**: 8-digit seven-segment status display, 10-LED brewing progress bar (2 Hz), and 6-LED dispenser track with blinking request indicators.
- **Robust inputs**: 2-FF synchronizers, counter-based debouncing and edge detection on all buttons and switches.

## Architecture

![Block diagram](docs/architecture.png)

### Module hierarchy

```
coffee_board                 top level: board I/O
├── coffee_btn               button sync + debounce + one-pulse
└── coffee_top               system integration
    ├── coffee_timing        2 Hz move tick + blink signal
    ├── coffee_machine ×3    per-machine FSM, stock, brewing timer
    │   └── coffee_recipe    combo ID → price, recipe, hot/iced
    ├── shared_ice_dispenser request queue, arbitration, movement, fill
    └── coffee_display       seven-segment scanning
        └── coffee_hex7 ×2   hex → seven-segment decoder
```

### Machine FSM

```mermaid
stateDiagram-v2
    [*] --> IDLE
    IDLE --> SELECTION: S2 (confirm)
    SELECTION --> SELECTION: S0 / S3 change combo
    SELECTION --> PAYMENT: S2
    PAYMENT --> PAYMENT: S4 / S1 change amount
    PAYMENT --> PROCESSING: S2, exact amount, hot drink, enough stock
    PAYMENT --> OUT_OF_INGREDIENTS: S2, exact amount, iced drink or low stock
    OUT_OF_INGREDIENTS --> PROCESSING: stock refilled, ice filled (if iced), all DIPs down
    PROCESSING --> IDLE: progress reaches 10 (brew_done)
```

### Shared ice dispenser

1. A machine that needs ice raises `ice_request`; requests are kept in a 3-entry queue in arrival order (same-cycle requests are ordered Machine 1 → 3).
2. When the dispenser is free, it picks the queued machine **closest** to its current position; on a tie, the earlier request wins.
3. It moves one LED per `tick_move` (2 Hz) toward that machine. Requesting machines' LEDs blink; the dispenser position is solid.
4. On arrival, the user toggles `switch[3]` up then down to fill the ice; the machine receives a one-cycle `ice_filled` pulse and starts brewing.
5. The dispenser stays **locked** to that machine until its `brew_done` pulse, then serves the next request.

## Drink Table

Ingredients are tracked in units of 100 ml (full tank = `F` = 1500 ml). Size M uses half the amount of size L.

| Combo (hex) | Drink | Size | Temp | Price | Water | Coffee | Milk |
|:-:|---|:-:|:-:|:-:|:-:|:-:|:-:|
| 0 / 1 | Water | M / L | Hot | 0 / 0 | 2 / 4 | – | – |
| 2 / 3 | Water | M / L | Iced | 0 / 0 | 2 / 4 | – | – |
| 4 / 5 | Milk | M / L | Hot | 1 / 2 | – | – | 2 / 4 |
| 6 / 7 | Milk | M / L | Iced | 1 / 2 | – | – | 2 / 4 |
| 8 / 9 | Americano | M / L | Hot | 2 / 3 | 1 / 2 | 1 / 2 | – |
| a / b | Americano | M / L | Iced | 2 / 3 | 1 / 2 | 1 / 2 | – |
| c / d | Latte | M / L | Hot | 3 / 4 | – | 1 / 2 | 1 / 2 |
| e / f | Latte | M / L | Iced | 3 / 4 | – | 1 / 2 | 1 / 2 |

Combo encoding: `bit[0]` size (0 = M, 1 = L), `bit[1]` temperature (0 = hot, 1 = iced), `bit[3:2]` drink type.

## Board Interface

### Controls

| Input | Function |
|---|---|
| `switch[2:0]` | Select the monitored machine: `001` = M1, `010` = M2, `100` = M3 (any other pattern shows all zeros) |
| `switch[3]` | Fill ice: toggle up then down after the dispenser arrives |
| `dip[0]` / `dip[1]` / `dip[2]` | Refill water / coffee / milk: toggle up then down in Out-of-Ingredients |
| S0 / S3 | Selection: next / previous combo |
| S4 / S1 | Payment: increase / decrease inserted amount |
| S2 | Confirm (start order, choose drink, pay) |

### Outputs

| Output | Meaning |
|---|---|
| 7-seg A | Monitored machine ID (1–3) |
| 7-seg B | State (1 Idle, 2 Selection, 3 Payment, 4 Processing, 5 Out of Ingredients) |
| 7-seg C / D | Price / inserted amount |
| 7-seg E / F / G | Water / coffee / milk remaining (hex) |
| 7-seg H | Selected combo ID |
| `led[9:0]` | Brewing progress bar, one step every 0.5 s |
| `led[15:10]` | Ice dispenser track: M1 at `led[10]`, M2 at `led[13]`, M3 at `led[15]` (start position) |

### Top-level ports (`coffee_board`)

| Port | Dir | Width | Description |
|---|:-:|:-:|---|
| `clk` | in | 1 | 100 MHz system clock |
| `reset` | in | 1 | Asynchronous active-low reset |
| `dip` | in | 3 | Ingredient refill switches |
| `switch` | in | 4 | Machine select + ice fill |
| `press_btn` | in | 5 | Push buttons S0–S4 |
| `enable_left`, `enable_right` | out | 4 | Digit enables for the two 4-digit displays |
| `sevenseg_left`, `sevenseg_right` | out | 7 | Segment outputs (`gfedcba`) |
| `led` | out | 16 | Progress bar + dispenser track |

## Design Notes

- **Parameterized timing**: all time constants (`half_second_cycles`, `flash_half_cycles`, `scan_cycles`, `debounce_cycles`) are parameters, so a testbench can shrink them to a few cycles for fast simulation.
- **Board-independent polarity**: `seg_activelow` and `digit_activelow` adapt the display to common-anode or common-cathode boards without changing the RTL.
- **Independent brewing timers**: each machine counts its own progress, so switching the displayed machine never pauses brewing.
- **Safe refill handling**: a DIP toggle only counts if it happens while that machine is selected, and brewing resumes only when every refill switch is back down.
- **Pulse latching**: the dispenser's one-cycle `ice_filled` pulse is latched inside the machine (`ice_ready`), so ice is not lost while liquid refills are still pending.

## Verification

Two self-checking testbenches in `sim/` print `[PASS]` / `[FAIL]` for every check and a final summary.

| Testbench | Scope | What it checks |
|---|---|---|
| `tb_coffee_top.v` | System | Reset values, seven-segment content, selection and payment rules (under-, over- and exact payment), machines running independently, progress bar and step rate, out-of-ingredients and DIP refill rules, iced drink served by the dispenser with lock and release |
| `tb_shared_ice_dispenser.v` | Unit | Locking onto a request, moving only on `tick_move`, blinking request LEDs, fill ignored while moving, fill requires switch up **then** down, one-cycle `ice_filled` pulse, lock until `brew_done`, nearest-first arbitration over request order |

Timing parameters are reduced in simulation (one 0.5 s step = 10 cycles), so both runs finish in microseconds of simulated time. The ice-switch debounce is a fixed 2,000,000-cycle localparam, so the system testbench forces the debounced level instead of waiting it out.

Run with [Icarus Verilog](https://github.com/steveicarus/iverilog):

```bash
iverilog -o tb_top sim/tb_coffee_top.v src/*.v && vvp tb_top
iverilog -o tb_ice sim/tb_shared_ice_dispenser.v src/shared_ice_dispenser.v && vvp tb_ice
```

Waveforms are written to `.vcd` files and can be opened in GTKWave. In Vivado, add `sim/` as simulation sources, set the testbench as top and run Behavioral Simulation.

<!-- Add a waveform screenshot here, e.g. ![waveform](docs/waveform.png) -->

## Build

Target board: **EGO1** (Xilinx Artix-7 XC7A35T), 100 MHz clock.

1. Create a Vivado project and add all files in `src/`.
2. Set `coffee_board` as the top module.
3. Add `constraints/I_need_coffee_please.xdc` (pin assignment for the EGO1 board).
4. Keep `seg_activelow = 0` and `digit_activelow = 0` (the EGO1 display is active-high), then run synthesis, implementation and generate the bitstream.

## Repository Structure

```
├── src/            Verilog RTL
├── sim/            self-checking testbenches
├── constraints/    pin assignment for the EGO1 board (.xdc)
└── docs/           diagrams and demo media
```
