`timescale 1ns/1ps

import uvm_pkg::*;
`include "uvm_macros.svh"
import riscv_uvm_pkg::*;

module tb_top;

  logic clk;
  logic rst_n;

  // Clock: 100 MHz (10 ns period)
  initial begin
    clk = 0;
    forever #5 clk = ~clk;
  end

  // Interface instantiation
  riscv_if vif (.clk(clk), .rst_n(rst_n));

  // Reset: held LOW until UVM driver asserts prog_loaded, then deasserted.
  initial begin
    rst_n = 0;
    vif.prog_loaded = 0;
    // Pre-initialise all IMEM words to NOP so the CPU sees clean state
    for (int i = 0; i < 4096; i++) vif.imem[i] = 32'h0000_0013;
    // Wait for prog_loaded (set by UVM test after seq.start() returns)
    @(posedge vif.prog_loaded);
    // Deassert reset on next posedge so all FFs are cleanly released
    @(posedge clk);
    rst_n = 1;
  end

  // DUT instantiation – imem_rdata is driven combinatorially by the interface
  riscv_core dut (
    .clk       (vif.clk),
    .rst_n     (vif.rst_n),
    .imem_addr (vif.imem_addr),
    .imem_rdata(vif.imem_rdata),
    .dmem_we   (vif.dmem_we),
    .dmem_re   (vif.dmem_re),
    .dmem_addr (vif.dmem_addr),
    .dmem_wdata(vif.dmem_wdata),
    .dmem_size (vif.dmem_size),
    .dmem_rdata(vif.dmem_rdata)
  );

  // Data memory model (word-aligned, synchronous write / combinatorial read)
  logic [31:0] dmem [0:4095];
  initial for (int i = 0; i < 4096; i++) dmem[i] = 32'h0;
  // Synchronous write
  always_ff @(posedge clk) begin
    if (vif.dmem_we)
      dmem[vif.dmem_addr[13:2]] <= vif.dmem_wdata;
  end
  // Combinatorial read
  assign vif.dmem_rdata = vif.dmem_re ? dmem[vif.dmem_addr[13:2]] : 32'h0;

  // UVM: pass virtual interface and start test
  initial begin
    uvm_config_db#(virtual riscv_if)::set(null, "uvm_test_top.*", "vif", vif);
    run_test("riscv_base_test");
  end

  // VCD waveform dump
  initial begin
    $dumpfile("dump.vcd");
    $dumpvars(0, tb_top);
  end

endmodule
