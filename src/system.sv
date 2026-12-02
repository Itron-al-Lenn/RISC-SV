`timescale 1ns / 1ps

import types::*;

module system #(
    parameter int IMEM_SIZE = 16384,
    parameter int DMEM_SIZE = 16384,
    parameter int IMEM_BASE = 32'h00000000,
    parameter int DMEM_BASE = 32'h10000000,
    parameter int MMIO_BASE = 32'h40000000
) (
    input logic clock_i,
    input logic reset_i,

    // MMIO
    output logic [31:0] mmio_addr_o,
    output logic [31:0] mmio_wdata_o,
    output logic        mmio_wr_enable_o,
    input  logic [31:0] mmio_rdata_i
);

  // CPU
  logic [31:0] imem_addr;
  logic [31:0] imem_rdata;
  logic [31:0] dmem_addr;
  logic [31:0] dmem_wdata;
  logic        dmem_wr_enable;
  logic        dmem_unsigned;
  logic [ 1:0] dmem_size;
  logic [31:0] dmem_rdata;

  // Memory
  logic [31:0] ram_rdata;
  logic [31:0] rom_rdata;

  // Address decoding
  logic        is_ram;
  logic        is_mmio;
  logic        is_rom;


  assign is_rom = (dmem_addr < DMEM_BASE);
  assign is_ram = (dmem_addr >= DMEM_BASE) && (dmem_addr < DMEM_BASE + (DMEM_SIZE * 4));
  assign is_mmio = (dmem_addr >= MMIO_BASE);

  // MMIO
  assign mmio_addr_o = dmem_addr;
  assign mmio_wdata_o = dmem_wdata;
  assign mmio_wr_enable_o = is_mmio & dmem_wr_enable;

  always_comb begin
    if (is_mmio) dmem_rdata = mmio_rdata_i;
    else if (is_ram) dmem_rdata = ram_rdata;
    else if (is_rom) dmem_rdata = rom_rdata;
    else dmem_rdata = 32'h0;
  end


  cpu cpu_core (
      .clock_i         (clock_i),
      .reset_i         (reset_i),
      .imem_addr_o     (imem_addr),
      .imem_rdata_i    (imem_rdata),
      .dmem_addr_o     (dmem_addr),
      .dmem_wdata_o    (dmem_wdata),
      .dmem_wr_enable_o(dmem_wr_enable),
      .dmem_unsigned_o (dmem_unsigned),
      .dmem_size_o     (dmem_size),
      .dmem_rdata_i    (dmem_rdata)
  );

  inst_mem #(
      .MEM_SIZE(IMEM_SIZE)
  ) instruction_memory (
      .clock_i      (clock_i),
      .address_i    (imem_addr - IMEM_BASE),
      .instruction_o(imem_rdata),
      .data_addr_i  (dmem_addr - IMEM_BASE),
      .data_rdata_o (rom_rdata)
  );

  ram #(
      .MEM_SIZE(DMEM_SIZE)
  ) data_memory (
      .clock_i    (clock_i),
      .address_i  (dmem_addr - DMEM_BASE),
      .unsigned_i (dmem_unsigned),
      .size_i     (ram_size_e'(dmem_size)),
      .data_i     (dmem_wdata),
      .wr_enable_i(is_ram & dmem_wr_enable),
      .output_o   (ram_rdata)
  );

endmodule
