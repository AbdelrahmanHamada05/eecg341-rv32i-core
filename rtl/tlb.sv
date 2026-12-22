// Data translation for the 16 KiB teaching memory. The single-level
// page table is a separate synchronous ROM. All 16 pages are read/write.
module tlb #(
    parameter int ENTRIES = 4
) (
    input logic clk, rst_n, lookup_valid,
    input logic [31:0] vaddr,
    output logic [31:0] paddr,
    output logic tlb_hit, miss
);
  logic [3:0] page_table [0:15];
  initial begin
    for (int i = 0; i < 16; i++) page_table[i] = 4'(i) ^ 4'h5;
  end

  logic [ENTRIES-1:0] valid;
  logic [3:0] vpn [0:ENTRIES-1], ppn [0:ENTRIES-1];
  logic [$clog2(ENTRIES)-1:0] victim;
  logic walking;
  logic [3:0] walk_vpn, walk_ppn;

  always_comb begin
    tlb_hit = 0;
    paddr = 0;
    for (int i = 0; i < ENTRIES; i++) begin
      if (lookup_valid && valid[i] && vpn[i] == vaddr[13:10]) begin
        tlb_hit = 1;
        paddr = {18'b0, ppn[i], vaddr[9:0]};
      end
    end
  end
  assign miss = lookup_valid && !tlb_hit && !walking;

  // First edge reads the PTE. Second edge installs it in FIFO order.
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      valid <= '0;
      victim <= 0;
      walking <= 0;
    end else if (walking) begin
      vpn[victim] <= walk_vpn;
      ppn[victim] <= walk_ppn;
      valid[victim] <= 1;
      victim <= victim + 1'b1;
      walking <= 0;
    end else if (miss) begin
      walking <= 1;
      walk_vpn <= vaddr[13:10];
      walk_ppn <= page_table[vaddr[13:10]];
    end
  end
endmodule : tlb
