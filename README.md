# FPGA 1-Wire Master

The goal for this project is to implement a 1-Wire protocol master using a Lattice Semiconductor iCE40UP5K FPGA.

I have previously implemented 1-Wire at the software level on an ESP32-C3 MCU using the Embassy framework with mixed
results. Oscilloscope analysis of the data line showed inconsistent timing on the bus operations, which was particularly
aggravated when also maintaining and communicating over a wireless connection. Eventually I chose to include a DS2484
IC in my design to solve these timing issues.

Given my current interest in learning about FPGA programming and the deterministic, fixed-time operation nature of
FPGAs, this project is an attempt to solve the timing problem I faced originally. The timing-critical 1-Wire bus
operations will be offloaded to the FPGA, which will be instructed on the bus operations to perform by an MCU over SPI.


# References

- [1-Wire Protocol](https://www.mikrocontroller.net/attachment/239139/One-Wire-Bussysteme.pdf)
- [iCE40 SPI Hard IP Examples](https://github.com/damdoy/ice40_ultraplus_examples)
- [iCE40 I2C and SPI Hardened IP - Usage Guide](https://www.latticesemi.com/view_document?document_id=50480)
- [iCE40 Technology Library](https://www.latticesemi.com/view_document?document_id=52206)
