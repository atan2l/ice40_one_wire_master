module one_wire_driver (
    input clk_12mhz,
    input [1:0] op_sel,
    inout one_wire
);
  typedef enum logic [1:0] {
    DRIVE_BUS   = 0,
    RELEASE_BUS = 1,
    SAMPLE_BUS  = 2
  } onewire_sm_e;

  typedef enum logic [2:0] {
    IDLE = 0,
    RESET = 1,
    READ = 2,
    WRITE_0 = 3,
    WRITE_1 = 4,
    WAIT_CNT0 = 5
  } onewire_ops_e;

  // Step table, indexed by {operation, current_state}.
  // Each operation gets a 4-column block: DRIVE_BUS, RELEASE_BUS,
  // SAMPLE_BUS, unused. One row per field. IDLE/WAIT_CNT0
  // rows, and the unused SAMPLE_BUS column for the two-step ops
  // (WRITE_0/WRITE_1), are zeroed and never read.
  const
  logic [13:0]
  STEP_DURATION[24] = '{
      // IDLE (unused)
      14'd0,
      14'd0,
      14'd0,
      14'd0,
      // RESET (Drive, Release, Sample, -)
      480 * 12 - 1,
      70 * 12 - 1,
      410 * 12 - 1,
      14'd0,
      // READ (Drive, Release, Sample, -)
      6 * 12 - 1,
      9 * 12 - 1,
      55 * 12 - 1,
      14'd0,
      // WRITE 0 (Drive, Release, -, -)
      60 * 12 - 1,
      10 * 12 - 1,
      14'd0,
      14'd0,
      // WRITE 1 (Drive, Release, -, -)
      6 * 12 - 1,
      64 * 12 - 1,
      14'd0,
      14'd0,
      // WAIT CNT0 (unused)
      14'd0,
      14'd0,
      14'd0,
      14'd0
  };
  const
  logic
  STEP_DRIVE[24] = '{
      // IDLE (unused)
      1'b0,
      1'b0,
      1'b0,
      1'b0,
      // RESET (Drive, Release, Sample, -)
      1'b1,
      1'b0,
      1'b0,
      1'b0,
      // READ (Drive, Release, Sample, -)
      1'b1,
      1'b0,
      1'b0,
      1'b0,
      // WRITE 0 (Drive, Release, -, -)
      1'b1,
      1'b0,
      1'b0,
      1'b0,
      // WRITE 1 (Drive, Release, -, -)
      1'b1,
      1'b0,
      1'b0,
      1'b0,
      // WAIT CNT0 (unused)
      1'b0,
      1'b0,
      1'b0,
      1'b0
  };
  const
  logic
  STEP_SAMPLE[24] = '{
      // IDLE (unused)
      1'b0,
      1'b0,
      1'b0,
      1'b0,
      // RESET (Drive, Release, Sample, -)
      1'b0,
      1'b0,
      1'b1,
      1'b0,
      // READ (Drive, Release, Sample, -)
      1'b0,
      1'b0,
      1'b1,
      1'b0,
      // WRITE 0 (Drive, Release, -, -)
      1'b0,
      1'b0,
      1'b0,
      1'b0,
      // WRITE 1 (Drive, Release, -, -)
      1'b0,
      1'b0,
      1'b0,
      1'b0,
      // WAIT CNT0 (unused)
      1'b0,
      1'b0,
      1'b0,
      1'b0
  };
  const
  onewire_sm_e
  STEP_NEXT[24] = '{
      // IDLE (unused)
      DRIVE_BUS,
      DRIVE_BUS,
      DRIVE_BUS,
      DRIVE_BUS,
      // RESET (Drive, Release, Sample, -)
      RELEASE_BUS,
      SAMPLE_BUS,
      DRIVE_BUS,
      DRIVE_BUS,
      // READ (Drive, Release, Sample, -)
      RELEASE_BUS,
      SAMPLE_BUS,
      DRIVE_BUS,
      DRIVE_BUS,
      // WRITE 0 (Drive, Release, -, -)
      RELEASE_BUS,
      DRIVE_BUS,
      DRIVE_BUS,
      DRIVE_BUS,
      // WRITE 1 (Drive, Release, -, -)
      RELEASE_BUS,
      DRIVE_BUS,
      DRIVE_BUS,
      DRIVE_BUS,
      // WAIT CNT0 (unused)
      DRIVE_BUS,
      DRIVE_BUS,
      DRIVE_BUS,
      DRIVE_BUS
  };
  const
  logic
  STEP_LAST[24] = '{
      // IDLE (unused)
      1'b0,
      1'b0,
      1'b0,
      1'b0,
      // RESET (Drive, Release, Sample, -)
      1'b0,
      1'b0,
      1'b1,
      1'b0,
      // READ (Drive, Release, Sample, -)
      1'b0,
      1'b0,
      1'b1,
      1'b0,
      // WRITE 0 (Drive, Release, -, -)
      1'b0,
      1'b1,
      1'b0,
      1'b0,
      // WRITE 1 (Drive, Release, -, -)
      1'b0,
      1'b1,
      1'b0,
      1'b0,
      // WAIT CNT0 (unused)
      1'b0,
      1'b0,
      1'b0,
      1'b0
  };

  onewire_sm_e current_state = DRIVE_BUS;
  onewire_sm_e next_state;
  onewire_ops_e operation = IDLE;
  onewire_ops_e return_operation;

  /*
     * Running at 12MHz, the longest wait is 480us * 12MHz = 5760.
     * The bits needed to store that are ceil(log2(5760)) = 13.
     */
  logic signed [13:0] counter;
  logic one_wire_sample;
  logic drive_low = 0;
  logic [4:0] step_idx;

  assign one_wire = drive_low ? 1'b0 : 1'bz;
  assign step_idx = {operation, current_state};

  always_ff @(posedge clk_12mhz) begin
    case (operation)
      IDLE: begin
        unique case (op_sel)
          2'b00: operation <= RESET;
          2'b01: operation <= READ;
          2'b10: operation <= WRITE_0;
          2'b11: operation <= WRITE_1;
        endcase
      end

      WAIT_CNT0: begin
        counter <= counter - 1;
        if (counter[13]) begin
          current_state <= next_state;
          operation <= return_operation;
        end
      end

      default: begin  // RESET, READ, WRITE_0, WRITE_1 all share this body
        counter <= STEP_DURATION[step_idx];
        drive_low <= STEP_DRIVE[step_idx];
        next_state <= STEP_NEXT[step_idx];
        operation <= WAIT_CNT0;

        if (STEP_LAST[step_idx]) return_operation <= IDLE;
        else return_operation <= operation;

        if (STEP_SAMPLE[step_idx]) one_wire_sample <= one_wire;
      end
    endcase
  end
endmodule
