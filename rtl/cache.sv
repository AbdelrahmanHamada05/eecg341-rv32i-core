// ============================================================
// cache.sv — PHASE 3 STUB (Direct-Mapped or 2-Way Cache)
// ------------------------------------------------------------
// Phase 3 TODO:
//   Implement a configurable direct-mapped or 2-way
//   set-associative cache with hit/miss detection, stall
//   handshaking (`ready`), and fixed-latency backing memory
//   access on misses. Track hit/miss counters for your report.
// ============================================================
module cache #(
    parameter int NUM_SETS   = 16,
    parameter int BLOCK_SIZE = 16, // bytes per cache line
    parameter int ASSOC      = 1   // 1 = direct-mapped, 2 = 2-way
) (
    input  logic        clk,
    input  logic        rst_n,

    // CPU-side request interface
    input  logic        req_valid,
    input  logic        req_we,
    input  logic [31:0] req_addr,
    input  logic [31:0] req_wdata,
    input  logic [1:0]  req_size,
    output logic [31:0] resp_rdata,
    output logic        resp_ready,

    // Backing-memory interface
    output logic        mem_req_valid,
    output logic        mem_req_we,
    output logic [31:0] mem_req_addr,
    output logic [31:0] mem_req_wdata,
    input  logic [31:0] mem_resp_rdata,
    input  logic        mem_resp_ready
);

  /* verilator lint_off UNUSEDSIGNAL */
  // ---------------- STUB: pass-through until Phase 3 ----------------
  assign mem_req_valid = req_valid;
  assign mem_req_we    = req_we;
  assign mem_req_addr  = req_addr;
  assign mem_req_wdata = req_wdata;
  assign resp_rdata    = mem_resp_rdata;
  assign resp_ready    = mem_resp_ready;
  // ---------------- end stub ----------------
  /* verilator lint_on UNUSEDSIGNAL */

endmodule : cache
