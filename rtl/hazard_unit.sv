// Resolve EX operands and hold a load consumer in ID for one cycle.
module hazard_unit import rv32i_pkg::*; (
    input  logic [4:0] id_rs1_addr,
    input  logic [4:0] id_rs2_addr,

    input  logic [4:0] idex_rs1_addr,
    input  logic [4:0] idex_rs2_addr,
    input  logic [4:0] idex_rd_addr,
    input  logic       idex_mem_read,

    input  logic [4:0] exmem_rd_addr,
    input  logic       exmem_reg_write,

    input  logic [4:0] memwb_rd_addr,
    input  logic       memwb_reg_write,

    output logic [1:0] fwd_a_sel,
    output logic [1:0] fwd_b_sel,
    output logic       stall_if,
    output logic       stall_id,
    output logic       bubble_ex
);

  function automatic logic [1:0] forward_select(input logic [4:0] src);
    if (src != 0 && exmem_reg_write && exmem_rd_addr == src)
      return 2'b01;
    if (src != 0 && memwb_reg_write && memwb_rd_addr == src)
      return 2'b10;
    return 2'b00;
  endfunction

  assign fwd_a_sel = forward_select(idex_rs1_addr);
  assign fwd_b_sel = forward_select(idex_rs2_addr);

  assign stall_if = idex_mem_read && idex_rd_addr != 0 &&
                    (idex_rd_addr == id_rs1_addr || idex_rd_addr == id_rs2_addr);
  assign stall_id  = stall_if;
  assign bubble_ex = stall_if;

endmodule : hazard_unit
