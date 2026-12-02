`timescale 1ns / 1ps
module de10_lite (
    input        MAX10_CLK1_50,  // 50 MHz clock
    input  [1:0] KEY,            // Buttons (active low!)
    inout  [9:0] ARDUINO_IO,     // Header pins
    output [9:0] LEDR,           // LEDs
    input  [9:0] SW,             // Switches
    output [7:0] HEX0,           // 7-segment display
    output [7:0] HEX1,           // 7-segment display
    output [7:0] HEX2,           // 7-segment display
    output [7:0] HEX3,           // 7-segment display
    output [7:0] HEX4,           // 7-segment display
    output [7:0] HEX5            // 7-segment display
);
  logic        reset;
  logic [31:0] mmio_addr;
  logic [31:0] mmio_wdata;
  logic        mmio_wr_enable;
  logic [31:0] mmio_rdata;

  assign reset = ~KEY[0] & ~KEY[1];

  logic [31:0] gpio_rdata;
  logic [31:0] hex_rdata;

  // MMIO Address ranges
  localparam GPIO_BASE = 32'h40000000;
  localparam GPIO_END = 32'h40000FFF;
  localparam HEX_BASE = 32'h40001000;
  localparam HEX_END = 32'h40001FFF;

  // Registers
  logic [9:0] gpio_leds;
  logic [9:0] gpio_switches;
  logic [1:0] gpio_buttons;
  logic [7:0] hex[6];

  logic clk_slow;
  logic [15:0] div_counter;

  always_ff @(posedge MAX10_CLK1_50) begin
    if (~KEY[0]) begin
      div_counter <= 0;
      clk_slow <= 0;
    end else begin
      if (div_counter == 24) begin  // 1 MHz
        div_counter <= 0;
        clk_slow <= ~clk_slow;
      end else begin
        div_counter <= div_counter + 1;
      end
    end
  end

  // Initialize on reset
  always_ff @(posedge clk_slow) begin
    if (reset) begin
      gpio_leds <= 10'h0;
      for (int i = 0; i < 6; i++) begin
        hex[i] <= 8'h00;  // All segments off
      end
    end else begin
      // Writing to MMIO
      if (mmio_wr_enable) begin
        if (mmio_addr >= GPIO_BASE && mmio_addr <= GPIO_END) begin
          unique case (mmio_addr[3:0])
            4'h4: gpio_leds <= mmio_wdata[9:0];
          endcase
        end else if (mmio_addr >= HEX_BASE && mmio_addr <= HEX_END) begin
          unique case (mmio_addr[5:2])
            0: hex[0] <= mmio_wdata[7:0];
            1: hex[1] <= mmio_wdata[7:0];
            2: hex[2] <= mmio_wdata[7:0];
            3: hex[3] <= mmio_wdata[7:0];
            4: hex[4] <= mmio_wdata[7:0];
            5: hex[5] <= mmio_wdata[7:0];
          endcase
        end
      end
    end
  end

  // Pair up physical IO to internal memory
  assign LEDR = gpio_leds;
  assign gpio_switches = SW[9:0];
  assign gpio_buttons = ~KEY[1:0];  // Invert because buttons are active low

  assign HEX0 = hex[0];
  assign HEX1 = hex[1];
  assign HEX2 = hex[2];
  assign HEX3 = hex[3];
  assign HEX4 = hex[4];
  assign HEX5 = hex[5];

  // Reading from MMIO
  always_comb begin
    gpio_rdata = 32'h0;
    hex_rdata  = 32'h0;

    if (mmio_addr >= GPIO_BASE && mmio_addr <= GPIO_END) begin
      case (mmio_addr[3:0])
        4'h0: gpio_rdata = {20'b0, gpio_buttons, gpio_switches};
        4'h4: gpio_rdata = {22'b0, gpio_leds};
        default: gpio_rdata = 32'h0;
      endcase
    end else if (mmio_addr >= HEX_BASE && mmio_addr <= HEX_END) begin
      case (mmio_addr[5:2])
        0: hex_rdata = {24'b0, hex[0]};
        1: hex_rdata = {24'b0, hex[1]};
        2: hex_rdata = {24'b0, hex[2]};
        3: hex_rdata = {24'b0, hex[3]};
        4: hex_rdata = {24'b0, hex[4]};
        5: hex_rdata = {24'b0, hex[5]};
        default: hex_rdata = 32'h0;
      endcase
    end
  end

  // MMIO read mux
  always_comb begin
    if (mmio_addr >= GPIO_BASE && mmio_addr <= GPIO_END) mmio_rdata = gpio_rdata;
    else if (mmio_addr >= HEX_BASE && mmio_addr <= HEX_END) mmio_rdata = hex_rdata;
    else mmio_rdata = 32'h0;
  end

  system core (
      .clock_i         (clk_slow),
      .reset_i         (reset),
      .mmio_addr_o     (mmio_addr),
      .mmio_wdata_o    (mmio_wdata),
      .mmio_wr_enable_o(mmio_wr_enable),
      .mmio_rdata_i    (mmio_rdata)
  );
endmodule
