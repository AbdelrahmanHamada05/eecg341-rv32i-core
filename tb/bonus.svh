// Passive checks inside tb_core. This monitor never drives the DUT.
// Delayed checks compare the current pipeline state with the prior cycle's
// accepted transfer or control event. Consecutive loop visits are legal.
logic check_history, prev_accept, prev_wait, prev_redirect, prev_trap, prev_stall;
logic [31:0] prev_pc, prev_target, prev_mem_pc4, prev_addr, prev_data, prev_id, prev_ex;
logic filling, translating;

wire accept_mem = dut.exmem_valid_q && !dut.mem_wait;
wire advance_ex = dut.idex_valid_q && !dut.mem_wait;
wire load_stall = dut.stall_if && !dut.mem_wait;
wire cache_start = cache_en && dut.mem_stage_inst.request &&
                   !dut.mem_stage_inst.translation_wait && !filling;
wire translation_start = tlb_en && dut.mem_stage_inst.request && !translating;

function automatic logic legal_bypass(input logic [4:0] src, input logic [1:0] sel);
  logic newest, older;
  newest = src != 0 && dut.exmem_valid_q && dut.exmem_ctrl_q.reg_write &&
           src == dut.exmem_rd_addr_q;
  older = src != 0 && dut.memwb_valid_q && dut.memwb_ctrl_q.reg_write &&
          src == dut.memwb_rd_addr_q;
  case (sel)
    0: return !newest && !older;
    1: return newest && !dut.exmem_ctrl_q.mem_read;
    2: return older && !newest;
    default: return 0;
  endcase
endfunction

