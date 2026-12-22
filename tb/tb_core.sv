// ============================================================
// tb_core.sv — Verilator 5+ self-checking testbench harness.
//
// Loads a .hex program into instruction memory, dumps waveforms
// to dump.vcd, writes retirement traces to retire_log.txt, and
// halts cleanly when EBREAK retires (or after MAX_CYCLES).
//
// Log format (matches sw/golden_model.py):
//   <pc_hex> R <rd_dec> <wdata_hex>          (reg writes, rd != 0)
//   <pc_hex> M <addr_hex> <data_hex> <size>  (stores)
// ============================================================
`timescale 1ns/1ps

module tb_core;

  logic clk   = 1'b0;
  logic rst_n = 1'b0;

  logic dynamic_en, cache_en, tlb_en;
  initial begin
    cache_en = !$test$plusargs("no_cache");
    tlb_en = !$test$plusargs("no_tlb");
  end
  initial dynamic_en = !$test$plusargs("static");
  core_top dut (
      .dynamic_en, .cache_en, .tlb_en,
      .clk  (clk),
      .rst_n(rst_n)
  );

  always #5 clk <= ~clk;

  integer trace_fd;
  string  program_hex;
  int     max_cycles;
  int     cycle_count = 0;

  int accesses, cache_misses, tlb_misses, wait_cycles;
  int retired, branches, misses, traps;
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      accesses <= 0;
      cache_misses <= 0;
      tlb_misses <= 0;
      wait_cycles <= 0;
      retired <= 0;
      branches <= 0;
      misses <= 0;
      traps <= 0;
    end else begin
      if (dut.mem_stage_inst.request && !dut.mem_wait) accesses <= accesses + 1;
      if (dut.mem_stage_inst.cache_miss) cache_misses <= cache_misses + 1;
      if (dut.mem_stage_inst.tlb_miss) tlb_misses <= tlb_misses + 1;
      if (dut.mem_wait) wait_cycles <= wait_cycles + 1;
      if (dut.trap_ex) traps <= traps + 1;
      if (dut.memwb_valid_q) retired <= retired + 1;
      if (dut.resolve_branch) begin
        branches <= branches + 1;
        if (dut.mispredict) misses <= misses + 1;
      end
    end
  end

  initial begin
    if (!$value$plusargs("PROGRAM=%s", program_hex))
      program_hex = "tb/programs/sample_hazards.hex";
    if (!$value$plusargs("MAX_CYCLES=%d", max_cycles))
      max_cycles = 1000;

    $dumpfile("dump.vcd");
    $dumpvars(0, tb_core);

    $readmemh(program_hex, dut.if_stage_inst.imem_inst.mem);

    trace_fd = $fopen("retire_log.txt", "w");
    if (trace_fd == 0) begin
      $fatal(1, "ERROR: could not open retire_log.txt for writing");
    end

    rst_n = 1'b0;
    repeat (2) @(posedge clk);
    rst_n = 1'b1;

    while (cycle_count < max_cycles) begin
      @(posedge clk);
      cycle_count++;
    end

    $fclose(trace_fd);
    $display("tb_core: reached MAX_CYCLES (%0d) on %s", max_cycles, program_hex);
    $finish;
  end

  logic [31:0] retire_pc;
  assign retire_pc = dut.memwb_pc4_q - 32'd4;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      // Held in reset: no trace logging
    end else if (dut.memwb_valid_q) begin
      if (dut.memwb_ctrl_q.is_ebreak) begin
        $display("METRICS retired=%0d branches=%0d misses=%0d accesses=%0d cache_misses=%0d tlb_misses=%0d waits=%0d traps=%0d",
                 retired+1, branches, misses, accesses, cache_misses, tlb_misses, wait_cycles, traps);
        $fclose(trace_fd);
        $display("tb_core: EBREAK retired at PC=0x%08h after %0d cycles (%s)",
                 retire_pc, cycle_count, program_hex);
        $finish;
      end else if (dut.memwb_ctrl_q.reg_write && (dut.memwb_rd_addr_q != 5'd0)) begin
        $fdisplay(trace_fd, "%08h R %0d %08h",
                  retire_pc, dut.memwb_rd_addr_q, dut.memwb_wb_data_q);
      end else if (dut.memwb_ctrl_q.mem_write) begin
        $fdisplay(trace_fd, "%08h M %08h %08h %0d",
                  retire_pc, dut.memwb_store_addr_q, dut.memwb_store_data_q,
                  dut.memwb_ctrl_q.mem_size);
      end
    end
  end


  `include "tb/bonus.svh"

endmodule : tb_core
