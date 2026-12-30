# SKY130 physical design of a saturating counter

[![Verification](https://github.com/CircuitSage25/RTL-to-GDSII-OpenLane/actions/workflows/verify.yml/badge.svg)](https://github.com/CircuitSage25/RTL-to-GDSII-OpenLane/actions/workflows/verify.yml) · [Engineering portfolio](https://github.com/CircuitSage25/ECE-Engineering-Portfolio) · [Static-Timing-Analysis-Lab](https://github.com/CircuitSage25/Static-Timing-Analysis-Lab)

This lab takes an [8-bit event counter](rtl/event_counter.v) from Verilog to GDSII with OpenLane. It measures the cost of routing a small sequential design and checks the extracted layout against its netlist.

## Architecture

```mermaid
flowchart LR
    A[RTL] --> B[Yosys]
    B --> C[Floorplan and power grid]
    C --> D[Placement and clock tree]
    D --> E[Routing and extraction]
    E --> F[Timing and antenna checks]
    E --> G[GDSII and Magic DRC]
    G --> H[Netgen LVS]
```

A rising edge with `clear` high resets the count, even when `enable` is high. Otherwise an enabled counter increments until all eight bits are one. The reduction AND drives `full` and blocks further increments.

The [configuration](openlane/config.json) sets a 10 ns clock, a 100 × 100 µm die and a metal 4 routing ceiling. OpenLane 2023.11.03 uses the SKY130A PDK at open_pdks revision `dd7771c384ed36b91a25e9f8b314355fc26561be` and the `sky130_fd_sc_hd` standard cell library.

### Routed results

The [metrics](results/metrics.txt) record **44 synthesis cells**, 407 vias and **zero** detailed routing violations, Magic DRC violations, LVS errors and antenna violations. The [nominal extraction report](results/timing.rpt) gives **+5.14 ns setup** and **+0.15 ns hold** worst slack. The checks read the run reports and reject nonzero error counts.

[![Four metal layers from event_counter.gds](results/layout.png)](results/layout.png)

The [layout renderer](scripts/layout.py) reads the streamed GDS with gdstk. The broad vertical stripes are power routing. Signal routes are concentrated near the center. The view includes drawing polygons on metals 1–4 only.

## Reproduce the run

From a clean checkout on Ubuntu 24.04 with Python 3 and GNU Make, use an account with access to a running Docker daemon.

```bash
sudo apt-get update
sudo apt-get install -y make iverilog yosys git docker.io python3-venv gtkwave xvfb xauth xdotool imagemagick python3-pil fonts-dejavu-core
python3 -m venv .venv
. .venv/bin/activate
python3 -m pip install gdstk==0.9.61 Pillow
make verify
make evidence
make setup
make layout
```

The Docker and PDK downloads require several gigabytes. Run `make setup` once per build directory. The `sky130-layout` artifact includes `event_counter.gds` and signoff reports. `make clean` also deletes the local PDK under `build/`. The [workflow](.github/workflows/verify.yml) saves the VCD and generated reports as artifacts. Compare [the test log](results/summary.txt) with the output in `build/report/`. Open the [saved signal list](waves/view.gtkw) with `gtkwave -r waves/view.rc build/trace.vcd waves/view.gtkw`.

## Simulation Results (Required)

The count must move from FE to FF, assert full and hold at FF through subsequent enabled rising edges.

![Annotated waveform from the checked simulation](results/simulation.png)

## Simulation Results (Observed)

At 2556 ns the count is FF and full is high. RTL and generic netlist simulations both passed 540 cycles, including 40 disabled cycles and seven blocked increments.

![Native GTKWave capture with the saved marker](results/gtkwave.png)

## Scope and next steps

This block has no pad ring or fabricated silicon. The reported timing comes from nominal extraction. The functional replay uses a generic synthesized netlist. A follow-up can compare utilization and slack after reducing the die area.

## Interview question

**Why run both DRC and LVS?** DRC tests geometry against layout rules. LVS compares extracted connectivity against the circuit and can catch a legal wire that connects the wrong nodes.

[MIT license](LICENSE) · [Testbench](tb/bench.sv) · [Build targets](Makefile)
