`timescale 1ns / 1ps

import types::*;

module cpu (
    input logic clock_i,
    input logic reset_i,

    // Instruction Memory
    output logic [31:0] imem_addr_o,
    input  logic [31:0] imem_rdata_i,

    // Data Memory
    output logic [31:0] dmem_addr_o,
    output logic [31:0] dmem_wdata_o,
    output logic        dmem_wr_enable_o,
    output logic        dmem_unsigned_o,
    output logic [ 1:0] dmem_size_o,
    input  logic [31:0] dmem_rdata_i
);
  // Program Counter
  logic     [31:0] pc;
  logic     [31:0] pc_plus4;
  logic     [31:0] pc_next;

  // Instruction Fetch
  logic     [31:0] instruction;

  // Decode Signals
  logic     [ 4:0] rs1_addr;
  logic     [ 4:0] rs2_addr;
  logic     [ 4:0] rd_addr;
  logic     [31:0] imm;
  logic     [ 6:0] opcode;
  logic     [ 2:0] funct3;
  logic     [ 6:0] funct7;

  // Register File Signals
  logic            reg_wr_enable;
  logic     [31:0] rs1_data;
  logic     [31:0] rs2_data;
  logic     [31:0] rd_data;

  // ALU Signals
  logic     [31:0] alu_result;

  // Branch comparsion
  logic            branch_res;

  // Control signals
  alu_src_e        alu_src;
  wb_sel_e         wb_sel;

  // Load stall
  logic            is_load;
  logic            load_stall;
  logic            load_done;

  assign pc_plus4 = pc + 4;

  assign imem_addr_o = reset_i ? 32'h0 : pc_next;
  assign instruction = imem_rdata_i;

  assign is_load = (opcode == 7'b0000011);
  assign load_stall = is_load && !load_done;

  assign dmem_addr_o = rs1_data + imm;
  assign dmem_wdata_o = rs2_data;
  assign dmem_unsigned_o = funct3[2];
  assign dmem_size_o = funct3[1:0];

  // Control Flow
  always_comb begin
    reg_wr_enable = 1'b0;
    dmem_wr_enable_o = 1'b0;
    alu_src = REG;
    wb_sel = WB_ALU;  // unknown opcodes (e.g. FENCE) retire as a NOP

    unique case (opcode)
      7'b0110111: begin  // LUI
        reg_wr_enable = 1'b1;
        wb_sel        = WB_IMM;
      end

      7'b0010111: begin  // AUIPC
        reg_wr_enable = 1'b1;
        wb_sel        = WB_PC_IMM;
      end

      7'b0110011: begin  // R-Type ALU
        reg_wr_enable = 1'b1;
        alu_src       = REG;
        wb_sel        = WB_ALU;
      end

      7'b0010011: begin  // I-Type ALU
        reg_wr_enable = 1'b1;
        alu_src       = IMM;
        wb_sel        = WB_ALU;
      end

      7'b0000011: begin  // Load
        reg_wr_enable = 1'b1;
        wb_sel        = WB_RAM;
      end

      7'b0100011: begin  // Store
        dmem_wr_enable_o = 1'b1;
        wb_sel           = WB_RAM;
      end

      7'b1101111: begin  // JAL
        reg_wr_enable = 1'b1;
        alu_src = IMM;
        wb_sel = WB_JAL;
      end

      7'b1100111: begin  // JALR
        reg_wr_enable = 1'b1;
        wb_sel = WB_JALR;
      end

      7'b1100011: begin  // Branch
        wb_sel = WB_B;
      end

      default: ;
    endcase
  end

  always_comb begin
    case (wb_sel)
      WB_ALU:          rd_data = alu_result;
      WB_IMM:          rd_data = imm;
      WB_PC_IMM:       rd_data = pc + imm;
      WB_RAM:          rd_data = dmem_rdata_i;
      WB_JAL, WB_JALR: rd_data = pc_plus4;
      default:         rd_data = 32'b0;
    endcase
  end

  // Program Counter Logic
  always_comb begin
    if (load_stall) pc_next = pc;
    else begin
      case (wb_sel)
        WB_B:    pc_next = (branch_res) ? pc + imm : pc_plus4;
        WB_JAL:  pc_next = pc + imm;
        WB_JALR: pc_next = (rs1_data + imm) & ~32'b1;
        default: pc_next = pc_plus4;
      endcase
    end
  end

  always_ff @(posedge clock_i or posedge reset_i) begin
    if (reset_i) begin
      pc        <= 32'h0;
      load_done <= 1'b0;
    end else begin
      pc        <= pc_next;
      load_done <= load_stall;
    end
  end

  // Module instantiations
  decoder instruction_decoder (
      .inst_i(instruction),
      .opcode_o(opcode),
      .funct3_o(funct3),
      .funct7_o(funct7),
      .rs1_o(rs1_addr),
      .rs2_o(rs2_addr),
      .rd_o(rd_addr),
      .imm_o(imm)
  );

  reg_file registers (
      .clock_i(clock_i),
      .wr_enable_i(reg_wr_enable && !load_stall),
      .rd_address_i(rd_addr),
      .rs1_address_i(rs1_addr),
      .rs2_address_i(rs2_addr),
      .rd_data_i(rd_data),
      .rs1_data_o(rs1_data),
      .rs2_data_o(rs2_data)
  );

  alu arithmetic_logic_unit (
      .result_o(alu_result),
      .operand_1_i(rs1_data),
      .operand_2_i(alu_src ? imm : rs2_data),
      .funct7_i(alu_funct7_e'(funct7)),
      .funct3_i(alu_funct3_e'(funct3))
  );

  branch_comp branch_comparsion (
      .op1_i(rs1_data),
      .op2_i(rs2_data),
      .branch_op_i(branch_op_e'({funct3[2], funct3[0]})),
      .unsigned_i(funct3[1]),
      .result_o(branch_res)
  );
endmodule
