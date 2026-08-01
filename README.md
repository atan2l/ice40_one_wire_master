# FPGA 1-Wire Master

The goal for this project is to implement a 1-Wire protocol master using a Lattice Semiconductor iCE40UP5K FPGA.

I have previously implemented 1-Wire at the software level on an ESP32-C3 MCU using the Embassy framework with mixed
results. Oscilloscope analysis of the data line showed inconsistent timing on the bus operations, which was particularly
aggravated when also maintaining and communicating over a wireless connection. Eventually I chose to include a DS2484
IC in my design to solve these timing issues.

Given my current interest in learning about FPGA programming and the deterministic, fixed-time operation nature of
FPGAs, this project is an attempt to solve the timing problem I faced originally. The timing-critical 1-Wire bus
operations will be offloaded to the FPGA, which will be instructed on the bus operations to perform by an MCU over SPI.

# 1-Wire Operations

As per the 1-Wire Protocol reference, there are 4 basic bus operations that need to be implemented.

## Write 1 Bit

- Drive bus low for 6us
- Release bus, wait 64us before the next operation

## Write 0 Bit

- Drive bus low for 60us
- Release bus, wait 10us before the next operation

## Read Bit

- Drive bus low for 6us
- Release bus, wait 9us
- Sample bus
- Wait 55us before the next operation

## Bus Reset

- Drive bus low for 480us
- Release bus for 70us
- Sample bus. If low, there are devices on the bus
- Wait 410us before the next operation

# Implementation

## Protocol

The SPI block transfers whole bytes, so exposing the bit-level operations to the MCU through SPI adds an
unnecessary 7-bit overhead. The more sensible option is to expose whole-byte read/write commands.

## SPI Init

The SPI IP block needs to be initialised with the corresponding I/O cells and configured to operate in 
slave mode.

```mermaid
---
title: SPI Hard IP Init
---
stateDiagram-v2
A : Write SPICR0
B : Wait ACK

C : Write SPICR1
D : Wait ACK

E : Write SPICR2 
F : Wait ACK

[*] --> A 
A --> B
B --> B : ACK = 0
B --> C : ACK = 1
C --> D
D --> D : ACK = 0
D --> E : ACK = 1
E --> F
F --> F : ACK = 0
F --> [*] : ACK = 1
```

The following values are written to each control register:

- `SPICR0`: It only applies if the IP block is to be used as a master. Initialise all 0s.
- `SPICR1`: Enable the block `SPE=1`. The rest are initialised all 0s.
- `SPICR2`: Send/receive LSB first `LSBF=1`. The rest are initialised all 0s.

# References

- [1-Wire Protocol](https://www.mikrocontroller.net/attachment/239139/One-Wire-Bussysteme.pdf)
- [iCE40 SPI Hard IP Examples](https://github.com/damdoy/ice40_ultraplus_examples)
- [iCE40 I2C and SPI Hardened IP - Usage Guide](https://www.latticesemi.com/view_document?document_id=50480)
- [iCE40 Technology Library](https://www.latticesemi.com/view_document?document_id=52206)