always_ff @(posedge clk or negedge rst_n) begin
  if (!rst_n) begin
    check_history <= 1'b0;
    translating <= 1'b0;
    filling <= 1'b0;
  end else begin
    if (check_history) begin
      // Every accepted MEM transfer advances to WB exactly once and in order.
      wb_once: assert (dut.memwb_valid_q == prev_accept);
      if (prev_accept)
        wb_order: assert (dut.memwb_pc4_q == prev_mem_pc4);

      // Redirects flush both younger slots and select the requested fetch PC.
      if (prev_redirect) begin
        redirect_pc: assert (dut.if_pc == prev_target);
        squash_young: assert (!dut.ifid_valid_q && !dut.idex_valid_q);
      end

      // A fault redirects to the trap vector and cannot enter the MEM stage.
      if (prev_trap) begin
        precise_trap: assert (dut.if_pc == 32'h0000_0100 && !dut.exmem_valid_q);
      end

      // Memory back-pressure holds the front end and the outstanding request.
      if (prev_wait) begin
        hold_front: assert (dut.if_pc == prev_pc && dut.ifid_pc_q == prev_id &&
                            dut.idex_pc_q == prev_ex);
        hold_request: assert (dut.exmem_valid_q && dut.exmem_pc4_q == prev_mem_pc4 &&
                              dut.exmem_alu_result_q == prev_addr &&
                              dut.exmem_store_data_q == prev_data);
      end

      // A load-use interlock holds IF/ID and inserts an invalid EX slot.
      if (prev_stall) begin
        load_bubble: assert (dut.if_pc == prev_pc && dut.ifid_pc_q == prev_id &&
                             !dut.idex_valid_q);
      end
    end

    // Forwarding must name a live producer, exclude x0 and give EX/MEM priority.
    if (advance_ex) begin
      bypass_a: assert (legal_bypass(dut.idex_rs1_addr_q, dut.fwd_a_sel));
      bypass_b: assert (legal_bypass(dut.idex_rs2_addr_q, dut.fwd_b_sel));
    end

    interlock: assert (dut.stall_if == dut.stall_id &&
                       dut.stall_id == dut.bubble_ex);
    valid_store: assert (dut.mem_stage_inst.dmem_inst.we ==
                         (accept_mem && dut.exmem_ctrl_q.mem_write));
    wait_blocks_redirect: assert (!(dut.mem_wait && dut.redirect));
    if (dut.mispredict)
      recover_branch: assert (dut.redirect && dut.redirect_pc == dut.actual_pc);
    if (dut.trap_ex)
      trap_priority: assert (dut.redirect && dut.redirect_pc == 32'h0000_0100);

    check_history <= 1'b1;
    prev_accept <= accept_mem;
    prev_wait <= dut.mem_wait;
    prev_redirect <= dut.redirect;
    prev_trap <= dut.trap_ex;
    prev_stall <= load_stall;
    prev_pc <= dut.if_pc;
    prev_id <= dut.ifid_pc_q;
    prev_ex <= dut.idex_pc_q;
    prev_mem_pc4 <= dut.exmem_pc4_q;
    prev_addr <= dut.exmem_alu_result_q;
    prev_data <= dut.exmem_store_data_q;
    prev_target <= dut.redirect_pc;

    // Count only first probes; do not count repeated lookup/refill wait cycles.
    translating <= dut.mem_wait && tlb_en;
    filling <= dut.mem_wait && cache_en &&
               !dut.mem_stage_inst.translation_wait;
  end
end

// Functional coverage: bypasses and hazards.
wire [2:0] branch_kind = dut.idex_ctrl_q.branch_funct3;
wire taken = dut.resolve_branch && dut.jump_taken_ex;
wire fallthrough = dut.resolve_branch && !dut.jump_taken_ex;

cov_forward_a_ex: cover property (@(posedge clk) disable iff (!check_history) advance_ex && dut.fwd_a_sel == 1);
cov_forward_b_ex: cover property (@(posedge clk) disable iff (!check_history) advance_ex && dut.fwd_b_sel == 1);
cov_forward_a_wb: cover property (@(posedge clk) disable iff (!check_history) advance_ex && dut.fwd_a_sel == 2);
cov_forward_b_wb: cover property (@(posedge clk) disable iff (!check_history) advance_ex && dut.fwd_b_sel == 2);
cov_newest_wins: cover property (@(posedge clk) disable iff (!check_history) advance_ex && dut.fwd_a_sel == 1 && dut.wb_rd_we && dut.wb_rd_addr == dut.idex_rs1_addr_q);
cov_load_use: cover property (@(posedge clk) disable iff (!check_history) load_stall);
cov_load_store: cover property (@(posedge clk) disable iff (!check_history) load_stall && dut.id_ctrl.mem_write);
cov_load_branch: cover property (@(posedge clk) disable iff (!check_history) load_stall && dut.id_ctrl.is_branch);

cov_ecall: cover property (@(posedge clk) disable iff (!check_history) dut.trap_ex && dut.idex_ctrl_q.is_ecall);
cov_illegal: cover property (@(posedge clk) disable iff (!check_history) dut.trap_ex && dut.idex_ctrl_q.illegal);
cov_bad_load: cover property (@(posedge clk) disable iff (!check_history) dut.trap_ex && dut.misaligned && dut.idex_ctrl_q.mem_read);
cov_bad_store: cover property (@(posedge clk) disable iff (!check_history) dut.trap_ex && dut.misaligned && dut.idex_ctrl_q.mem_write);
cov_shadow_ecall: cover property (@(posedge clk) disable iff (!check_history) dut.mispredict && dut.ifid_valid_q && dut.id_ctrl.is_ecall);
cov_correct: cover property (@(posedge clk) disable iff (!check_history) dut.resolve_branch && !dut.mispredict);
cov_mispredict: cover property (@(posedge clk) disable iff (!check_history) dut.mispredict);

cov_cache_hit: cover property (@(posedge clk) disable iff (!check_history) cache_start && dut.mem_stage_inst.cache_ready);
cov_cache_miss: cover property (@(posedge clk) disable iff (!check_history) dut.mem_stage_inst.cache_miss);
cov_tlb_hit: cover property (@(posedge clk) disable iff (!check_history) translation_start && dut.mem_stage_inst.tlb_hit);
cov_tlb_miss: cover property (@(posedge clk) disable iff (!check_history) dut.mem_stage_inst.tlb_miss);

cov_beq_taken: cover property (@(posedge clk) disable iff (!check_history) taken && branch_kind == 0);
cov_beq_fallthrough: cover property (@(posedge clk) disable iff (!check_history) fallthrough && branch_kind == 0);
cov_bne_taken: cover property (@(posedge clk) disable iff (!check_history) taken && branch_kind == 1);
cov_bne_fallthrough: cover property (@(posedge clk) disable iff (!check_history) fallthrough && branch_kind == 1);
cov_blt_taken: cover property (@(posedge clk) disable iff (!check_history) taken && branch_kind == 4);
cov_blt_fallthrough: cover property (@(posedge clk) disable iff (!check_history) fallthrough && branch_kind == 4);
cov_bge_taken: cover property (@(posedge clk) disable iff (!check_history) taken && branch_kind == 5);
cov_bge_fallthrough: cover property (@(posedge clk) disable iff (!check_history) fallthrough && branch_kind == 5);
cov_bltu_taken: cover property (@(posedge clk) disable iff (!check_history) taken && branch_kind == 6);
cov_bltu_fallthrough: cover property (@(posedge clk) disable iff (!check_history) fallthrough && branch_kind == 6);
cov_bgeu_taken: cover property (@(posedge clk) disable iff (!check_history) taken && branch_kind == 7);
cov_bgeu_fallthrough: cover property (@(posedge clk) disable iff (!check_history) fallthrough && branch_kind == 7);
