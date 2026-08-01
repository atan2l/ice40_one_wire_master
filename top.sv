module top (
    input clk_12mhz,
    input [1:0] op_sel,
    inout one_wire
);
    typedef enum logic[1:0] {
        DRIVE_BUS = 0,
        RELEASE_BUS = 1,
        SAMPLE_BUS = 2,
        WAIT_CNT0 = 3
    } onewire_sm;
    
    typedef enum logic[2:0] { 
        IDLE = 0,
        RESET = 1,
        READ = 2,
        WRITE_0 = 3,
        WRITE_1 = 4        
    } onewire_ops;
    
    onewire_sm current_state = DRIVE_BUS;
    onewire_sm next_state;
    onewire_ops operation = IDLE;
    
    /*
     * Running at 12MHz, the longest wait is 480us * 12MHz = 5760.
     * The bits needed to store that are ceil(log2(5760)) = 13.
     */
    logic signed [13:0] counter;
    logic one_wire_sample;
    logic drive_low = 0;
    logic return_idle = 0;

    assign one_wire = drive_low ? 1'b0 : 1'bz;
    
    always_ff @(posedge clk_12mhz) begin
        case (operation)
            IDLE : begin
                if (op_sel == 2'b00) begin
                    operation <= RESET;
                end else if (op_sel == 2'b01) begin
                    operation <= READ;
                end else if (op_sel == 2'b01) begin
                    operation <= WRITE_0;
                end else if (op_sel == 2'b11) begin
                    operation <= WRITE_1;
                end
            end
            
            RESET : begin
                case (current_state)
                    DRIVE_BUS : begin
                        counter <= (480 * 12) - 1;
                        drive_low <= 1;
                        current_state <= WAIT_CNT0;
                        next_state <= RELEASE_BUS;
                    end
                    
                    RELEASE_BUS : begin
                        counter <= (70 * 12) - 1;
                        drive_low <= 0;
                        current_state <= WAIT_CNT0;
                        next_state <= SAMPLE_BUS;
                    end
                    
                    SAMPLE_BUS : begin
                        counter <= (410 * 12) - 1;
                        one_wire_sample <= one_wire;
                        current_state <= WAIT_CNT0;
                    end
                    
                    WAIT_CNT0 : begin
                        counter <= counter - 1;
                        if (counter[13]) begin
                            current_state <= next_state;
                            if (return_idle) begin
                                current_state <= DRIVE_BUS;
                                operation <= IDLE;
                            end
                        end
                    end
                endcase
            end
            
            READ : begin
                case (current_state)
                endcase
            end
        endcase
    end
endmodule
