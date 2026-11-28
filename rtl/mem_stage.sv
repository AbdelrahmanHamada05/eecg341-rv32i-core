// ============================================================
// mem_stage.sv — Data memory stage.
// Phase 3: Insert rtl/cache.sv and rtl/tlb.sv in front of dmem.
// ============================================================
module mem_stage import rv32i_pkg::*; (
    input  logic        clk,
    input  logic        valid,
    input  ctrl_t       ctrl,
    input  logic [31:0] alu_result,   // Byte address
    input  logic [31:0] store_data,
    output logic [31:0] mem_rdata
);

  dmem #(.BYTES(16384)) dmem_inst (
      .clk        (clk),
      .addr       (alu_result),
      .wdata      (store_data),
      .we         (valid && ctrl.mem_write),
      .size       (ctrl.mem_size),
      .is_unsigned(ctrl.mem_unsigned),
      .rdata      (mem_rdata)
  );

endmodule : mem_stage
