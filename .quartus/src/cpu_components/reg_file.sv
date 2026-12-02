`timescale 1ns / 1ps
module reg_file (
    input         clock_i,
    input         wr_enable_i,
    input  [ 4:0] rd_address_i,
    input  [ 4:0] rs1_address_i,
    input  [ 4:0] rs2_address_i,
    input  [31:0] rd_data_i,
    output [31:0] rs1_data_o,
    output [31:0] rs2_data_o
);
  logic [31:0] register[32];

  // Read ports for rs1 and rs2
  assign rs1_data_o = register[rs1_address_i];
  assign rs2_data_o = register[rs2_address_i];

  // Initialize all registers to 0
  initial begin
    for (int i = 0; i < 32; i = i + 1) begin
      register[i] = 32'b0;
    end
  end

  // Write port for rd
  always_ff @(posedge clock_i) begin
    if (wr_enable_i) begin
      // Only write if we are not on register x0
      if (rd_address_i != 5'b0) begin
        register[rd_address_i] <= rd_data_i;
      end
    end
  end
endmodule
