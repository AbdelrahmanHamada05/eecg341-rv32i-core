// ============================================================
// cache.sv — Phase 3: Direct-mapped data cache
// ------------------------------------------------------------

// Blocking direct-mapped data cache. The CPU holds a request until ready.
// A miss reads one aligned word per beat, then retries the original access.
module cache #(
    parameter int NUM_SETS = 16
) (
    input logic clk, rst_n, req_valid, req_we,
    input logic [31:0] req_addr, req_wdata,
    input logic [1:0] req_size,
    input logic [31:0] mem_resp_rdata,
    output logic [31:0] mem_req_addr, resp_rdata,
    output logic resp_ready, miss
);
  localparam int W = $clog2(NUM_SETS);
  logic [NUM_SETS-1:0] valid;
  logic [31:4+W] tag [0:NUM_SETS-1];
  logic [31:0] data [0:NUM_SETS-1][0:3];
  logic [1:0] beat;
  wire [W-1:0] idx = req_addr[W+3:4];
  wire [1:0] word_idx = req_addr[3:2];
  wire hit = valid[idx] && tag[idx] == req_addr[31:4+W];
  wire [4:0] shift = {req_addr[1:0], 3'b000};
  wire [31:0] mask = (req_size == 0 ? 32'hff :
                      req_size == 1 ? 32'hffff : 32'hffff_ffff) << shift;
  wire [31:0] word_data = data[idx][word_idx];

  assign resp_ready = !req_valid || hit;
  assign miss = req_valid && !hit && beat == 0;
  assign mem_req_addr = hit ? req_addr : {req_addr[31:4], beat, 2'b00};
  assign resp_rdata = word_data >> shift;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      valid <= '0;
      beat <= 0;
    end else if (req_valid) begin
      if (!hit) begin
        data[idx][beat] <= mem_resp_rdata;
        beat <= beat + 1'b1;
        if (beat == 3) begin
          tag[idx] <= req_addr[31:4+W];
          valid[idx] <= 1;
        end
      end else if (req_we) begin
        data[idx][word_idx] <= (word_data & ~mask) | ((req_wdata << shift) & mask);
      end
    end
  end
endmodule : cache
