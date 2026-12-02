module inst_mem #(
    parameter int MEM_SIZE = 1024,
    parameter string INST_FILE = "inst_mem.hex"
) (
    input  logic        clock_i,
    input  logic [31:0] address_i,
    output logic [31:0] instruction_o,
    input  logic [31:0] data_addr_i,
    output logic [31:0] data_rdata_o
);
  logic [31:0] mem[MEM_SIZE];

  logic [31:0] instruction_reg;
  logic [31:0] data_reg;

  initial begin
    integer i;
    string  filename;
    for (i = 0; i < MEM_SIZE; i++) mem[i] = 32'b0;
`ifdef SIMULATION
    if (!$value$plusargs("INIT_FILE=%s", filename)) filename = INST_FILE;
`else
    filename = INST_FILE;
`endif
    $readmemh(filename, mem);
  end

  always_ff @(posedge clock_i) begin
    if (address_i[31:2] < MEM_SIZE)
      instruction_reg <= mem[address_i[31:2]];
    else
      instruction_reg <= 32'h00000013;  // NOP

    if (data_addr_i[31:2] < MEM_SIZE)
      data_reg <= mem[data_addr_i[31:2]];
    else
      data_reg <= 32'h0;
  end

  assign instruction_o = instruction_reg;
  assign data_rdata_o = data_reg;
endmodule
