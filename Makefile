top.json: 
	yosys -p "synth_ice40 -top top -json output/top.json" top.sv one_wire_driver.sv spi_init_sequencer.sv

top.asc: top.json top.pcf
	nextpnr-ice40 --up5k --package sg48 --pcf top.pcf --json output/top.json --asc output/top.asc --freq 12

top.bin: top.asc
	icepack output/top.asc output/top.bin

clean:
	rm -f output/*