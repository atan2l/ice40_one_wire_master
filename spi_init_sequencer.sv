module spi_init_sequencer (
    input clk_12mhz,
    output logic spi_stb,
    output logic spi_rw,
    output logic [7:0] spi_addr_in,
    output logic [7:0] spi_data_in,
    input logic spi_ack,
    output logic init_done
);
    typedef enum logic[2:0] { 
        INIT_SPICR0 = 0,
        INIT_SPICR1 = 1,
        INIT_SPICR2 = 2,
        INIT_SPIBR = 3,
        INIT_SPICSR = 4,
        WAIT_ACK = 5,
        INIT_DONE = 6    
    } spi_init_state;

    spi_init_state spi_init_current = INIT_SPICR0;
    spi_init_state spi_init_next;
    
    always_ff @(posedge clk_12mhz) begin
        if (!init_done) begin
            spi_stb <= 1;
            spi_rw <= 1;
            case (spi_init_current)
                INIT_SPICR0 : begin
                    spi_addr_in <= 8'h08;
                    spi_data_in <= '0;
                    spi_init_next <= INIT_SPICR1;
                    spi_init_current <= WAIT_ACK;
                end
                
                INIT_SPICR1 : begin
                    spi_addr_in <= 8'h09;
                    spi_data_in <= 8'h80;
                    spi_init_next <= INIT_SPICR2;
                    spi_init_current <= WAIT_ACK;
                end
                
                INIT_SPICR2 : begin
                    spi_addr_in <= 8'h0A;
                    spi_data_in <= 8'h01;
                    spi_init_next <= INIT_SPIBR;
                    spi_init_current <= WAIT_ACK;
                end
                
                INIT_SPIBR : begin
                    spi_addr_in <= 8'h0B;
                    spi_data_in <= '0;
                    spi_init_next <= INIT_SPICSR;
                    spi_init_current <= WAIT_ACK;
                end
                
                INIT_SPICSR : begin
                    spi_addr_in <= 8'h0F;
                    spi_data_in <= '0;
                    spi_init_next <= INIT_DONE;
                    spi_init_current <= WAIT_ACK;
                end
                
                WAIT_ACK : begin
                    spi_stb <= 0;
                    if (spi_ack)
                        spi_init_current <= spi_init_next;
                end
                
                INIT_DONE : begin
                    init_done <= 1;
                end
            endcase
        end
    end

endmodule