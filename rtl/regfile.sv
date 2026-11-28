// ============================================================
// regfile.sv — 32 x 32-bit register file, x0 hardwired to zero.
// Combinational read with internal write-first bypass (handles
// the 3-cycle WB-to-ID hazard on the same clock cycle).
// ============================================================
module regfile (
    input  logic        clk,
    input  logic [4:0]  rs1_addr,
    input  logic [4:0]  rs2_addr,
    output logic [31:0] rs1_data,
    output logic [31:0] rs2_data,
    input  logic [4:0]  rd_addr,
    input  logic [31:0] rd_data,
    input  logic        rd_we
);

  logic [31:0] regs [1:31];

  // Initialize registers to 0 for clean simulation startup
  initial begin
    for (int i = 1; i < 32; i++) begin
      regs[i] = 32'd0;
    end
  end

  always_comb begin
    if (rs1_addr == 5'd0)
      rs1_data = 32'd0;
    else if (rd_we && (rd_addr == rs1_addr))
      rs1_data = rd_data; // WB-to-ID bypass
    else
      rs1_data = regs[rs1_addr];

    if (rs2_addr == 5'd0)
      rs2_data = 32'd0;
    else if (rd_we && (rd_addr == rs2_addr))
      rs2_data = rd_data; // WB-to-ID bypass
    else
      rs2_data = regs[rs2_addr];
  end

  always_ff @(posedge clk) begin
    if (rd_we && (rd_addr != 5'd0)) begin
      regs[rd_addr] <= rd_data;
    end
  end

endmodule : regfile
