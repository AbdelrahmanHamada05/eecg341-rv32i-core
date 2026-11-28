// ============================================================
// tlb.sv — PHASE 3 STUB (4- to 8-Entry Translation Lookaside Buffer)
// ------------------------------------------------------------
// Phase 3 TODO:
//   Implement a small fully-associative TLB (e.g., 4 or 8
//   entries) mapping virtual page numbers (VPN) to physical
//   page numbers (PPN) with valid/permission bits and a simple
//   replacement policy (FIFO or LRU), feeding a single-level
//   page table walk on a TLB miss.
// ============================================================
module tlb #(
    parameter int ENTRIES   = 8,
    parameter int PAGE_BITS = 12  // 4 KB pages
) (
    input  logic        clk,
    input  logic        rst_n,

    // Translation lookup
    input  logic        lookup_valid,
    input  logic [31:0] vaddr,
    output logic        tlb_hit,
    output logic [31:0] paddr,

    // Refill interface (from hardware page walker or software fill)
    input  logic        refill_en,
    input  logic [31-PAGE_BITS:0] refill_vpn,
    input  logic [31-PAGE_BITS:0] refill_ppn
);

  /* verilator lint_off UNUSEDSIGNAL */
  // ---------------- STUB: identity mapping until Phase 3 ----------------
  assign tlb_hit = lookup_valid;
  assign paddr   = vaddr;
  // ---------------- end stub ----------------
  /* verilator lint_on UNUSEDSIGNAL */

endmodule : tlb
