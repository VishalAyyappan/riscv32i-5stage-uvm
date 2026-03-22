`timescale 1ns/1ps
interface riscv_if (input logic clk, input logic rst_n);

  // CPU bus signals
  logic [31:0] imem_addr;
  logic [31:0] imem_rdata;

  logic        dmem_we;
  logic        dmem_re;
  logic [31:0] dmem_addr;
  logic [31:0] dmem_wdata;
  logic [2:0]  dmem_size;
  logic [31:0] dmem_rdata;

  // ----------------------------------------------------------------
  // Instruction memory array lives inside the interface so both
  // the UVM driver (writer) and the continuous assignment (reader)
  // share the same elaborated object without any race conditions.
  // 4096 words = 16 KB, more than enough for 1000 instructions.
  // ----------------------------------------------------------------
  logic [31:0] imem [0:4095];

  // Async ROM: imem_rdata is always the word at imem_addr.
  // Re-evaluates whenever imem_addr OR the accessed imem element changes.
  assign imem_rdata = imem[imem_addr[13:2]]; // word-addressed (byte addr >> 2)

  // Handshake: driver asserts this when all instructions are loaded.
  // tb_top keeps rst_n=0 until this is 1.
  logic prog_loaded;

  // Modport for DUT
  modport dut (
    input  clk, rst_n,
    output imem_addr,
    input  imem_rdata,
    output dmem_we, dmem_re, dmem_addr, dmem_wdata, dmem_size,
    input  dmem_rdata
  );

  // Modport for Testbench (Driver/Monitor)
  modport tb (
    input  clk, rst_n,
    input  imem_addr, dmem_we, dmem_re, dmem_addr, dmem_wdata, dmem_size,
    output dmem_rdata,
    // Direct array access (no direction needed for array elements)
    ref    imem,
    output prog_loaded
  );
endinterface
