// Write-through data path. Only a completed store can modify backing memory.
module mem_stage import rv32i_pkg::*; (
    input logic clk, rst_n, valid, cache_en, tlb_en,
    input ctrl_t ctrl,
    input logic [31:0] alu_result, store_data,
    output logic [31:0] mem_rdata,
    output logic waiting
);
  wire request = valid && (ctrl.mem_read || ctrl.mem_write);
  logic [31:0] translated;
  logic tlb_hit, tlb_miss;
  tlb dtlb (
      .clk, .rst_n, .lookup_valid(request && tlb_en), .vaddr(alu_result),
      .paddr(translated), .tlb_hit, .miss(tlb_miss)
  );
  wire translation_wait = request && tlb_en && !tlb_hit;
  wire [31:0] physical = tlb_en ? translated : alu_result;
  logic [31:0] backing_addr, backing_data, cached;
  logic cache_ready, cache_miss;

  cache dcache (
      .clk, .rst_n, .req_valid(request && cache_en && !translation_wait),
      .req_we(ctrl.mem_write), .req_addr(physical), .req_wdata(store_data),
      .req_size(ctrl.mem_size), .mem_resp_rdata(backing_data),
      .mem_req_addr(backing_addr), .resp_rdata(cached),
      .resp_ready(cache_ready), .miss(cache_miss)
  );
  assign waiting = translation_wait || !cache_ready;

  dmem #(.BYTES(16384)) dmem_inst (
      .clk, .addr(cache_en ? backing_addr : physical), .wdata(store_data),
      .we(request && ctrl.mem_write && !waiting),
      .size(ctrl.mem_write && !waiting ? ctrl.mem_size : 2'd2),
      .is_unsigned(1'b1), .rdata(backing_data)
  );

  wire [31:0] raw = cache_en ? cached : backing_data;
  always_comb begin
    case (ctrl.mem_size)
      0: mem_rdata = {{24{!ctrl.mem_unsigned && raw[7]}}, raw[7:0]};
      1: mem_rdata = {{16{!ctrl.mem_unsigned && raw[15]}}, raw[15:0]};
      default: mem_rdata = raw;
    endcase
  end
endmodule : mem_stage
