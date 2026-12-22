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

  localparam int W = $clog2(ENTRIES);
  logic [1:0] history [0:ENTRIES-1];
  logic [31:0] tags [0:ENTRIES-1], targets [0:ENTRIES-1];
  logic [ENTRIES-1:0] valid;
  wire [W-1:0] query = fetch_pc[W+1:2];
  wire [W-1:0] slot = update_pc[W+1:2];

  assign pred_taken = valid[query] && tags[query] == fetch_pc && history[query][1];
  assign pred_target = targets[query];

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      valid <= '0;
      for (int i = 0; i < ENTRIES; i++) history[i] <= 2'b01;
    end else if (update_en) begin
      valid[slot] <= 1;
      tags[slot] <= update_pc;
      targets[slot] <= update_target;
      if (!valid[slot] || tags[slot] != update_pc)
        history[slot] <= update_taken ? 2'b10 : 2'b00;
      else if (update_taken && history[slot] != 3)
        history[slot] <= history[slot] + 1'b1;
      else if (!update_taken && history[slot] != 0)
        history[slot] <= history[slot] - 1'b1;
    end
  end
endmodule : branch_predictor
