// ============================================================
// branch_predictor.sv — PHASE 2 STUB
// ------------------------------------------------------------
// Default behavior: Static "always not-taken" predictor.
//
// Phase 2 TODO:
//   1. First verify branch execution & misprediction flushing
//      with this static not-taken stub.
//   2. Upgrade to a 2-bit saturating-counter BHT + small BTB
//      (e.g., 32 or 64 entries indexed by PC[7:2]).
//   3. Compare misprediction rate and CPI (static vs. dynamic)
//      in your final report.
// ============================================================
module branch_predictor #(
    parameter int ENTRIES = 64
) (
    input  logic        clk,
    input  logic        rst_n,

    // Fetch-stage prediction query
    input  logic [31:0] fetch_pc,
    output logic        pred_taken,
    output logic [31:0] pred_target,

    // Execute-stage resolution update
    input  logic        update_en,
    input  logic [31:0] update_pc,
    input  logic        update_taken,
    input  logic [31:0] update_target
);

  /* verilator lint_off UNUSEDSIGNAL */
  // ---------------- STUB: replace in Phase 2 ----------------
  assign pred_taken  = 1'b0;
  assign pred_target = fetch_pc + 32'd4;
  // ---------------- end stub ----------------
  /* verilator lint_on UNUSEDSIGNAL */

endmodule : branch_predictor
