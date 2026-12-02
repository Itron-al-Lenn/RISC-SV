module inst_mem #(
    parameter int MEM_SIZE = 1024
) (
    input  logic [31:0] address_i,
    output logic [31:0] instruction_o,

    input  logic [31:0] data_addr_i,
    output logic [31:0] data_rdata_o
);
  logic [31:0] mem[MEM_SIZE];  /* synthesis ramstyle = "M9K" */

  initial begin
    $readmemh("instructions/blinky.hex", mem);
  end

  always_comb begin
    if (address_i[31:2] < MEM_SIZE) instruction_o = mem[address_i[31:2]];
    else instruction_o = 32'h00000013;  // NOP
    if (data_addr_i[31:2] < MEM_SIZE) data_rdata_o = mem[data_addr_i[31:2]];
    else data_rdata_o = 32'h00000013;
  end
endmodule
