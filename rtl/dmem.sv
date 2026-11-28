// ============================================================
// dmem.sv — Byte-addressed, little-endian data memory.
// size: 00 = byte, 01 = half, 10 = word.
// Phase 3 places a data cache / TLB in front of this.
// ============================================================
module dmem #(
    parameter int BYTES = 16384
) (
    input  logic        clk,
    input  logic [31:0] addr,
    input  logic [31:0] wdata,
    input  logic        we,
    input  logic [1:0]  size,
    input  logic        is_unsigned,
    output logic [31:0] rdata
);

  localparam int ADDR_W = $clog2(BYTES);

  logic [7:0] mem [0:BYTES-1];

  initial begin
    for (int i = 0; i < BYTES; i++) begin
      mem[i] = 8'd0;
    end
  end

  /* verilator lint_off UNUSEDSIGNAL */
  logic [31:0] addr_unused;
  assign addr_unused = addr;
  /* verilator lint_on UNUSEDSIGNAL */

  logic [ADDR_W-1:0] b0, b1, b2, b3;
  assign b0 = addr[ADDR_W-1:0];
  assign b1 = b0 + ADDR_W'(1);
  assign b2 = b0 + ADDR_W'(2);
  assign b3 = b0 + ADDR_W'(3);

  logic [31:0] raw_word;
  assign raw_word = {mem[b3], mem[b2], mem[b1], mem[b0]};

  always_comb begin
    unique case (size)
      2'b00:   rdata = is_unsigned ? {24'd0, raw_word[7:0]}
                                   : {{24{raw_word[7]}},  raw_word[7:0]};
      2'b01:   rdata = is_unsigned ? {16'd0, raw_word[15:0]}
                                   : {{16{raw_word[15]}}, raw_word[15:0]};
      default: rdata = raw_word;
    endcase
  end

  always_ff @(posedge clk) begin
    if (we) begin
      unique case (size)
        2'b00: begin
          mem[b0] <= wdata[7:0];
        end
        2'b01: begin
          mem[b0] <= wdata[7:0];
          mem[b1] <= wdata[15:8];
        end
        default: begin
          mem[b0] <= wdata[7:0];
          mem[b1] <= wdata[15:8];
          mem[b2] <= wdata[23:16];
          mem[b3] <= wdata[31:24];
        end
      endcase
    end
  end

endmodule : dmem
