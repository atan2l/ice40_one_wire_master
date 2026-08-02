module top (
    input clk_12mhz,
    input [1:0] op_sel,
    inout one_wire,
    input spi_ss_n,
    input spi_clk,
    input spi_si,
    output spi_so
);

    one_wire_driver driver (
        .clk_12mhz(clk_12mhz),
        .op_sel(op_sel),
        .one_wire(one_wire)
    );
    
    logic spi_init_stb, spi_init_rw;
    logic [7:0] spi_init_addr, spi_init_data;

    logic spi_proc_stb, spi_proc_rw;
    logic [7:0] spi_proc_addr, spi_proc_data;

    logic spi_stb, spi_rw;
    logic [7:0] spi_addr_in, spi_data_in;

    logic [7:0] spi_data_out;
    logic spi_ack;
    logic init_done;
    
    always_comb begin
        if (!init_done) begin
            spi_stb = spi_init_stb;
            spi_rw = spi_init_rw;
            spi_addr_in = spi_init_addr;
            spi_data_in = spi_init_data;
        end else begin
            spi_stb = spi_proc_stb;
            spi_rw = spi_proc_rw;
            spi_addr_in = spi_proc_addr;
            spi_data_in = spi_proc_data;
        end
    end
    
    SB_SPI SB_SPI_inst(
        .SBCLKI(clk_12mhz),
        .SBSTBI(spi_stb),
        .SBRWI(spi_rw),
    	.SBADRI0(spi_addr_in[0]),
    	.SBADRI1(spi_addr_in[1]),
    	.SBADRI2(spi_addr_in[2]),
    	.SBADRI3(spi_addr_in[3]),
    	.SBADRI4(spi_addr_in[4]),
    	.SBADRI5(spi_addr_in[5]),
    	.SBADRI6(spi_addr_in[6]),
    	.SBADRI7(spi_addr_in[7]),
    	.SBDATI0(spi_data_in[0]),
    	.SBDATI1(spi_data_in[1]),
    	.SBDATI2(spi_data_in[2]),
    	.SBDATI3(spi_data_in[3]),
    	.SBDATI4(spi_data_in[4]),
    	.SBDATI5(spi_data_in[5]),
    	.SBDATI6(spi_data_in[6]),
    	.SBDATI7(spi_data_in[7]),
    	.SBDATO0(spi_data_out[0]),
    	.SBDATO1(spi_data_out[1]),
    	.SBDATO2(spi_data_out[2]),
    	.SBDATO3(spi_data_out[3]),
    	.SBDATO4(spi_data_out[4]),
    	.SBDATO5(spi_data_out[5]),
    	.SBDATO6(spi_data_out[6]),
    	.SBDATO7(spi_data_out[7]),
        .SBACKO(spi_ack),
        .SO(spi_so),
        .SI(spi_si),
        .SCKI(spi_clk),
        .SCSNI(spi_ss_n)
    );
    
    spi_init_sequencer sequencer(
        .clk_12mhz(clk_12mhz),
        .spi_stb(spi_init_stb),
        .spi_rw(spi_init_rw),
        .spi_addr_in(spi_init_addr),
        .spi_data_in(spi_init_data),
        .spi_ack(spi_ack),
        .init_done(init_done)
    );

endmodule
