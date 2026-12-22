// ============================================================
// if_stage.sv — Program counter + instruction fetch.
// ============================================================
module if_stage (
    input  logic        clk,
    input  logic        rst_n,
    input  logic [31:0] predicted_pc,
    input  logic        stall,          // Hold PC (from hazard_unit)
    input  logic        pc_sel_jump,    // 1 = redirect PC (from EX)
    input  logic [31:0] pc_jump_target,
    output logic [31:0] pc_out,
    output logic [31:0] instr_out
);

  logic [31:0] pc_q, pc_d;
  logic [31:0] instr;

  imem #(.DEPTH(4096)) imem_inst (
      .addr (pc_q),
      .rdata(instr)
  );

  always_comb begin
    if (pc_sel_jump) pc_d = pc_jump_target;
    else             pc_d = predicted_pc;
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n)           pc_q <= 32'd0;
    else if (pc_sel_jump) pc_q <= pc_jump_target; // Redirect overrides stall
    else if (!stall)      pc_q <= pc_d;
  end

  assign pc_out    = pc_q;
  assign instr_out = instr;

endmodule : if_stage
