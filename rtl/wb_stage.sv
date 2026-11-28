// ============================================================
// wb_stage.sv — Writeback data mux.
// ============================================================
module wb_stage import rv32i_pkg::*; (
    input  ctrl_t       ctrl,
    input  logic [31:0] alu_result,
    input  logic [31:0] mem_rdata,
    input  logic [31:0] pc_plus4,
    output logic [31:0] wb_data
);

  always_comb begin
    unique case (ctrl.wb_sel)
      WB_MEM:  wb_data = mem_rdata;
      WB_PC4:  wb_data = pc_plus4;
      default: wb_data = alu_result;
    endcase
  end

endmodule : wb_stage
