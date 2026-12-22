// ============================================================
// ex_stage.sv — ALU, forwarding muxes, and JAL/JALR target
// resolution.
//
// fwd_a_sel / fwd_b_sel encodings (from hazard_unit.sv):
//   2'b00 = no forwarding (use ID/EX register value)
//   2'b01 = forward from EX/MEM stage
//   2'b10 = forward from MEM/WB stage
// ============================================================
module ex_stage import rv32i_pkg::*; (
    input  ctrl_t       ctrl,
    input  logic [31:0] pc,
    input  logic [31:0] rs1_data,
    input  logic [31:0] rs2_data,
    input  logic [31:0] imm,
    input  logic [1:0]  fwd_a_sel,
    input  logic [1:0]  fwd_b_sel,
    input  logic [31:0] fwd_exmem_data,
    input  logic [31:0] fwd_memwb_data,
    output logic [31:0] alu_result,
    output logic [31:0] store_data,
    output logic [31:0] jump_target,
    output logic        jump_taken
);

  logic [31:0] rs1_fwd, rs2_fwd;
  logic [31:0] op_a, op_b;
  logic        branch_condition;

  always_comb begin
    unique case (fwd_a_sel)
      2'b01:   rs1_fwd = fwd_exmem_data;
      2'b10:   rs1_fwd = fwd_memwb_data;
      default: rs1_fwd = rs1_data;
    endcase
    unique case (fwd_b_sel)
      2'b01:   rs2_fwd = fwd_exmem_data;
      2'b10:   rs2_fwd = fwd_memwb_data;
      default: rs2_fwd = rs2_data;
    endcase
  end

  assign store_data = rs2_fwd;

    // Branch comparator
  always_comb begin
    branch_condition = 1'b0;

    if (ctrl.is_branch) begin
      unique case (ctrl.branch_funct3)

        3'b000: branch_condition = (rs1_fwd == rs2_fwd); // BEQ
        3'b001: branch_condition = (rs1_fwd != rs2_fwd); // BNE

        3'b100: branch_condition = ($signed(rs1_fwd) < $signed(rs2_fwd));  // BLT
        3'b101: branch_condition = ($signed(rs1_fwd) >= $signed(rs2_fwd)); // BGE

        3'b110: branch_condition = (rs1_fwd < rs2_fwd);  // BLTU
        3'b111: branch_condition = (rs1_fwd >= rs2_fwd); // BGEU

        default: branch_condition = 1'b0;

      endcase
    end
  end

  always_comb begin
    op_a = (ctrl.opa_sel == OP_A_PC)  ? pc  : rs1_fwd;
    op_b = (ctrl.opb_sel == OP_B_IMM) ? imm : rs2_fwd;
  end

  alu alu_inst (
      .op    (ctrl.alu_op),
      .a     (op_a),
      .b     (op_b),
      .result(alu_result)
  );

   // Branch / Jump resolution
  always_comb begin

    // Control transfer decision
    jump_taken = ctrl.is_jump ||
                 (ctrl.is_branch && branch_condition);

    // Target address calculation
    if (ctrl.is_jump && ctrl.opa_sel == OP_A_RS1) begin
      // JALR: (rs1 + imm) & ~1
      jump_target = (rs1_fwd + imm) & ~32'd1;
    end
    else begin
      // JAL and Branch: PC + imm
      jump_target = pc + imm;
    end

  end

endmodule : ex_stage
