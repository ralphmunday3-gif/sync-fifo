# Synchronous FIFO in SystemVerilog

A FIFO is a way of storing data in which anything that is placed in has to be taken out in the same order. I designed one in SystemVerilog, with a width and depth that can be changed using parameters. I tested it with a self-checking testbench that uses random inputs, then synthesised it in Vivado for an Artix-7 FPGA.

## Ports

| Port | Direction | Description |
|---|---|---|
| `clk` | input | Clock |
| `reset` | input | Synchronous reset, active high |
| `wr_en` | input | Store `wr_data` on the next clock edge |
| `wr_data` | input | Data to store, `WIDTH` bits |
| `rd_en` | input | Take the oldest item on the next clock edge |
| `rd_data` | output | Oldest stored item, `WIDTH` bits |
| `full` | output | High when every slot is in use |
| `empty` | output | High when nothing is stored |

## Parameters

| Parameter | Default | Description |
|---|---|---|
| `WIDTH` | 8 | Number of bits in each item |
| `DEPTH` | 4 | Number of slots (must be a power of 2) |

## How full and empty work

The contents of the FIFO are tracked using read and write pointers. The read pointer tracks the slot number of the oldest stored item, and the write pointer tracks the slot where the next item will go. Each pointer also has an extra bit that tracks which lap it is on. Together, these values determine whether the FIFO is full or empty. If the read and write pointers are on the same lap and slot, the FIFO is empty, but if they are on a different lap but the same slot, it is full. When the FIFO is full, any attempt to store is ignored, and when it is empty, any attempt to take is ignored.

![Schematic of the FIFO from Vivado](docs/schematic.png)

## Testing

The FIFO was tested using a self-checking testbench that performs multiple checks on specific and random cases. Specific cases include trying to store when full or to take when empty. Random data and a random mix of storing, taking and doing both at once are also used, and the FIFO is compared to a reference model built from a SystemVerilog queue. Two assertions check that the FIFO is never full and empty together, and that the write pointer doesn't move when it is full. When run normally (16-bit, 8 slots), it performed 2644 checks with 0 errors. When the design was purposefully broken by removing the `!full` condition from the write pointer, 137 errors were detected.

![Waveform of the FIFO filling up and emptying](docs/waveform.png)

The waveform shows eight items being stored until `full` goes high, a ninth being ignored, and the eight coming out in the same order.

## Synthesis

With the default settings (8-bit, 4 slots), Vivado used 15 LUTs and 6 flip-flops on an Artix-7 (xc7a35t). It has not been run on a physical board.

## How to run it

1. Open [EDA Playground](https://www.edaplayground.com) and choose Icarus Verilog as the simulator.
2. Paste `rtl/my_fifo.sv` into the design pane and `tb/tb.sv` into the testbench pane.
3. Click Run. The log should end with `ALL TESTS PASSED`.
