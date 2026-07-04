# ILI9341 to HDMI via iCEBreaker

This project is SystemVerilog code to convert from an [ILI9341](https://www.adafruit.com/product/1770) LCD controller's "4-line" SPI interface (CLK, MOSI, MISO, D/CX, CSX) to an HDMI output. The hardware platform is the [iCEBreaker FPGA](https://1bitsquared.com/products/icebreaker) board plus a ["12-Bit DVI Pmod"](https://1bitsquared.com/products/pmod-digital-video-interface) board.

## Requirements

* [iCEBreaker FPGA](https://1bitsquared.com/products/icebreaker) board
* ["12-Bit DVI Pmod"](https://1bitsquared.com/products/pmod-digital-video-interface) board.
* USB micro cable for powering and programming the iCEBreaker board.
* Jumper cables or other means of wiring iCEBreaker to device with ILI9341 interface.
* [OSS CAD Suite](https://github.com/YosysHQ).
* This repository.

## Wiring Table

__TODO:__ Double-check pinout before committing table.

## Building

First, configure your shell for the OSS CAD Suite:

```bash
source <path-to-oss-cad-suite>/environment
```

Then, in the `sv` directory of this project, run:

```bash
make ice40
```

This will produce a binary "bitstream" file called `ice40.bin`. This bitstream can be programmed into your USB-attached iCEBreaker FPGA by running:

```bash
iceprog ice40.bin
```

After programming, the iCEBreaker will begin acting as an ILI9331-to-HDMI bridge. Since the FPGA bitstream is persistent, it will continue to load and perform the last bitstream programmed into the device, even between power cycles.

The iCEBreaker reset button allows you to reset the FPGA logic, if need be.

## License

Copyright (C) 2026 Jared Boone, ShareBrained Technology, Inc.

Open-source license to be determined, because I've gotten confused by all the licensing options out there, and if/how they apply to FPGA code, or hardware schematics and circuit board layouts. Also, I need to replace the files in `sv/lib`, which are part of the [Project F](https://github.com/projf/projf-explore) repository.
